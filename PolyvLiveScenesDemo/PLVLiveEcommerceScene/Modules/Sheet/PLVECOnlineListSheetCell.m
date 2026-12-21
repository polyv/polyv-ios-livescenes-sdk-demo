//
//  PLVECOnlineListSheetCell.m
//  PolyvLiveScenesDemo
//
//  Created by Dhan on 2024/9/6.
//  Copyright © 2024 PLV. All rights reserved.
//

#import "PLVECOnlineListSheetCell.h"
#import "PLVRoomDataManager.h"
#import "PLVMultiLanguageManager.h"
#import "PLVUserBadgeRenderer.h"

#import <SDWebImage/UIImageView+WebCache.h>

@interface PLVECOnlineListSheetCell ()

/// UI
@property (nonatomic, strong) UIImageView *avatarImageView;
@property (nonatomic, strong) UILabel *nickNameLabel;
@property (nonatomic, strong) UIImageView *actorBgView;
@property (nonatomic, strong) CAGradientLayer *gradientLayer;
@property (nonatomic, strong) UILabel *actorLabel;
@property (nonatomic, strong) UILabel *localUserLabel;

/// 数据
@property (nonatomic, strong) PLVChatUser *user;

@end

@implementation PLVECOnlineListSheetCell

#pragma mark - [ Life Cycle ]

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        __weak typeof(self) weakSelf = self;
        [PLVUserBadgeRenderer observeChangesForView:self refresh:^{ [weakSelf updateUser:weakSelf.user]; }];
        
        [self.contentView addSubview:self.avatarImageView];
        [self.contentView addSubview:self.actorBgView];
        [self.contentView addSubview:self.nickNameLabel];
        [self.contentView addSubview:self.localUserLabel];
        
        [self.actorBgView.layer addSublayer:self.gradientLayer];
        [self.actorBgView addSubview:self.actorLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat margin = UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad ? 32 : 16;
    self.avatarImageView.frame = CGRectMake(margin, (self.bounds.size.height - 34) / 2, 34, 34);
    CGFloat x = CGRectGetMaxX(self.avatarImageView.frame) + 12;
    self.nickNameLabel.frame = CGRectMake(x, 4, MAX(0, self.bounds.size.width - x - margin), MAX(0, self.bounds.size.height - 8));
}

#pragma mark - [ Public Method ]

- (void)updateUser:(PLVChatUser *)user {
    if (![user isKindOfClass:PLVChatUser.class]) { return; }
    self.user = user;
    PLVRoomData *room = [PLVRoomDataManager sharedManager].roomData;
    [self.avatarImageView sd_setImageWithURL:[NSURL URLWithString:user.avatarUrl]];
    // 头衔与等级统一绘制，避免旧的角色头衔重复显示。
    self.actorBgView.hidden = YES;
    self.localUserLabel.hidden = YES;
    NSString *name = [user getDisplayNickname:room.menuInfo.hideViewerNicknameEnabled loginUserId:room.roomUser.viewerId] ?: @"";
    if ([user.userId isEqualToString:room.roomUser.viewerId]) { name = [name stringByAppendingString:PLVLocalizedString(@"（我）")]; }
    NSMutableAttributedString *text = [[NSMutableAttributedString alloc] initWithString:[name stringByAppendingString:@" "] attributes:@{
        NSFontAttributeName:[UIFont systemFontOfSize:14],
        NSForegroundColorAttributeName:[UIColor.blackColor colorWithAlphaComponent:0.8]
    }];
    [text appendAttributedString:[PLVUserBadgeRenderer badgesForUser:user dark:NO]];
    self.nickNameLabel.attributedText = text;
    [self setNeedsLayout];
}

#pragma mark Getter & Setter

- (UIImageView *)avatarImageView {
    if (!_avatarImageView) {
        _avatarImageView = [[UIImageView alloc] init];
        _avatarImageView.layer.cornerRadius = 17;
        _avatarImageView.layer.masksToBounds = YES;
    }
    return _avatarImageView;
}

- (UIImageView *)actorBgView {
    if (!_actorBgView) {
        _actorBgView = [[UIImageView alloc] init];
        _actorBgView.layer.cornerRadius = 8;
        _actorBgView.layer.masksToBounds = YES;
        _actorBgView.hidden = YES;
    }
    return _actorBgView;
}

- (CAGradientLayer *)gradientLayer {
    if (!_gradientLayer) {
        _gradientLayer = [CAGradientLayer layer];
        _gradientLayer.locations = @[@(0), @(1.0)];
        _gradientLayer.startPoint = CGPointMake(0, 0);
        _gradientLayer.endPoint = CGPointMake(1.0, 0);
    }
    return _gradientLayer;
}

- (UILabel *)actorLabel {
    if (!_actorLabel) {
        _actorLabel = [[UILabel alloc] init];
        _actorLabel.font = [UIFont systemFontOfSize:10];
        _actorLabel.textColor = [UIColor whiteColor];
        _actorLabel.textAlignment = NSTextAlignmentCenter;
    }
    return _actorLabel;
}

- (UILabel *)nickNameLabel {
    if (!_nickNameLabel) {
        _nickNameLabel = [[UILabel alloc] init];
        _nickNameLabel.font = [UIFont systemFontOfSize:14];
        _nickNameLabel.numberOfLines = 2;
        _nickNameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _nickNameLabel.textColor = [PLVColorUtil colorFromHexString:@"#000000" alpha:0.8];
    }
    return _nickNameLabel;
}

- (UILabel *)localUserLabel {
    if (!_localUserLabel) {
        _localUserLabel = [[UILabel alloc] init];
        _localUserLabel.font = [UIFont fontWithName:@"PingFangSC-Regula" size:14];
        _localUserLabel.textColor = [PLVColorUtil colorFromHexString:@"#000000" alpha:0.8];
        _localUserLabel.text = PLVLocalizedString(@"（我）");
        _localUserLabel.hidden = YES;
    }
    return _localUserLabel;
}

#pragma mark - [ Private Method ]

#pragma mark UI

/// 通过参数获取头衔渐变色首尾颜色
- (void)getActorBgColorWithUserType:(PLVRoomUserType)userType
                         startColor:(UIColor **)startColor
                           endColor:(UIColor **)endColor {
    NSString *startColorHexString = nil;
    NSString *endColorHexString = nil;
    switch (userType) {
        case PLVRoomUserTypeGuest:
            startColorHexString = @"#FF2851";
            endColorHexString = @"#FE3182";
            break;
        case PLVRoomUserTypeTeacher:
            startColorHexString = @"#FFB95A";
            endColorHexString = @"#FFA336";
            break;
        case PLVRoomUserTypeAssistant:
            startColorHexString = @"#3B7DFE";
            endColorHexString = @"#75A2FE";
            break;
        case PLVRoomUserTypeManager:
            startColorHexString = @"#32B6BF";
            endColorHexString = @"#35C4CF";
            break;
        default:
            break;
    }
    *startColor = PLV_UIColorFromRGB(startColorHexString);
    *endColor = PLV_UIColorFromRGB(endColorHexString);
}

@end
