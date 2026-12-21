//
//  PLVCommodityPushSmallCardView.m
//  PolyvLiveScenesDemo
//
//  Created by Dhan on 2025/4/9.
//  Copyright © 2025 PLV. All rights reserved.
//

#import "PLVCommodityPushSmallCardView.h"
#import "PLVRoomDataManager.h"
#import "PLVMultiLanguageManager.h"
#import <PLVLiveScenesSDK/PLVLiveScenesSDK.h>
#import <PLVFoundationSDK/PLVFoundationSDK.h>
#import "PLVModel/PLVModel.h"

@interface PLVCommodityPushSmallCardView ()

@property (nonatomic, strong) UIView *backgroundView; // 背景

@property (nonatomic, strong) UIView *descBackgroundView; // 商品描述区域背景

@property (nonatomic, strong) UIImageView *descImageView; // 商品背景描述区域图片

@property (nonatomic, strong) UILabel *nameLabel; // 商品名称

@property (nonatomic, strong) UILabel *productDescLabel; // 商品描述

@property (nonatomic, strong) UILabel *originalPriceLabel; // 划线价

@property (nonatomic, strong) UIImageView * coverImageView; // 商品封面

@property (nonatomic, strong) UILabel *showIdLabel; // 商品序号

@property (nonatomic, strong) UIButton *closeButton; // 关闭按钮

@property (nonatomic, strong) UIButton *jumpTextButton; // 跳转按钮

@property (nonatomic, strong) UILabel *tagLabel; // 标签背景按钮

@property (nonatomic, strong) NSArray <UILabel *> *tagLabelArray; // 标签

@property (nonatomic, strong) UIView *hotSaleTipView; // 热卖商品提示视图

@property (nonatomic, strong) UIImageView *tipImageView; // 提示的图片视图

@property (nonatomic, strong) UILabel *tipTitleLabel;

@property (nonatomic, strong) CAGradientLayer *tipShadowLayer;

@property (nonatomic, assign) NSInteger clickTimes; // 热卖商品点击次数

@property (nonatomic, assign) NSInteger clickProductId; // 热卖商品的id

@property (nonatomic, assign) BOOL productHotEffectEnabled; // 商品热卖特效开关是否开启

@property (nonatomic, copy) NSString *currentProductTips; // 当前产品tip文案

@property (nonatomic, copy) NSString *normalProductTips; // 普通产品tip文案

@property (nonatomic, copy) NSString *financeProductTips; // 金融产品tip文案

@property (nonatomic, copy) NSString *jobProductTips; // 职位产品tip文案

@property (nonatomic, strong) CADisplayLink *displayLink; // 次数更新动画

@property (nonatomic, assign) NSInteger unincreaseTimes; // 增长前的点击次数

@property (nonatomic, assign) CFTimeInterval animatStartTime;

@property (nonatomic, strong) NSTimer *timer;

@property (nonatomic, assign) NSInteger timing;

@property (nonatomic, assign) CGRect initialFrame;

@property (nonatomic, assign) BOOL needShow; // 是否需要显示

@property (nonatomic, strong) UIView *gestureView; // 手势视图

@property (nonatomic, strong) UIButton *explainStatusButton; // 讲解状态按钮
@property (nonatomic, assign) BOOL productExplainSwitchEnabled; // 商品讲解开关（为空时使用）
@property (nonatomic, strong) UIView *seckillBannerView; // 秒杀横条
@property (nonatomic, strong) UIImageView *seckillIconImageView; // 秒杀图标
@property (nonatomic, strong) UILabel *seckillCountdownLabel; // 秒杀倒计时
@property (nonatomic, strong) NSTimer *seckillCountdownTimer; // 秒杀倒计时 timer
@property (nonatomic, assign) long long currentSeckillEndTime; // 当前秒杀结束时间（ms）
@property (nonatomic, assign) CGFloat normalContentTopSpace; // 原始卡片顶部预留空间
@property (nonatomic, assign) BOOL originalPriceOnNewLine; // 划线价是否换行

@end

static const CGFloat PLVCommodityPushCardImageHeight = 100.0;
static const CGFloat PLVCommodityPushCardContentWidth = 96.0;
static const CGFloat PLVCommodityPushCardHorizontalPadding = 4.0;
static const CGFloat PLVCommodityPushCardTextHeight = 18.0;
static const CGFloat PLVCommodityPushCardOriginalPriceHeight = 16.0;
static const CGFloat PLVCommodityPushCardButtonHeight = 24.0;
static const CGFloat PLVCommodityPushCardImageLayoutHeight = 172.0;
static const CGFloat PLVCommodityPushCardNoImageLayoutHeight = 122.0;
static const CGFloat PLVCommodityPushCardMultilineLayoutHeight = 195.0;
static const CGFloat PLVCommodityPushCardNoImageDescHeight = 98.0;
static const CGFloat PLVCommodityPushCardNoImageMultilineDescHeight = 115.0;

@implementation PLVCommodityPushSmallCardView

- (instancetype)init {
    self = [super init];
    if (self) {
        self.needShow = NO;
        [self setupUI];
        [self setProductHotEffectConfig];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    
    [self updateUI];
}

#pragma mark - [ Public Methods ]

- (void)showOnView:(UIView *)superView initialFrame:(CGRect)initialFrame {
    if (!self.needShow) {
        return;
    }
    
    [self removeFromSuperview];
    CGFloat preferredHeight = [self preferredContentHeightWithBaseHeight:CGRectGetHeight(initialFrame)];
    if (preferredHeight > CGRectGetHeight(initialFrame)) {
        initialFrame.origin.y -= preferredHeight - CGRectGetHeight(initialFrame);
        initialFrame.size.height = preferredHeight;
    }
    self.initialFrame = initialFrame;
    self.normalContentTopSpace = MAX(CGRectGetHeight(initialFrame) - [self preferredBackgroundViewHeight], 0);
    initialFrame = CGRectMake(superView.frame.size.width, initialFrame.origin.y, initialFrame.size.width, initialFrame.size.height);
    self.frame = initialFrame;
    [superView addSubview:self];
    __weak typeof(self) weakSelf = self;
    self.hotSaleTipView.hidden = YES;
    [UIView animateWithDuration:0.33 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        weakSelf.alpha = 1;
        weakSelf.frame = weakSelf.initialFrame;
    } completion:^(BOOL finished) {
        weakSelf.hotSaleTipView.hidden = !(weakSelf.productHotEffectEnabled && weakSelf.clickTimes > 0);
        if (weakSelf.delegate && [weakSelf.delegate respondsToSelector:@selector(PLVCommodityPushSmallCardViewDidShow:)]) {
            [weakSelf.delegate PLVCommodityPushSmallCardViewDidShow:YES];
        }
    }];
}

- (void)reportTrackEvent {
    if (!self.model) {
        return;
    }
    
    NSTimeInterval interval = [[NSDate date] timeIntervalSince1970];
    NSString *productId = [NSString stringWithFormat:@"%zd", self.model.productId];
    NSDictionary *info = @{
        @"exposureTime" : @(lround(interval)),
        @"name": self.model.name ?: @"",
        @"productId" : productId,
        @"realPrice" : @([self.model.realPrice doubleValue]),
        @"price" : @([self.model.price doubleValue]),
        @"productType" : self.model.productType ?: @"",
        @"linkType" : @"mobile",
        @"pushId" : self.model.logId ?: @""
    };
    [[PLVWLogReporterManager sharedManager] reportTrackWithEventId:@"product_push_item_view" eventType:@"show" specInformation:info];
}

