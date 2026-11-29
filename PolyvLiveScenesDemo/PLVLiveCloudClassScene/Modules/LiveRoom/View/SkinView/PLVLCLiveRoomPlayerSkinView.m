//
//  PLVLCLiveRoomPlayerSkinView.m
//  PLVLiveScenesDemo
//
//  Created by Lincal on 2020/10/6.
//  Copyright © 2020 PLV. All rights reserved.
//

#import "PLVLCLiveRoomPlayerSkinView.h"

#import "PLVLCUtils.h"
#import "PLVMultiLanguageManager.h"
#import "PLVLCLiveRoomLandscapeInputView.h"
#import "PLVCommodityPushSmallCardView.h"
#import "PLVRoomDataManager.h"
#import "PLVChatModel.h"

#import <PLVFoundationSDK/PLVFoundationSDK.h>

@interface PLVLCLiveRoomPlayerSkinView () <PLVLCLiveRoomLandscapeInputViewDelegate>

#pragma mark UI
@property (nonatomic, strong) UIButton * bulletinButton;
@property (nonatomic, strong) UIButton * danmuButton;
@property (nonatomic, strong) UIButton * danmuSettingButton;
@property (nonatomic, strong) UILabel * guideChatLabel;
@property (nonatomic, strong) UIView * likeButtonBackgroudView;
@property (nonatomic, strong) UIView * redpackBackgroudView;
@property (nonatomic, strong) UIView * cardPushBackgroudView;
@property (nonatomic, strong) UIView * lotteryWidgetView;
@property (nonatomic, strong) UIButton *rewardButton;
@property (nonatomic, strong) UIButton *commodityButton;
@property (nonatomic, strong) UIButton *linkMicFullscreenButton;
@property (nonatomic, strong) PLVLCLiveRoomLandscapeInputView * landscapeInputView;
@property (nonatomic, strong) UIButton *onlineListButton;
@property (nonatomic, strong) UIView * welfareLotteryWidgetView;
@property (nonatomic, strong) UIView * luckyBagWidgetView;

#pragma mark Data
@property (nonatomic, assign) CGRect linkMicAreaViewFrame;
@property (nonatomic, assign) BOOL linkMicAreaViewShow;
@property (nonatomic, assign) BOOL linkMicAreaToggleButtonShow;

@end

@implementation PLVLCLiveRoomPlayerSkinView

@synthesize skinViewLiveStatus = _skinViewLiveStatus;

@synthesize titleLabel = _titleLabel;
@synthesize playTimesLabel = _playTimesLabel;

#pragma mark - [ Life Period ]
- (void)dealloc{
    PLV_LOG_INFO(PLVConsoleLogModuleTypePlayer,@"%s",__FUNCTION__);
}

