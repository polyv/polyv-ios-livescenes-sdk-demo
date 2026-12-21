#import "PLVLCOnlineListViewCell.h"
#import "PLVRoomDataManager.h"
#import "PLVMultiLanguageManager.h"
#import "PLVUserBadgeRenderer.h"
#import <SDWebImage/UIImageView+WebCache.h>

@interface PLVLCOnlineListViewCell ()
@property (nonatomic, strong) UIImageView *avatarImageView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) PLVChatUser *user;
@property (nonatomic, assign) BOOL landscape;
@end

@implementation PLVLCOnlineListViewCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if (self = [super initWithStyle:style reuseIdentifier:reuseIdentifier]) {
        self.backgroundColor = UIColor.clearColor;
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        _avatarImageView = [UIImageView new];
        _avatarImageView.layer.cornerRadius = 17;
        _avatarImageView.clipsToBounds = YES;
        [self.contentView addSubview:_avatarImageView];
        _nameLabel = [UILabel new];
        _nameLabel.numberOfLines = 2;
        _nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [self.contentView addSubview:_nameLabel];
        __weak typeof(self) weakSelf = self;
        [PLVUserBadgeRenderer observeChangesForView:self refresh:^{ [weakSelf updateUser:weakSelf.user isLandscape:weakSelf.landscape]; }];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat margin = UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad ? 32 : 16;
    self.avatarImageView.frame = CGRectMake(margin, (self.bounds.size.height - 34) / 2, 34, 34);
    CGFloat x = CGRectGetMaxX(self.avatarImageView.frame) + 12;
    self.nameLabel.frame = CGRectMake(x, 4, MAX(0, self.bounds.size.width - x - margin), MAX(0, self.bounds.size.height - 8));
}
- (void)updateUser:(PLVChatUser *)user { [self updateUser:user isLandscape:NO]; }
- (void)updateUser:(PLVChatUser *)user isLandscape:(BOOL)isLandscape {
    if (!user) { return; }
    self.user = user;
    self.landscape = isLandscape;
    PLVRoomData *room = [PLVRoomDataManager sharedManager].roomData;
    [self.avatarImageView sd_setImageWithURL:[NSURL URLWithString:user.avatarUrl]];
    NSString *name = [user getDisplayNickname:room.menuInfo.hideViewerNicknameEnabled loginUserId:room.roomUser.viewerId] ?: @"";
    if ([user.userId isEqualToString:room.roomUser.viewerId]) { name = [name stringByAppendingString:PLVLocalizedString(@"（我）")]; }
    UIColor *color = [(isLandscape ? UIColor.blackColor : UIColor.whiteColor) colorWithAlphaComponent:isLandscape ? 0.8 : 1];
    NSMutableAttributedString *text = [[NSMutableAttributedString alloc] initWithString:[name stringByAppendingString:@" "] attributes:@{NSFontAttributeName:[UIFont systemFontOfSize:14], NSForegroundColorAttributeName:color}];
    [text appendAttributedString:[PLVUserBadgeRenderer badgesForUser:user dark:!isLandscape]];
    self.nameLabel.attributedText = text;
    [self setNeedsLayout];
}
@end
