#import <UIKit/UIKit.h>

/// 两个观看场景共用设计图箭头资源，步长数字按配置动态叠加。
NS_INLINE UIImage *PLVPlaybackSeekImage(BOOL forward, NSString *step, CGFloat width) {
    UIImage *arrow = [UIImage imageNamed:forward ? @"plv_player_seek_forward" : @"plv_player_seek_backward"];
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(width, width)];
    return [[renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [arrow drawInRect:CGRectMake(0, 0, width, width)];
        NSDictionary *attributes = @{NSFontAttributeName : [UIFont boldSystemFontOfSize:width * 0.3],
                                     NSForegroundColorAttributeName : UIColor.whiteColor};
        CGSize textSize = [step sizeWithAttributes:attributes];
        [step drawAtPoint:CGPointMake((width - textSize.width) / 2, width * 0.53 - textSize.height / 2) withAttributes:attributes];
    }] imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}