- (void)reportSmallCardClickTrackEvent {
    if (!self.model || ![self.model.productPushRule isEqualToString:@"smallCard"]) {
        return;
    }
    
    NSString *productId = [NSString stringWithFormat:@"%zd", self.model.productId];
    NSDictionary *info = @{
        @"buyType" : self.model.buyType ?: @"",
        @"deliveryType" : self.model.deliveryType ?:@"",
        @"name": self.model.name ?: @"",
        @"productId" : productId,
        @"productType" : self.model.productType ?: @"",
        @"linkType" : @"mobile",
        @"productPushRule" : self.model.productPushRule ?: @""
    };
    [[PLVWLogReporterManager sharedManager] reportTrackWithEventId:@"product_click_button" eventType:@"click" specInformation:info];
}

- (void)updateProductClickTimes:(NSDictionary *)dict {
    if (!self.model || ![PLVFdUtil checkDictionaryUseable:dict] ||
        !self.productHotEffectEnabled) {
        return;
    }
    
    NSInteger productId = PLV_SafeIntegerForDictKey(dict, @"productId");
    if (productId == self.model.productId) {
        self.unincreaseTimes = self.clickTimes;
        self.clickTimes = PLV_SafeIntegerForDictKey(dict, @"times");
        plv_dispatch_main_async_safe(^{
            self.hotSaleTipView.hidden = !(self.productHotEffectEnabled && self.clickTimes > 0);
            if (!self.hotSaleTipView.hidden) {
                [self startTipTitleLabelAnimate];
            }
            [self setNeedsLayout];
        })
    }
}

- (void)sendProductClickedEvent:(PLVCommodityModel *)model {
    if (!model) {  return; }

    NSString *roomId = [PLVRoomDataManager sharedManager].roomData.channelId;
    NSString *nickName = [PLVRoomDataManager sharedManager].roomData.roomUser.viewerName;
    NSMutableDictionary *jsonDict = [NSMutableDictionary dictionary];
    jsonDict[@"EVENT"] = @"PRODUCT_CLICK";
    jsonDict[@"roomId"] = [NSString stringWithFormat:@"%@", roomId];
    jsonDict[@"data"] = @{
        @"nickName" : [PLVFdUtil checkStringUseable:nickName] ? nickName : @"",
        @"positionName" : model.name ?: @"",
        @"type" : model.productType ?: @"",
        @"productId" : @(model.productId)
    };
    [[PLVSocketManager sharedManager] emitEvent:PLVSocketProduct_product_key content:jsonDict];
}


#pragma mark - [ Private Methods ]

- (void)setupUI {
    [self addSubview:self.backgroundView];
    [self.backgroundView addSubview:self.descBackgroundView];
    
    [self.descBackgroundView addSubview:self.descImageView];
    [self.descBackgroundView addSubview:self.nameLabel];
    [self.descBackgroundView addSubview:self.productDescLabel];
    [self.descBackgroundView addSubview:self.originalPriceLabel];

    [self.descBackgroundView addSubview:self.jumpTextButton];
    [self.descBackgroundView addSubview:self.coverImageView];
    [self.descBackgroundView addSubview:self.tagLabel];
    [self.coverImageView addSubview:self.seckillBannerView];
    [self.seckillBannerView addSubview:self.seckillIconImageView];
    [self.seckillBannerView addSubview:self.seckillCountdownLabel];
    
    // 在backgroundView上按顺序添加：descBackgroundView -> gestureView -> showIdLabel -> closeButton
    [self.backgroundView addSubview:self.gestureView];
    [self.backgroundView addSubview:self.showIdLabel];
    [self.backgroundView addSubview:self.closeButton];
    // 新增：讲解状态按钮
    [self.backgroundView addSubview:self.explainStatusButton];
    
    [self addSubview:self.hotSaleTipView];
    [self.hotSaleTipView.layer addSublayer:self.tipShadowLayer];
    [self.hotSaleTipView addSubview:self.tipTitleLabel];
    [self.hotSaleTipView addSubview:self.tipImageView];
}

- (void)updateUI {
    // view最大是 172 + 8 + 24 悬浮条的高是24 宽度是104
    // 有图是172 无图是 122
    BOOL hasImage = !self.coverImageView.hidden;
    CGFloat width = self.frame.size.width;
    CGFloat height = self.frame.size.height;
    CGFloat backgroundViewHeight = [self preferredBackgroundViewHeight];
    CGFloat descBackgroundViewHeight = hasImage ? PLVCommodityPushCardImageLayoutHeight : PLVCommodityPushCardNoImageDescHeight;
    if ([self shouldUseMultilinePriceLayout]) {
        descBackgroundViewHeight = hasImage ? backgroundViewHeight : PLVCommodityPushCardNoImageMultilineDescHeight;
    }
    
    self.backgroundView.frame = CGRectMake(0, height - backgroundViewHeight, width, backgroundViewHeight);
    self.descBackgroundView.frame = CGRectMake(0, backgroundViewHeight - descBackgroundViewHeight, width, descBackgroundViewHeight);
    
    self.hotSaleTipView.frame = CGRectMake(0, CGRectGetMinY(self.backgroundView.frame) - 28, width, 24);
    self.tipShadowLayer.frame = self.hotSaleTipView.bounds;
    self.tipImageView.frame = CGRectMake(0, 6, 14, 14);
    self.tipTitleLabel.frame = CGRectMake(16, 0, CGRectGetWidth(self.hotSaleTipView.frame) - 16, CGRectGetHeight(self.hotSaleTipView.frame));
    
    CGFloat showIdLabelWidth = [self.showIdLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, 19)].width + 8;
    CGFloat showIdLabelOriginY = self.coverImageView.hidden ? 4 : 0;
    self.showIdLabel.frame = CGRectMake(0, showIdLabelOriginY, showIdLabelWidth, 19);
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:self.showIdLabel.bounds
                                               byRoundingCorners:UIRectCornerBottomRight
                                                     cornerRadii:CGSizeMake(6.0, 6.0)];
    CAShapeLayer *maskLayer = [CAShapeLayer layer];
    maskLayer.path = path.CGPath;
    self.showIdLabel.layer.mask = maskLayer;
    
    self.closeButton.frame = CGRectMake(width - 18, showIdLabelOriginY, 18, 18);
    
    // 设置手势视图的frame，覆盖整个backgroundView区域
    self.gestureView.frame = self.backgroundView.bounds;
    
    self.coverImageView.frame = CGRectMake(2, 2, PLVCommodityPushCardImageHeight, PLVCommodityPushCardImageHeight);
    self.seckillBannerView.frame = CGRectMake(0, 76, PLVCommodityPushCardImageHeight, PLVCommodityPushCardButtonHeight);
    self.seckillIconImageView.frame = CGRectMake(4, 5, 22, 12);
    self.seckillCountdownLabel.frame = CGRectMake(CGRectGetMaxX(self.seckillIconImageView.frame) + 4, 0, PLVCommodityPushCardImageHeight - CGRectGetMaxX(self.seckillIconImageView.frame) - 6, PLVCommodityPushCardButtonHeight);
    self.descImageView.frame = CGRectMake(width - 62, descBackgroundViewHeight - 84, 62, 62);
    
    [self layoutPriceAreaWithWidth:width descBackgroundViewHeight:descBackgroundViewHeight];
    CGFloat tagLabelWidth = [self.tagLabel sizeThatFits:CGSizeMake(MAXFLOAT, 16)].width + 8;
    tagLabelWidth = MIN(tagLabelWidth, PLVCommodityPushCardContentWidth);
    if (hasImage) {
        CGFloat nameLabelOriginY = self.seckillBannerView.hidden ? CGRectGetMinY(self.productDescLabel.frame) - PLVCommodityPushCardTextHeight : CGRectGetMaxY(self.coverImageView.frame) + 2;
        self.nameLabel.frame = CGRectMake(PLVCommodityPushCardHorizontalPadding, nameLabelOriginY, PLVCommodityPushCardContentWidth, PLVCommodityPushCardTextHeight);
        self.tagLabel.frame = CGRectMake(4, CGRectGetMinY(self.nameLabel.frame) - 22, tagLabelWidth, 16);
    } else {
        self.tagLabel.frame = CGRectMake(4, 8, tagLabelWidth, 16);
        CGFloat nameLabelOriginY = self.tagLabel.hidden ? 8 : CGRectGetMaxY(self.tagLabel.frame);
        self.nameLabel.frame = CGRectMake(PLVCommodityPushCardHorizontalPadding, nameLabelOriginY, PLVCommodityPushCardContentWidth, PLVCommodityPushCardTextHeight);
    }

    // 更新讲解状态按钮布局与样式（与 showIdLabel 互斥，位置和高度一致，宽度自适应文案）
    [self updateExplainStatusButtonAppearanceAndLayout];
}

