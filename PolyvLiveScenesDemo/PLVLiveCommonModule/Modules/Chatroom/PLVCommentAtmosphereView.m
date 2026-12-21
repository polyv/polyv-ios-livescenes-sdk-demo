#import "PLVCommentAtmosphereView.h"
#import "PLVRoomDataManager.h"
#import "PLVEmoticonManager.h"
#import <SVGAPlayer/SVGAPlayer.h>
#import <SVGAPlayer/SVGAParser.h>

@interface PLVCommentAtmosphereView ()
@property (nonatomic, strong) PLVCommentAtmosphere *atmosphere;
@property (nonatomic, strong) PLVCommentAtmosphereItem *renderedItem;
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIView *backgroundMaskView;
@property (nonatomic, strong) CAGradientLayer *backgroundMaskGradient;
@property (nonatomic, strong) CAGradientLayer *gradient;
@property (nonatomic, strong) SVGAPlayer *flame;
@property (nonatomic, strong) SVGAParser *parser;
@property (nonatomic, strong) UILabel *contentLabel;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UIButton *plusButton;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, copy) NSString *fullText;
@property (nonatomic, assign) NSUInteger displayedCount;
@property (nonatomic, assign) NSTimeInterval refreshAt;
@property (nonatomic, assign) BOOL leaving;
@property (nonatomic, assign) BOOL movingBetweenHosts;
@end

@implementation PLVCommentAtmosphereView

- (instancetype)initWithAtmosphere:(PLVCommentAtmosphere *)atmosphere {
    if (self = [super initWithFrame:CGRectZero]) {
        _atmosphere = atmosphere;
        _backgroundMaskView = [UIView new];
        _backgroundMaskView.userInteractionEnabled = NO;
        _backgroundMaskView.hidden = YES;
        _backgroundMaskGradient = [CAGradientLayer layer];
        UIColor *maskColor = [UIColor colorWithRed:32/255.0 green:33/255.0 blue:39/255.0 alpha:1];
        _backgroundMaskGradient.colors = @[(id)[maskColor colorWithAlphaComponent:0.96].CGColor,
                                           (id)[maskColor colorWithAlphaComponent:0.8].CGColor,
                                           (id)[maskColor colorWithAlphaComponent:0].CGColor];
        _backgroundMaskGradient.locations = @[@0, @0.55, @1];
        [_backgroundMaskView.layer addSublayer:_backgroundMaskGradient];
        [self addSubview:_backgroundMaskView];
        _card = [UIView new];
        _card.layer.cornerRadius = 13;
        _card.clipsToBounds = YES;
        _card.hidden = YES;
        [self addSubview:_card];
        _gradient = [CAGradientLayer layer];
        _gradient.colors = @[(id)[UIColor colorWithRed:1 green:137/255.0 blue:52/255.0 alpha:0.6].CGColor,
                             (id)[UIColor colorWithRed:1 green:150/255.0 blue:52/255.0 alpha:0.4].CGColor];
        _gradient.startPoint = CGPointMake(0, 0.5);
        _gradient.endPoint = CGPointMake(1, 0.5);
        [_card.layer addSublayer:_gradient];
        _flame = [SVGAPlayer new];
        _flame.loops = 0;
        _flame.contentMode = UIViewContentModeScaleAspectFit;
        [_card addSubview:_flame];
        _contentLabel = [UILabel new];
        _contentLabel.font = [UIFont systemFontOfSize:14];
        _contentLabel.textColor = UIColor.whiteColor;
        _contentLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [_card addSubview:_contentLabel];
        _countLabel = [UILabel new];
        UIFontDescriptor *descriptor = [[UIFont systemFontOfSize:18 weight:UIFontWeightSemibold].fontDescriptor fontDescriptorWithSymbolicTraits:UIFontDescriptorTraitItalic];
        _countLabel.font = [UIFont fontWithDescriptor:descriptor size:18];
        _countLabel.textColor = UIColor.whiteColor;
        _countLabel.layer.anchorPoint = CGPointMake(0, 1);
        [_card addSubview:_countLabel];
        _plusButton = [UIButton buttonWithType:UIButtonTypeCustom];
        [_plusButton setTitle:@"+1" forState:UIControlStateNormal];
        [_plusButton setTitleColor:[UIColor colorWithRed:1 green:150/255.0 blue:52/255.0 alpha:1] forState:UIControlStateNormal];
        _plusButton.titleLabel.font = [UIFont boldSystemFontOfSize:14];
        _plusButton.backgroundColor = [UIColor colorWithRed:1 green:245/255.0 blue:247/255.0 alpha:1];
        _plusButton.layer.cornerRadius = 10;
        _plusButton.accessibilityLabel = @"+1";
        [_plusButton addTarget:self action:@selector(plusOne) forControlEvents:UIControlEventTouchUpInside];
        [_card addSubview:_plusButton];
        _parser = [SVGAParser new];
        NSBundle *bundle = [NSBundle bundleWithPath:[NSBundle.mainBundle pathForResource:@"PLVCommentAtmosphere" ofType:@"bundle"]];
        __weak typeof(self) weakSelf = self;
        [_parser parseWithNamed:@"comment-atmosphere-flame" inBundle:bundle completionBlock:^(SVGAVideoEntity *videoItem) {
            dispatch_async(dispatch_get_main_queue(), ^{
                weakSelf.flame.videoItem = videoItem;
                if (!weakSelf.card.hidden) { [weakSelf.flame startAnimation]; }
            });
        } failureBlock:^(NSError *error) { }];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(pause) name:UIApplicationWillResignActiveNotification object:nil];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(resume) name:UIApplicationDidBecomeActiveNotification object:nil];
        atmosphere.suppressed = YES;
    }
    return self;
}

