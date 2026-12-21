#import "PLVUserBadgeRenderer.h"
//
//  PLVECWelcomView.m
//  PLVLiveScenesDemo
//
//  Created by ftao on 2020/6/16.
//  Copyright © 2020 PLV. All rights reserved.
//

#import "PLVECWelcomView.h"
#import "PLVECUtils.h"

@interface PLVECWelcomView ()
@property (nonatomic, copy) NSString *badgeMessage;
@property (nonatomic, copy) NSArray<PLVUserLevel *> *badgeLevels;
@property (nonatomic, strong) CAGradientLayer *badgeBackground;
@end
@implementation PLVECWelcomView

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        UIImage *welcomeImage = [PLVECUtils imageForWatchResource:@"plv_img_back_welcome"];
        self.welcomImgView = [[UIImageView alloc] initWithImage:welcomeImage];
        [self addSubview:self.welcomImgView];
        
        self.messageLB = [[UILabel alloc] init];
        self.messageLB.textColor = UIColor.whiteColor;
        self.messageLB.textAlignment = NSTextAlignmentLeft;
        self.messageLB.font = [UIFont systemFontOfSize:14];
        [self addSubview:self.messageLB];
        _badgeBackground = [CAGradientLayer layer];
        _badgeBackground.startPoint = CGPointMake(0, 0.5);
        _badgeBackground.endPoint = CGPointMake(1, 0.5);
        _badgeBackground.locations = @[@0.28, @1];
        [self.layer insertSublayer:_badgeBackground below:self.messageLB.layer];
        __weak typeof(self) weakSelf = self;
        [PLVUserBadgeRenderer observeChangesForView:self refresh:^{ [weakSelf updateBadgeText]; }];
    }
    return self;
}

-(void)layoutSubviews {
    [super layoutSubviews];
    
    self.welcomImgView.frame = self.bounds;
    self.badgeBackground.frame = self.bounds;
    [self updateBadgeText];
    self.messageLB.frame = CGRectMake(15, 0, CGRectGetWidth(self.bounds)-15, CGRectGetHeight(self.bounds));
}

- (void)setMessage:(NSString *)message userLevels:(NSArray<PLVUserLevel *> *)userLevels {
    self.badgeMessage = message;
    self.badgeLevels = [PLVUserLevel levelsWithValue:userLevels];
    NSArray<UIColor *> *colors = [PLVUserBadgeRenderer effectColorsForLevels:self.badgeLevels];
    self.welcomImgView.hidden = colors.count > 0;
    self.badgeBackground.colors = colors ? @[(__bridge id)colors[0].CGColor, (__bridge id)colors[1].CGColor] : nil;
    [self updateBadgeText];
}
- (void)updateBadgeText {
    NSMutableAttributedString *text = [[PLVUserBadgeRenderer levels:self.badgeLevels dark:YES maximumWidth:MAX(0, self.bounds.size.width * 0.55)] mutableCopy];
    [text appendAttributedString:[[NSAttributedString alloc] initWithString:self.badgeMessage ?: @"" attributes:@{NSFontAttributeName:self.messageLB.font, NSForegroundColorAttributeName:UIColor.whiteColor}]];
    self.messageLB.attributedText = text;
}

@end