- (CGFloat)preferredBackgroundViewHeight {
    if (self.coverImageView.hidden) {
        return [self shouldUseMultilinePriceLayout] ? PLVCommodityPushCardNoImageLayoutHeight + PLVCommodityPushCardNoImageMultilineDescHeight - PLVCommodityPushCardNoImageDescHeight : PLVCommodityPushCardNoImageLayoutHeight;
    }

    if ([self shouldUseMultilinePriceLayout]) {
        return PLVCommodityPushCardMultilineLayoutHeight;
    }
    return PLVCommodityPushCardImageLayoutHeight;
}

- (CGFloat)preferredContentHeightWithBaseHeight:(CGFloat)baseHeight {
    CGFloat defaultCardHeight = self.coverImageView.hidden ? PLVCommodityPushCardNoImageLayoutHeight : PLVCommodityPushCardImageLayoutHeight;
    CGFloat contentTopSpace = self.normalContentTopSpace > 0 ? self.normalContentTopSpace : MAX(baseHeight - defaultCardHeight, 0);
    return contentTopSpace + [self preferredBackgroundViewHeight];
}

- (BOOL)shouldUseMultilinePriceLayout {
    return !self.originalPriceLabel.hidden && self.originalPriceOnNewLine;
}

- (void)layoutPriceAreaWithWidth:(CGFloat)width descBackgroundViewHeight:(CGFloat)descBackgroundViewHeight {
    self.jumpTextButton.frame = CGRectMake(PLVCommodityPushCardHorizontalPadding, descBackgroundViewHeight - 28, width - PLVCommodityPushCardHorizontalPadding * 2, PLVCommodityPushCardButtonHeight);
    if ([self shouldUseMultilinePriceLayout]) {
        [self layoutMultilinePriceAreaWithWidth:width];
    } else if (!self.originalPriceLabel.hidden) {
        [self layoutInlinePriceAreaWithWidth:width];
    } else {
        [self layoutNormalPriceArea];
    }
}

- (void)layoutMultilinePriceAreaWithWidth:(CGFloat)width {
    CGFloat priceOriginY = 0;
    if (self.coverImageView.hidden) {
        priceOriginY = CGRectGetMinY(self.jumpTextButton.frame) - PLVCommodityPushCardTextHeight - PLVCommodityPushCardOriginalPriceHeight - 9;
    } else {
        CGFloat nameLabelOriginY = CGRectGetMaxY(self.coverImageView.frame) + 2;
        priceOriginY = nameLabelOriginY + PLVCommodityPushCardTextHeight + 2;
    }
    self.productDescLabel.frame = CGRectMake(PLVCommodityPushCardHorizontalPadding, priceOriginY, PLVCommodityPushCardContentWidth, PLVCommodityPushCardTextHeight);
    UIView *buttonTopReferenceView = self.productDescLabel;
    if (!self.originalPriceLabel.hidden) {
        self.originalPriceLabel.frame = CGRectMake(PLVCommodityPushCardHorizontalPadding, CGRectGetMaxY(self.productDescLabel.frame) + 1, PLVCommodityPushCardContentWidth, PLVCommodityPushCardOriginalPriceHeight);
        buttonTopReferenceView = self.originalPriceLabel;
    } else {
        self.originalPriceLabel.frame = CGRectZero;
    }
    self.jumpTextButton.frame = CGRectMake(PLVCommodityPushCardHorizontalPadding, CGRectGetMaxY(buttonTopReferenceView.frame) + 8, width - PLVCommodityPushCardHorizontalPadding * 2, PLVCommodityPushCardButtonHeight);
}

- (void)layoutInlinePriceAreaWithWidth:(CGFloat)width {
    CGFloat priceWidth = MIN(ceil([self.productDescLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, PLVCommodityPushCardTextHeight)].width), PLVCommodityPushCardContentWidth);
    CGFloat originY = CGRectGetMinY(self.jumpTextButton.frame) - PLVCommodityPushCardTextHeight - 4;
    self.productDescLabel.frame = CGRectMake(PLVCommodityPushCardHorizontalPadding, originY, priceWidth, PLVCommodityPushCardTextHeight);
    self.originalPriceLabel.frame = CGRectMake(CGRectGetMaxX(self.productDescLabel.frame) + 4, originY + 1, width - CGRectGetMaxX(self.productDescLabel.frame) - PLVCommodityPushCardHorizontalPadding * 2, PLVCommodityPushCardOriginalPriceHeight);
}

- (void)layoutNormalPriceArea {
    self.originalPriceLabel.frame = CGRectZero;
    self.productDescLabel.frame = CGRectMake(PLVCommodityPushCardHorizontalPadding, CGRectGetMinY(self.jumpTextButton.frame) - PLVCommodityPushCardTextHeight - 4, PLVCommodityPushCardContentWidth, PLVCommodityPushCardTextHeight);
}

- (void)setProductHotEffectConfig {
    // 是否开启产品热卖特效
    PLVLiveVideoChannelMenuInfo *menuInfo = [PLVRoomDataManager sharedManager].roomData.menuInfo;
    if (self.productHotEffectEnabled) {
        _normalProductTips = PLV_SafeStringForDictKey(menuInfo.productHotEffectTips, @"normalProductTips");
        _financeProductTips = PLV_SafeStringForDictKey(menuInfo.productHotEffectTips, @"financeProductTips");
        _jobProductTips = PLV_SafeStringForDictKey(menuInfo.productHotEffectTips, @"jobProductTips");
    }
}

- (void)hide {
    if (self.alpha == 0) { return; }
    __weak typeof(self) weakSelf = self;
    [self stopSeckillCountdown];
    self.hotSaleTipView.hidden = YES;
    [UIView animateWithDuration:0.33 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        weakSelf.alpha = 0;
        weakSelf.frame = CGRectMake(weakSelf.initialFrame.size.width, weakSelf.initialFrame.origin.y, weakSelf.initialFrame.size.width, weakSelf.initialFrame.size.height);;
    } completion:^(BOOL finished) {
        [weakSelf removeFromSuperview];
        weakSelf.needShow = NO;
        if (weakSelf.delegate && [weakSelf.delegate respondsToSelector:@selector(PLVCommodityPushSmallCardViewDidShow:)]) {
            [weakSelf.delegate PLVCommodityPushSmallCardViewDidShow:NO];
        }
    }];
}

