#if DEBUG
#import "PLVSAMixWalkthrough.h"
#import <PLVFoundationSDK/PLVColorUtil.h>

static const NSInteger kMaxGuests = 16;
static const CGFloat kButtonHeight = 38;

@interface PLVSAMixWalkthrough ()
@property (nonatomic, strong) UIView *bar;
@property (nonatomic, strong) UIButton *handle;
@property (nonatomic, strong) UIButton *minus;
@property (nonatomic, strong) UIButton *people;
@property (nonatomic, strong) UIButton *plus;
@property (nonatomic, strong) UIButton *mode;
@property (nonatomic, strong) UIButton *toggle;
@property (nonatomic, strong) UIButton *restore;
@property (nonatomic, strong) UIControl *popup;
@property (nonatomic, copy) NSArray<NSNumber *> *types;
@property (nonatomic, copy) NSArray<NSString *> *titles;
@property (nonatomic, assign) BOOL expanded;
@property (nonatomic, assign) BOOL positioned;
@property (nonatomic, assign) NSInteger count;
@property (nonatomic, assign) NSInteger capacity;
@property (nonatomic, assign) NSUInteger visibleVirtualCount;
@property (nonatomic, assign) PLVRTCStreamerMixLayoutType selectedType;
@property (nonatomic, assign) PLVRTCStreamerMixLayoutType sourceType;
@property (nonatomic, assign) CGSize previewSize;
@end

@implementation PLVSAMixWalkthrough

- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
        _capacity = kMaxGuests;
        _types = @[@(PLVRTCStreamerMixLayoutType_Single), @(PLVRTCStreamerMixLayoutType_Tile),
                   @(PLVRTCStreamerMixLayoutType_RightList), @(PLVRTCStreamerMixLayoutType_MainSpeaker),
                   @(PLVRTCStreamerMixLayoutType_BottomList)];
        _titles = @[NSLocalizedString(@"单人演讲", nil), NSLocalizedString(@"宫格视图", nil),
                    NSLocalizedString(@"右侧布局", nil), NSLocalizedString(@"底部悬浮", nil),
                    NSLocalizedString(@"底部列表", nil)];
        _bar = [self panel];
        [self addSubview:_bar];
        _handle = [self button:@"" parent:_bar action:@selector(toggleExpanded)];
        _handle.selected = YES;
        [_handle addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)]];
        _minus = [self button:@"−" parent:_bar action:@selector(step:)];
        _people = [self button:@"" parent:_bar action:@selector(choose:)];
        _plus = [self button:@"＋" parent:_bar action:@selector(step:)];
        _mode = [self button:@"" parent:_bar action:@selector(choose:)];
        _toggle = [self button:@"" parent:_bar action:@selector(toggleSettings)];
        _restore = [self button:NSLocalizedString(@"恢复", nil) parent:_bar action:@selector(resetPreview)];
        [self updateLabels];
    }
    return self;
}

- (UIView *)panel {
    UIView *panel = [[UIView alloc] init];
    panel.backgroundColor = [[PLVColorUtil colorFromHexString:@"#101B31"] colorWithAlphaComponent:0.96];
    panel.layer.cornerRadius = 16;
    panel.layer.borderWidth = 1;
    panel.layer.borderColor = [[PLVColorUtil colorFromHexString:@"#66DEFF"] colorWithAlphaComponent:0.4].CGColor;
    return panel;
}