- (void)setShowsBackgroundMask:(BOOL)showsBackgroundMask {
    _showsBackgroundMask = showsBackgroundMask;
    self.backgroundMaskView.hidden = !showsBackgroundMask || !self.renderedItem;
    [self setNeedsLayout];
}

- (void)dealloc {
    [self.timer invalidate];
    [NSNotificationCenter.defaultCenter removeObserver:self];
    self.atmosphere.didChange = nil;
    [self.atmosphere clear];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.movingBetweenHosts) { return; }
    [self refreshDisplayAttachment];
}

- (void)moveToSuperview:(UIView *)superview frame:(CGRect)frame {
    self.frame = frame;
    if (self.superview != superview) {
        self.movingBetweenHosts = YES;
        [superview addSubview:self];
        self.movingBetweenHosts = NO;
    }
    if (!self.window || !self.timer.valid) { [self refreshDisplayAttachment]; }
    else { [self update]; }
}

- (void)refreshDisplayAttachment {
    [self.timer invalidate];
    if (!self.window) {
        self.atmosphere.suppressed = YES;
        return;
    }
    __weak typeof(self) weakSelf = self;
    self.atmosphere.didChange = ^{ [weakSelf render]; };
    self.timer = [NSTimer timerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) { [weakSelf update]; }];
    [NSRunLoop.mainRunLoop addTimer:self.timer forMode:NSRunLoopCommonModes];
    [self update];
}

- (void)pause { self.atmosphere.paused = YES; [self.flame stopAnimation]; }
- (void)resume {
    if (!self.window) { return; }
    self.atmosphere.paused = NO;
    [self update];
    if (!self.card.hidden) { [self.flame startAnimation]; }
}