- (void)layoutSubviews{
    [self layoutPlaybackSeekButtons];
    BOOL fullScreen = [UIScreen mainScreen].bounds.size.width > [UIScreen mainScreen].bounds.size.height;

    CGFloat viewWidth = CGRectGetWidth(self.bounds);
    CGFloat viewHeight = CGRectGetHeight(self.bounds);
    
    CGFloat leftSafePadding;
    CGFloat rightSafePadding = 0;
    if (@available(iOS 11.0, *)) {
        leftSafePadding = self.safeAreaInsets.left;
        rightSafePadding = self.safeAreaInsets.right;
    } else {
        leftSafePadding = 20;
    }
    leftSafePadding += 0;
            
    if (!fullScreen) {
        self.hidden = YES;
    }else{
        self.hidden = NO;
        [self controlsSwitchShowStatusWithAnimation:YES];
        BOOL isPad = [[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad;
        // 顶部UI
        CGFloat topShadowLayerHeight = 90.0;
        self.topShadowLayer.frame = CGRectMake(0, 0, viewWidth, topShadowLayerHeight);
        
        CGSize backButtonSize = CGSizeMake(40.0, 20.0f);
        CGFloat countdownTimeViewHeight = 32.0;
        CGFloat topPadding = isPad ? 30.0 : 16.0;

        if (![PLVFdUtil isiPhoneXSeries]) {
            leftSafePadding = 6;
            rightSafePadding = 6;
        }
        if (isPad) {
            leftSafePadding = 20;
            rightSafePadding = 20;
        }
        
        self.backButton.frame = CGRectMake(leftSafePadding, topPadding - 10, backButtonSize.width, 40);
        
        self.countdownTimeView.frame = CGRectMake(0, topPadding - (countdownTimeViewHeight - backButtonSize.height) / 2.0f,
                                                  viewWidth, countdownTimeViewHeight);
           
        CGSize titleLabelFitSize = [self.titleLabel sizeThatFits:CGSizeMake(200, 22)];
        self.titleLabel.frame = CGRectMake(CGRectGetMaxX(self.backButton.frame), topPadding, titleLabelFitSize.width, backButtonSize.height);
        
        self.moreButton.frame = CGRectMake(viewWidth - rightSafePadding - backButtonSize.width, topPadding, backButtonSize.width, backButtonSize.height);
        
        [self refreshBulletinButtonFrame];
        [self refreshPictureInPictureButtonFrame];
        [self refreshCastButtonFrame];
        [self refreshOnlineListButtonFrame];
        
        [self refreshTitleLabelFrameInSmallScreen];
        [self refreshPlayTimesLabelFrame];
        [self refreshProgressViewFrame];

        // 底部UI
        CGFloat bottomShadowLayerHeight = 90.0;
        self.bottomShadowLayer.frame = CGRectMake(0, viewHeight - bottomShadowLayerHeight, viewWidth, bottomShadowLayerHeight);

        CGFloat bottomPadding = 28.0;
        self.playButton.frame = CGRectMake(leftSafePadding, viewHeight - bottomPadding - backButtonSize.height, backButtonSize.width, backButtonSize.height);
        
        [self refreshRefreshButtonFrame];
        [self refreshFloatViewShowButtonFrame];
        [self refreshLinkMicAreaToggleButtonFrame];
        [self refreshDanmuButtonFrame];
        [self refreshGuideChatLabelFrame];
        [self refreshBottomButtonsFrame];
        
        // 精彩看点按钮布局 - 只在回放场景显示，位于右侧，底部工具栏上方
        if (self.skinViewType >= PLVLCBasePlayerSkinViewType_AlonePlayback) {
            [self refreshKeyMomentsButtonFrame];
        }
        
        CGFloat timeLabelWidth = [self getLabelTextWidth:self.currentTimeLabel];
        self.currentTimeLabel.frame = CGRectMake(CGRectGetMinX(self.playButton.frame), CGRectGetMinY(self.playButton.frame) - 14 - backButtonSize.height, timeLabelWidth, backButtonSize.height);
        
        self.diagonalsLabel.frame = CGRectMake(CGRectGetMaxX(self.currentTimeLabel.frame), CGRectGetMinY(self.currentTimeLabel.frame), 5, backButtonSize.height);
        
        timeLabelWidth = [self getLabelTextWidth:self.durationLabel];
        self.durationLabel.frame = CGRectMake(CGRectGetMaxX(self.diagonalsLabel.frame), CGRectGetMinY(self.currentTimeLabel.frame), timeLabelWidth, backButtonSize.height);
        
        CGFloat progressSliderOriginX = CGRectGetMaxX(self.durationLabel.frame) + 16;
        CGFloat progressSliderWidth = viewWidth - rightSafePadding - 10 - progressSliderOriginX;
        self.progressSlider.frame = CGRectMake(progressSliderOriginX, CGRectGetMinY(self.currentTimeLabel.frame), progressSliderWidth, 21);
        
        // 其他UI
        self.landscapeInputView.frame = self.bounds;
        
        // PPT翻页视图
        CGFloat documentToolViewWidht = self.documentToolView.viewWidth;
        CGFloat documentToolHeight = 36;
        CGFloat documentToolPadding = 12;
        self.documentToolView.frame = CGRectMake((viewWidth - documentToolViewWidht) / 2, CGRectGetMinY(self.guideChatLabel.frame) - documentToolHeight - documentToolPadding, documentToolViewWidht , documentToolHeight);
        // 自动隐藏皮肤
        [self autoHideSkinView];
    }
}

#pragma mark - [ Public Methods ]
- (void)hiddenLiveRoomPlayerSkinView:(BOOL)isHidden {
    if (isHidden) {
        self.needShowSkin = self.skinShow;
    }
    [self controlsSwitchShowStatusWithAnimation:!isHidden];
}

- (void)displayLikeButtonView:(UIView *)likeButtonView{
    if (likeButtonView && [likeButtonView isKindOfClass:UIView.class]) {
        [self.likeButtonBackgroudView addSubview:likeButtonView];
        likeButtonView.frame = self.likeButtonBackgroudView.bounds;
        likeButtonView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }else{
        PLV_LOG_ERROR(PLVConsoleLogModuleTypePlayer,@"PLVLCLiveRoomPlayerSkinView - displayLikeButtonView failed, view illegal %@",likeButtonView);
    }
}

- (void)displayRedpackButtonView:(UIView *)redpackButtonView {
    if (redpackButtonView && [redpackButtonView isKindOfClass:UIView.class]) {
        [self.redpackBackgroudView addSubview:redpackButtonView];
        redpackButtonView.frame = self.redpackBackgroudView.bounds;
        redpackButtonView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }else{
        PLV_LOG_ERROR(PLVConsoleLogModuleTypePlayer,@"PLVLCLiveRoomPlayerSkinView - displayCardPushButtonView failed, view illegal %@", redpackButtonView);
    }
}

- (void)displayCardPushButtonView:(UIView *)cardPushButtonView {
    if (cardPushButtonView && [cardPushButtonView isKindOfClass:UIView.class]) {
        [self.cardPushBackgroudView addSubview:cardPushButtonView];
        cardPushButtonView.frame = self.cardPushBackgroudView.bounds;
        cardPushButtonView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }else{
        PLV_LOG_ERROR(PLVConsoleLogModuleTypePlayer,@"PLVLCLiveRoomPlayerSkinView - displayCardPushButtonView failed, view illegal %@", cardPushButtonView);
    }
}

- (void)displayLotteryWidgetView:(UIView *)lotteryWidgetView {
    if (lotteryWidgetView && [lotteryWidgetView isKindOfClass:UIView.class]) {
        [self.lotteryWidgetView addSubview:lotteryWidgetView];
        lotteryWidgetView.frame = self.lotteryWidgetView.bounds;
        lotteryWidgetView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }else{
        NSLog(@"PLVLCLiveRoomPlayerSkinView - displayLotteryWidgetView failed, view illegal %@", lotteryWidgetView);
    }
}

- (void)displayWelfareLotteryWidgetView:(UIView *)welfareLotteryWidgetView {
    if (welfareLotteryWidgetView && [welfareLotteryWidgetView isKindOfClass:UIView.class]) {
        [self.welfareLotteryWidgetView addSubview:welfareLotteryWidgetView];
        welfareLotteryWidgetView.frame = self.welfareLotteryWidgetView.bounds;
        welfareLotteryWidgetView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }else{
        NSLog(@"PLVLCLiveRoomPlayerSkinView - displayWelfareLotteryWidgetView failed, view illegal %@", welfareLotteryWidgetView);
    }
}

- (void)displayLuckyBagWidgetView:(UIView *)luckyBagWidgetView {
    if (luckyBagWidgetView && [luckyBagWidgetView isKindOfClass:UIView.class]) {
        [self.luckyBagWidgetView addSubview:luckyBagWidgetView];
        luckyBagWidgetView.frame = self.luckyBagWidgetView.bounds;
        luckyBagWidgetView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }else{
        NSLog(@"PLVLCLiveRoomPlayerSkinView - displayLuckyBagWidgetView failed, view illegal %@", luckyBagWidgetView);
    }
}

- (void)showCommodityButton:(BOOL)show {
    self.commodityButton.hidden = !show;
    [self refreshBottomButtonsFrame];
}

- (void)showRedpackButtonView:(BOOL)show {
    self.redpackBackgroudView.hidden = !show;
    [self refreshBottomButtonsFrame];
}

- (void)showCardPushButtonView:(BOOL)show {
    self.cardPushBackgroudView.hidden = !show;
    [self refreshBottomButtonsFrame];
}

- (void)showLotteryWidgetView:(BOOL)show {
    self.lotteryWidgetView.hidden = !show;
    [self refreshBottomButtonsFrame];
}

- (void)refreshPaintButtonShow:(BOOL)show {
    self.paintButton.hidden = !show;
    [self refreshBottomButtonsFrame];
}

- (void)didTapReplyChatModel:(PLVChatModel *)model {
    [self.landscapeInputView showWithReplyChatModel:model];
}

- (void)updateOnlineListButton:(NSInteger)onlineCount {
    NSString *onlineCountString = [NSString stringWithFormat:@"%ld",onlineCount];
    BOOL currentLanguageModeZH = [PLVMultiLanguageManager sharedManager].currentLanguage == PLVMultiLanguageModeZH || [PLVMultiLanguageManager sharedManager].currentLanguage == PLVMultiLanguageModeZH_HK;
    if (currentLanguageModeZH && onlineCount > 10000) {
        onlineCountString = [NSString stringWithFormat:@"%0.1fw", onlineCount / 10000.0];
    } else if (!currentLanguageModeZH && onlineCount > 1000) {
        onlineCountString = [NSString stringWithFormat:@"%0.1fk", onlineCount / 1000.0];
    }
    [self.onlineListButton setTitle:[NSString stringWithFormat:PLVLocalizedString(@"%@人在线"),onlineCountString] forState:UIControlStateNormal];
    [self refreshOnlineListButtonFrame];
}

- (void)showWelfareLotteryWidgetView:(BOOL)show {
    self.welfareLotteryWidgetView.hidden = !show;
    [self refreshBottomButtonsFrame];
}

- (void)showLuckyBagWidgetView:(BOOL)show {
    self.luckyBagWidgetView.hidden = !show;
    [self refreshBottomButtonsFrame];
}

- (void)updateLinkMicAreaToggleButtonWithAreaViewFrame:(CGRect)areaViewFrame
                                         areaViewShow:(BOOL)areaViewShow
                                           buttonShow:(BOOL)buttonShow {
    self.linkMicAreaViewFrame = areaViewFrame;
    self.linkMicAreaViewShow = areaViewShow;
    self.linkMicAreaToggleButtonShow = buttonShow;
    if ([self isInLinkMicStatus]) {
        [self configureLinkMicAreaToggleButtonStyle];
    }
    [self refreshLinkMicAreaToggleButtonFrame];
}

#pragma mark - [ Private Methods ]
- (UIImage *)getLiveRoomImageWithName:(NSString *)imageName{
    return [PLVLCUtils imageForLiveRoomResource:imageName];
}

- (void)refreshBulletinButtonFrame{
    CGFloat viewWidth = CGRectGetWidth(self.bounds);
    CGFloat rightSafePadding = 0;
    CGFloat topPadding = 16.0;
    CGFloat intervalPadding = 0;

    if (@available(iOS 11.0, *)) {
        rightSafePadding = self.safeAreaInsets.right;
    }
    // iPad适配
    if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
        rightSafePadding = 20.0;
        topPadding = 30.0;
        intervalPadding = 10.0;
    }
    
    CGSize backButtonSize = CGSizeMake(40.0, 20.0);
    CGFloat bulletinButtonX = self.moreButton.hidden ? (viewWidth - rightSafePadding - backButtonSize.width) : (CGRectGetMinX(self.moreButton.frame) - backButtonSize.width - intervalPadding);
    self.bulletinButton.frame = CGRectMake(bulletinButtonX, topPadding, backButtonSize.width, backButtonSize.height);
}

- (void)refreshPictureInPictureButtonFrame{
    CGFloat viewWidth = CGRectGetWidth(self.bounds);
    CGFloat rightSafePadding = 0;
    CGFloat topPadding = 16.0;
    CGFloat intervalPadding = 0;

    if (@available(iOS 11.0, *)) {
        rightSafePadding = self.safeAreaInsets.right;
    }
    // iPad适配
    if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
        rightSafePadding = 20.0;
        topPadding = 30.0;
        intervalPadding = 10.0;
    }
    
    CGSize backButtonSize = CGSizeMake(40.0, 20.0);
    CGFloat pictureInPictureButtonX = viewWidth - rightSafePadding - backButtonSize.width;
    if (_bulletinButton && !_bulletinButton.hidden) {
        pictureInPictureButtonX = self.bulletinButton.frame.origin.x - backButtonSize.width;
    } else if (self.moreButton && !self.moreButton.hidden) {
        pictureInPictureButtonX = self.moreButton.frame.origin.x - backButtonSize.width;
    }
    self.pictureInPictureButton.frame = CGRectMake(pictureInPictureButtonX, topPadding, backButtonSize.width, backButtonSize.height);
}

