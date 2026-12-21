#import <Foundation/Foundation.h>
#import "PLVProductHotBannerController.h"
@class PLVRoomData;

NS_ASSUME_NONNULL_BEGIN
/// 页面持有，负责就绪条件及原生 Socket/生命周期适配。
@interface PLVProductHotBannerManager : NSObject
@property (nonatomic, strong, readonly, nullable) PLVProductHotBannerController *controller;
@property (nonatomic, copy, nullable) void (^didChange)(PLVProductHotBannerState * _Nullable state);
- (instancetype)initWithRoomData:(PLVRoomData *)roomData;
- (void)setChatVisible:(BOOL)visible;
- (void)setPageVisible:(BOOL)visible;
/// 校验按钮能力、上报 hotBanner 点击。返回 YES 后由观看页沿用现有跳转。
- (BOOL)prepareToBuy:(PLVCommodityModel *)product;
- (void)destroy;
@end
NS_ASSUME_NONNULL_END
