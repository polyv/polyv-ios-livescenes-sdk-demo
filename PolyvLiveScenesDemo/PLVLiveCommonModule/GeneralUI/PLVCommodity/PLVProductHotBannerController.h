#import <Foundation/Foundation.h>
#import <PLVLiveScenesSDK/PLVCommodityModel.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, PLVProductHotBannerSource) {
    PLVProductHotBannerSourceTop,
    PLVProductHotBannerSourceExplain,
    PLVProductHotBannerSourcePush
};

@interface PLVProductHotBannerState : NSObject
@property (nonatomic, strong, readonly) PLVCommodityModel *product;
@property (nonatomic, assign, readonly) PLVProductHotBannerSource source;
@property (nonatomic, assign, readonly) double target;
@property (nonatomic, assign, readonly) double value;
@property (nonatomic, assign, readonly) NSUInteger displayId;
@end

typedef void (^PLVHotBannerTopLoader)(NSArray<NSNumber *> *ids, void (^completion)(NSDictionary * _Nullable result));
typedef void (^PLVHotBannerProductLoader)(NSInteger productId, void (^completion)(PLVCommodityModel * _Nullable product));
/// 返回取消任务的 block。用于可控时钟测试，生产传 nil 使用主线程 NSTimer。
typedef dispatch_block_t _Nonnull (^PLVHotBannerScheduler)(NSTimeInterval delay, dispatch_block_t action);

/// 单观看页面共享的业务控制器。所有入口及 loader 回调均在主线程调用。
/// UI 不持有队列、机会或计时状态；布局切换不得重新创建此对象。
@interface PLVProductHotBannerController : NSObject
@property (nonatomic, strong, readonly, nullable) PLVProductHotBannerState *state;
@property (nonatomic, copy, nullable) void (^didChange)(PLVProductHotBannerState * _Nullable state);

- (instancetype)initWithChannelId:(NSString *)channelId
                         viewerId:(NSString *)viewerId
                        sessionId:(nullable NSString *)sessionId
                          enabled:(BOOL)enabled
                         defaults:(NSUserDefaults *)defaults
                       loadTop:(PLVHotBannerTopLoader)loadTop
                   loadProduct:(PLVHotBannerProductLoader)loadProduct
                      schedule:(nullable PLVHotBannerScheduler)schedule;
- (void)startWithExplainingId:(nullable NSNumber *)explainingId pushingId:(nullable NSNumber *)pushingId;
- (void)updateHeatForProductId:(NSInteger)productId times:(id)times;
- (void)explain:(NSInteger)productId;
- (void)stopExplain:(NSInteger)productId;
- (void)push:(NSInteger)productId;
- (void)cancelPush:(nullable NSNumber *)productId;
- (void)removeProduct:(NSInteger)productId;
- (void)makeProductAvailable:(NSInteger)productId;
- (void)refreshCurrentProduct;
- (void)setActive:(BOOL)active;
- (void)updateSession:(NSString *)sessionId;
- (void)discard;
- (void)destroy;
@end

NS_ASSUME_NONNULL_END
