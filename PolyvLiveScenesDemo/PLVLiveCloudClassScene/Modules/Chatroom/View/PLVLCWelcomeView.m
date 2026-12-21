#import "PLVUserBadgeRenderer.h"
//
//  PLVLCWelcomeView.m
//  PLVLiveScenesDemo
//
//  Created by MissYasiky on 2020/10/12.
//  Copyright © 2020 PLV. All rights reserved.
//

#import "PLVLCWelcomeView.h"
#import "PLVLCUtils.h"
#import "PLVMultiLanguageManager.h"
#import <PLVFoundationSDK/PLVFoundationSDK.h>

@interface PLVLCWelcomeView ()

@property (nonatomic, strong) UIView *contentView;
@property (nonatomic, copy) NSArray *defaultGradientColors;
@property (nonatomic, copy) NSString *badgeMessage;
@property (nonatomic, copy) NSArray<PLVUserLevel *> *badgeLevels;
@property (nonatomic, strong) UILabel *marqueeLabel;
@property (nonatomic, strong) UIImageView *leftStarsImageView;
@property (nonatomic, strong) UIImageView *rightStarsImageView;
@property (nonatomic, strong) CAGradientLayer *gradientLayer;

@end

@implementation PLVLCWelcomeView

#pragma mark - Life Cycle

- (instancetype)init {
    self = [super init];
    if (self) {
        self.clipsToBounds = YES;
        self.hidden = YES;
        
        [self addSubview:self.contentView];
        [self.contentView addSubview:self.marqueeLabel];
        [self.contentView addSubview:self.leftStarsImageView];
        [self.contentView addSubview:self.rightStarsImageView];
        [self.layer insertSublayer:self.gradientLayer atIndex:0];
        self.defaultGradientColors = self.gradientLayer.colors;
        __weak typeof(self) weakSelf = self;
        [PLVUserBadgeRenderer observeChangesForView:self refresh:^{ [weakSelf updateBadgeText]; }];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    // 只更新内容尺寸及内部布局，不改动进出场动画的横向位置。
    CGRect contentFrame = self.contentView.frame;
    if (!CGSizeEqualToSize(contentFrame.size, self.bounds.size)) {
        contentFrame.size = self.bounds.size;
        self.contentView.frame = contentFrame;
    }
    self.gradientLayer.frame = self.bounds;
    [self updateBadgeText];
    [self layoutMarqueeContent];
}

#pragma mark - Getter & Setter

- (UIView *)contentView {
    if (!_contentView) {
        _contentView = [[UIView alloc] init];
        _contentView.backgroundColor = [UIColor clearColor];
    }
    return _contentView;
}

- (UILabel *)marqueeLabel {
    if (!_marqueeLabel) {
        _marqueeLabel = [[UILabel alloc] init];
        _marqueeLabel.textAlignment = NSTextAlignmentLeft;
        _marqueeLabel.textColor = [UIColor whiteColor];
        _marqueeLabel.font = [UIFont systemFontOfSize:14];
    }
    return _marqueeLabel;
}

- (CAGradientLayer *)gradientLayer {
    if (!_gradientLayer) {
        _gradientLayer = [CAGradientLayer layer];
        _gradientLayer.startPoint = CGPointMake(0, 0.5);
        _gradientLayer.endPoint = CGPointMake(1, 0.5);
        _gradientLayer.colors = @[(__bridge id)[UIColor colorWithRed:228/255.0 green:158/255.0 blue:37/255.0 alpha:0.0].CGColor, (__bridge id)[UIColor colorWithRed:222/255.0 green:153/255.0 blue:33/255.0 alpha:0.9].CGColor, (__bridge id)[UIColor colorWithRed:222/255.0 green:153/255.0 blue:33/255.0 alpha:0.9].CGColor, (__bridge id)[UIColor colorWithRed:228/255.0 green:158/255.0 blue:37/255.0 alpha:0.0].CGColor];
        _gradientLayer.locations = @[@(0), @(0.3f), @(0.7f), @(1.0f)];
        
    }
    return _gradientLayer;
}

- (UIImageView *)leftStarsImageView {
    if (!_leftStarsImageView) {
        _leftStarsImageView = [[UIImageView alloc] initWithImage:[PLVLCUtils imageForChatroomResource:@"plvlc_chatroom_stars_left"]];
    }
    return _leftStarsImageView;
}

- (UIImageView *)rightStarsImageView {
    if (!_rightStarsImageView) {
        _rightStarsImageView = [[UIImageView alloc] initWithImage:[PLVLCUtils imageForChatroomResource:@"plvlc_chatroom_stars_right"]];
    }
    return _rightStarsImageView;
}

#pragma mark - Public Method

- (void)showWelcomeWithNickName:(NSString *)nickName {
    if (!nickName || ![nickName isKindOfClass:[NSString class]] || nickName.length == 0) {
        return;
    }
    
    NSString *welcomeMessage = [NSString stringWithFormat:PLVLocalizedString(@"欢迎%@加入"), nickName];
    [self showWelcomeWithMessage:welcomeMessage];
}

- (void)showWelcomeWithMessage:(NSString *)message {
    [self showWelcomeWithMessage:message userLevels:@[]];
}

- (void)showWelcomeWithMessage:(NSString *)message userLevels:(NSArray<PLVUserLevel *> *)userLevels {
    if (![PLVFdUtil checkStringUseable:message]) {
        return;
    }

    NSString *welcomeMessage = [message copy];
    self.badgeMessage = welcomeMessage;
    self.badgeLevels = [PLVUserLevel levelsWithValue:userLevels];
    NSArray<UIColor *> *colors = [PLVUserBadgeRenderer effectColorsForLevels:self.badgeLevels];
    self.gradientLayer.colors = colors ? @[(__bridge id)colors[0].CGColor, (__bridge id)colors[1].CGColor] : self.defaultGradientColors;
    self.gradientLayer.locations = colors ? @[@0.28, @1] : @[@0, @0.3, @0.7, @1];
    [self updateBadgeText];
    
    [self beginAnimation];
}

#pragma mark - Pravite Method

- (void)beginAnimation {
    self.hidden = NO;
    self.contentView.frame = self.bounds;
    [self setNeedsLayout];
    [self layoutIfNeeded];

    CGRect contentViewRect = CGRectMake(0, 0, self.bounds.size.width, self.bounds.size.height);
    contentViewRect.origin.x += contentViewRect.size.width;
    self.contentView.frame = contentViewRect;

    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:2.0 delay:0.0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        weakSelf.contentView.frame = CGRectMake(0, 0, self.bounds.size.width, self.bounds.size.height);
    } completion:nil];
    
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(animationFinish) object:nil];
    [self performSelector:@selector(animationFinish) withObject:nil afterDelay:4.0];
}