- (BOOL)canEnableProductClickButton {
    if (!self.model.openPriceEnable && !([self.model.productType isEqualToString:@"finance"] || [self.model.productType isEqualToString:@"position"]) ) {
        return NO;
    }
    
    if (self.model.soldOut) {
        return NO;
    }
    
    if ([self.model.buyType isEqualToString:@"inner"]) {
        // 检查直接购买的条件
        return YES;
    } else if ([self.model.buyType isEqualToString:@"link"]) {
        // 检查外链购买的条件
        return [PLVFdUtil checkStringUseable:self.model.formattedLink];
    }

    return NO;
}

- (void)addCountdownTimer {
    self.timing = 5;
    if (self.timer) {
        [self.timer setFireDate:NSDate.distantPast];
    } else {
        self.timer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:[PLVFWeakProxy proxyWithTarget:self] selector:@selector(timerTick:) userInfo:nil repeats:YES];
        [[NSRunLoop currentRunLoop] addTimer:self.timer forMode:NSRunLoopCommonModes];
    }
}

- (void)startTipTitleLabelAnimate {
    if (_displayLink) { return; }
    
    self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(updateTipNumber)];
    self.displayLink.preferredFramesPerSecond = 30; // 每秒调用 30 次
    [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSDefaultRunLoopMode];
    
    // 记录开始时间
    self.animatStartTime = CACurrentMediaTime();
}

- (void)setTipTitleLabelContent:(NSInteger)number animated:(BOOL)animated {
    NSString *titleString = PLVLocalizedString(self.currentProductTips);
    NSString *numString = number > 9999 ? @"9999+" : [NSString stringWithFormat:@"%ld", number];
    NSString *string = [NSString stringWithFormat:@"%@x%@",titleString, numString];
    
    NSMutableAttributedString *attributedString = [[NSMutableAttributedString alloc] initWithString:string];
    NSDictionary *titleAttributes = @{NSFontAttributeName:[UIFont systemFontOfSize:12],
                                          NSForegroundColorAttributeName:[UIColor whiteColor]};
    [attributedString addAttributes:titleAttributes range:NSMakeRange(0, titleString.length)];
    [attributedString addAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:10],NSForegroundColorAttributeName:[UIColor whiteColor]} range:NSMakeRange(titleString.length, 1)];
    UIFont *numFont = [UIFont systemFontOfSize:(animated ? 16 : 14) weight:500];
    [attributedString addAttributes:@{NSFontAttributeName:numFont,NSForegroundColorAttributeName:[UIColor whiteColor]} range:NSMakeRange(titleString.length + 1, numString.length)];
    self.tipTitleLabel.attributedText = attributedString;
}

- (void)updateSeckillBannerWithModel:(PLVCommodityModel *)model {
    long long nowMs = [self currentServerAlignedTimestampMilliseconds];
    PLVCommoditySeckillActivity *activity = [model currentSeckillActivityWithCurrentTimeMilliseconds:nowMs];
    BOOL seckillInProgress = ([model currentSeckillStateWithCurrentTimeMilliseconds:nowMs] == PLVCommoditySeckillStateInProgress && activity != nil);
    if (!seckillInProgress || self.coverImageView.hidden) {
        [self stopSeckillCountdown];
        self.seckillBannerView.hidden = YES;
        return;
    }
    
    self.currentSeckillEndTime = activity.endTime;
    self.seckillBannerView.hidden = NO;
    [self updateSeckillCountdownLabel];
    [self startSeckillCountdown];
}

- (void)startSeckillCountdown {
    if (self.seckillCountdownTimer) {
        [self.seckillCountdownTimer setFireDate:NSDate.distantPast];
        return;
    }
    
    self.seckillCountdownTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:[PLVFWeakProxy proxyWithTarget:self] selector:@selector(seckillCountdownTimerTick) userInfo:nil repeats:YES];
    [[NSRunLoop currentRunLoop] addTimer:self.seckillCountdownTimer forMode:NSRunLoopCommonModes];
}

- (void)stopSeckillCountdown {
    self.currentSeckillEndTime = 0;
    if (self.seckillCountdownTimer) {
        [self.seckillCountdownTimer invalidate];
        self.seckillCountdownTimer = nil;
    }
}

- (void)seckillCountdownTimerTick {
    if (!self.model) {
        [self stopSeckillCountdown];
        return;
    }
    
    long long now = [self currentServerAlignedTimestampMilliseconds];
    if (self.currentSeckillEndTime <= now) {
        // 秒杀结束后恢复普通商品展示
        [self stopSeckillCountdown];
        [self setModel:self.model];
        return;
    }
    
    [self updateSeckillCountdownLabel];
}

- (void)updateSeckillCountdownLabel {
    long long now = [self currentServerAlignedTimestampMilliseconds];
    long long remainMs = MAX(self.currentSeckillEndTime - now, 0);
    NSInteger remainSeconds = (NSInteger)(remainMs / 1000);
    
    NSInteger days = remainSeconds / (24 * 3600);
    NSInteger hours = (remainSeconds % (24 * 3600)) / 3600;
    NSInteger minutes = (remainSeconds % 3600) / 60;
    NSInteger seconds = remainSeconds % 60;
    NSString *countdownText = nil;
    if (days > 0) {
        countdownText = [NSString stringWithFormat:@"%ld天%02ld:%02ld:%02ld", (long)days, (long)hours, (long)minutes, (long)seconds];
    } else {
        NSInteger totalHours = remainSeconds / 3600;
        countdownText = [NSString stringWithFormat:@"%02ld:%02ld:%02ld", (long)totalHours, (long)minutes, (long)seconds];
    }
    self.seckillCountdownLabel.text = countdownText;
}

- (NSString *)seckillOriginalPriceTextWithModel:(PLVCommodityModel *)model {
    if ([model.priceType.uppercaseString isEqualToString:@"CUSTOM"] &&
        [PLVFdUtil checkStringUseable:model.customPrice]) {
        return model.customPrice;
    }

    return [self originalPriceTextWithPrice:model.realPrice amountFormat:@"¥%@"];
}

- (NSString *)normalOriginalPriceTextWithModel:(PLVCommodityModel *)model {
    if ([model.originalPriceType.uppercaseString isEqualToString:@"CUSTOM"] &&
        [PLVFdUtil checkStringUseable:model.customOriginalPrice]) {
        return model.customOriginalPrice;
    }

    return [self originalPriceTextWithPrice:model.price amountFormat:@"¥%@"];
}

