#import "PLVUserBadgeRenderer.h"
#import <SDWebImage/SDWebImage.h>
#import <objc/runtime.h>

NSNotificationName const PLVUserBadgesDidChangeNotification = @"PLVUserBadgesDidChangeNotification";
static NSUInteger PLVBadgeCacheVersion = 1;
static NSCache<NSString *, UIImage *> *PLVBadgeIcons;
static NSMutableSet<NSString *> *PLVBadgeIconRequests;
static NSCache<NSString *, NSDate *> *PLVBadgeIconRetryDates;
static const NSUInteger PLVBadgeIconAutomaticRetryCount = 3;
static const NSTimeInterval PLVBadgeIconFailureCooldown = 60;

@interface PLVBadgeObservation : NSObject
@property (nonatomic, strong) id token;
@end
@implementation PLVBadgeObservation
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:_token]; }
@end

@implementation PLVUserBadgeRenderer

+ (NSUInteger)cacheVersion {
    @synchronized(self) { return PLVBadgeCacheVersion; }
}

+ (void)observeChangesForView:(UIView *)view refresh:(void (^)(void))refresh {
    static char observationKey;
    PLVBadgeObservation *observation = [PLVBadgeObservation new];
    __weak UIView *weakView = view;
    observation.token = [NSNotificationCenter.defaultCenter addObserverForName:PLVUserBadgesDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
        UIView *currentView = weakView;
        if (!currentView) { return; }
        refresh();
        [currentView setNeedsLayout];
        for (UIView *parent = currentView.superview; parent; parent = parent.superview) {
            if ([parent isKindOfClass:UITableView.class]) {
                UITableView *table = (UITableView *)parent;
                static char pendingKey;
                if ([objc_getAssociatedObject(table, &pendingKey) boolValue]) { break; }
                objc_setAssociatedObject(table, &pendingKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                __weak UITableView *weakTable = table;
                dispatch_async(dispatch_get_main_queue(), ^{
                    UITableView *currentTable = weakTable;
                    if (!currentTable) { return; }
                    objc_setAssociatedObject(currentTable, &pendingKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                    if (currentTable.window && currentTable.dataSource) {
                        CGPoint offset = currentTable.contentOffset;
                        CGFloat oldBottom = MAX(-currentTable.adjustedContentInset.top, currentTable.contentSize.height + currentTable.adjustedContentInset.bottom - currentTable.bounds.size.height);
                        BOOL atBottom = offset.y >= oldBottom - 1;
                        [UIView performWithoutAnimation:^{
                            [currentTable reloadData];
                            [currentTable layoutIfNeeded];
                            CGFloat bottom = MAX(-currentTable.adjustedContentInset.top, currentTable.contentSize.height + currentTable.adjustedContentInset.bottom - currentTable.bounds.size.height);
                            CGPoint targetOffset = offset;
                            targetOffset.y = atBottom ? bottom : MIN(bottom, MAX(-currentTable.adjustedContentInset.top, offset.y));
                            [currentTable setContentOffset:targetOffset animated:NO];
                        }];
                    }
                });
                break;
            }
        }
    }];
    objc_setAssociatedObject(view, &observationKey, observation, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

+ (BOOL)shouldShowActor:(PLVChatUser *)user {
    return user.actor.length > 0;
}

+ (UIColor *)colorWithString:(NSString *)string {
    if (![string isKindOfClass:NSString.class] || ![string hasPrefix:@"#"]) { return nil; }
    NSString *hex = [string substringFromIndex:1];
    if (hex.length == 3) {
        hex = [NSString stringWithFormat:@"%C%C%C%C%C%C", [hex characterAtIndex:0], [hex characterAtIndex:0], [hex characterAtIndex:1], [hex characterAtIndex:1], [hex characterAtIndex:2], [hex characterAtIndex:2]];
    }
    if (hex.length != 6 || [hex rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"].invertedSet].location != NSNotFound) { return nil; }
    unsigned int rgb = 0;
    if (![[NSScanner scannerWithString:hex] scanHexInt:&rgb]) { return nil; }
    return [UIColor colorWithRed:((rgb >> 16) & 255) / 255.0 green:((rgb >> 8) & 255) / 255.0 blue:(rgb & 255) / 255.0 alpha:1];
}

+ (NSArray<UIColor *> *)effectColorsForLevels:(NSArray<PLVUserLevel *> *)levels {
    UIColor *color = [self colorWithString:levels.firstObject.levelBgColor];
    return color ? @[[color colorWithAlphaComponent:0.5], [color colorWithAlphaComponent:0.3]] : nil;
}

+ (UIImage *)iconForURL:(NSString *)string {
    if (!string.length) { return nil; }
    if ([string hasPrefix:@"//"]) { string = [@"https:" stringByAppendingString:string]; }
    NSURL *url = [NSURL URLWithString:string];
    if (![@[@"https", @"http"] containsObject:url.scheme.lowercaseString]) { return nil; }
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        PLVBadgeIcons = [NSCache new];
        PLVBadgeIconRequests = [NSMutableSet new];
        PLVBadgeIconRetryDates = [NSCache new];
        PLVBadgeIconRetryDates.countLimit = 256;
    });
    UIImage *image;
    @synchronized(PLVBadgeIconRequests) {
        image = [PLVBadgeIcons objectForKey:string];
        NSDate *retryDate = [PLVBadgeIconRetryDates objectForKey:string];
        if (image || [PLVBadgeIconRequests containsObject:string] || retryDate.timeIntervalSinceNow > 0) { return image; }
        [PLVBadgeIconRetryDates removeObjectForKey:string];
        [PLVBadgeIconRequests addObject:string];
    }
    [self loadIconForURL:url cacheKey:[string copy] retryCount:0];
    return nil;
}

+ (void)loadIconForURL:(NSURL *)url cacheKey:(NSString *)key retryCount:(NSUInteger)retryCount {
    // 保留同 URL 请求占位，防止多个消息/视图在退避期间重复请求；绕过 SDWebImage 的失败黑名单。
    [[SDWebImageManager sharedManager] loadImageWithURL:url options:SDWebImageRetryFailed progress:nil completed:^(UIImage *loaded, NSData *data, NSError *error, SDImageCacheType cacheType, BOOL finished, NSURL *imageURL) {
        if (!finished) { return; }
        if (!loaded || loaded.size.width <= 0 || loaded.size.height <= 0) {
            if (retryCount < PLVBadgeIconAutomaticRetryCount) {
                NSTimeInterval delay = 1u << retryCount; // 1、2、4 秒，最多自动重试三次。
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    [self loadIconForURL:url cacheKey:key retryCount:retryCount + 1];
                });
            } else {
                @synchronized(PLVBadgeIconRequests) {
                    [PLVBadgeIconRetryDates setObject:[NSDate dateWithTimeIntervalSinceNow:PLVBadgeIconFailureCooldown] forKey:key];
                    [PLVBadgeIconRequests removeObject:key];
                }
            }
            return;
        }
        @synchronized(PLVBadgeIconRequests) {
            [PLVBadgeIcons setObject:loaded forKey:key];
            [PLVBadgeIconRetryDates removeObjectForKey:key];
            [PLVBadgeIconRequests removeObject:key];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            @synchronized(self) { PLVBadgeCacheVersion++; }
            [NSNotificationCenter.defaultCenter postNotificationName:PLVUserBadgesDidChangeNotification object:nil];
        });
    }];
}