- (void)layoutMarqueeContent {
    CGFloat maxLabelWidth = MAX(0, CGRectGetWidth(self.bounds) - 80);
    CGFloat labelWidth = MIN(maxLabelWidth, [self.marqueeLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, 24)].width);
    self.marqueeLabel.frame = CGRectMake(CGRectGetMidX(self.contentView.bounds) - labelWidth / 2, 0, labelWidth, 24);
    self.leftStarsImageView.frame = CGRectMake(CGRectGetMinX(self.marqueeLabel.frame) - 24, (CGRectGetHeight(self.bounds) - 15) / 2, 16, 15);
    self.rightStarsImageView.frame = CGRectMake(CGRectGetMaxX(self.marqueeLabel.frame) + 8, CGRectGetMinY(self.leftStarsImageView.frame), 16, 15);
}

- (void)animationFinish {
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:2.0 delay:0.0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        CGRect contentViewRect = CGRectMake(0, 0, self.bounds.size.width, self.bounds.size.height);
        contentViewRect.origin.x -= contentViewRect.size.width;
        weakSelf.contentView.frame = contentViewRect;
    } completion:^(BOOL finished) {
        weakSelf.hidden = YES;
    }];
}

- (void)updateBadgeText {
    NSMutableAttributedString *text = [[PLVUserBadgeRenderer levels:self.badgeLevels dark:YES maximumWidth:MAX(0, self.bounds.size.width * 0.55)] mutableCopy];
    [text appendAttributedString:[[NSAttributedString alloc] initWithString:self.badgeMessage ?: @"" attributes:@{NSFontAttributeName:self.marqueeLabel.font, NSForegroundColorAttributeName:UIColor.whiteColor}]];
    self.marqueeLabel.attributedText = text;
}

@end
