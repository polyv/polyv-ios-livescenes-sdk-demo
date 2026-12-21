#import <UIKit/UIKit.h>
#import "PLVCommentAtmosphere.h"

NS_ASSUME_NONNULL_BEGIN
/// Transparent overlay; only the +1 button intercepts touches.
@interface PLVCommentAtmosphereView : UIView
@property (nonatomic, copy, nullable) void (^sendComment)(NSString *content);
/// Add a fading background behind the card; enabled by the cloud-class chat page.
@property (nonatomic, assign) BOOL showsBackgroundMask;
- (instancetype)initWithAtmosphere:(PLVCommentAtmosphere *)atmosphere;
/// Reparent during rotation without clearing the active card, queue or counting windows.
- (void)moveToSuperview:(UIView *)superview frame:(CGRect)frame;
/// Temporary effects such as red packet rain may suppress the card and counting together.
@property (nonatomic, assign) BOOL animationSuppressed;
@end
NS_ASSUME_NONNULL_END
