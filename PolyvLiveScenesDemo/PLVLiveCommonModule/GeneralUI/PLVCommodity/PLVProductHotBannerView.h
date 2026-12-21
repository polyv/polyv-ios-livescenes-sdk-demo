#import <UIKit/UIKit.h>
#import "PLVProductHotBannerManager.h"

NS_ASSUME_NONNULL_BEGIN
/// 固定区域覆盖层；无内容时不拦截触摸，不占用消息列表的 header/footer。
@interface PLVProductHotBannerView : UIView
@property (nonatomic, copy, nullable) BOOL (^getChatVisible)(void);
@property (nonatomic, copy, nullable) void (^didSelectProduct)(PLVCommodityModel *product);
@property (nonatomic, assign, readonly) BOOL showing;
@property (nonatomic, copy, nullable) dispatch_block_t visibilityDidChange;
- (instancetype)initWithManager:(PLVProductHotBannerManager *)manager;
/// 页面/菜单显隐切换时立即同步；轮询仅兜底祖先视图和裁剪区域变化。
- (void)updateVisibility;
@end
NS_ASSUME_NONNULL_END