+ (NSAttributedString *)tag:(NSString *)text icon:(UIImage *)icon colors:(NSArray<UIColor *> *)colors background:(UIImage *)background dark:(BOOL)dark maximumWidth:(CGFloat)maximumWidth {
    UIFont *font = [UIFont systemFontOfSize:9];
    CGFloat iconWidth = icon ? MIN(110, 12 * icon.size.width / MAX(1, icon.size.height)) : 0;
    CGFloat textWidth = ceil([text sizeWithAttributes:@{NSFontAttributeName:font}].width);
    CGFloat width = MIN(MAX(0, maximumWidth), 12 + iconWidth + (icon ? 2 : 0) + textWidth);
    if (width < 12) { return [[NSAttributedString alloc] initWithString:@""]; }
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(width, 14), NO, 0);
    CGContextRef context = UIGraphicsGetCurrentContext();
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, width, 14) cornerRadius:7];
    [path addClip];
    if (background) {
        [background drawInRect:CGRectMake(0, 0, width, 14)];
    } else if (colors.count > 1) {
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        NSArray *cgColors = @[(__bridge id)colors[0].CGColor, (__bridge id)colors[1].CGColor];
        CGGradientRef gradient = CGGradientCreateWithColors(space, (__bridge CFArrayRef)cgColors, NULL);
        CGContextDrawLinearGradient(context, gradient, CGPointZero, CGPointMake(width, 0), 0);
        CGGradientRelease(gradient);
        CGColorSpaceRelease(space);
    } else {
        [(colors.firstObject ?: UIColor.clearColor) setFill];
        [path fill];
    }
    CGFloat x = 6;
    if (icon) {
        CGFloat drawWidth = MIN(iconWidth, MAX(0, width - 12));
        CGFloat drawHeight = MIN(12, drawWidth * icon.size.height / MAX(1, icon.size.width));
        [icon drawInRect:CGRectMake(x, (14 - drawHeight) / 2, drawWidth, drawHeight)];
        x += drawWidth + 2;
    }
    NSMutableParagraphStyle *paragraph = [NSMutableParagraphStyle new];
    paragraph.lineBreakMode = NSLineBreakByTruncatingTail;
    UIColor *foreground = (background || colors.count) ? UIColor.whiteColor : [(dark ? UIColor.whiteColor : UIColor.blackColor) colorWithAlphaComponent:dark ? 0.6 : 0.4];
    [text drawInRect:CGRectMake(x, (14 - font.lineHeight) / 2, MAX(0, width - x - 6), font.lineHeight) withAttributes:@{NSFontAttributeName:font, NSForegroundColorAttributeName:foreground, NSParagraphStyleAttributeName:paragraph}];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    NSTextAttachment *attachment = [NSTextAttachment new];
    attachment.image = image;
    attachment.bounds = CGRectMake(0, -2, width, 14);
    NSMutableAttributedString *result = [[NSAttributedString attributedStringWithAttachment:attachment] mutableCopy];
    // UILabel defaults to 17pt while attributed-string measurement defaults to 12pt.
    // An explicit font keeps attachment line heights identical in both paths.
    [result addAttribute:NSFontAttributeName value:[UIFont systemFontOfSize:12] range:NSMakeRange(0, result.length)];
    [result appendAttributedString:[[NSAttributedString alloc] initWithString:@" " attributes:@{NSFontAttributeName:[UIFont systemFontOfSize:12]}]];
    return result;
}