- (void)update {
    PLVRoomData *room = [PLVRoomDataManager sharedManager].roomData;
    self.atmosphere.enabled = room.videoType == PLVChannelVideoType_Live && room.menuInfo.effect.commentAtmosphereEnabled;
    self.atmosphere.threshold = room.menuInfo.effect.commentAtmosphereThreshold;
    if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive) { [self pause]; return; }
    BOOL visible = self.window && !self.animationSuppressed;
    for (UIView *view = self; view; view = view.superview) {
        if (view.hidden || view.alpha <= 0.01) { visible = NO; break; }
    }
    self.atmosphere.suppressed = !visible;
    self.atmosphere.paused = NO;
    [self.atmosphere tick];
    [self render];
    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (self.refreshAt > 0 && now >= self.refreshAt) {
        self.refreshAt = 0;
        if (!self.leaving) { [self updateCount:YES]; }
    }
    if (self.renderedItem && !self.leaving && now - self.atmosphere.currentStartedAt >= 9.7) {
        self.leaving = YES;
        [UIView animateWithDuration:0.3 animations:^{
            self.card.alpha = 0;
            self.backgroundMaskView.alpha = 0;
            self.card.transform = UIAccessibilityIsReduceMotionEnabled() ? CGAffineTransformIdentity : CGAffineTransformMakeTranslation(24, 0);
        }];
    }
}

- (void)render {
    PLVCommentAtmosphereItem *item = self.atmosphere.currentItem;
    if (item != self.renderedItem) {
        self.renderedItem = item;
        self.refreshAt = 0;
        self.leaving = NO;
        [self.card.layer removeAllAnimations];
        [self.backgroundMaskView.layer removeAllAnimations];
        [self.countLabel.layer removeAllAnimations];
        self.countLabel.transform = CGAffineTransformIdentity;
        self.card.hidden = !item;
        self.backgroundMaskView.hidden = !self.showsBackgroundMask || !item;
        if (!item) { [self.flame stopAnimation]; return; }
        self.fullText = [self decodedText:item.content];
        // Web truncates by Unicode code point, not by UTF-16 unit or grapheme cluster.
        NSUInteger index = 0, points = 0;
        while (index < self.fullText.length && points < 20) {
            unichar c = [self.fullText characterAtIndex:index++];
            if (CFStringIsSurrogateHighCharacter(c) && index < self.fullText.length && CFStringIsSurrogateLowCharacter([self.fullText characterAtIndex:index])) { index++; }
            points++;
        }
        NSString *text = [self.fullText substringToIndex:index];
        if (index < self.fullText.length) { text = [text stringByAppendingString:@"…"]; }
        NSMutableAttributedString *formatted = [[PLVEmoticonManager sharedManager] converEmoticonTextToEmotionFormatText:text attributes:@{NSFontAttributeName:self.contentLabel.font, NSForegroundColorAttributeName:UIColor.whiteColor}];
        [formatted enumerateAttribute:NSAttachmentAttributeName inRange:NSMakeRange(0, formatted.length) options:0 usingBlock:^(NSTextAttachment *attachment, NSRange range, BOOL *stop) {
            if ([attachment isKindOfClass:NSTextAttachment.class]) { attachment.bounds = CGRectMake(0, -2, 16, 16); }
        }];
        self.contentLabel.attributedText = formatted;
        [self updateCount:NO];
        self.card.alpha = 0;
        self.backgroundMaskView.alpha = 0;
        self.card.transform = UIAccessibilityIsReduceMotionEnabled() ? CGAffineTransformIdentity : CGAffineTransformMakeTranslation(-28, 0);
        [UIView animateWithDuration:0.3 animations:^{
            self.card.alpha = 1;
            self.backgroundMaskView.alpha = 1;
            self.card.transform = CGAffineTransformIdentity;
        }];
        if (!UIAccessibilityIsReduceMotionEnabled()) { [self.flame startAnimation]; }
    } else if (item && self.displayedCount != item.count && !self.leaving) {
        if (NSProcessInfo.processInfo.systemUptime - self.atmosphere.currentStartedAt < 0.3) { [self updateCount:NO]; }
        else if (!self.refreshAt) { self.refreshAt = NSProcessInfo.processInfo.systemUptime + 1; }
    }
}

