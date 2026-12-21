#import "PLVProductHotBannerController.h"
#import <math.h>

@interface PLVProductHotBannerState ()
@property (nonatomic, strong) PLVCommodityModel *product;
@property (nonatomic, assign) PLVProductHotBannerSource source;
@property (nonatomic, assign) double target;
@property (nonatomic, assign) double value;
@property (nonatomic, assign) NSUInteger displayId;
@end
@implementation PLVProductHotBannerState
@end

@interface PLVHotBannerQueueItem : NSObject
@property (nonatomic, assign) NSInteger productId;
@property (nonatomic, assign) PLVProductHotBannerSource source;
@property (nonatomic, strong) NSNumber *times;
@property (nonatomic, strong) PLVCommodityModel *product;
@property (nonatomic, assign) BOOL requested;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) NSUInteger detailRevision;
@property (nonatomic, strong) NSMutableArray *callbacks;
@end
@implementation PLVHotBannerQueueItem
@end

// 跨页面保留已消费状态；请求占用只存在当前进程，所有访问均在主线程。
static NSMutableSet<NSString *> *PLVHotBannerUsed;
static NSMutableSet<NSString *> *PLVHotBannerReserved;

@interface PLVProductHotBannerController ()
@property (nonatomic, strong) PLVProductHotBannerState *state;
@property (nonatomic, copy) NSString *prefix;
@property (nonatomic, copy) NSString *sessionId;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) NSMutableSet<NSString *> *reservations;
@property (nonatomic, strong) NSMutableArray<PLVHotBannerQueueItem *> *queue;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, NSNumber *> *heat;
@property (nonatomic, strong) NSMutableSet<NSNumber *> *excluded;
@property (nonatomic, strong) NSMutableSet<NSNumber *> *unavailable;
@property (nonatomic, strong) NSMutableArray<dispatch_block_t> *cancellations;
@property (nonatomic, copy) PLVHotBannerTopLoader loadTop;
@property (nonatomic, copy) PLVHotBannerProductLoader loadProduct;
@property (nonatomic, copy) PLVHotBannerScheduler schedule;
@property (nonatomic, strong) PLVHotBannerQueueItem *playingItem;
@property (nonatomic, strong) NSNumber *pendingId;
@property (nonatomic, assign) PLVProductHotBannerSource pendingSource;
@property (nonatomic, strong) NSNumber *explainingId;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) BOOL active;
@property (nonatomic, assign) BOOL started;
@property (nonatomic, assign) BOOL loadingTop;
@property (nonatomic, assign) BOOL consumed;
@property (nonatomic, assign) BOOL abandoned;
@property (nonatomic, assign) BOOL disposed;
@property (nonatomic, assign) NSUInteger revision;
@property (nonatomic, assign) NSUInteger eventRevision;
@property (nonatomic, assign) NSUInteger nextDisplayId;
@end

@implementation PLVProductHotBannerController

- (instancetype)initWithChannelId:(NSString *)channelId viewerId:(NSString *)viewerId sessionId:(NSString *)sessionId
                          enabled:(BOOL)enabled defaults:(NSUserDefaults *)defaults
                          loadTop:(PLVHotBannerTopLoader)loadTop loadProduct:(PLVHotBannerProductLoader)loadProduct
                         schedule:(PLVHotBannerScheduler)schedule {
    if (self = [super init]) {
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{ PLVHotBannerUsed = [NSMutableSet new]; PLVHotBannerReserved = [NSMutableSet new]; });
        // 与 encodeURIComponent 的 key 分隔语义一致，避免 ':' 等字符造成用户/频道串号。
        NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()"];
        _prefix = [NSString stringWithFormat:@"polyv:product-hot-banner:v1:%@:%@:",
                   [channelId stringByAddingPercentEncodingWithAllowedCharacters:allowed],
                   [viewerId stringByAddingPercentEncodingWithAllowedCharacters:allowed]];
        _sessionId = [sessionId copy];
        _enabled = enabled;
        _active = YES;
        _defaults = defaults;
        _loadTop = [loadTop copy];
        _loadProduct = [loadProduct copy];
        _schedule = schedule ?: ^dispatch_block_t(NSTimeInterval delay, dispatch_block_t action) {
            NSTimer *timer = [NSTimer timerWithTimeInterval:delay repeats:NO block:^(NSTimer *timer) { action(); }];
            [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
            return [^{ [timer invalidate]; } copy];
        };
        _reservations = [NSMutableSet new];
        _queue = [NSMutableArray new];
        _heat = [NSMutableDictionary new];
        _excluded = [NSMutableSet new];
        _unavailable = [NSMutableSet new];
        _cancellations = [NSMutableArray new];
    }
    return self;
}