- (void)refreshCastButtonFrame {
    if (self.castButton.hidden) {
        return;
    }
    
    CGFloat viewWidth = CGRectGetWidth(self.bounds);
    CGFloat rightSafePadding = 0;
    CGFloat topPadding = 16.0;
    CGFloat intervalPadding = 0;

    if (@available(iOS 11.0, *)) {
        rightSafePadding = self.safeAreaInsets.right;
    }
    // iPad适配
    if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
        rightSafePadding = 20.0;
        topPadding = 30.0;
        intervalPadding = 10.0;
    }
    
    CGSize backButtonSize = CGSizeMake(40.0, 20.0);
    CGFloat castButtonX = viewWidth - rightSafePadding - backButtonSize.width;
    
    // 投屏按钮应该在画中画按钮的左侧
    if (self.pictureInPictureButton && !self.pictureInPictureButton.hidden) {
        castButtonX = self.pictureInPictureButton.frame.origin.x - backButtonSize.width - intervalPadding;
    } else if (_bulletinButton && !_bulletinButton.hidden) {
        castButtonX = self.bulletinButton.frame.origin.x - backButtonSize.width - intervalPadding;
    } else if (self.moreButton && !self.moreButton.hidden) {
        castButtonX = self.moreButton.frame.origin.x - backButtonSize.width - intervalPadding;
    }
    
    self.castButton.frame = CGRectMake(castButtonX, topPadding, backButtonSize.width, backButtonSize.height);
}

