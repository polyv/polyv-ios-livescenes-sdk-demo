#import <UIKit/UIKit.h>
#import "PLVChatUser.h"

NS_ASSUME_NONNULL_BEGIN
FOUNDATION_EXPORT NSNotificationName const PLVUserBadgesDidChangeNotification;

/// 观看端共用的展示规则，不改变聊天室权限和特殊身份判断。
@interface PLVUserBadgeRenderer : NSObject
+ (BOOL)shouldShowActor:(PLVChatUser *)user;
+ (NSAttributedString *)badgesForUser:(PLVChatUser *)user dark:(BOOL)dark;
+ (NSAttributedString *)levels:(NSArray<PLVUserLevel *> *)levels dark:(BOOL)dark maximumWidth:(CGFloat)width;
+ (nullable UIColor *)colorWithString:(nullable NSString *)string;
+ (nullable NSArray<UIColor *> *)effectColorsForLevels:(NSArray<PLVUserLevel *> *)levels;
+ (NSUInteger)cacheVersion;
/// 图标异步返回后刷新当前视图；观察随视图销毁，调用方的 block 应弱引用视图。
+ (void)observeChangesForView:(UIView *)view refresh:(void (^)(void))refresh;
@end
NS_ASSUME_NONNULL_END