- (NSString *)originalPriceTextWithPrice:(NSString *)price amountFormat:(NSString *)amountFormat {
    if (![PLVFdUtil checkStringUseable:price]) {
        return nil;
    }

    NSString *trimmedPrice = [price stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (![PLVFdUtil checkStringUseable:trimmedPrice]) {
        return nil;
    }

    NSScanner *scanner = [NSScanner scannerWithString:trimmedPrice];
    double amount = 0;
    BOOL isAmount = [scanner scanDouble:&amount] && scanner.isAtEnd;
    if (!isAmount) {
        return trimmedPrice;
    }

    return amount == 0 ? nil : [NSString stringWithFormat:amountFormat, trimmedPrice];
}

- (NSAttributedString *)originalPriceAttributedText:(NSString *)originalPriceText {
    if (![PLVFdUtil checkStringUseable:originalPriceText] || [originalPriceText isEqualToString:@"0"]) {
        return nil;
    }

    return [[NSAttributedString alloc] initWithString:originalPriceText attributes:@{
        NSFontAttributeName : [UIFont fontWithName:@"PingFangSC-Regular" size:12] ?: [UIFont systemFontOfSize:12],
        NSForegroundColorAttributeName : [PLVColorUtil colorFromHexString:@"#999999"],
        NSStrikethroughStyleAttributeName : @(NSUnderlineStyleSingle),
        NSStrikethroughColorAttributeName : [PLVColorUtil colorFromHexString:@"#999999"]
    }];
}

- (BOOL)originalPriceNeedsNewLineWithPriceText:(NSString *)priceText priceFont:(UIFont *)priceFont originalPriceText:(NSString *)originalPriceText {
    if (![PLVFdUtil checkStringUseable:originalPriceText] || [originalPriceText isEqualToString:@"0"]) {
        return NO;
    }

    UIFont *originalPriceFont = [UIFont fontWithName:@"PingFangSC-Regular" size:12] ?: [UIFont systemFontOfSize:12];
    CGFloat priceTextWidth = [priceText ?: @"" sizeWithAttributes:@{NSFontAttributeName : priceFont}].width;
    CGFloat originalPriceWidth = [originalPriceText sizeWithAttributes:@{NSFontAttributeName : originalPriceFont}].width;
    return ceil(priceTextWidth + 4 + originalPriceWidth) > PLVCommodityPushCardContentWidth;
}

- (void)resetPriceLabels {
    self.originalPriceLabel.hidden = YES;
    self.originalPriceLabel.attributedText = nil;
    self.originalPriceOnNewLine = NO;
    self.productDescLabel.numberOfLines = 1;
    self.productDescLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    self.productDescLabel.adjustsFontSizeToFitWidth = YES;
    self.productDescLabel.minimumScaleFactor = 0.7;
    self.productDescLabel.font = [UIFont fontWithName:@"PingFangSC-Regular" size:12] ?: [UIFont systemFontOfSize:12];
    self.productDescLabel.attributedText = nil;
}

- (void)applyPriceText:(NSString *)priceText priceFont:(UIFont *)priceFont originalPriceText:(NSString *)originalPriceText {
    [self resetPriceLabels];
    self.productDescLabel.font = priceFont;
    self.productDescLabel.text = priceText;
    self.originalPriceLabel.attributedText = [self originalPriceAttributedText:originalPriceText];
    self.originalPriceLabel.hidden = (self.originalPriceLabel.attributedText.length == 0);
    self.originalPriceOnNewLine = !self.originalPriceLabel.hidden && [self originalPriceNeedsNewLineWithPriceText:priceText priceFont:priceFont originalPriceText:originalPriceText];
}

- (void)applyNormalPriceText:(NSString *)priceText originalPriceText:(NSString *)originalPriceText {
    UIFont *priceFont = [UIFont fontWithName:@"PingFangSC-Regular" size:12] ?: [UIFont systemFontOfSize:12];
    [self applyPriceText:priceText priceFont:priceFont originalPriceText:originalPriceText];
}

- (void)applySeckillPriceText:(NSString *)displayPriceText originalPriceText:(NSString *)originalPriceText {
    UIFont *priceFont = [UIFont fontWithName:@"PingFangSC-Medium" size:14] ?: [UIFont boldSystemFontOfSize:14];
    [self applyPriceText:displayPriceText priceFont:priceFont originalPriceText:originalPriceText];
}

- (long long)currentServerAlignedTimestampMilliseconds {
    long long localNow = (long long)llround([[NSDate date] timeIntervalSince1970] * 1000);
    long long offset = [PLVRoomDataManager sharedManager].roomData.serverTimeOffsetMs;
    return localNow + offset;
}

- (void)updateExplainStatusButtonTitleAndVisibility {
    if (!self.model) {
        self.explainStatusButton.hidden = YES;
        self.showIdLabel.hidden = NO;
        return;
    }
    NSString *status = self.model.explainStatus;
    NSString *title = nil;
    if ([PLVFdUtil checkStringUseable:status]) {
        if ([status isEqualToString:@"explained"]) {
            title = PLVLocalizedString(@"看讲解");
        } else if ([status isEqualToString:@"explaining"]) {
            title = PLVLocalizedString(@"讲解中");
        }
    }
    if (![PLVFdUtil checkStringUseable:title]) {
        // status 为空时，开关关闭则回退显示商品序号
        if (!self.productExplainSwitchEnabled) {
            self.explainStatusButton.hidden = YES;
            self.showIdLabel.hidden = NO;
            return;
        }
        title = PLVLocalizedString(@"待讲解");
    }
    [self.explainStatusButton setTitle:title forState:UIControlStateNormal];
    self.explainStatusButton.hidden = NO;
    // 互斥：显示按钮时隐藏商品序号
    self.showIdLabel.hidden = !self.explainStatusButton.hidden ? YES : NO;
}

- (void)updateExplainStatusButtonAppearanceAndLayout {
    CGFloat originY = self.coverImageView.hidden ? 4 : 2; // 与 showIdLabel 一致
    // 字体与高度
    self.explainStatusButton.titleLabel.font = [UIFont fontWithName:@"D-DIN-PRO" size:12] ?: [UIFont systemFontOfSize:12];
    [self.explainStatusButton sizeToFit];
    CGFloat textWidth = CGRectGetWidth(self.explainStatusButton.bounds);
    CGFloat buttonWidth = textWidth + 8; // 与 showIdLabel 一致留白
    self.explainStatusButton.frame = CGRectMake(2, originY, buttonWidth, 19);
    // 背景与圆角：有图半透明黑底+2px 圆角；无图透明背景
    BOOL hasImage = !self.coverImageView.hidden;
    if (hasImage) {
        self.explainStatusButton.backgroundColor = [PLVColorUtil colorFromHexString:@"#000000" alpha:0.4];
        self.explainStatusButton.layer.cornerRadius = 2.0;
        [self.explainStatusButton setTitleColor:[PLVColorUtil colorFromHexString:@"#FFFFFF"] forState:UIControlStateNormal];
    } else {
        self.explainStatusButton.backgroundColor = [UIColor clearColor];
        self.explainStatusButton.layer.cornerRadius = 0;
        [self.explainStatusButton setTitleColor:[PLVColorUtil colorFromHexString:@"#3D3D3D"] forState:UIControlStateNormal];
    }
    self.explainStatusButton.layer.masksToBounds = YES;
}

- (void)destroy {
    if (self.timer) {
        [self.timer invalidate];
        self.timer = nil;
    }
    [self stopSeckillCountdown];
    
    if (_displayLink) {
        [self.displayLink invalidate];
        self.displayLink = nil;
    }
}


#pragma mark Getter or Setter

- (UIView *)backgroundView {
    if (!_backgroundView) {
        _backgroundView = [[UIView alloc] init];
        _backgroundView.backgroundColor = [PLVColorUtil colorFromHexString:@"#FF5252"];
        _backgroundView.layer.cornerRadius = 3;
        _backgroundView.layer.masksToBounds = YES;
    }
    return _backgroundView;
}

- (UIView *)descBackgroundView {
    if (!_descBackgroundView) {
        _descBackgroundView = [[UIView alloc] init];
        _descBackgroundView.backgroundColor = [PLVColorUtil colorFromHexString:@"#FFFFFF"];
        _descBackgroundView.layer.cornerRadius = 3;
        _descBackgroundView.layer.masksToBounds = YES;
    }
    return _descBackgroundView;
}

- (UIImageView *)descImageView {
    if (!_descImageView) {
        _descImageView = [[UIImageView alloc] init];
        _descImageView.image = [self imageForCommodityResource:@"plv_commodity_desc_icon"];
    }
    return _descImageView;
}

- (UILabel *)nameLabel {
    if (!_nameLabel) {
        _nameLabel = [[UILabel alloc] init];
        _nameLabel.textColor = [PLVColorUtil colorFromHexString:@"#3D3D3D"];
        _nameLabel.font = [UIFont fontWithName:@"PingFangSC-Regular" size:12];
        _nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _nameLabel.numberOfLines = 1;
    }
    return _nameLabel;
}

- (UILabel *)productDescLabel {
    if (!_productDescLabel) {
        _productDescLabel = [[UILabel alloc] init];
        _productDescLabel.textColor = [PLVColorUtil colorFromHexString:@"#FF5252"];
        _productDescLabel.font = [UIFont fontWithName:@"PingFangSC-Regular" size:12];
        _productDescLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _productDescLabel.numberOfLines = 1;
    }
    return _productDescLabel;
}

- (UILabel *)originalPriceLabel {
    if (!_originalPriceLabel) {
        _originalPriceLabel = [[UILabel alloc] init];
        _originalPriceLabel.hidden = YES;
        _originalPriceLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _originalPriceLabel.numberOfLines = 1;
        _originalPriceLabel.adjustsFontSizeToFitWidth = YES;
        _originalPriceLabel.minimumScaleFactor = 0.8;
    }
    return _originalPriceLabel;
}

- (UIImageView *)coverImageView {
    if (!_coverImageView) {
        _coverImageView = [[UIImageView alloc] init];
        _coverImageView.layer.cornerRadius = 2.0;
        _coverImageView.layer.masksToBounds = YES;
    }
    return _coverImageView;
}

- (UILabel *)showIdLabel {
    if (!_showIdLabel) {
        _showIdLabel = [[UILabel alloc] init];
        _showIdLabel.textColor = [PLVColorUtil colorFromHexString:@"#FFFFFF"];
        _showIdLabel.font = [UIFont fontWithName:@"D-DIN-PRO" size:12];
        _showIdLabel.textAlignment = NSTextAlignmentCenter;
    }
    return _showIdLabel;
}

- (UIButton *)closeButton {
    if (!_closeButton) {
        _closeButton = [[UIButton alloc] init];
        [_closeButton setImage:[self imageForCommodityResource:@"plv_commodity_webview_close_btn"] forState:UIControlStateNormal];
        [_closeButton addTarget:self action:@selector(closeButtonAction) forControlEvents:UIControlEventTouchUpInside];
    }
    return _closeButton;
}


- (UIButton *)jumpTextButton {
    if (!_jumpTextButton) {
        _jumpTextButton = [UIButton buttonWithType:UIButtonTypeCustom];
        _jumpTextButton.backgroundColor = [PLVColorUtil colorFromHexString:@"#FF5252"];
        _jumpTextButton.titleLabel.font = [UIFont systemFontOfSize:12];
        _jumpTextButton.layer.cornerRadius = 2;
        [_jumpTextButton setTitle:PLVLocalizedString(@"去购买") forState:UIControlStateNormal];
        [_jumpTextButton addTarget:self action:@selector(jumpButtonAction) forControlEvents:UIControlEventTouchUpInside];
    }
    return _jumpTextButton;
}

- (UILabel *)tagLabel {
    if (!_tagLabel) {
        _tagLabel = [[UILabel alloc] init];
        _tagLabel.font = [UIFont fontWithName:@"PingFangSC-Medium" size:10];
        _tagLabel.layer.cornerRadius = 1.0;
        _tagLabel.textAlignment = NSTextAlignmentCenter;
    }
    return _tagLabel;
}

- (UIView *)hotSaleTipView {
    if (!_hotSaleTipView) {
        _hotSaleTipView = [[UIView alloc] init];
        _hotSaleTipView.layer.masksToBounds = YES;
        _hotSaleTipView.layer.cornerRadius = 12;
        _hotSaleTipView.hidden = YES;
    }
    return _hotSaleTipView;
}

- (UIImageView *)tipImageView {
    if (!_tipImageView) {
        _tipImageView = [[UIImageView alloc] init];
        _tipImageView.image = [self imageForCommodityResource:@"plv_commodity_hotsale_icon"];
    }
    return _tipImageView;
}

- (UILabel *)tipTitleLabel {
    if (!_tipTitleLabel) {
        _tipTitleLabel = [[UILabel alloc] init];
        _tipTitleLabel.lineBreakMode = NSLineBreakByClipping;
    }
    return _tipTitleLabel;
}

- (UIView *)seckillBannerView {
    if (!_seckillBannerView) {
        _seckillBannerView = [[UIView alloc] init];
        _seckillBannerView.backgroundColor = [PLVColorUtil colorFromHexString:@"#FF4B4B"];
        _seckillBannerView.hidden = YES;
    }
    return _seckillBannerView;
}

- (UIImageView *)seckillIconImageView {
    if (!_seckillIconImageView) {
        _seckillIconImageView = [[UIImageView alloc] init];
        _seckillIconImageView.contentMode = UIViewContentModeScaleAspectFit;
        _seckillIconImageView.image = [self imageForCommodityResource:@"plv_commodity_seckill_icon"];
    }
    return _seckillIconImageView;
}

- (UILabel *)seckillCountdownLabel {
    if (!_seckillCountdownLabel) {
        _seckillCountdownLabel = [[UILabel alloc] init];
        _seckillCountdownLabel.font = [UIFont boldSystemFontOfSize:11];
        _seckillCountdownLabel.textColor = [PLVColorUtil colorFromHexString:@"#FFFFFF"];
        _seckillCountdownLabel.textAlignment = NSTextAlignmentLeft;
        _seckillCountdownLabel.adjustsFontSizeToFitWidth = YES;
        _seckillCountdownLabel.minimumScaleFactor = 0.6;
        _seckillCountdownLabel.numberOfLines = 1;
        _seckillCountdownLabel.lineBreakMode = NSLineBreakByClipping;
    }
    return _seckillCountdownLabel;
}

- (CAGradientLayer *)tipShadowLayer{
    if (!_tipShadowLayer) {
        _tipShadowLayer = [CAGradientLayer layer];
        _tipShadowLayer.startPoint = CGPointMake(0, 0);
        _tipShadowLayer.endPoint = CGPointMake(1, 0);
        _tipShadowLayer.colors = @[(__bridge id)[PLVColorUtil colorFromHexString:@"#FFAF0F" alpha:1.0f].CGColor, (__bridge id)[PLVColorUtil colorFromHexString:@"#FFAF0F" alpha:0.8f].CGColor, (__bridge id)[PLVColorUtil colorFromHexString:@"#FFAF0F" alpha:0.0f].CGColor];
        _tipShadowLayer.locations = @[@(0), @(0.7), @(1.0f)];
    }
    return _tipShadowLayer;
}

- (UIButton *)explainStatusButton {
    if (!_explainStatusButton) {
        _explainStatusButton = [UIButton buttonWithType:UIButtonTypeCustom];
        [_explainStatusButton setTitleColor:[PLVColorUtil colorFromHexString:@"#FFFFFF"] forState:UIControlStateNormal];
        _explainStatusButton.contentEdgeInsets = UIEdgeInsetsMake(0, 4, 0, 4);
        [_explainStatusButton addTarget:self action:@selector(explainStatusButtonAction) forControlEvents:UIControlEventTouchUpInside];
        _explainStatusButton.hidden = YES;
    }
    return _explainStatusButton;
}

- (BOOL)productHotEffectEnabled {
    return  [PLVRoomDataManager sharedManager].roomData.menuInfo.productHotEffectEnabled;
}

- (BOOL)productExplainSwitchEnabled {
    // 商品讲解入口开关以后台配置为准，避免本地默认值导致错误展示“待讲解”
    return [PLVRoomDataManager sharedManager].roomData.menuInfo.productExplainEnabled;
}

- (UIView *)gestureView {
    if (!_gestureView) {
        _gestureView = [[UIView alloc] init];
        _gestureView.backgroundColor = [UIColor clearColor];
        _gestureView.userInteractionEnabled = YES;
        
        // 添加单击手势
        UITapGestureRecognizer *tapGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(gestureViewTapped:)];
        tapGesture.numberOfTapsRequired = 1;
        tapGesture.numberOfTouchesRequired = 1;
        [_gestureView addGestureRecognizer:tapGesture];
    }
    return _gestureView;
}