- (void)dealloc {
    for (dispatch_block_t cancel in _cancellations) { cancel(); }
    [PLVHotBannerReserved minusSet:_reservations];
}

- (NSString *)opportunityKey {
    NSString *session = self.sessionId.length ? self.sessionId : @"pending";
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()"];
    return [self.prefix stringByAppendingString:[session stringByAddingPercentEncodingWithAllowedCharacters:allowed]];
}
- (BOOL)isUsed:(NSString *)key {
    return [PLVHotBannerUsed containsObject:key] || [[self.defaults stringForKey:key] isEqualToString:@"1"];
}
- (void)reserve:(NSString *)key {
    [self.reservations addObject:key];
    [PLVHotBannerReserved addObject:key];
}
- (void)releaseOpportunity {
    [PLVHotBannerReserved minusSet:self.reservations];
    [self.reservations removeAllObjects];
}
- (void)consumeOpportunity {
    self.consumed = YES;
    NSString *key = [self opportunityKey];
    [PLVHotBannerUsed addObject:key];
    [self.defaults setObject:@"1" forKey:key];
    if (self.sessionId.length) {
        NSString *pending = [self.prefix stringByAppendingString:@"pending"];
        [PLVHotBannerUsed removeObject:pending];
        [self.defaults removeObjectForKey:pending];
    }
    [self releaseOpportunity];
}
- (BOOL)claimOpportunity {
    NSString *key = [self opportunityKey];
    NSString *pending = [self.prefix stringByAppendingString:@"pending"];
    if ([self isUsed:key] || (self.sessionId.length && [self isUsed:pending])) {
        [self consumeOpportunity];
        return NO;
    }
    if ([PLVHotBannerReserved containsObject:key] || (self.sessionId.length && [PLVHotBannerReserved containsObject:pending])) { return NO; }
    [self reserve:key];
    return YES;
}

