#if DEBUG
#import <UIKit/UIKit.h>
#import <PLVLiveScenesSDK/PLVLiveScenesSDK.h>

NS_ASSUME_NONNULL_BEGIN

/// 纯视频讲师端的本地布局走查，仅修改预览。
@interface PLVSAMixWalkthrough : UIView

/// 操作面板后由窗口视图刷新排版并展开右侧列表。
@property (nonatomic, copy, nullable) void (^refresh)(void);
/// 从 Presenter 读取真实成员，包含单人布局下未显示的成员。
@property (nonatomic, copy, nullable) NSArray<PLVRTCStreamerMixUser *> *(^mixUsersProvider)(void);
/// 与真实预览使用相同的布局版本。
@property (nonatomic, assign) BOOL adaptiveLayoutEnabled;
/// 仅开播前提供净屏按钮，离开设置页后传 nil。
@property (nonatomic, weak, nullable) UIView *settings;
/// 当前布局中实际显示的编号色块数。
@property (nonatomic, readonly) NSUInteger visibleVirtualCount;
/// 当前是否指定了布局或虚拟人数。
@property (nonatomic, readonly) BOOL active;

/// 从真实名单生成仅用于预览的快照，未启用时直接返回原快照。
- (nullable PLVRTCStreamerLayoutResult *)previewForSource:(nullable PLVRTCStreamerLayoutResult *)source
                                                sharing:(BOOL)sharing
                                              landscape:(BOOL)landscape;
@end

NS_ASSUME_NONNULL_END
#endif