- (void)setModel:(PLVCommodityModel *)model {
    _model = model;
    if (!model) {
        return;
    }
    
    self.needShow = YES;
    self.clickTimes = 0;
    self.unincreaseTimes = 0;
    self.hotSaleTipView.hidden = YES;
    self.clickProductId = model.productId;
    [self stopSeckillCountdown];
    self.seckillBannerView.hidden = YES;
    [self resetPriceLabels];
    self.productDescLabel.text = model.productDesc;
    BOOL seckillInProgress = NO;

    // 实际价格显示逻辑
    NSString *realPriceStr;
    if ([model.productType isEqualToString:@"finance"]) { // 金融产品
        realPriceStr = [NSString stringWithFormat:@"%@", model.yield];
        self.currentProductTips = self.financeProductTips;
        self.tipImageView.image = [self imageForCommodityResource:@"plv_commodity_shopping_icon"];
        NSString *jumpBtnTitle = [PLVFdUtil checkStringUseable:model.btnShow] ? model.btnShow : PLVLocalizedString(@"立即了解");
        [self.jumpTextButton setTitle:jumpBtnTitle forState:UIControlStateNormal];
        self.productDescLabel.text = realPriceStr;
    } else if ([model.productType isEqualToString:@"position"]) { // 职位产品
        if ([PLVFdUtil checkDictionaryUseable:model.params]) {
            realPriceStr = PLV_SafeStringForDictKey(model.params, @"treatment");
        }
        NSString *jumpBtnTitle = [PLVFdUtil checkStringUseable:model.btnShow] ? model.btnShow : PLVLocalizedString(@"立即了解");
        [self.jumpTextButton setTitle:jumpBtnTitle forState:UIControlStateNormal];
        self.productDescLabel.text = realPriceStr;
        self.currentProductTips = self.jobProductTips;
        self.tipImageView.image = [self imageForCommodityResource:@"plv_commodity_delivering_icon"];
    } else { // 普通产品
        long long nowMs = [self currentServerAlignedTimestampMilliseconds];
        PLVCommoditySeckillActivity *seckillActivity = [model currentSeckillActivityWithCurrentTimeMilliseconds:nowMs];
        seckillInProgress = ([model currentSeckillStateWithCurrentTimeMilliseconds:nowMs] == PLVCommoditySeckillStateInProgress && seckillActivity != nil);
        NSString *displayPrice = seckillInProgress ? seckillActivity.seckillPrice : model.realPrice;
        realPriceStr = [NSString stringWithFormat:@"¥%@", displayPrice];
        if (!model.openPriceEnable) {
            // 使用富文本显示 "¥ ?? 待开价"
            NSMutableAttributedString *priceAttributedText = [[NSMutableAttributedString alloc] init];
            
            // "¥ ??" 部分 - 主价格样式
            NSString *priceSymbolText = @"¥ ??";
            NSDictionary *priceAttributes = @{
                NSFontAttributeName:  [UIFont fontWithName:@"PingFangSC-Medium" size:16],
                NSForegroundColorAttributeName:[PLVColorUtil colorFromHexString:@"#FF5252"]
            };
            NSAttributedString *priceSymbolAttr = [[NSAttributedString alloc] initWithString:priceSymbolText attributes:priceAttributes];
            [priceAttributedText appendAttributedString:priceSymbolAttr];
            
            NSAttributedString *spaceAttr = [[NSAttributedString alloc] initWithString:@" " attributes:nil];
            [priceAttributedText appendAttributedString:spaceAttr];
            
            NSString *waitPriceText = PLVLocalizedString(@"待开价");
            NSDictionary *waitPriceAttributes = @{
                NSFontAttributeName:  [UIFont fontWithName:@"PingFangSC-Regular" size:12],
                NSForegroundColorAttributeName: [PLVColorUtil colorFromHexString:@"#999999"]
            };
            NSAttributedString *waitPriceAttr = [[NSAttributedString alloc] initWithString:waitPriceText attributes:waitPriceAttributes];
            [priceAttributedText appendAttributedString:waitPriceAttr];
            
            self.productDescLabel.attributedText = priceAttributedText;
        } else if ([model.priceType isEqualToString:@"CUSTOM"] && !seckillInProgress) {
            realPriceStr = model.customPrice;
            self.productDescLabel.text = realPriceStr;
        } else if (!seckillInProgress && [model.realPrice isEqualToString:@"0"]) {
            realPriceStr = PLVLocalizedString(@"免费");
        }
        
        self.currentProductTips = self.normalProductTips;
        if (model.openPriceEnable) {
            if (seckillInProgress) {
                NSString *displayPriceText = [seckillActivity displaySeckillPriceText];
                NSString *originalPriceText = [self seckillOriginalPriceTextWithModel:model];
                [self applySeckillPriceText:displayPriceText originalPriceText:originalPriceText];
            } else {
                NSString *originalPriceText = [self normalOriginalPriceTextWithModel:model];
                [self applyNormalPriceText:realPriceStr originalPriceText:originalPriceText];
            }
        }
        
        self.tipImageView.image = [self imageForCommodityResource:@"plv_commodity_hotsale_icon"];
        NSString *jumpBtnTitle = [PLVFdUtil checkStringUseable:model.btnShow] ? model.btnShow : PLVLocalizedString(@"去购买");
        [self.jumpTextButton setTitle:jumpBtnTitle forState:UIControlStateNormal];
    }
    
    // 封面地址
    NSURL *coverUrl = nil;
    if ([model.cover hasPrefix:@"http"]) {
        coverUrl = [NSURL URLWithString:model.cover];
    } else if (model.cover) {
        coverUrl = [NSURL URLWithString:[@"https:" stringByAppendingString:model.cover]];
    }
    self.coverImageView.hidden = ![PLVFdUtil checkStringUseable:model.cover];
    
    self.nameLabel.text = model.name;
    self.showIdLabel.text = [NSString stringWithFormat:@"%ld",model.showId];
    self.showIdLabel.backgroundColor = self.coverImageView.hidden ? [UIColor clearColor] : [PLVColorUtil colorFromHexString:@"#000000" alpha:0.6];
    
    self.tagLabel.hidden = YES;
    NSArray *featureArray = self.model.featureArray;
    if (!seckillInProgress && [PLVFdUtil checkArrayUseable:featureArray]) {
        NSString *feature = featureArray[0];
        if ([PLVFdUtil checkStringUseable:feature]) {
            self.tagLabel.hidden = NO;
            self.tagLabel.text = feature;
        }
        
        if (self.coverImageView.hidden) {
            self.tagLabel.backgroundColor = [UIColor clearColor];
            self.tagLabel.textColor = [PLVColorUtil colorFromHexString:@"#FF5252"];
            self.tagLabel.layer.borderColor = [PLVColorUtil colorFromHexString:@"#FF5252" alpha:0.6].CGColor;
            self.tagLabel.layer.borderWidth = 0.5;
        } else {
            self.tagLabel.backgroundColor = [PLVColorUtil colorFromHexString:@"#FF5252"];
            self.tagLabel.textColor = [PLVColorUtil colorFromHexString:@"#FFFFFF"];
            self.tagLabel.layer.borderColor = [PLVColorUtil colorFromHexString:@"#FF5252" alpha:0.6].CGColor;
            self.tagLabel.layer.borderWidth = 0;
        }
    }
    self.coverImageView.image = nil;
    [PLVFdUtil setImageWithURL:coverUrl inImageView:self.coverImageView completed:^(UIImage *image, NSError *error, NSURL *imageURL) {
        if (error) {
            PLV_LOG_DEBUG(PLVConsoleLogModuleTypeInteract, @"-setCellModel:图片加载失败，%@",imageURL);
        }
    }];
    
    self.jumpTextButton.enabled = [self canEnableProductClickButton];
    self.jumpTextButton.backgroundColor = [self canEnableProductClickButton] ? [PLVColorUtil colorFromHexString:@"#FF5252"] : [PLVColorUtil colorFromHexString:@"#FAA9AA"];
    [self updateSeckillBannerWithModel:model];
    
    // 更新讲解状态按钮标题与显示
    [self updateExplainStatusButtonTitleAndVisibility];
    if (self.superview) {
        CGFloat preferredHeight = [self preferredContentHeightWithBaseHeight:CGRectGetHeight(self.frame)];
        if (preferredHeight != CGRectGetHeight(self.frame)) {
            CGRect frame = self.frame;
            frame.origin.y -= preferredHeight - CGRectGetHeight(frame);
            frame.size.height = preferredHeight;
            self.frame = frame;
            self.initialFrame = frame;
        }
    }
    
    // 更新热度标签
    [self setTipTitleLabelContent:self.clickTimes animated:NO];
    plv_dispatch_main_async_safe(^{
        [self setNeedsLayout];
        [self layoutIfNeeded];
    })
}