- (PLVHotBannerQueueItem *)itemWithId:(NSInteger)productId source:(PLVProductHotBannerSource)source times:(NSNumber *)times {
    PLVHotBannerQueueItem *item = [PLVHotBannerQueueItem new];
    item.productId = productId;
    item.source = source;
    item.times = times == (id)NSNull.null ? nil : times;
    item.callbacks = [NSMutableArray new];
    return item;
}
- (NSNumber *)validHeat:(id)times {
    if (![times isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)times) == CFBooleanGetTypeID()) { return nil; }
    double number = [times doubleValue];
    return isfinite(number) && number >= 1 ? @(floor(number)) : nil;
}
- (void)startWithExplainingId:(NSNumber *)explainingId pushingId:(NSNumber *)pushingId {
    if (self.started || self.disposed) { return; }
    self.started = YES;
    if (!self.enabled) { return; }
    NSMutableOrderedSet *ids = [NSMutableOrderedSet new];
    if (explainingId.integerValue > 0) { [ids addObject:explainingId]; }
    if (pushingId.integerValue > 0) { [ids addObject:pushingId]; }
    BOOL claimedTop = [self claimOpportunity];
    if (!claimedTop && !ids.count) { return; }
    if (self.abandoned) {
        if (claimedTop) { [self releaseOpportunity]; }
        return;
    }
    NSUInteger eventRevision = self.eventRevision;
    if (claimedTop) { self.loadingTop = YES; }
    // 有界的 Top 请求持有机会对象直至结束；退出页面不提前释放请求占用。
    PLVProductHotBannerController *requestOwner = self;
    self.loadTop(ids.array, ^(NSDictionary *result) {
        PLVProductHotBannerController *self = requestOwner;
        if (claimedTop) { self.loadingTop = NO; }
        NSArray *list = [result[@"list"] isKindOfClass:NSArray.class] ? result[@"list"] : @[];
        NSArray *products = [result[@"productList"] isKindOfClass:NSArray.class] ? result[@"productList"] : @[];
        // 仅在领取了 Top 5 机会时才消费/释放机会并入队热榜；重进仅补查讲解/推送快照热度。
        if (claimedTop) {
            if (list.count) { [self consumeOpportunity]; }
            [self releaseOpportunity];
        }
        if (self.disposed || self.abandoned) { return; }
        for (id record in [products arrayByAddingObjectsFromArray:list]) {
            if (![record isKindOfClass:NSDictionary.class]) { continue; }
            NSInteger productId = [record[@"productId"] respondsToSelector:@selector(integerValue)] ? [record[@"productId"] integerValue] : 0;
            if (productId > 0 && !self.heat[@(productId)]) { [self updateHeatForProductId:productId times:record[@"times"]]; }
        }
        [self.queue removeAllObjects];
        if (self.eventRevision == eventRevision) {
            if (explainingId.integerValue > 0) { [self.queue addObject:[self itemWithId:explainingId.integerValue source:PLVProductHotBannerSourceExplain times:nil]]; }
            if (pushingId.integerValue > 0) { [self.queue addObject:[self itemWithId:pushingId.integerValue source:PLVProductHotBannerSourcePush times:nil]]; }
        }
        if (claimedTop) {
            for (id record in list) {
                if (![record isKindOfClass:NSDictionary.class]) { continue; }
                NSInteger productId = [record[@"productId"] respondsToSelector:@selector(integerValue)] ? [record[@"productId"] integerValue] : 0;
                if (productId > 0) {
                    // 每条记录独立持有详情及热度，不按 productId 合并。
                    [self.queue addObject:[self itemWithId:productId source:PLVProductHotBannerSourceTop times:record[@"times"]]];
                }
            }
        }
        [self resume];
    });
}
- (void)updateHeatForProductId:(NSInteger)productId times:(id)times {
    NSNumber *value = [self validHeat:times];
    if (value && productId > 0 && !self.disposed) { self.heat[@(productId)] = value; }
}
- (BOOL)canShow { return self.enabled && self.active && !self.disposed; }
- (void)publish:(PLVProductHotBannerState *)state {
    self.state = state;
    if (self.didChange) { self.didChange(state); }
}
- (void)clear {
    self.revision++;
    self.pendingId = nil;
    self.playingItem = nil;
    NSArray *cancellations = [self.cancellations copy];
    [self.cancellations removeAllObjects];
    for (dispatch_block_t cancel in cancellations) { cancel(); }
    [self publish:nil];
}
- (void)later:(NSTimeInterval)delay action:(dispatch_block_t)action {
    dispatch_block_t cancel = self.schedule(delay, action);
    if (cancel) { [self.cancellations addObject:cancel]; }
}
- (void)loadItem:(PLVHotBannerQueueItem *)item completion:(void (^)(PLVCommodityModel *))completion {
    if (item.loaded) { completion(item.product); return; }
    [item.callbacks addObject:[completion copy]];
    if (item.requested) { return; }
    item.requested = YES;
    NSUInteger revision = item.detailRevision;
    NSMutableArray *waiting = item.callbacks;
    self.loadProduct(item.productId, ^(PLVCommodityModel *product) {
        BOOL valid = revision == item.detailRevision;
        if (valid) { item.product = product; item.loaded = YES; }
        NSArray *callbacks = [waiting copy];
        [waiting removeAllObjects];
        for (void (^callback)(PLVCommodityModel *) in callbacks) { callback(valid ? product : nil); }
    });
}
- (void)prefetchNext {
    if (!self.state || ![self canShow] || self.abandoned) { return; }
    for (PLVHotBannerQueueItem *item in self.queue) {
        if (item == self.playingItem || [self.excluded containsObject:@(item.productId)] || [self.unavailable containsObject:@(item.productId)]) { continue; }
        [self loadItem:item completion:^(PLVCommodityModel *product) {}];
        break;
    }
}
// completion: 0 跳过、1 成功、2 被新事件打断（不得移动旧队列游标）。
- (void)show:(NSInteger)productId source:(PLVProductHotBannerSource)source item:(PLVHotBannerQueueItem *)item completion:(void (^)(NSUInteger))completion {
    [self clear];
    if (![self canShow] || [self.unavailable containsObject:@(productId)]) { completion(0); return; }
    NSNumber *target = item.times ?: self.heat[@(productId)];
    BOOL hasHeat = [self validHeat:target] != nil;
    if (!hasHeat && (item || !self.loadTop)) { completion(0); return; }
    NSUInteger revision = self.revision;
    self.pendingId = @(productId);
    self.pendingSource = source;
    __weak typeof(self) weakSelf = self;
    void (^loaded)(PLVCommodityModel *) = ^(PLVCommodityModel *product) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || revision != self.revision || self.disposed) { completion(2); return; }
        self.pendingId = nil;
        if (![self canShow] || [self.unavailable containsObject:@(productId)] || !product || product.status != 1) { completion(0); return; }
        NSNumber *latest = item.times ?: self.heat[@(productId)] ?: target;
        if (![self validHeat:latest]) { completion(0); return; }
        PLVProductHotBannerState *state = [PLVProductHotBannerState new];
        state.product = product;
        state.source = source;
        state.target = floor(latest.doubleValue);
        state.value = MAX(1, MIN(state.target, floor(state.target * 0.02)));
        state.displayId = ++self.nextDisplayId;
        if (source != PLVProductHotBannerSourceTop) { [self.excluded addObject:@(productId)]; }
        self.playingItem = item;
        [self publish:state];
        [self prefetchNext];
        NSArray *stages = @[@[@1.5, @0.15], @[@3, @0.65], @[@4, @1]];
        for (NSArray *stage in stages) {
            [self later:[stage[0] doubleValue] action:^{
                __strong typeof(weakSelf) self = weakSelf;
                if (self.revision != revision || !self.state) { return; }
                double value = MAX(1, MIN(state.target, floor(state.target * [stage[1] doubleValue])));
                if (self.state.value == value) { return; }
                PLVProductHotBannerState *next = [PLVProductHotBannerState new];
                next.product = state.product; next.source = source; next.target = state.target;
                next.displayId = state.displayId; next.value = value;
                [self publish:next];
            }];
        }
        [self later:5 action:^{
            __strong typeof(weakSelf) self = weakSelf;
            if (!self || self.revision != revision) { return; }
            [self clear];
            if (item) {
                if (self.queue.firstObject == item) { [self.queue removeObjectAtIndex:0]; }
                if (source == PLVProductHotBannerSourceTop) {
                    [self later:1 action:^{ [weakSelf resume]; }];
                } else { [self resume]; }
            } else if (source == PLVProductHotBannerSourcePush) { [self resume]; }
        }];
        completion(1);
    };
    if (item) { [self loadItem:item completion:loaded]; }
    else if (hasHeat) { self.loadProduct(productId, loaded); }
    else {
        // 实时推送/讲解在内存无热度时，按需查询该商品真实热卖值（不消费 Top 5 机会、不入队热榜）。
        self.loadTop(@[@(productId)], ^(NSDictionary *result) {
            __strong typeof(weakSelf) self = weakSelf;
            if (!self || revision != self.revision || self.disposed) { completion(2); return; }
            NSArray *products = [result[@"productList"] isKindOfClass:NSArray.class] ? result[@"productList"] : @[];
            NSArray *list = [result[@"list"] isKindOfClass:NSArray.class] ? result[@"list"] : @[];
            for (id record in [products arrayByAddingObjectsFromArray:list]) {
                if (![record isKindOfClass:NSDictionary.class]) { continue; }
                NSInteger rid = [record[@"productId"] respondsToSelector:@selector(integerValue)] ? [record[@"productId"] integerValue] : 0;
                if (rid > 0 && !self.heat[@(rid)]) { [self updateHeatForProductId:rid times:record[@"times"]]; }
            }
            if (![self validHeat:self.heat[@(productId)]] || ![self canShow] || [self.unavailable containsObject:@(productId)]) {
                self.pendingId = nil;
                completion(0);
                return;
            }
            self.loadProduct(productId, loaded);
        });
    }
}
- (void)resume {
    if (![self canShow] || self.explainingId || self.state || self.pendingId || self.abandoned) { return; }
    PLVHotBannerQueueItem *item = self.queue.firstObject;
    if (!item) { return; }
    if ([self.excluded containsObject:@(item.productId)] || [self.unavailable containsObject:@(item.productId)]) {
        [self.queue removeObjectAtIndex:0];
        [self resume];
        return;
    }
    __weak typeof(self) weakSelf = self;
    [self show:item.productId source:item.source item:item completion:^(NSUInteger result) {
        __strong typeof(weakSelf) self = weakSelf;
        if (result != 0 || self.state || self.pendingId || self.explainingId || ![self canShow] || self.abandoned || self.queue.firstObject != item) { return; }
        [self.queue removeObjectAtIndex:0];
        [self resume];
    }];
}
- (void)removeSnapshotsMatching:(BOOL (^)(PLVHotBannerQueueItem *))matches {
    NSIndexSet *indexes = [self.queue indexesOfObjectsPassingTest:^BOOL(PLVHotBannerQueueItem *item, NSUInteger index, BOOL *stop) {
        return item.source != PLVProductHotBannerSourceTop && matches(item);
    }];
    [self.queue removeObjectsAtIndexes:indexes];
}
- (void)explain:(NSInteger)productId {
    if (self.disposed || productId <= 0) { return; }
    self.eventRevision++;
    if ([self.unavailable containsObject:@(productId)] || [self.explainingId isEqualToNumber:@(productId)]) { return; }
    [self removeSnapshotsMatching:^BOOL(PLVHotBannerQueueItem *item) { return YES; }];
    self.explainingId = @(productId);
    [self show:productId source:PLVProductHotBannerSourceExplain item:nil completion:^(NSUInteger result) {}];
}
- (void)stopExplain:(NSInteger)productId {
    if (self.disposed) { return; }
    self.eventRevision++;
    [self removeSnapshotsMatching:^BOOL(PLVHotBannerQueueItem *item) { return item.source == PLVProductHotBannerSourceExplain && item.productId == productId; }];
    BOOL showing = self.state.source == PLVProductHotBannerSourceExplain && self.state.product.productId == productId;
    BOOL loading = self.pendingId && self.pendingSource == PLVProductHotBannerSourceExplain && self.pendingId.integerValue == productId;
    if ([self.explainingId isEqualToNumber:@(productId)]) { self.explainingId = nil; [self clear]; [self resume]; }
    else if (!self.explainingId && (showing || loading)) { [self clear]; [self resume]; }
}
- (void)push:(NSInteger)productId {
    if (self.disposed || productId <= 0) { return; }
    self.eventRevision++;
    if (self.explainingId || (self.state && self.state.source == PLVProductHotBannerSourceExplain) ||
        (self.pendingId && self.pendingSource == PLVProductHotBannerSourceExplain) || ![self canShow]) { return; }
    [self removeSnapshotsMatching:^BOOL(PLVHotBannerQueueItem *item) { return YES; }];
    __weak typeof(self) weakSelf = self;
    [self show:productId source:PLVProductHotBannerSourcePush item:nil completion:^(NSUInteger result) { if (result == 0) { [weakSelf resume]; } }];
}
- (void)cancelPush:(NSNumber *)productId {
    if (self.disposed) { return; }
    self.eventRevision++;
    [self removeSnapshotsMatching:^BOOL(PLVHotBannerQueueItem *item) { return item.source == PLVProductHotBannerSourcePush && (!productId || item.productId == productId.integerValue); }];
    BOOL showing = self.state && self.state.source == PLVProductHotBannerSourcePush && (!productId || self.state.product.productId == productId.integerValue);
    BOOL loading = self.pendingId && self.pendingSource == PLVProductHotBannerSourcePush && (!productId || [self.pendingId isEqualToNumber:productId]);
    if (showing || loading) { [self clear]; [self resume]; }
}
- (void)removeProduct:(NSInteger)productId {
    if (self.disposed || productId <= 0) { return; }
    self.eventRevision++;
    [self.unavailable addObject:@(productId)];
    for (PLVHotBannerQueueItem *item in self.queue) {
        if (item.productId == productId) {
            item.detailRevision++;
            item.loaded = NO; item.requested = NO; item.product = nil;
            item.callbacks = [NSMutableArray new];
        }
    }
    if ([self.explainingId isEqualToNumber:@(productId)]) { self.explainingId = nil; }
    if (self.pendingId.integerValue == productId || self.state.product.productId == productId) { [self clear]; }
    [self resume];
    [self prefetchNext];
}
- (void)makeProductAvailable:(NSInteger)productId { [self.unavailable removeObject:@(productId)]; }
- (void)refreshCurrentProduct {
    PLVProductHotBannerState *state = self.state;
    if (!state || self.disposed) { return; }
    __weak typeof(self) weakSelf = self;
    self.loadProduct(state.product.productId, ^(PLVCommodityModel *latest) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || self.disposed || self.state.displayId != state.displayId) { return; }
        if (!latest || latest.status != 1) { [self removeProduct:state.product.productId]; }
    });
}
- (void)setActive:(BOOL)active {
    if (_active == active || self.disposed) { return; }
    _active = active;
    if (!active) { [self discard]; }
}
- (void)updateSession:(NSString *)sessionId {
    if (!sessionId.length || [self.sessionId isEqualToString:sessionId] || self.disposed) { return; }
    self.sessionId = sessionId;
    if (self.consumed) { [self consumeOpportunity]; }
    else if (self.reservations.count) { [self reserve:[self opportunityKey]]; }
}
- (void)discard {
    self.abandoned = YES;
    [self.queue removeAllObjects];
    [self clear];
}
- (void)destroy {
    if (self.disposed) { return; }
    self.disposed = YES;
    [self discard];
    if (!self.loadingTop) { [self releaseOpportunity]; }
    self.didChange = nil;
}
@end