- (void)refreshTitleLabelFrameInSmallScreen{
    BOOL isPad = [[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad;
    CGSize backButtonSize = CGSizeMake(40.0, 20.0);
    CGFloat topPadding = isPad ? 30.0 : 16.0;
    CGSize titleLabelFitSize = [self.titleLabel sizeThatFits:CGSizeMake(200, 22)];
    CGFloat titleLabelWidth = CGRectGetMinX(self.moreButton.frame) - CGRectGetMaxX(self.backButton.frame);

    if (isPad) {
        // iPad小分屏适配（横屏1:2），标题宽度调整，人数区域隐藏
        Boolean isSmallScreen = CGRectGetWidth(self.bounds) <= PLVScreenWidth / 3 ? YES : NO;
        if (isSmallScreen) {
            self.playTimesLabel.hidden = YES;
            
            if (self.skinViewType < PLVLCBasePlayerSkinViewType_AlonePlayback) {
                titleLabelWidth = CGRectGetMinX(self.bulletinButton.frame) - CGRectGetMaxX(self.backButton.frame);
            }
            titleLabelWidth = MIN(titleLabelWidth, titleLabelFitSize.width);
            self.titleLabel.frame = CGRectMake(CGRectGetMaxX(self.backButton.frame), topPadding, titleLabelWidth, backButtonSize.height);
        } else {
            self.playTimesLabel.hidden = ![PLVRoomDataManager sharedManager].roomData.menuInfo.pvShowEnabled;

            CGFloat playTimesLabelMaxWidth = 100;
            if (self.skinViewType < PLVLCBasePlayerSkinViewType_AlonePlayback) {
                titleLabelWidth = CGRectGetMinX(self.bulletinButton.frame) - CGRectGetMaxX(self.backButton.frame) - playTimesLabelMaxWidth - 16;
            }
            titleLabelWidth = MIN(titleLabelWidth, titleLabelFitSize.width);
            self.titleLabel.frame = CGRectMake(CGRectGetMaxX(self.backButton.frame), topPadding, titleLabelWidth, backButtonSize.height);
        }
    }
}

- (void)refreshOnlineListButtonFrame {
    CGFloat viewWidth = CGRectGetWidth(self.bounds);
    CGFloat rightSafePadding = 0;
    CGFloat topPadding = 16.0;
    CGFloat intervalPadding = 0;
    
    if (@available(iOS 11.0, *)) {
        rightSafePadding = self.safeAreaInsets.right;
    }
    // iPad适配
    if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
        rightSafePadding = 20.0;
        topPadding = 30.0;
        intervalPadding = 10.0;
    }
    
    CGFloat onlineListButtonWidth = [self.onlineListButton.titleLabel sizeThatFits:CGSizeMake(MAXFLOAT,23)].width + 16;
    CGFloat onlineListButtonX = viewWidth - rightSafePadding - onlineListButtonWidth;
    if (self.pictureInPictureButton && !self.pictureInPictureButton.hidden) {
        onlineListButtonX = self.pictureInPictureButton.frame.origin.x - onlineListButtonWidth;
    } else if (_bulletinButton && !_bulletinButton.hidden) {
        onlineListButtonX = self.bulletinButton.frame.origin.x - onlineListButtonWidth;
    } else if (self.moreButton && !self.moreButton.hidden) {
        onlineListButtonX = self.moreButton.frame.origin.x - onlineListButtonWidth;
    }
    self.onlineListButton.frame = CGRectMake(onlineListButtonX, topPadding, onlineListButtonWidth, 23);
}

- (void)refreshRefreshButtonFrame {
    CGSize buttonSize = CGSizeMake(40.0, 20.0);
    CGFloat originX = CGRectGetMinX(self.playButton.frame);
    if (!self.playButton.hidden && self.playButton.superview) {
        originX += CGRectGetWidth(self.playButton.frame) + 5;
    }
    self.refreshButton.frame = CGRectMake(originX, CGRectGetMinY(self.playButton.frame), buttonSize.width, buttonSize.height);
}

- (void)refreshFloatViewShowButtonFrame {
    if ([self isInLinkMicStatus]) {
        return;
    }

    CGSize buttonSize = CGSizeMake(40.0, 20.0);
    CGFloat originX = CGRectGetMinX(self.playButton.frame);
    if (!self.playButton.hidden && self.playButton.superview) {
        originX += CGRectGetWidth(self.playButton.frame) + 5;
    }
    if (!self.refreshButton.hidden && self.refreshButton.superview) {
        originX += CGRectGetWidth(self.refreshButton.frame) + 5;
    }
    self.floatViewShowButton.frame = CGRectMake(originX, CGRectGetMinY(self.playButton.frame), buttonSize.width, buttonSize.height);
}

- (BOOL)isInLinkMicStatus {
    return self.skinViewLiveStatus == PLVLCBasePlayerSkinViewLiveStatus_InLinkMic_PartRTC ||
           self.skinViewLiveStatus == PLVLCBasePlayerSkinViewLiveStatus_InLinkMic_PureRTC;
}

- (nullable UIButton *)currentLinkMicAreaToggleButton {
    PLVChannelType channelType = [PLVRoomDataManager sharedManager].roomData.channelType;
    return channelType == PLVChannelTypeAlone ? self.linkMicFullscreenButton : self.floatViewShowButton;
}

- (void)refreshLinkMicAreaToggleButtonFrame {
    UIButton *button = [self currentLinkMicAreaToggleButton];
    if (![self isInLinkMicStatus] || !button) {
        self.linkMicFullscreenButton.hidden = YES;
        return;
    }

    button.hidden = !self.linkMicAreaToggleButtonShow;
    if (button.hidden) {
        return;
    }

    CGFloat buttonLength = 32.0;
    CGFloat buttonOriginX;
    CGFloat buttonOriginY;
    if (self.linkMicAreaViewShow) {
        // 横屏展开时放在连麦列表顶部留白区（列表 originY=64），对齐 Android 12dp 边距，避免压住第一个窗口
        buttonOriginX = CGRectGetMinX(self.linkMicAreaViewFrame) + 12.0;
        buttonOriginY = CGRectGetMinY(self.linkMicAreaViewFrame) + 12.0;
    } else {
        CGFloat rightSafePadding = 0.0;
        if (@available(iOS 11.0, *)) {
            rightSafePadding = self.safeAreaInsets.right;
        }
        buttonOriginX = CGRectGetWidth(self.bounds) - rightSafePadding - buttonLength;
        buttonOriginY = (CGRectGetHeight(self.bounds) - buttonLength) / 2.0;
    }

    button.frame = CGRectMake(buttonOriginX, buttonOriginY, buttonLength, buttonLength);
    button.selected = !self.linkMicAreaViewShow;
    button.imageView.transform = self.linkMicAreaViewShow ? CGAffineTransformIdentity : CGAffineTransformMakeScale(-1.0, 1.0);
    button.accessibilityLabel = self.linkMicAreaViewShow ? PLVLocalizedString(@"隐藏连麦面板") : PLVLocalizedString(@"展开连麦面板");
    [self bringSubviewToFront:button];
}

- (void)configureLinkMicAreaToggleButtonStyle {
    UIButton *button = [self currentLinkMicAreaToggleButton];
    if (!button) {
        return;
    }

    UIImage *image = [PLVLCUtils imageForLinkMicResource:@"plvlc_linkmic_control_hide"];
    [button setImage:image forState:UIControlStateNormal];
    [button setImage:image forState:UIControlStateSelected];
    button.backgroundColor = PLV_UIColorFromRGBA(@"#000000", 0.4);
    button.layer.cornerRadius = 6.0;
    button.layer.masksToBounds = YES;
}

- (void)restoreFloatViewShowButtonStyle {
    if ([PLVRoomDataManager sharedManager].roomData.channelType == PLVChannelTypeAlone || !self.floatViewShowButton) {
        return;
    }

    [self.floatViewShowButton setImage:[PLVLCUtils imageForMediaResource:@"plvlc_media_skin_floatview_open"] forState:UIControlStateNormal];
    [self.floatViewShowButton setImage:[PLVLCUtils imageForMediaResource:@"plvlc_media_skin_floatview_close"] forState:UIControlStateSelected];
    self.floatViewShowButton.backgroundColor = [UIColor clearColor];
    self.floatViewShowButton.layer.cornerRadius = 0.0;
    self.floatViewShowButton.imageView.transform = CGAffineTransformIdentity;
    self.floatViewShowButton.accessibilityLabel = nil;
}

- (void)refreshDanmuButtonFrame {
    CGSize buttonSize = CGSizeMake(40.0, 20.0);
    CGFloat originX = CGRectGetMinX(self.playButton.frame);
    if (!self.playButton.hidden && self.playButton.superview) {
        originX += CGRectGetWidth(self.playButton.frame) + 5;
    }
    if (!self.refreshButton.hidden && self.refreshButton.superview) {
        originX += CGRectGetWidth(self.refreshButton.frame) + 5;
    }
    if (![self isInLinkMicStatus] && !self.floatViewShowButton.hidden && self.floatViewShowButton.superview) {
        originX += CGRectGetWidth(self.floatViewShowButton.frame) + 5;
    }
    self.danmuButton.frame = CGRectMake(originX, CGRectGetMinY(self.playButton.frame), buttonSize.width, buttonSize.height);
    originX += CGRectGetWidth(self.danmuButton.frame) + 5;
    self.danmuSettingButton.frame = CGRectMake(originX, CGRectGetMinY(self.playButton.frame), buttonSize.width, buttonSize.height);
}

- (void)refreshBottomButtonsFrame {
    CGFloat rightSafePadding = 0;
    if (@available(iOS 11.0, *)) {
        rightSafePadding = self.safeAreaInsets.right;
    }
    // iPad适配
    if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
        rightSafePadding = 20.0;
    }
    
    CGFloat viewWidth = CGRectGetWidth(self.bounds);
    CGFloat buttonWidth = 36.0;
    CGFloat buttonOriginX = viewWidth - rightSafePadding - 10 - buttonWidth;
    CGFloat buttonOriginY = self.playButton.center.y - buttonWidth / 2.0f;
    CGFloat buttonPadding = 16.0; // 每个按钮中间的间隔

    UIView *likeButtonView = self.likeButtonBackgroudView.subviews.firstObject;
    if (likeButtonView && !likeButtonView.isHidden) {
        self.likeButtonBackgroudView.frame = CGRectMake(buttonOriginX, buttonOriginY, buttonWidth, buttonWidth);
        buttonOriginX -= (buttonPadding + buttonWidth);
    }
    
    if (!self.rewardButton.isHidden && self.rewardButton.superview) {
        self.rewardButton.frame = CGRectMake(buttonOriginX, buttonOriginY, buttonWidth, buttonWidth);
        buttonOriginX -= (buttonPadding + buttonWidth);
    }
    
    if (!self.commodityButton.isHidden) {
        self.commodityButton.frame = CGRectMake(buttonOriginX, buttonOriginY, buttonWidth, buttonWidth);
        buttonOriginX -= (buttonPadding + buttonWidth);
    }
    
    if (!self.redpackBackgroudView.isHidden) {
        self.redpackBackgroudView.frame = CGRectMake(buttonOriginX, buttonOriginY, buttonWidth, buttonWidth);
        buttonOriginX -= (buttonPadding + buttonWidth);
    }
    // 从右数起第一个按钮为卡片推送时，位置适配，右边间隔从10改为50
    buttonOriginX = MIN(buttonOriginX, viewWidth - rightSafePadding - 50 - buttonWidth);
    if (!self.cardPushBackgroudView.isHidden) {
        self.cardPushBackgroudView.frame = CGRectMake(buttonOriginX, buttonOriginY, buttonWidth, buttonWidth);
        buttonOriginX -= (buttonPadding + buttonWidth);
    }
    
    if (!self.welfareLotteryWidgetView.isHidden) {
        self.welfareLotteryWidgetView.frame = CGRectMake(buttonOriginX, buttonOriginY, buttonWidth, buttonWidth);
        buttonOriginX -= (buttonPadding + buttonWidth);
    }

    if (!self.luckyBagWidgetView.isHidden) {
        self.luckyBagWidgetView.frame = CGRectMake(buttonOriginX, buttonOriginY, buttonWidth, buttonWidth);
        buttonOriginX -= (buttonPadding + buttonWidth);
    }
    
    if (!self.lotteryWidgetView.isHidden) {
        self.lotteryWidgetView.frame = CGRectMake(buttonOriginX, buttonOriginY, buttonWidth, buttonWidth);
        buttonOriginX -= (buttonPadding + buttonWidth);
    }
    
    // 从右数起第一个按钮为画笔时，位置适配，右边间隔从10改为50
    buttonOriginX = MIN(buttonOriginX, viewWidth - rightSafePadding - 50 - buttonWidth);
    if (!self.paintButton.isHidden) {
        self.paintButton.frame = CGRectMake(buttonOriginX, buttonOriginY, buttonWidth, buttonWidth);
    }
}