- (CGFloat)visibleMinY {
    if (!self.hotSaleTipView.hidden) {
        return self.hotSaleTipView.frame.origin.y;
    }
    return self.backgroundView.frame.origin.y;
}

#pragma mark - Utils

- (UIImage *)imageForCommodityResource:(NSString *)imageName {
    NSBundle *bundle = [NSBundle bundleForClass:[self class]];
    NSBundle *resourceBundle = [NSBundle bundleWithPath:[bundle pathForResource:@"PLVCommodity" ofType:@"bundle"]];
    return [UIImage imageNamed:imageName inBundle:resourceBundle compatibleWithTraitCollection:nil];
}

#pragma mark - Action

- (void)closeButtonAction {
    [self hide];
}

- (void)jumpButtonAction {
    if (![self canEnableProductClickButton]) {
        return;
    }
    
    if ([self.model.productType isEqualToString:@"position"]) {
        NSDictionary *data = [self.model plv_modelToJSONObject];
        if ([PLVFdUtil checkDictionaryUseable:data]) {
            if (self.delegate && [self.delegate respondsToSelector:@selector(PLVCommodityPushSmallCardViewDidShowJobDetail:)]) {
                [self.delegate PLVCommodityPushSmallCardViewDidShowJobDetail:data];
            }
        }
    } else {
        if (self.delegate && [self.delegate respondsToSelector:@selector(PLVCommodityPushSmallCardViewDidClickCommodityDetail:)]) {
            [self.delegate PLVCommodityPushSmallCardViewDidClickCommodityDetail:self.model];
        }
    }
    [self reportSmallCardClickTrackEvent];
}

