#import "PLVProductHotBannerView.h"
#import "PLVRoomDataManager.h"
#import "PLVMultiLanguageManager.h"
#import "PLVLiveToast.h"
#import <SVGAPlayer/SVGAPlayer.h>
#import <SVGAPlayer/SVGAParser.h>

@interface PLVProductHotBannerView ()
@property (nonatomic, strong) PLVProductHotBannerManager *manager;
@property (nonatomic, strong) UIControl *card;
@property (nonatomic, strong) CAGradientLayer *gradient;
@property (nonatomic, strong) UIImageView *cover;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *tipLabel;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UILabel *unitLabel;
@property (nonatomic, strong) UIImageView *arrow;
@property (nonatomic, strong) SVGAPlayer *flame;
@property (nonatomic, strong) SVGAParser *parser;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, strong) PLVProductHotBannerState *renderedState;
@property (nonatomic, assign) BOOL buying;
@property (nonatomic, assign) BOOL flamePlaying;
@property (nonatomic, assign) BOOL hasAttachedToWindow;
@end

@implementation PLVProductHotBannerView
- (instancetype)initWithManager:(PLVProductHotBannerManager *)manager {
    if (self = [super initWithFrame:CGRectZero]) {
        _manager = manager;
        _card = [UIControl new];
        _card.layer.cornerRadius = 8;
        _card.clipsToBounds = YES;
        _card.hidden = YES;
        [_card addTarget:self action:@selector(buy) forControlEvents:UIControlEventTouchUpInside];
        _card.isAccessibilityElement = YES;
        _card.accessibilityTraits = UIAccessibilityTraitButton;
        [self addSubview:_card];
        _gradient = [CAGradientLayer layer];
        UIColor *orange = [UIColor colorWithRed:1 green:147/255.0 blue:16/255.0 alpha:1];
        _gradient.colors = @[(id)[orange colorWithAlphaComponent:0.5].CGColor, (id)[orange colorWithAlphaComponent:0.5].CGColor, (id)[orange colorWithAlphaComponent:0.3].CGColor];
        _gradient.locations = @[@0, @0.28, @1];
        _gradient.startPoint = CGPointMake(0, 0.5); _gradient.endPoint = CGPointMake(1, 0.5);
        [_card.layer addSublayer:_gradient];
        _cover = [UIImageView new];
        _cover.contentMode = UIViewContentModeScaleAspectFill;
        _cover.clipsToBounds = YES; _cover.layer.cornerRadius = 4;
        [_card addSubview:_cover];
        _nameLabel = [self labelWithSize:14 weight:UIFontWeightRegular];
        _tipLabel = [self labelWithSize:12 weight:UIFontWeightMedium];
        _countLabel = [self labelWithSize:18 weight:UIFontWeightMedium];
        _unitLabel = [self labelWithSize:14 weight:UIFontWeightMedium];
        _unitLabel.text = @"x";
        for (UILabel *label in @[_countLabel, _unitLabel]) {
            UIFontDescriptor *descriptor = [label.font.fontDescriptor fontDescriptorWithSymbolicTraits:UIFontDescriptorTraitItalic];
            if (!descriptor) {
                descriptor = [label.font.fontDescriptor fontDescriptorWithMatrix:CGAffineTransformMake(1, 0, 0.2f, 1, 0, 0)];
            }
            if (descriptor) {
                label.font = [UIFont fontWithDescriptor:descriptor size:label.font.pointSize];
            } else {
                label.font = [UIFont italicSystemFontOfSize:label.font.pointSize];
            }
        }
        _arrow = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right"]];
        _arrow.tintColor = UIColor.whiteColor;
        _arrow.contentMode = UIViewContentModeScaleAspectFit;
        [_card addSubview:_arrow];
        _flame = [SVGAPlayer new];
        _flame.loops = 0;
        _flame.contentMode = UIViewContentModeScaleAspectFit;
        _flame.userInteractionEnabled = NO;
        [_card addSubview:_flame];
        _parser = [SVGAParser new];
        NSBundle *bundle = [NSBundle bundleWithPath:[NSBundle.mainBundle pathForResource:@"PLVCommodity" ofType:@"bundle"]];
        __weak typeof(self) weakSelf = self;
        [_parser parseWithNamed:@"product-hot-banner-flame" inBundle:bundle completionBlock:^(SVGAVideoEntity *videoItem) {
            dispatch_async(dispatch_get_main_queue(), ^{
                weakSelf.flame.videoItem = videoItem;
                if (weakSelf.showing && !UIAccessibilityIsReduceMotionEnabled()) { [weakSelf startFlame]; }
            });
        } failureBlock:^(NSError *error) {}];
        manager.didChange = ^(PLVProductHotBannerState *state) { [weakSelf render:state]; };
        [self render:manager.controller.state];
    }
    return self;
}
- (UILabel *)labelWithSize:(CGFloat)size weight:(UIFontWeight)weight {
    UILabel *label = [UILabel new];
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = UIColor.whiteColor;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    [_card addSubview:label];
    return label;
}
- (void)dealloc { [_timer invalidate]; }
- (void)startFlame {
    if (self.flame.videoItem && !self.flamePlaying) { self.flamePlaying = YES; [self.flame startAnimation]; }
}
- (void)stopFlame { self.flamePlaying = NO; [self.flame stopAnimation]; }
- (BOOL)showing { return self.renderedState != nil; }
- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self.timer invalidate]; self.timer = nil;
    if (!self.window) {
        if (!self.hasAttachedToWindow) { return; }
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (weakSelf && !weakSelf.window) { [weakSelf.manager setChatVisible:NO]; }
        });
        return;
    }
    self.hasAttachedToWindow = YES;
    __weak typeof(self) weakSelf = self;
    self.timer = [NSTimer timerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) { [weakSelf updateVisibility]; }];
    [NSRunLoop.mainRunLoop addTimer:self.timer forMode:NSRunLoopCommonModes];
    dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf updateVisibility]; });
}
- (void)updateVisibility {
    // 视图尚未挂入 window 或首次布局完成前，不把未呈现状态当作业务隐藏，避免误丢弃初始化队列。
    if (!self.hasAttachedToWindow) { return; }
    if (self.window && CGRectIsEmpty(self.bounds)) { return; }
    BOOL visible = self.window != nil && (!self.getChatVisible || self.getChatVisible());
    CGRect rect = [self convertRect:self.bounds toView:self.window];
    if (!CGRectIntersectsRect(rect, self.window.bounds)) { visible = NO; }
    for (UIView *view = self; view; view = view.superview) {
        if (view.hidden || view.alpha <= 0.01 || CGRectIsEmpty(view.bounds)) { visible = NO; break; }
        if (view.clipsToBounds && !CGRectIntersectsRect([self convertRect:self.bounds toView:view], view.bounds)) { visible = NO; break; }
    }
    PLVRoomData *room = [PLVRoomDataManager sharedManager].roomData;
    BOOL chatEnabled = NO;
    for (PLVLiveVideoChannelMenu *menu in room.menuInfo.channelMenus) {
        if ([menu.menuType isEqualToString:@"chat"]) { chatEnabled = menu.displayEnabled; break; }
    }
    visible = visible && chatEnabled && ![PLVChatroomManager sharedManager].closeRoom;
    [self.manager setChatVisible:visible];
    if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive || !visible) { [self stopFlame]; }
    else if (self.showing && !self.flamePlaying && !UIAccessibilityIsReduceMotionEnabled()) { [self startFlame]; }
}
- (void)render:(PLVProductHotBannerState *)state {
    BOOL wasShowing = self.showing;
    BOOL newDisplay = state && state.displayId != self.renderedState.displayId;
    BOOL valueChanged = state && (newDisplay || state.value != self.renderedState.value);
    self.renderedState = state;
    self.card.hidden = !state;
    if (!state) { [self stopFlame]; }
    else {
        self.nameLabel.text = state.product.name;
        NSDictionary *tips = [PLVRoomDataManager sharedManager].roomData.menuInfo.productHotEffectTips;
        NSString *key = [state.product.productType isEqualToString:@"finance"] ? @"financeProductTips" : [state.product.productType isEqualToString:@"position"] ? @"jobProductTips" : @"normalProductTips";
        NSString *tip = [tips[key] isKindOfClass:NSString.class] ? tips[key] : nil;
        self.tipLabel.text = tip.length ? tip : PLVLocalizedString(@"商品热卖横幅文案");
        self.countLabel.text = [NSString stringWithFormat:@"%.0f", state.value];
        self.card.accessibilityLabel = [NSString stringWithFormat:@"%@，%@，x%@", self.nameLabel.text, self.tipLabel.text, self.countLabel.text];
        if (newDisplay) {
            self.cover.image = nil;
            self.cover.hidden = !state.product.cover.length;
            NSString *url = state.product.cover;
            if ([url hasPrefix:@"//"]) { url = [@"https:" stringByAppendingString:url]; }
            [PLVFdUtil setImageWithURL:[NSURL URLWithString:url ?: @""] inImageView:self.cover completed:nil];
            if (!UIAccessibilityIsReduceMotionEnabled()) { [self startFlame]; }
        }
        if (valueChanged) {
            [self.countLabel.layer removeAllAnimations];
            self.countLabel.alpha = UIAccessibilityIsReduceMotionEnabled() ? 1 : 0.4;
            self.countLabel.transform = UIAccessibilityIsReduceMotionEnabled() ? CGAffineTransformIdentity : CGAffineTransformMakeTranslation(0, 4);
            [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
                self.countLabel.alpha = 1; self.countLabel.transform = CGAffineTransformIdentity;
            } completion:nil];
        }
    }
    [self setNeedsLayout];
    if (wasShowing != self.showing && self.visibilityDidChange) { self.visibilityDidChange(); }
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat maxWidth = MAX(0, MIN(300, CGRectGetWidth(self.bounds) - 24));
    CGFloat coverWidth = self.cover.hidden ? 0 : 54;
    CGFloat numberWidth = ceil([self.countLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, 18)].width);
    CGFloat heatWidth = 18 + ceil([self.tipLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, 14)].width) + 4 + 12 + numberWidth;
    CGFloat nameWidth = ceil([self.nameLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, 20)].width);
    CGFloat width = MIN(maxWidth, MAX(MIN(170, maxWidth), 6 + coverWidth + MAX(nameWidth, heatWidth) + 6 + 20 + 8));
    self.card.frame = CGRectMake(12, 0, width, 60);
    self.gradient.frame = self.card.bounds;
    self.cover.frame = CGRectMake(6, 6, 48, 48);
    CGFloat x = 6 + coverWidth;
    CGFloat available = MAX(0, width - x - 34);
    self.nameLabel.frame = CGRectMake(x, 6, available, 20);
    self.flame.frame = CGRectMake(x, 34, 16, 16);
    CGFloat countWidth = MIN(numberWidth, MAX(0, available - 30));
    CGFloat tipWidth = MAX(0, MIN(heatWidth - 34 - numberWidth, available - 34 - countWidth));
    self.tipLabel.frame = CGRectMake(x + 18, 36, tipWidth, 14);
    self.unitLabel.frame = CGRectMake(CGRectGetMaxX(self.tipLabel.frame) + 4, 33, 10, 18);
    self.countLabel.frame = CGRectMake(CGRectGetMaxX(self.unitLabel.frame) + 2, 32, countWidth, 18);
    self.arrow.frame = CGRectMake(width - 28, 20, 20, 20);
}
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden || self.alpha <= 0.01 || self.card.hidden) { return nil; }
    return CGRectContainsPoint(self.card.frame, point) ? [super hitTest:point withEvent:event] : nil;
}
- (void)buy {
    PLVProductHotBannerState *state = self.renderedState;
    if (!state || self.buying) { return; }
    self.buying = YES;
    __weak typeof(self) weakSelf = self;
    void (^complete)(PLVCommodityModel *) = ^(PLVCommodityModel *product) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) self = weakSelf;
            if (!self) { return; }
            self.buying = NO;
            if (self.renderedState.displayId != state.displayId || !self.window) { return; }
            if (![self.manager prepareToBuy:product]) {
                [PLVLiveToast showToastWithMessage:PLVLocalizedString(@"商品暂不可购买") inView:self.window afterDelay:2];
            } else if ([product.buyType isEqualToString:@"inner"] && ![product.productType isEqualToString:@"position"]) {
                [PLVLiveToast showToastWithMessage:PLVLocalizedString(@"当前客户端暂不支持直接购买") inView:self.window afterDelay:2];
            } else if (self.didSelectProduct) { self.didSelectProduct(product); }
        });
    };
    [PLVLiveVideoAPI loadCommodityDetail:[PLVRoomDataManager sharedManager].roomData.channelId.integerValue
        productId:state.product.productId completion:complete failure:^(NSError *error) { complete(nil); }];
}
@end
