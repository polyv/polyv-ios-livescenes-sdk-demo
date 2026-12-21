#import <UIKit/UIKit.h>
#import "PLVChatBehaviorReminder.h"

NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSUInteger, PLVChatBehaviorFooterStyle) {
    PLVChatBehaviorFooterStyleCloudClassPortrait,
    PLVChatBehaviorFooterStyleCloudClassLandscape,
    PLVChatBehaviorFooterStyleEcommerce
};

/// 行为提醒与聊天列表的界面绑定，每个直播观看列表持有一个实例。
/// 必须在主线程创建、调用和销毁；提醒不进入聊天列表的数据源。
@interface PLVChatBehaviorFooter : NSObject
/// 业务可见性补充条件；为 nil 时仅使用容器可见性等基础条件。
/// 在主线程同步调用，捕获界面对象时应使用弱引用，避免循环引用。
@property (nonatomic, copy, nullable) BOOL (^getChatVisible)(void);

/// 创建列表绑定，调用方须持有返回的实例；列表及可见性容器由外部持有。
/// @param tableView 展示普通聊天消息的列表。
/// @param visibilityContainer 包含列表的稳定聊天容器，不应使用随内容收缩的列表本身。
/// @param reminder 同一 presenter 共享的提醒状态。
/// @param style 当前原生聊天场景的字号、间距样式。
- (instancetype)initWithTableView:(UITableView *)tableView
             visibilityContainer:(UIView *)visibilityContainer
                        reminder:(PLVChatBehaviorReminder *)reminder
                           style:(PLVChatBehaviorFooterStyle)style;

/// 在主线程更新可见性、内容、布局及挂载状态。
/// 布局或滚动回调中可主动调用，以免等待内部可见性轮询；上滑仅隐藏提醒，不清空状态。
- (void)update;
@end
NS_ASSUME_NONNULL_END