- (UIButton *)button:(NSString *)text parent:(UIView *)parent action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:text forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [button setTitleColor:[PLVColorUtil colorFromHexString:@"#70E1FF"] forState:UIControlStateSelected];
    [button setTitleColor:[UIColor.whiteColor colorWithAlphaComponent:0.4] forState:UIControlStateDisabled];
    button.titleLabel.font = [UIFont systemFontOfSize:13];
    button.titleLabel.adjustsFontSizeToFitWidth = YES;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [parent addSubview:button];
    return button;
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect area = UIEdgeInsetsInsetRect(self.bounds, self.safeAreaInsets);
    if (CGRectIsEmpty(area)) { return; }
    if (self.popup && !CGSizeEqualToSize(self.popup.bounds.size, self.bounds.size)) { [self dismissPopup]; }
    CGPoint origin = self.positioned ? self.bar.frame.origin :
        CGPointMake(CGRectGetMinX(area) + 8, CGRectGetMidY(area) - kButtonHeight / 2);
    self.positioned = YES;
    NSArray *buttons = @[self.handle, self.minus, self.people, self.plus, self.mode, self.toggle, self.restore];
    CGFloat widths[] = {42, 34, 60, 34, 74, 42, 42};
    CGFloat scale = self.expanded ? MIN(1, area.size.width / (self.settings ? 328.0 : 286.0)) : 1;
    CGFloat x = 0;
    for (NSUInteger i = 0; i < buttons.count; i++) {
        UIButton *button = buttons[i];
        button.hidden = (i > 0 && !self.expanded) || (button == self.toggle && !self.settings);
        if (button.hidden) { continue; }
        button.frame = CGRectMake(x, 0, widths[i] * scale, kButtonHeight);
        x += widths[i] * scale;
    }
    origin.x = MAX(CGRectGetMinX(area), MIN(origin.x, CGRectGetMaxX(area) - x));
    origin.y = MAX(CGRectGetMinY(area), MIN(origin.y, CGRectGetMaxY(area) - kButtonHeight));
    self.bar.frame = (CGRect){origin, {x, kButtonHeight}};
}

- (void)drag:(UIPanGestureRecognizer *)gesture {
    CGPoint offset = [gesture translationInView:self];
    self.bar.frame = CGRectOffset(self.bar.frame, offset.x, offset.y);
    [gesture setTranslation:CGPointZero inView:self];
    [self setNeedsLayout];
}

- (void)toggleExpanded {
    self.expanded = !self.expanded;
    [self updateLabels];
}

- (void)setSettings:(UIView *)settings {
    _settings = settings;
    [self dismissPopup];
    [self updateLabels];
}

- (void)toggleSettings {
    self.settings.hidden = !self.settings.hidden;
    [self updateLabels];
}

- (void)choose:(UIButton *)sender {
    BOOL people = sender == self.people;
    NSInteger columns = people ? 6 : 3;
    NSInteger length = people ? self.capacity + 1 : self.titles.count;
    NSInteger rows = (length + columns - 1) / columns;
    CGRect area = UIEdgeInsetsInsetRect(self.bounds, self.safeAreaInsets);
    CGRect anchor = [sender convertRect:sender.bounds toView:self];
    CGFloat width = MIN(252, area.size.width);
    CGFloat height = rows * kButtonHeight;
    CGFloat x = MAX(CGRectGetMinX(area), MIN(CGRectGetMinX(anchor), CGRectGetMaxX(area) - width));
    CGFloat y = CGRectGetMaxY(anchor);
    if (y + height > CGRectGetMaxY(area)) { y = CGRectGetMinY(anchor) - height; }
    self.popup = [[UIControl alloc] initWithFrame:self.bounds];
    [self.popup addTarget:self action:@selector(dismissPopup) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.popup];
    UIView *grid = [self panel];
    grid.frame = CGRectMake(x, MAX(CGRectGetMinY(area), y), width, height);
    [self.popup addSubview:grid];
    for (NSInteger i = 0; i < length; i++) {
        NSString *text = people ? @(i).stringValue : self.titles[i];
        UIButton *button = [self button:text parent:grid action:people ? @selector(pickCount:) : @selector(pickType:)];
        button.tag = i;
        button.selected = people ? i == self.count : self.types[i].integerValue == [self previewType];
        button.frame = CGRectMake(i % columns * width / columns, i / columns * kButtonHeight, width / columns, kButtonHeight);
    }
}

- (void)dismissPopup {
    [self.popup removeFromSuperview];
    self.popup = nil;
}

- (void)pickCount:(UIButton *)sender {
    [self changeCount:sender.tag type:self.selectedType];
}

- (void)pickType:(UIButton *)sender {
    [self changeCount:self.count type:self.types[sender.tag].integerValue];
}

- (void)step:(UIButton *)sender {
    [self changeCount:self.count + (sender == self.plus ? 1 : -1) type:self.selectedType];
}

- (void)resetPreview {
    [self changeCount:0 type:PLVRTCStreamerMixLayoutType_Unknown];
}

- (BOOL)active {
    return self.count > 0 || self.selectedType != PLVRTCStreamerMixLayoutType_Unknown;
}