+ (NSAttributedString *)badgesForUser:(PLVChatUser *)user dark:(BOOL)dark {
    NSMutableAttributedString *result = [[NSMutableAttributedString alloc] initWithString:@""];
    if ([self shouldShowActor:user]) {
        NSString *role = user.role ?: [PLVRoomUser userTypeStringWithUserType:user.userType];
        if ([role isEqualToString:@"dummy"]) {
            role = @{@"管理员":@"manager", @"助教":@"assistant", @"主讲":@"teacher", @"讲师":@"teacher", @"嘉宾":@"guest"}[user.actor] ?: role;
        }
        NSDictionary *palette = @{@"manager":@[@"#716AF7", @"#818CF0"], @"assistant":@[@"#04B888", @"#14D0B2"], @"teacher":@[@"#2987FF", @"#57B7FF"], @"guest":@[@"#FF8165", @"#FEB235"]};
        NSArray *hex = palette[role];
        NSArray *colors = hex ? @[[self colorWithString:hex[0]], [self colorWithString:hex[1]]] : nil;
        if (user.actorBackgroundColor) { colors = @[user.actorBackgroundColor]; }
        NSString *path = [[NSBundle mainBundle] pathForResource:@"chat-ui-actor-bg" ofType:@"png" inDirectory:@"PLVUserBadges.bundle"];
        UIImage *source = colors ? nil : [UIImage imageWithContentsOfFile:path];
        UIImage *background = source ? [[UIImage imageWithCGImage:source.CGImage scale:source.size.height / 14 orientation:UIImageOrientationUp] resizableImageWithCapInsets:UIEdgeInsetsMake(0, 8, 0, 8) resizingMode:UIImageResizingModeStretch] : nil;
        [result appendAttributedString:[self tag:user.actor icon:nil colors:colors background:background dark:dark maximumWidth:110]];
    }
    [result appendAttributedString:[self levels:user.userLevels dark:dark maximumWidth:CGFLOAT_MAX]];
    return result;
}

+ (NSAttributedString *)levels:(NSArray<PLVUserLevel *> *)levels dark:(BOOL)dark maximumWidth:(CGFloat)width {
    NSMutableAttributedString *result = [[NSMutableAttributedString alloc] initWithString:@""];
    CGFloat remaining = width;
    for (PLVUserLevel *level in levels) {
        if (!level.levelName.length) { continue; }
        UIColor *color = [self colorWithString:level.levelBgColor];
        NSAttributedString *tag = [self tag:level.levelName icon:[self iconForURL:level.levelIcon] colors:color ? @[color] : nil background:nil dark:dark maximumWidth:MIN(140, MAX(0, remaining - 4))];
        [result appendAttributedString:tag];
        remaining -= [tag boundingRectWithSize:CGSizeMake(CGFLOAT_MAX, 14) options:0 context:nil].size.width;
        if (remaining < 12) { break; }
    }
    return result;
}
@end
