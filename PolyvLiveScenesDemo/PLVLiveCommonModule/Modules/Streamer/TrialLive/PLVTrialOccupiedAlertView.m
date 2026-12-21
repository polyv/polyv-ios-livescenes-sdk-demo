//
//  PLVTrialOccupiedAlertView.m
//  PolyvLiveScenesDemo
//
//  Created by PLV on 2026/11/26.
//  Copyright © 2026 PLV. All rights reserved.
//

#import "PLVTrialOccupiedAlertView.h"
#import "PLVMultiLanguageManager.h"
#import <PLVFoundationSDK/PLVFoundationSDK.h>

static NSString *const kPLVTrialOccupiedCellId = @"PLVTrialOccupiedCell";

@interface PLVTrialOccupiedCell : UITableViewCell

@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *channelIdLabel;
@property (nonatomic, strong) UIView *separatorLine;

- (void)configWithModel:(PLVTrialOccupiedChannelModel *)model showSeparator:(BOOL)showSeparator;

@end

@implementation PLVTrialOccupiedCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.backgroundColor = [UIColor whiteColor];

        _nameLabel = [[UILabel alloc] init];
        _nameLabel.font = [UIFont systemFontOfSize:13];
        _nameLabel.textColor = PLV_UIColorFromRGB(@"#303133");
        _nameLabel.numberOfLines = 2;
        [self.contentView addSubview:_nameLabel];

        _channelIdLabel = [[UILabel alloc] init];
        _channelIdLabel.font = [UIFont systemFontOfSize:13];
        _channelIdLabel.textColor = PLV_UIColorFromRGB(@"#666666");
        _channelIdLabel.textAlignment = NSTextAlignmentRight;
        [self.contentView addSubview:_channelIdLabel];

        _separatorLine = [[UIView alloc] init];
        _separatorLine.backgroundColor = PLV_UIColorFromRGB(@"#EBEEF5");
        [self.contentView addSubview:_separatorLine];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = CGRectGetWidth(self.contentView.bounds);
    CGFloat height = CGRectGetHeight(self.contentView.bounds);
    CGFloat idWidth = 96.0;
    CGFloat padding = 12.0;
    self.channelIdLabel.frame = CGRectMake(width - padding - idWidth, 0, idWidth, height);
    self.nameLabel.frame = CGRectMake(padding, 0, MAX(0, width - padding * 2 - idWidth - 8.0), height);
    self.separatorLine.frame = CGRectMake(0, height - 0.5, width, 0.5);
}

- (void)configWithModel:(PLVTrialOccupiedChannelModel *)model showSeparator:(BOOL)showSeparator {
    NSString *displayName = [PLVFdUtil checkStringUseable:model.channelName] ? model.channelName : model.channelId;
    self.nameLabel.text = displayName ?: @"";
    self.channelIdLabel.text = model.channelId ?: @"";
    self.separatorLine.hidden = !showSeparator;
}

@end

@interface PLVTrialOccupiedAlertView () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, strong) UIView *cardView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *descriptionLabel;
@property (nonatomic, strong) UILabel *guidanceLabel;
@property (nonatomic, strong) UILabel *listTitleLabel;
@property (nonatomic, strong) UIView *tableContainerView;
@property (nonatomic, strong) UIView *tableHeaderView;
@property (nonatomic, strong) UILabel *headerNameLabel;
@property (nonatomic, strong) UILabel *headerIdLabel;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIButton *confirmButton;
@property (nonatomic, copy) NSArray<PLVTrialOccupiedChannelModel *> *occupiedChannels;

@end

@implementation PLVTrialOccupiedAlertView

+ (void)showWithStatus:(nullable PLVTrialLiveStatusModel *)status
                inView:(nullable UIView *)containerView {
    plv_dispatch_main_async_safe(^{
        UIView *hostView = containerView;
        if (!hostView) {
            if (@available(iOS 13.0, *)) {
                for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
                    if (scene.activationState == UISceneActivationStateForegroundActive &&
                        [scene isKindOfClass:[UIWindowScene class]]) {
                        for (UIWindow *window in scene.windows) {
                            if (window.isKeyWindow) {
                                hostView = window;
                                break;
                            }
                        }
                    }
                    if (hostView) { break; }
                }
            }
            if (!hostView) {
                hostView = [UIApplication sharedApplication].delegate.window;
            }
        }
        if (!hostView) {
            return;
        }

        // 避免重复叠加展示
        for (UIView *subview in hostView.subviews) {
            if ([subview isKindOfClass:[PLVTrialOccupiedAlertView class]]) {
                [subview removeFromSuperview];
            }
        }

        PLVTrialOccupiedAlertView *alertView = [[PLVTrialOccupiedAlertView alloc] initWithFrame:hostView.bounds status:status];
        alertView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [hostView addSubview:alertView];
    });
}

