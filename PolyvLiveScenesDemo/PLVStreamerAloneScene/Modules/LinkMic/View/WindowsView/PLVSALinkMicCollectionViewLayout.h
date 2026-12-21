#import <UIKit/UIKit.h>
#import <PLVLiveScenesSDK/PLVLiveScenesSDK.h>

NS_ASSUME_NONNULL_BEGIN

/// 将 SDK 输出画布等比映射到集合视图；不触发任何媒体或网络操作。
@interface PLVSALinkMicCollectionViewLayout : UICollectionViewLayout
/// 不可变的完整视频布局。
@property (nonatomic, strong, nullable) PLVRTCStreamerLayoutResult *layoutResult;
/// 本地收起，不修改 layoutResult。
@property (nonatomic, assign) BOOL collapsed;
#if DEBUG
/// 预览末尾的虚拟窗口仅绘制装饰视图，不占用真实视频 Cell。
@property (nonatomic, assign) NSUInteger virtualItemCount;
#endif
/// 布局画布坐标映射至集合视图坐标。
- (CGRect)viewFrameForCanvasFrame:(CGRect)frame;
@end

NS_ASSUME_NONNULL_END