- (void)refreshGuideChatLabelFrame {
    CGFloat viewWidth = CGRectGetWidth(self.bounds);
    CGFloat viewHeight = CGRectGetHeight(self.bounds);
    CGFloat bottomPadding = 22.0;

    CGFloat guideChatLabelWidth = 0.23 * viewWidth;
    CGFloat guideChatLabelHeight = 36.0;

    BOOL isPad = [[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad;
    Boolean isSmallScreen = viewWidth <= PLVScreenWidth / 3 ? YES : NO;
    if (isPad && isSmallScreen) {
        // iPad小分屏适配（横屏1:2），聊天引导栏布局上调
        self.guideChatLabel.frame = CGRectMake(30, viewHeight - bottomPadding - guideChatLabelHeight * 2 - 10, CGRectGetWidth(self.bounds) - 30 * 2 , guideChatLabelHeight);
    } else {
        CGFloat middleOriginX = (viewWidth - guideChatLabelWidth) / 2.0;
        CGFloat danmuButtonMaxOriginX = CGRectGetMaxX(self.danmuSettingButton.frame) + 10.0;
        CGFloat guideChatLabelOriginX = MAX(middleOriginX,danmuButtonMaxOriginX);
        self.guideChatLabel.frame = CGRectMake(guideChatLabelOriginX, viewHeight - bottomPadding - guideChatLabelHeight, guideChatLabelWidth, guideChatLabelHeight);
    }
}

/// 切换聊天室关闭状态，开启/禁用输入框
- (void)changeCloseRoomStatus:(BOOL)closeRoom {
    NSString *guideChatLabelText = closeRoom ? PLVLocalizedString(@"聊天室已关闭") : [self defaultChatPlaceholder];
    [self.guideChatLabel setText:guideChatLabelText];
    self.guideChatLabel.userInteractionEnabled = !closeRoom;
    [self.landscapeInputView showInputView:NO];
}

/// 切换聊天室专注模式状态，开启/禁用输入框
- (void)changeFocusModeStatus:(BOOL)focusMode{
    NSString *guideChatLabelText = focusMode ? PLVLocalizedString(@"当前为专注模式，无法发言") : [self defaultChatPlaceholder];
    [self.guideChatLabel setText:guideChatLabelText];
    self.guideChatLabel.userInteractionEnabled = !focusMode;
    [self.landscapeInputView showInputView:NO];
}

#pragma mark Private Getter
- (NSString *)defaultChatPlaceholder {
    return [PLVRoomDataManager sharedManager].roomData.chatInputPlaceholder ?: PLVLocalizedString(@"跟大家聊点什么吧～");
}

- (UIButton *)bulletinButton{
    if (!_bulletinButton && self.skinViewType < PLVLCBasePlayerSkinViewType_AlonePlayback) {
        _bulletinButton = [UIButton buttonWithType:UIButtonTypeCustom];
        [_bulletinButton.imageView setContentMode:UIViewContentModeScaleAspectFill];
        [_bulletinButton setImage:[self getLiveRoomImageWithName:@"plvlc_liveroom_bulletin"] forState:UIControlStateNormal];
        [_bulletinButton addTarget:self action:@selector(bulletinButtonAction:) forControlEvents:UIControlEventTouchUpInside];
    }
    return _bulletinButton;
}

- (UIButton *)danmuButton{
    if (!_danmuButton) {
        _danmuButton = [UIButton buttonWithType:UIButtonTypeCustom];
        _danmuButton.hidden = YES;
        [_danmuButton setImage:[self getLiveRoomImageWithName:@"plvlc_liveroom_danmu_open"] forState:UIControlStateNormal];
        [_danmuButton setImage:[self getLiveRoomImageWithName:@"plvlc_liveroom_danmu_close"] forState:UIControlStateSelected];
        _danmuButton.imageView.contentMode = UIViewContentModeScaleAspectFit;
        [_danmuButton addTarget:self action:@selector(chatRoomShowButtonAction:) forControlEvents:UIControlEventTouchUpInside];
    }
    return _danmuButton;
}

- (UIButton *)danmuSettingButton{
    if (!_danmuSettingButton) {
        _danmuSettingButton = [UIButton buttonWithType:UIButtonTypeCustom];
        _danmuSettingButton.hidden = YES;
        [_danmuSettingButton setImage:[self getLiveRoomImageWithName:@"plvlc_liveroom_danmu_setting"] forState:UIControlStateNormal];
        _danmuSettingButton.imageView.contentMode = UIViewContentModeScaleAspectFit;
        [_danmuSettingButton addTarget:self action:@selector(chatRoomDanmuSettingButtonAction:) forControlEvents:UIControlEventTouchUpInside];
    }
    return _danmuSettingButton;
}

- (UILabel *)guideChatLabel{
    if (!_guideChatLabel) {
        _guideChatLabel = [[UILabel alloc] init];
        _guideChatLabel.textAlignment = NSTextAlignmentCenter;
        _guideChatLabel.textColor = [UIColor whiteColor];
        _guideChatLabel.font = [UIFont fontWithName:@"PingFang SC" size:14];
        _guideChatLabel.numberOfLines = 1;
        _guideChatLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _guideChatLabel.backgroundColor = [UIColor colorWithWhite:1 alpha:0.5];
        _guideChatLabel.layer.cornerRadius = 18.0;
        _guideChatLabel.clipsToBounds = YES;
        _guideChatLabel.userInteractionEnabled = YES;
        
        if ([PLVRoomDataManager sharedManager].roomData.videoType == PLVChannelVideoType_Playback) { //回放时不支持发言
            _guideChatLabel.text = PLVLocalizedString(@"聊天室暂时关闭");
        } else {
            _guideChatLabel.text = [self defaultChatPlaceholder];
            UITapGestureRecognizer * guideChatLabelTapGR = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(guideChatLabelTapGestureAction:)];
            [_guideChatLabel addGestureRecognizer:guideChatLabelTapGR];
        }
    }
    return _guideChatLabel;
}

- (UIView *)likeButtonBackgroudView{
    if (!_likeButtonBackgroudView) {
        _likeButtonBackgroudView = [[UIView alloc] init];
    }
    return _likeButtonBackgroudView;
}

- (UIView *)redpackBackgroudView{
    if (!_redpackBackgroudView) {
        _redpackBackgroudView = [[UIView alloc] init];
        _redpackBackgroudView.hidden = YES;
    }
    return _redpackBackgroudView;
}

- (UIView *)cardPushBackgroudView{
    if (!_cardPushBackgroudView) {
        _cardPushBackgroudView = [[UIView alloc] init];
        _cardPushBackgroudView.hidden = YES;
    }
    return _cardPushBackgroudView;
}

- (UIView *)lotteryWidgetView{
    if (!_lotteryWidgetView) {
        _lotteryWidgetView = [[UIView alloc] init];
        _lotteryWidgetView.hidden = YES;
    }
    return _lotteryWidgetView;
}

- (UIView *)welfareLotteryWidgetView {
    if (!_welfareLotteryWidgetView) {
        _welfareLotteryWidgetView = [[UIView alloc] init];
        _welfareLotteryWidgetView.hidden = YES;
    }
    return _welfareLotteryWidgetView;
}

- (UIView *)luckyBagWidgetView {
    if (!_luckyBagWidgetView) {
        _luckyBagWidgetView = [[UIView alloc] init];
        _luckyBagWidgetView.hidden = YES;
    }
    return _luckyBagWidgetView;
}

- (UIButton *)rewardButton {
    if (!_rewardButton) {
        _rewardButton = [[UIButton alloc]init];
        [_rewardButton setImage: [PLVLCUtils imageForLiveRoomResource:@"plv_liveroom_reward"] forState:UIControlStateNormal];
        _rewardButton.hidden = YES;
        [_rewardButton addTarget:self action:@selector(rewardButtonAction:) forControlEvents:UIControlEventTouchUpInside];
    }
    return _rewardButton;
}

- (UIButton *)commodityButton {
    if (!_commodityButton) {
        _commodityButton = [UIButton buttonWithType:UIButtonTypeCustom];
        _commodityButton.hidden = YES;
        [_commodityButton setImage: [PLVLCUtils imageForLiveRoomResource:@"plv_liveroom_commodity"] forState:UIControlStateNormal];
        [_commodityButton addTarget:self action:@selector(commodityButtonAction:) forControlEvents:UIControlEventTouchUpInside];
    }
    return _commodityButton;
}

- (PLVLCLiveRoomLandscapeInputView *)landscapeInputView{
    if (!_landscapeInputView) {
        _landscapeInputView = [[PLVLCLiveRoomLandscapeInputView alloc]init];
        _landscapeInputView.delegate = self;
    }
    return _landscapeInputView;
}

- (UIButton *)onlineListButton {
    if (!_onlineListButton) {
        _onlineListButton = [UIButton buttonWithType:UIButtonTypeCustom];
        [_onlineListButton setTitle:[NSString stringWithFormat:PLVLocalizedString(@"%@人在线"),@"0"] forState:UIControlStateNormal];
        _onlineListButton.titleLabel.font = [UIFont systemFontOfSize:12.0];
        [_onlineListButton setBackgroundColor:PLV_UIColorFromRGBA(@"#000000", 0.4)];
        [_onlineListButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        [_onlineListButton addTarget:self action:@selector(onlineListButtonAction:) forControlEvents:UIControlEventTouchUpInside];
        _onlineListButton.layer.masksToBounds = YES;
        _onlineListButton.layer.cornerRadius = 12;
    }
    return _onlineListButton;
}

- (UIButton *)linkMicFullscreenButton {
    PLVRoomData *roomData = [PLVRoomDataManager sharedManager].roomData;
    if (!_linkMicFullscreenButton && roomData.channelType == PLVChannelTypeAlone && roomData.videoType == PLVChannelVideoType_Live) {
        _linkMicFullscreenButton = [UIButton buttonWithType:UIButtonTypeCustom];
        UIImage *image = [PLVLCUtils imageForLinkMicResource:@"plvlc_linkmic_control_hide"];
        [_linkMicFullscreenButton setImage:image forState:UIControlStateNormal];
        [_linkMicFullscreenButton setImage:image forState:UIControlStateSelected];
        [_linkMicFullscreenButton addTarget:self action:@selector(linkMicFullscreenButtonAction:) forControlEvents:UIControlEventTouchUpInside];
        _linkMicFullscreenButton.hidden = YES;
    }
    return _linkMicFullscreenButton;
}

#pragma mark Private Setter

- (void)setDanmuButtonShow:(BOOL)danmuButtonShow {
    _danmuButtonShow = danmuButtonShow;
    self.danmuButton.hidden = !danmuButtonShow;
    self.danmuSettingButton.hidden = self.danmuButton.hidden || self.danmuButton.selected;
}

#pragma mark - [ Father Public Methods ]
- (void)setupUI{
    [super setupUI];

    /// 底部UI
    [self addSubview:self.danmuButton];
    [self addSubview:self.danmuSettingButton];
    [self addSubview:self.guideChatLabel];
    [self addSubview:self.likeButtonBackgroudView];
    [self addSubview:self.redpackBackgroudView];
    [self addSubview:self.cardPushBackgroudView];
    [self addSubview:self.lotteryWidgetView];
    [self addSubview:self.welfareLotteryWidgetView];
    [self addSubview:self.luckyBagWidgetView];
    [self addSubview:self.commodityButton];
    [self addSubview:self.landscapeInputView];
    if (self.linkMicFullscreenButton) {
        [self addSubview:self.linkMicFullscreenButton];
    }

    // 注意：懒加载过程中已增加判断，若场景不匹配，将创建失败并返回nil
    if (self.skinViewType < PLVLCBasePlayerSkinViewType_AlonePlayback) { // 视频类型为 直播
        /// 顶部UI
        [self addSubview:self.bulletinButton];
        [self addSubview:self.rewardButton];
        
        if ([PLVRoomDataManager sharedManager].roomData.menuInfo.portraitOnlineListEnabled) {
            [self addSubview:self.onlineListButton];
        }
    }
}

- (void)switchSkinViewLiveStatusTo:(PLVLCBasePlayerSkinViewLiveStatus)skinViewLiveStatus{
    [super switchSkinViewLiveStatusTo:skinViewLiveStatus];

    BOOL statusChanged = _skinViewLiveStatus != skinViewLiveStatus;
    _skinViewLiveStatus = skinViewLiveStatus;

    if ([self isInLinkMicStatus]) {
        [self configureLinkMicAreaToggleButtonStyle];
        [self refreshLinkMicAreaToggleButtonFrame];
    } else {
        self.linkMicFullscreenButton.hidden = YES;
        [self restoreFloatViewShowButtonStyle];
    }

    if (!statusChanged) { return; }
        
    if (self.skinViewType < PLVLCBasePlayerSkinViewType_AlonePlayback) {
        [self refreshBulletinButtonFrame];
        [self refreshPictureInPictureButtonFrame];
        [self refreshCastButtonFrame];
        [self refreshTitleLabelFrameInSmallScreen];
        [self refreshPlayTimesLabelFrame];
        [self refreshRefreshButtonFrame];
        [self refreshFloatViewShowButtonFrame];
        [self refreshLinkMicAreaToggleButtonFrame];
        [self refreshOnlineListButtonFrame];
        [self refreshDanmuButtonFrame];
        [self refreshGuideChatLabelFrame];
        if (self.skinViewType >= PLVLCBasePlayerSkinViewType_AlonePlayback) {
            [self refreshKeyMomentsButtonFrame];
        }
    }else{
        PLV_LOG_ERROR(PLVConsoleLogModuleTypePlayer,@"PLVLCLiveRoomPlayerSkinView - skinViewLiveStatusSwitchTo failed, skin view type illegal:%ld",self.skinViewType);
    }
}

- (void)refreshPlayTimesLabelFrame{
    CGSize playTimesLabelFitSize = [self.playTimesLabel sizeThatFits:CGSizeMake(100, 20.0)];
    self.playTimesLabel.frame = CGRectMake(CGRectGetMaxX(self.titleLabel.frame) + 16, CGRectGetMinY(self.titleLabel.frame), playTimesLabelFitSize.width, 20.0);
}

- (void)refreshProgressViewFrame {
    self.progressView.frame = CGRectMake(self.frame.size.width / 2 - 73.5, self.frame.size.height / 2 -16, 147, 32);
}

- (void)showFloatViewShowButtonTipsLabelAnimation:(BOOL)showTips{
    // 横屏不需要显示提示，仅重写覆盖即可
}

- (void)refreshMoreButtonHiddenOrRestore:(BOOL)hidden {
    [super refreshMoreButtonHiddenOrRestore:hidden];
    [self refreshBulletinButtonFrame];
    [self refreshPictureInPictureButtonFrame];
    [self refreshCastButtonFrame];
    [self refreshOnlineListButtonFrame];
}

#pragma mark Father Animation
- (void)controlsSwitchShowStatusWithAnimation:(BOOL)showStatus{
    if (self.skinShow == showStatus) {
        PLV_LOG_ERROR(PLVConsoleLogModuleTypePlayer,@"PLVLCBasePlayerSkinView - controlsSwitchShowAnimationWithShow failed , state is same");
        return;
    }
    
    self.skinShow = showStatus;
    CGFloat alpha = self.skinShow ? 1.0 : 0.0;
    __weak typeof(self) weakSelf = self;
    void (^animationBlock)(void) = ^{
        weakSelf.topShadowLayer.opacity = alpha;
        weakSelf.bottomShadowLayer.opacity = alpha;
        for (UIView * subview in weakSelf.subviews) {
            if ([subview isKindOfClass:PLVLCLiveRoomLandscapeInputView.class]) {
                continue;
            } else if ([subview isKindOfClass:PLVLCMediaCountdownTimeView.class]) {
                continue;
            } else if ([subview isKindOfClass:PLVCommodityPushSmallCardView.class]) {
                continue;
            } else if ([subview isKindOfClass:PLVLCMediaProgressView.class]) {
                continue;
            }
            subview.alpha = alpha;
        }
    };
    [UIView animateWithDuration:0.3 animations:animationBlock completion:^(BOOL finished) {
        if (finished) {
            [self autoHideSkinView];
        }
    }];
}

#pragma mark Father Getter
- (UILabel *)titleLabel{
    if (!_titleLabel) {
        _titleLabel = [[UILabel alloc] init];
        _titleLabel.text = PLVLocalizedString(@"房间标题");
        _titleLabel.textAlignment = NSTextAlignmentLeft;
        _titleLabel.textColor = [UIColor whiteColor];
        _titleLabel.font = [UIFont fontWithName:@"PingFang SC" size:16];
    }
    return _titleLabel;
}

- (UILabel *)playTimesLabel{
    if (!_playTimesLabel) {
        _playTimesLabel = [[UILabel alloc] init];
        _playTimesLabel.text = PLVLocalizedString(@"播放量");
        _playTimesLabel.textAlignment = NSTextAlignmentLeft;
        _playTimesLabel.textColor = PLV_UIColorFromRGB(@"D0D0D0");
        _playTimesLabel.font = [UIFont fontWithName:@"PingFang SC" size:12];
    }
    return _playTimesLabel;
}


#pragma mark - [ Event ]
#pragma mark Action
- (void)guideChatLabelTapGestureAction:(UITapGestureRecognizer *)tapGR {
    [self.landscapeInputView showInputView:YES];
}

- (void)bulletinButtonAction:(UIButton *)button{
    if (self.delegate && [self.delegate respondsToSelector:@selector(plvLCLiveRoomPlayerSkinViewBulletinButtonClicked:)]) {
        [self.delegate plvLCLiveRoomPlayerSkinViewBulletinButtonClicked:self];
    }
}

- (void)chatRoomShowButtonAction:(UIButton *)button{
    self.danmuButton.selected = !self.danmuButton.selected;
    if (self.delegate && [self.delegate respondsToSelector:@selector(plvLCLiveRoomPlayerSkinViewDanmuButtonClicked:userWannaShowDanmu:)]) {
        BOOL showDanmu = !self.danmuButton.selected;
        self.danmuSettingButton.hidden = !showDanmu;
        [self.delegate plvLCLiveRoomPlayerSkinViewDanmuButtonClicked:self userWannaShowDanmu:showDanmu];
    }
}

- (void)chatRoomDanmuSettingButtonAction:(UIButton *)button{
    if (self.delegate && [self.delegate respondsToSelector:@selector(plvLCLiveRoomPlayerSkinViewDanmuSettingButtonClicked:)]) {
        [self.delegate plvLCLiveRoomPlayerSkinViewDanmuSettingButtonClicked:self];
    }
}

- (void)rewardButtonAction:(UIButton *)sender {
    if (self.delegate && [self.delegate respondsToSelector:@selector(plvLCLiveRoomPlayerSkinViewRewardButtonClicked:)]) {
        [self.delegate plvLCLiveRoomPlayerSkinViewRewardButtonClicked:self];
    }
}

- (void)commodityButtonAction:(UIButton *)sender {
    if (self.delegate && [self.delegate respondsToSelector:@selector(plvLCLiveRoomPlayerSkinViewCommodityButtonClicked:)]) {
        [self.delegate plvLCLiveRoomPlayerSkinViewCommodityButtonClicked:self];
    }
}

- (void)onlineListButtonAction:(UIButton *)button {
    if (self.delegate && [self.delegate respondsToSelector:@selector(plvLCLiveRoomPlayerSkinViewOnlineListButtonClicked:)]) {
        [self.delegate plvLCLiveRoomPlayerSkinViewOnlineListButtonClicked:self];
    }
}

- (void)linkMicFullscreenButtonAction:(UIButton *)sender {
    self.linkMicFullscreenButton.selected = !self.linkMicFullscreenButton.selected;
    if (self.delegate && [self.delegate respondsToSelector:@selector(plvLCLiveRoomPlayerSkinViewLinkMicFullscreenButtonClicked:userWannaLinkMicAreaViewShow:)]) {
        [self.delegate plvLCLiveRoomPlayerSkinViewLinkMicFullscreenButtonClicked:self userWannaLinkMicAreaViewShow:!self.linkMicFullscreenButton.selected];
    }
}

#pragma mark - [ Delegate ]
#pragma mark PLVLCLiveRoomLandscapeInputViewDelegate

- (void)plvLCLiveRoomLandscapeInputView:(PLVLCLiveRoomLandscapeInputView *)inputView
       SendButtonClickedWithSendContent:(NSString *)sendContent
                             replyModel:(PLVChatModel *)replyModel {
    if (self.delegate && [self.delegate respondsToSelector:@selector(plvLCLiveRoomPlayerSkinView:userWannaSendChatContent:replyModel:)]) {
        [self.delegate plvLCLiveRoomPlayerSkinView:self userWannaSendChatContent:sendContent replyModel:replyModel];
    }
}

- (void)refreshKeyMomentsButtonFrame {
    if (!self.keyMomentsButton || self.keyMomentsButton.hidden) {
        return;
    }
    
    CGFloat viewWidth = CGRectGetWidth(self.bounds);
    CGFloat viewHeight = CGRectGetHeight(self.bounds);
    
    // 按钮尺寸
    CGFloat buttonWidth = 80.0;  // 适合显示"精彩看点"文字
    CGFloat buttonHeight = 32.0;
    
    // 右侧安全区域边距
    CGFloat rightSafePadding = 0;
    if (@available(iOS 11.0, *)) {
        rightSafePadding = self.safeAreaInsets.right;
    }
    // iPad适配
    if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) {
        rightSafePadding = 20.0;
    }
    
    // 底部工具栏高度和间距
    CGFloat bottomToolbarHeight = 90.0;  // 与bottomShadowLayer高度一致
    CGFloat bottomSpacing = 20.0;  // 与底部工具栏的间距
    
    // 计算位置：右侧，底部工具栏上方，避开右侧功能按钮区域
    CGFloat buttonX = viewWidth - rightSafePadding - 60 - buttonWidth;  // 60为右侧按钮区域预留宽度
    CGFloat buttonY = viewHeight - bottomToolbarHeight - bottomSpacing - buttonHeight;
    
    self.keyMomentsButton.frame = CGRectMake(buttonX, buttonY, buttonWidth, buttonHeight);
}

@end