- (instancetype)initWithFrame:(CGRect)frame status:(nullable PLVTrialLiveStatusModel *)status {
    self = [super initWithFrame:frame];
    if (self) {
        _occupiedChannels = status.occupiedChannels ?: @[];
        NSInteger maxSessions = (status && status.maxConcurrentSessions > 0) ? status.maxConcurrentSessions : 10;
        [self setupUIWithMaxSessions:maxSessions];
    }
    return self;
}

- (void)setupUIWithMaxSessions:(NSInteger)maxSessions {
    self.backgroundColor = PLV_UIColorFromRGBA(@"#000000", 0.55);

    _cardView = [[UIView alloc] init];
    _cardView.backgroundColor = [UIColor whiteColor];
    _cardView.layer.cornerRadius = 10.0;
    _cardView.clipsToBounds = YES;
    [self addSubview:_cardView];

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.font = [UIFont boldSystemFontOfSize:16];
    _titleLabel.textColor = PLV_UIColorFromRGB(@"#303133");
    _titleLabel.text = PLVLocalizedString(@"同时开播场次已达上限");
    [_cardView addSubview:_titleLabel];

    _descriptionLabel = [[UILabel alloc] init];
    _descriptionLabel.font = [UIFont systemFontOfSize:14];
    _descriptionLabel.textColor = PLV_UIColorFromRGB(@"#303133");
    _descriptionLabel.numberOfLines = 0;
    _descriptionLabel.text = [NSString stringWithFormat:PLVLocalizedString(@"当前账号同时开播已达 %ld 场。请结束部分直播后重试，或联系对应商务申请开通。"), (long)maxSessions];
    [_cardView addSubview:_descriptionLabel];

    _guidanceLabel = [[UILabel alloc] init];
    _guidanceLabel.font = [UIFont systemFontOfSize:12];
    _guidanceLabel.textColor = PLV_UIColorFromRGB(@"#666666");
    _guidanceLabel.numberOfLines = 0;
    _guidanceLabel.text = PLVLocalizedString(@"如需增加同时开播场次，请联系对应商务申请开通。");
    [_cardView addSubview:_guidanceLabel];

    _listTitleLabel = [[UILabel alloc] init];
    _listTitleLabel.font = [UIFont systemFontOfSize:13];
    _listTitleLabel.textColor = PLV_UIColorFromRGB(@"#666666");
    _listTitleLabel.text = [NSString stringWithFormat:PLVLocalizedString(@"正在直播的频道（%lu）"), (unsigned long)self.occupiedChannels.count];
    [_cardView addSubview:_listTitleLabel];

    _tableContainerView = [[UIView alloc] init];
    _tableContainerView.layer.borderColor = PLV_UIColorFromRGB(@"#EBEEF5").CGColor;
    _tableContainerView.layer.borderWidth = 1.0;
    _tableContainerView.layer.cornerRadius = 4.0;
    _tableContainerView.clipsToBounds = YES;
    [_cardView addSubview:_tableContainerView];

    _tableHeaderView = [[UIView alloc] init];
    _tableHeaderView.backgroundColor = PLV_UIColorFromRGB(@"#F3F4F5");
    [_tableContainerView addSubview:_tableHeaderView];

    _headerNameLabel = [[UILabel alloc] init];
    _headerNameLabel.font = [UIFont boldSystemFontOfSize:13];
    _headerNameLabel.textColor = PLV_UIColorFromRGB(@"#666666");
    _headerNameLabel.text = PLVLocalizedString(@"频道名称");
    [_tableHeaderView addSubview:_headerNameLabel];

    _headerIdLabel = [[UILabel alloc] init];
    _headerIdLabel.font = [UIFont boldSystemFontOfSize:13];
    _headerIdLabel.textColor = PLV_UIColorFromRGB(@"#666666");
    _headerIdLabel.textAlignment = NSTextAlignmentRight;
    _headerIdLabel.text = PLVLocalizedString(@"频道号");
    [_tableHeaderView addSubview:_headerIdLabel];

    _tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    _tableView.rowHeight = 40.0;
    _tableView.backgroundColor = [UIColor whiteColor];
    [_tableView registerClass:[PLVTrialOccupiedCell class] forCellReuseIdentifier:kPLVTrialOccupiedCellId];
    [_tableContainerView addSubview:_tableView];

    _confirmButton = [UIButton buttonWithType:UIButtonTypeCustom];
    _confirmButton.backgroundColor = PLV_UIColorFromRGB(@"#3F76FC");
    _confirmButton.layer.cornerRadius = 6.0;
    _confirmButton.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    [_confirmButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [_confirmButton setTitle:PLVLocalizedString(@"知道了") forState:UIControlStateNormal];
    [_confirmButton addTarget:self action:@selector(confirmButtonAction) forControlEvents:UIControlEventTouchUpInside];
    [_cardView addSubview:_confirmButton];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGFloat totalW = CGRectGetWidth(self.bounds);
    CGFloat totalH = CGRectGetHeight(self.bounds);
    CGFloat cardWidth = MIN(totalW - 40.0, 420.0);
    CGFloat contentWidth = cardWidth - 40.0;
    CGFloat paddingX = 20.0;
    CGFloat cursorY = 20.0;

    self.titleLabel.frame = CGRectMake(paddingX, cursorY, contentWidth, 22.0);
    cursorY = CGRectGetMaxY(self.titleLabel.frame) + 12.0;

    CGSize descSize = [self.descriptionLabel sizeThatFits:CGSizeMake(contentWidth, CGFLOAT_MAX)];
    self.descriptionLabel.frame = CGRectMake(paddingX, cursorY, contentWidth, ceil(descSize.height));
    cursorY = CGRectGetMaxY(self.descriptionLabel.frame) + 8.0;

    CGSize guidanceSize = [self.guidanceLabel sizeThatFits:CGSizeMake(contentWidth, CGFLOAT_MAX)];
    self.guidanceLabel.frame = CGRectMake(paddingX, cursorY, contentWidth, ceil(guidanceSize.height));
    cursorY = CGRectGetMaxY(self.guidanceLabel.frame) + 14.0;

    BOOL hasChannels = self.occupiedChannels.count > 0;
    self.listTitleLabel.hidden = !hasChannels;
    self.tableContainerView.hidden = !hasChannels;

    CGFloat maxCardHeight = totalH - 64.0;
    CGFloat buttonAreaHeight = 40.0 + 36.0;

    if (hasChannels) {
        self.listTitleLabel.frame = CGRectMake(paddingX, cursorY, contentWidth, 18.0);
        cursorY = CGRectGetMaxY(self.listTitleLabel.frame) + 8.0;

        CGFloat headerHeight = 36.0;
        CGFloat desiredRowsHeight = MIN(self.occupiedChannels.count, 5) * 40.0;
        CGFloat availableTableHeight = MAX(80.0, maxCardHeight - cursorY - buttonAreaHeight);
        CGFloat containerHeight = MIN(headerHeight + desiredRowsHeight, availableTableHeight);

        self.tableContainerView.frame = CGRectMake(paddingX, cursorY, contentWidth, containerHeight);
        self.tableHeaderView.frame = CGRectMake(0, 0, contentWidth, headerHeight);
        CGFloat idWidth = 96.0;
        self.headerIdLabel.frame = CGRectMake(contentWidth - 12.0 - idWidth, 0, idWidth, headerHeight);
        self.headerNameLabel.frame = CGRectMake(12.0, 0, MAX(0, contentWidth - 24.0 - idWidth - 8.0), headerHeight);
        self.tableView.frame = CGRectMake(0, headerHeight, contentWidth, MAX(0, containerHeight - headerHeight));

        cursorY = CGRectGetMaxY(self.tableContainerView.frame) + 16.0;
    }

    CGFloat buttonWidth = 104.0;
    self.confirmButton.frame = CGRectMake(cardWidth - paddingX - buttonWidth, cursorY, buttonWidth, 38.0);
    CGFloat cardHeight = CGRectGetMaxY(self.confirmButton.frame) + 20.0;
    self.cardView.frame = CGRectMake((totalW - cardWidth) / 2.0, (totalH - cardHeight) / 2.0, cardWidth, cardHeight);
}

- (void)confirmButtonAction {
    [self removeFromSuperview];
}

#pragma mark - UITableViewDataSource

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.occupiedChannels.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    PLVTrialOccupiedCell *cell = [tableView dequeueReusableCellWithIdentifier:kPLVTrialOccupiedCellId forIndexPath:indexPath];
    PLVTrialOccupiedChannelModel *model = self.occupiedChannels[indexPath.row];
    BOOL showSeparator = (indexPath.row + 1 < self.occupiedChannels.count);
    [cell configWithModel:model showSeparator:showSeparator];
    return cell;
}

@end
