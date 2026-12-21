#import "PLVProductHotBannerManager.h"
#import "PLVRoomDataManager.h"
#import <UIKit/UIKit.h>
#import <PLVLiveScenesSDK/PLVLiveScenesSDK.h>

@interface PLVProductHotBannerManager () <PLVSocketManagerProtocol, PLVRoomDataManagerProtocol>
@property (nonatomic, strong) PLVRoomData *roomData;
@property (nonatomic, strong) PLVProductHotBannerController *controller;
@property (nonatomic, assign) BOOL chatVisible;
@property (nonatomic, assign) BOOL pageVisible;
@property (nonatomic, assign) BOOL visibilityReady;
@property (nonatomic, assign) BOOL applicationActive;
@property (nonatomic, assign) BOOL disposed;
@end

@implementation PLVProductHotBannerManager
- (instancetype)initWithRoomData:(PLVRoomData *)roomData {
    if (self = [super init]) {
        _roomData = roomData;
        _pageVisible = YES;
        _applicationActive = UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
        [[PLVSocketManager sharedManager] addDelegate:self delegateQueue:dispatch_get_main_queue()];
        [[PLVRoomDataManager sharedManager] addDelegate:self delegateQueue:dispatch_get_main_queue()];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(applicationHidden) name:UIApplicationWillResignActiveNotification object:nil];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(applicationShown) name:UIApplicationDidBecomeActiveNotification object:nil];
    }
    return self;
}
- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_controller destroy];
}
- (void)syncActive {
    if (self.disposed) { return; }
    PLVSocketManager *socket = [PLVSocketManager sharedManager];
    BOOL connected = socket.login && socket.status == PLVSocketConnectStatusConnected;
    BOOL active = self.chatVisible && self.pageVisible && self.applicationActive && connected;
    if (!self.controller) {
        if (!self.visibilityReady || !active || !self.roomData.menuInfo ||
            !self.roomData.channelId.length || !self.roomData.roomUser.viewerId.length) {
            return;
        }
        NSString *channelId = self.roomData.channelId;
        __weak typeof(self) weakSelf = self;
        BOOL enabled = self.roomData.menuInfo.effect.productHotBannerEnabled;
        self.controller = [[PLVProductHotBannerController alloc]
            initWithChannelId:channelId viewerId:self.roomData.roomUser.viewerId
            sessionId:self.roomData.sessionId enabled:enabled
            defaults:NSUserDefaults.standardUserDefaults
            loadTop:^(NSArray<NSNumber *> *ids, void (^completion)(NSDictionary *)) {
                [PLVLiveVideoAPI requestProductClickTopWithProductIds:ids completion:completion
                    failure:^(NSError *error) {
                        PLV_LOG_DEBUG(PLVConsoleLogModuleTypeInteract, @"商品热卖横幅热榜请求失败: %@", error.localizedDescription);
                        completion(nil);
                    }];
            }
            loadProduct:^(NSInteger productId, void (^completion)(PLVCommodityModel *)) {
                [PLVLiveVideoAPI loadCommodityDetail:channelId.integerValue productId:productId
                    completion:^(PLVCommodityModel *product) {
                        dispatch_async(dispatch_get_main_queue(), ^{ completion(product); });
                    } failure:^(NSError *error) {
                        dispatch_async(dispatch_get_main_queue(), ^{ completion(nil); });
                    }];
            } schedule:nil];
        self.controller.didChange = ^(PLVProductHotBannerState *state) {
            if (weakSelf.didChange) { weakSelf.didChange(state); }
        };
        [self.controller setActive:active];
        [self.controller startWithExplainingId:self.roomData.menuInfo.productExplainingProductId
                                    pushingId:self.roomData.menuInfo.channelProductPushingStatusVO.productId > 0 ? @(self.roomData.menuInfo.channelProductPushingStatusVO.productId) : nil];
    } else {
        [self.controller setActive:active];
    }
}
- (void)setChatVisible:(BOOL)visible {
    _chatVisible = visible;
    self.visibilityReady = YES;
    [self syncActive];
}
- (void)setPageVisible:(BOOL)visible { _pageVisible = visible; [self syncActive]; }
- (void)applicationHidden { self.applicationActive = NO; [self syncActive]; }
- (void)applicationShown { self.applicationActive = YES; [self syncActive]; }
- (void)roomDataManager_didMenuInfoChanged:(PLVLiveVideoChannelMenuInfo *)menuInfo { [self syncActive]; }
- (void)roomDataManager_didSessionIdChanged:(NSString *)sessionId { [self.controller updateSession:sessionId]; }
- (void)socketMananger_didLoginSuccess:(NSString *)ackString { [self syncActive]; }
- (void)socketMananger_didConnectStatusChange:(PLVSocketConnectStatus)connectStatus {
    if (connectStatus != PLVSocketConnectStatusConnected) { [self.controller setActive:NO]; }
    else { [self syncActive]; }
}
- (void)socketMananger_didReceiveMessage:(NSString *)subEvent json:(NSString *)jsonString jsonObject:(id)object {
    if (self.disposed || ![object isKindOfClass:NSDictionary.class]) { return; }
    NSDictionary *message = object;
    // 进房小卡/大卡恢复仍沿用原路径；横幅自行读取初始化快照，不能视为实时插播。
    if (PLV_SafeBoolForDictKey(message, @"plvLocalProductSnapshot")) { return; }
    if ([subEvent isEqualToString:@"REFRESH_PRODUCT_LIST"]) { [self.controller refreshCurrentProduct]; return; }
    if (![subEvent isEqualToString:@"PRODUCT_MESSAGE"]) { return; }
    NSDictionary *content = PLV_SafeDictionaryForDictKey(message, @"content");
    NSInteger productId = PLV_SafeIntegerForDictKey(content, @"productId");
    NSInteger status = PLV_SafeIntegerForDictKey(message, @"status");
    switch (status) {
        case 9: [self.controller push:productId]; break;
        case 11: [self.controller cancelPush:productId > 0 ? @(productId) : nil]; break;
        case 5:
            if (PLV_SafeIntegerForDictKey(content, @"status") != 1) { [self.controller removeProduct:productId]; }
            else if ([PLV_SafeStringForDictKey(content, @"explainStatus") isEqualToString:@"explaining"]) { [self.controller explain:productId]; }
            else { [self.controller stopExplain:productId]; }
            break;
        case 1: [self.controller makeProductAvailable:productId]; break;
        case 2:
        case 3: [self.controller removeProduct:productId]; break;
        // 售罄不等同下架；点击时重新校验库存。
        default: break;
    }
}
- (void)socketMananger_didReceiveEvent:(NSString *)event subEvent:(NSString *)subEvent json:(NSString *)jsonString jsonObject:(id)object {
    if (self.disposed || ![object isKindOfClass:NSDictionary.class]) { return; }
    NSString *type = subEvent.length ? subEvent : PLV_SafeStringForDictKey(object, @"EVENT");
    if ([type isEqualToString:@"REFRESH_PRODUCT_LIST"] || [event isEqualToString:@"REFRESH_PRODUCT_LIST"]) {
        [self.controller refreshCurrentProduct];
    } else if ([event isEqualToString:@"product"] && [type isEqualToString:@"PRODUCT_CLICK_TIMES"]) {
        [self.controller updateHeatForProductId:PLV_SafeIntegerForDictKey(object, @"productId") times:object[@"times"]];
    }
}
- (BOOL)prepareToBuy:(PLVCommodityModel *)product {
    if (self.disposed || !product || product.status != 1 || product.soldOut ||
        (!product.openPriceEnable && ![product.productType isEqualToString:@"finance"] && ![product.productType isEqualToString:@"position"])) { return NO; }
    if (![product.buyType isEqualToString:@"inner"] && ![product.buyType isEqualToString:@"link"] && ![product.productType isEqualToString:@"position"]) { return NO; }
    if ([product.buyType isEqualToString:@"link"] && !product.formattedLink.length && ![product.productType isEqualToString:@"position"]) { return NO; }
    NSDictionary *info = @{@"scene":@"hotBanner", @"productId":@(product.productId).stringValue,
                           @"name":product.name ?: @"", @"productType":product.productType ?: @"",
                           @"buyType":product.buyType ?: @"", @"linkType":@"mobile",
                           @"deliveryType":product.deliveryType ?: @""};
    [[PLVWLogReporterManager sharedManager] reportTrackWithEventId:@"product_click_button" eventType:@"click" specInformation:info];
    // 观看页现有入口会发送 PRODUCT_CLICK；横幅在此按自身开关发送，跳转时不再重复上报。
    if (self.roomData.menuInfo.productHotEffectEnabled || self.roomData.menuInfo.productLinkJumpTipEnabled) {
        [[PLVSocketManager sharedManager] emitEvent:@"product" content:@{
            @"EVENT":@"PRODUCT_CLICK", @"roomId":self.roomData.channelId ?: @"",
            @"data":@{@"nickName":self.roomData.roomUser.viewerName ?: @"", @"positionName":product.name ?: @"",
                       @"type":product.productType ?: @"", @"productId":@(product.productId)}}];
    }
    return YES;
}
- (void)destroy {
    if (self.disposed) { return; }
    self.disposed = YES;
    [self.controller destroy];
    self.didChange = nil;
    [[PLVSocketManager sharedManager] removeDelegate:self];
    [[PLVRoomDataManager sharedManager] removeDelegate:self];
    [NSNotificationCenter.defaultCenter removeObserver:self];
}
@end