- (PLVRTCStreamerMixLayoutType)previewType {
    return self.selectedType ?: self.sourceType;
}

- (void)changeCount:(NSInteger)count type:(PLVRTCStreamerMixLayoutType)type {
    [self dismissPopup];
    BOOL wasActive = self.active;
    self.selectedType = type;
    self.count = MAX(0, MIN(count, self.capacity));
    // 仅首次从真实单人模式加人时自动切宫格，显式选择单人时保留隐藏效果。
    if (self.count && !self.selectedType && self.sourceType == PLVRTCStreamerMixLayoutType_Single) {
        self.selectedType = PLVRTCStreamerMixLayoutType_Tile;
    }
    if (!self.active || !wasActive) { self.settings.hidden = self.active; }
    if (self.refresh) { self.refresh(); }
}

- (void)updateLabels {
    [self.handle setTitle:self.active ? NSLocalizedString(@"模拟", nil) : NSLocalizedString(@"走查", nil) forState:UIControlStateNormal];
    [self.people setTitle:[NSString stringWithFormat:NSLocalizedString(@"虚拟 %ld ▾", nil), (long)self.count] forState:UIControlStateNormal];
    NSUInteger index = [self.types indexOfObject:@([self previewType])];
    NSString *name = index == NSNotFound ? NSLocalizedString(@"布局", nil) : self.titles[index];
    [self.mode setTitle:[name stringByAppendingString:@" ▾"] forState:UIControlStateNormal];
    [self.toggle setTitle:self.settings.hidden ? NSLocalizedString(@"设置", nil) : NSLocalizedString(@"净屏", nil) forState:UIControlStateNormal];
    self.minus.enabled = self.count > 0;
    self.plus.enabled = self.count < self.capacity;
    [self setNeedsLayout];
}

- (PLVRTCStreamerLayoutResult *)previewForSource:(PLVRTCStreamerLayoutResult *)source
                                        sharing:(BOOL)sharing
                                      landscape:(BOOL)landscape {
    self.sourceType = source.layoutType;
    CGSize size = source.canvasSize;
    // 共享帧的方向可能与讲师界面不同，沿用共享前的预览画布。
    if (sharing) {
        if (self.previewSize.width > 0) { size = self.previewSize; }
        if ((size.width > size.height) != landscape) { size = CGSizeMake(size.height, size.width); }
    }
    self.previewSize = size;
    self.visibleVirtualCount = 0;
    NSArray<PLVRTCStreamerMixUser *> *users = self.mixUsersProvider ? self.mixUsersProvider() : @[];
    NSInteger capacity = MAX(0, kMaxGuests - MAX(0, (NSInteger)users.count - 1));
    if (capacity != self.capacity) { [self dismissPopup]; }
    self.capacity = capacity;
    BOOL wasActive = self.active;
    self.count = MIN(self.count, capacity);
    if (wasActive && !self.active) { self.settings.hidden = NO; }
    [self updateLabels];
    if (!self.active || !users.count || size.width <= 0 || size.height <= 0) { return source; }

    // 只在本地副本追加编号窗口，不改动推流名单。
    NSMutableArray<PLVRTCStreamerMixUser *> *inputs = [users mutableCopy];
    NSMutableSet<NSString *> *ids = [NSMutableSet set];
    for (PLVRTCStreamerMixUser *user in users) { [ids addObject:user.userRTCId]; }
    for (NSInteger i = 0; i < self.count; i++) {
        PLVRTCStreamerMixUser *guest = [PLVRTCStreamerMixUser new];
        guest.userRTCId = [NSString stringWithFormat:@"walkthrough-%ld", (long)i];
        while ([ids containsObject:guest.userRTCId]) { guest.userRTCId = [guest.userRTCId stringByAppendingString:@"_"]; }
        [inputs addObject:guest];
    }
    PLVRTCStreamerLayoutResult *result = [PLVRTCStreamerLayoutCalculator layoutWithMixUsers:inputs
                                                                               canvasSize:size
                                                                               layoutType:[self previewType]
                                                                    adaptiveLayoutEnabled:self.adaptiveLayoutEnabled];
    self.visibleVirtualCount = result.items.count - MIN(result.items.count, users.count);
    return result;
}

@end
#endif