- (NSString *)decodedText:(NSString *)text {
    static NSDictionary *entities;
    static NSRegularExpression *regex;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSBundle *bundle = [NSBundle bundleWithPath:[NSBundle.mainBundle pathForResource:@"PLVCommentAtmosphere" ofType:@"bundle"]];
        NSString *path = [bundle pathForResource:@"html-entities" ofType:@"json"];
        NSData *data = path ? [NSData dataWithContentsOfFile:path] : nil;
        entities = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : @{};
        regex = [NSRegularExpression regularExpressionWithPattern:@"&(#(?:[xX][0-9a-fA-F]+|[0-9]+)|[a-zA-Z][a-zA-Z0-9]+);" options:0 error:nil];
    });
    NSMutableString *decoded = [text mutableCopy];
    NSArray<NSTextCheckingResult *> *matches = [regex matchesInString:text options:0 range:NSMakeRange(0, text.length)];
    for (NSTextCheckingResult *match in matches.reverseObjectEnumerator) {
        NSString *name = [text substringWithRange:[match rangeAtIndex:1]];
        NSString *replacement = entities[name];
        if ([name hasPrefix:@"#"]) {
            BOOL hex = [name.lowercaseString hasPrefix:@"#x"];
            const char *digits = [[name substringFromIndex:hex ? 2 : 1] UTF8String];
            unsigned long value = strtoul(digits, NULL, hex ? 16 : 10);
            if (value > 0 && value <= 0x10FFFF && !(value >= 0xD800 && value <= 0xDFFF)) {
                UTF32Char scalar = (UTF32Char)value;
                replacement = [[NSString alloc] initWithBytes:&scalar length:sizeof(scalar) encoding:NSUTF32LittleEndianStringEncoding];
            } else { replacement = @"�"; }
        }
        if (replacement) { [decoded replaceCharactersInRange:match.range withString:replacement]; }
    }
    return [decoded stringByReplacingOccurrencesOfString:@"&nbsp;" withString:@" "];
}

- (void)updateCount:(BOOL)animated {
    self.displayedCount = self.renderedItem.count;
    self.countLabel.text = self.displayedCount > 999 ? @"×999+" : [NSString stringWithFormat:@"×%lu", (unsigned long)self.displayedCount];
    [self setNeedsLayout];
    if (animated && !self.leaving && !UIAccessibilityIsReduceMotionEnabled()) {
        CAKeyframeAnimation *bounce = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
        bounce.values = @[@1, @1.2, @1];
        bounce.duration = 0.15;
        [self.countLabel.layer addAnimation:bounce forKey:@"count"];
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat inset = self.showsBackgroundMask ? 12 : 0;
    CGFloat availableWidth = MAX(0, self.bounds.size.width - inset * 2);
    self.backgroundMaskView.frame = self.bounds;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.backgroundMaskGradient.frame = self.backgroundMaskView.bounds;
    [CATransaction commit];
    CGFloat countWidth = ceil([self.countLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, 26)].width) + 2;
    CGFloat textWidth = MIN(ceil([self.contentLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, 26)].width), MAX(0, availableWidth - countWidth - 84));
    self.card.bounds = CGRectMake(0, 0, MIN(availableWidth, textWidth + countWidth + 84), 26);
    self.card.layer.position = CGPointMake(inset + self.card.bounds.size.width / 2, inset + 13);
    self.gradient.frame = self.card.bounds;
    self.flame.frame = CGRectMake(8, 3, 20, 20);
    self.contentLabel.frame = CGRectMake(32, 3, textWidth, 20);
    self.plusButton.frame = CGRectMake(CGRectGetMaxX(self.contentLabel.frame) + 4, 3, 32, 20);
    self.countLabel.frame = CGRectMake(CGRectGetMaxX(self.plusButton.frame) + 4, 0, countWidth, 26);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self.plusButton || [hit isDescendantOfView:self.plusButton] ? hit : nil;
}

- (void)plusOne {
    if (self.fullText.length && !self.leaving && self.atmosphere.enabled && !self.atmosphere.suppressed && self.sendComment) { self.sendComment(self.fullText); }
}
@end