- (void)gestureViewTapped:(UITapGestureRecognizer *)gesture {
    // 获取点击位置（相对于backgroundView）
    CGPoint tapPoint = [gesture locationInView:self.backgroundView];
    
    // 将点击位置转换为相对于descBackgroundView的坐标
    CGPoint descTapPoint = [self.backgroundView convertPoint:tapPoint toView:self.descBackgroundView];
    
    // 检查是否点击在购买按钮区域
    if (CGRectContainsPoint(self.jumpTextButton.frame, descTapPoint) ||  [PLVRoomDataManager sharedManager].roomData.menuInfo.outLinkProductRedirectEnabled) {
        // 触发购买按钮点击
        [self jumpButtonAction];
        return;
    }
    
    if ([self.model.productType isEqualToString:@"position"]) {
        NSDictionary *data = [self.model plv_modelToJSONObject];
        if ([PLVFdUtil checkDictionaryUseable:data]) {
            if (self.delegate && [self.delegate respondsToSelector:@selector(PLVCommodityPushSmallCardViewDidShowJobDetail:)]) {
                [self.delegate PLVCommodityPushSmallCardViewDidShowJobDetail:data];
            }
        }
    } else {
        if (self.delegate && [self.delegate respondsToSelector:@selector(PLVCommodityPushSmallCardViewDidClickCommodityDetailPopup:)]) {
            [self.delegate PLVCommodityPushSmallCardViewDidClickCommodityDetailPopup:self.model];
        }
    }
}

- (void)explainStatusButtonAction {
    if (![PLVFdUtil checkStringUseable:self.model.explainStatus] || ![self.model.explainStatus isEqualToString:@"explained"]) {
        return;
    }
    if (self.delegate && [self.delegate respondsToSelector:@selector(PLVCommodityPushSmallCardViewDidClickExplained:)]) {
        [self.delegate PLVCommodityPushSmallCardViewDidClickExplained:self.model];
    }
}

- (void)timerTick:(NSTimer *)timer {
    if (0 >= self.timing --) {
        [timer setFireDate:NSDate.distantFuture];
        [self hide];
    }
}

- (void)updateTipNumber {
    CFTimeInterval elapsedTime = CACurrentMediaTime() - self.animatStartTime;
    if (elapsedTime > 0.2) {
        // 确保在0.2秒后停止
        elapsedTime = 0.2;
        [self.displayLink invalidate];
        self.displayLink = nil;
    }
    
    // 根据经过的时间计算当前数字
    NSInteger num = (NSInteger)(elapsedTime / 0.2 * (self.clickTimes - self.unincreaseTimes));
    num += self.unincreaseTimes;
    if (num >= self.clickTimes) {
        self.unincreaseTimes = num;
    }
    [self setTipTitleLabelContent:num animated:(num < self.clickTimes)];
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    for (NSInteger i = self.subviews.count - 1; i >= 0; i--) {
        UIView *childView = self.subviews[i];
        CGPoint childPoint = [self convertPoint:point toView:childView];
        UIView *fitView = [childView hitTest:childPoint withEvent:event];
        if (fitView) { // 寻找到响应事件的子控件
            return fitView;
        }
    }
    return nil;
}

@end
