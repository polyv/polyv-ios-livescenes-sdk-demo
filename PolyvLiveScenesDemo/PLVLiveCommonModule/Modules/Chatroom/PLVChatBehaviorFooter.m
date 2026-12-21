#import "PLVUserBadgeRenderer.h"
#import "PLVChatBehaviorFooter.h"
#import "PLVRoomDataManager.h"
#import "PLVMultiLanguageManager.h"

@interface PLVChatBehaviorFooter ()
@property (nonatomic, weak) UITableView *tableView;
@property (nonatomic, weak) UIView *visibilityContainer;
@property (nonatomic, strong) PLVChatBehaviorReminder *reminder;
@property (nonatomic, copy) NSString *owner;
@property (nonatomic, strong) UIView *footer;
@property (nonatomic, strong) UIView *bubble;
@property (nonatomic, strong) UILabel *nickLabel;
@property (nonatomic, strong) UILabel *levelLabel;
@property (nonatomic, copy) NSArray<PLVUserLevel *> *levels;
@property (nonatomic, strong) UILabel *actionLabel;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, assign) BOOL updating;
@property (nonatomic, assign) BOOL applicationActive;
@property (nonatomic, assign) PLVChatBehaviorFooterStyle style;
@end

@implementation PLVChatBehaviorFooter

- (instancetype)initWithTableView:(UITableView *)tableView
             visibilityContainer:(UIView *)visibilityContainer
                        reminder:(PLVChatBehaviorReminder *)reminder
                           style:(PLVChatBehaviorFooterStyle)style {
    if (self = [super init]) {
        _tableView = tableView;
        _visibilityContainer = visibilityContainer;
        _reminder = reminder;
        _style = style;
        _owner = NSUUID.UUID.UUIDString;
        _applicationActive = UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
        _footer = [UIView new];
        _footer.userInteractionEnabled = NO;
        _bubble = [UIView new];
        _bubble.layer.cornerRadius = 12;
        [_footer addSubview:_bubble];
        _levelLabel = [UILabel new];
        _levelLabel.clipsToBounds = YES;
        [_bubble addSubview:_levelLabel];
        _nickLabel = [UILabel new];
        _nickLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [_bubble addSubview:_nickLabel];
        _actionLabel = [UILabel new];
        _actionLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [_bubble addSubview:_actionLabel];

        NSNotificationCenter *notificationCenter = NSNotificationCenter.defaultCenter;
        [notificationCenter addObserver:self
                               selector:@selector(update)
                                   name:PLVChatBehaviorReminderDidChangeNotification
                                 object:reminder];
        [notificationCenter addObserver:self
                               selector:@selector(applicationHidden)
                                   name:UIApplicationWillResignActiveNotification
                                 object:nil];
        [notificationCenter addObserver:self
                               selector:@selector(applicationShown)
                                   name:UIApplicationDidBecomeActiveNotification
                                 object:nil];
        __weak typeof(self) weakSelf = self;
        _timer = [NSTimer timerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) {
            (void)timer;
            [weakSelf update];
        }];
        [NSRunLoop.mainRunLoop addTimer:_timer forMode:NSRunLoopCommonModes];
    }
    return self;
}

- (void)dealloc {
    [_timer invalidate];
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_reminder removeOwner:_owner];
    if (_tableView.tableFooterView == _footer) {
        _tableView.tableFooterView = nil;
    }
}

- (void)applicationHidden {
    self.applicationActive = NO;
    [self.reminder setVisible:NO forOwner:self.owner];
    [self update];
}

- (void)applicationShown {
    self.applicationActive = YES;
    [self update];
}

- (void)update {
    if (self.updating) {
        return;
    }
    self.updating = YES;

    UITableView *table = self.tableView;
    PLVRoomData *room = [PLVRoomDataManager sharedManager].roomData;
    BOOL visible = [self isChatVisibleForRoom:room];
    self.reminder.enabled = room.menuInfo.effect.chatBehaviorMessageEnabled;
    [self.reminder setVisible:visible forOwner:self.owner];
    [self.reminder tick];

    PLVChatBehaviorItem *item = self.reminder.currentItem;
    BOOL atBottom = [self isTableAtBottom:table];
    BOOL attached = table.tableFooterView == self.footer;
    // 浏览历史时保留已挂载 footer 的空间，避免改变滚动位置；内容仅在底部显示。
    BOOL shouldAttach = visible && item && self.reminder.historyReady && (atBottom || attached);
    if (shouldAttach) {
        [self updateContentForItem:item room:room];
        CGSize footerSize = [self layoutContentForTable:table];
        self.footer.hidden = !atBottom;
        [self attachFooterToTable:table
                            size:footerSize
                        atBottom:atBottom
                 alreadyAttached:attached];
    } else if (attached) {
        [self detachFooterFromTable:table];
    }

    self.updating = NO;
}

- (BOOL)isChatVisibleForRoom:(PLVRoomData *)room {
    UITableView *table = self.tableView;
    UIView *container = self.visibilityContainer;
    // 底部对齐的空列表可以为零高度，可见性应依据稳定的聊天容器判断。
    BOOL visible = container.window &&
                   table.window == container.window &&
                   [table isDescendantOfView:container] &&
                   !table.hidden &&
                   table.alpha > 0.01 &&
                   self.applicationActive &&
                   room.videoType == PLVChannelVideoType_Live;
    CGRect containerFrameInWindow = [container convertRect:container.bounds toView:container.window];
    if (!CGRectIntersectsRect(containerFrameInWindow, container.window.bounds)) {
        visible = NO;
    }
    for (UIView *view = container; view; view = view.superview) {
        if (view.hidden || view.alpha <= 0.01 || CGRectIsEmpty(view.bounds)) {
            visible = NO;
            break;
        }
        if (view.clipsToBounds) {
            CGRect containerFrameInView = [container convertRect:container.bounds toView:view];
            if (!CGRectIntersectsRect(containerFrameInView, view.bounds)) {
                visible = NO;
                break;
            }
        }
    }
    if (self.getChatVisible && !self.getChatVisible()) {
        visible = NO;
    }
    return visible;
}

- (BOOL)isTableAtBottom:(UITableView *)table {
    CGFloat bottom = MAX(-table.adjustedContentInset.top,
                         table.contentSize.height + table.adjustedContentInset.bottom - CGRectGetHeight(table.bounds));
    // 空列表没有可浏览的历史；即使继承了安全区 inset，也应视为位于底部。
    return table.contentSize.height <= 0 || table.contentOffset.y >= bottom - 1;
}

- (NSString *)actionForItem:(PLVChatBehaviorItem *)item {
    switch (item.kind) {
        case PLVChatBehaviorKindVisit:
            return PLVLocalizedString(@"来了");
        case PLVChatBehaviorKindLike:
            if (item.count > 1) {
                return [NSString stringWithFormat:@"%@×%llu",
                        PLVLocalizedString(@"赞了"),
                        (unsigned long long)item.count];
            }
            return PLVLocalizedString(@"赞了");
        case PLVChatBehaviorKindShare:
            return PLVLocalizedString(@"分享了直播");
        case PLVChatBehaviorKindFollow:
            return PLVLocalizedString(@"关注了主讲");
        case PLVChatBehaviorKindReconnect:
            return PLVLocalizedString(@"聊天室重新连接成功");
    }
    return @"";
}

- (void)updateContentForItem:(PLVChatBehaviorItem *)item room:(PLVRoomData *)room {
    NSString *nick = item.user[@"nick"] ?: @"";
    if (room.menuInfo.hideViewerNicknameEnabled &&
        nick.length &&
        ![item.user[@"userId"] isEqual:room.roomUser.viewerId]) {
        // 与 Web 一致，昵称隐藏按 UTF-16 字符数量处理。
        NSString *firstCharacter = [nick substringToIndex:1];
        NSString *stars = [@"" stringByPaddingToLength:nick.length - 1 withString:@"*" startingAtIndex:0];
        nick = [firstCharacter stringByAppendingString:stars];
    }
    self.levels = [PLVUserLevel levelsWithValue:item.user[@"userLevels"]];
    self.nickLabel.text = nick;
    self.actionLabel.text = [self actionForItem:item];
    self.footer.isAccessibilityElement = YES;
    self.footer.accessibilityLabel = nick.length
        ? [NSString stringWithFormat:@"%@ %@", nick, self.actionLabel.text]
        : self.actionLabel.text;

    // 两种观看场景的聊天区均使用深色背景，不跟随系统外观切换。
    self.nickLabel.textColor = [UIColor.whiteColor colorWithAlphaComponent:0.6];
    self.actionLabel.textColor = UIColor.whiteColor;
    self.bubble.backgroundColor = [UIColor.blackColor colorWithAlphaComponent:0.2];
}

- (CGSize)layoutContentForTable:(UITableView *)table {
    // 沿用各原生聊天场景的字号及文字内边距；竖屏提醒不预留头像占位。
    CGFloat fontSize = 14;
    CGFloat left = 0;
    CGFloat right = 0;
    CGFloat textPaddingX = 12;
    CGFloat textPaddingY = 4;
    if (self.style == PLVChatBehaviorFooterStyleCloudClassPortrait) {
        CGFloat horizontalMargin = UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad ? 20 : 16;
        fontSize = 16;
        left = horizontalMargin;
        right = horizontalMargin;
        textPaddingY = 8;
    } else if (self.style == PLVChatBehaviorFooterStyleEcommerce) {
        fontSize = 12;
        textPaddingX = 8;
    }
    UIFont *font = [UIFont systemFontOfSize:fontSize];
    self.nickLabel.font = font;
    self.actionLabel.font = font;

    CGFloat lineHeight = ceil(font.lineHeight);
    CGFloat bubbleHeight = lineHeight + textPaddingY * 2;
    CGFloat width = CGRectGetWidth(table.bounds);
    CGFloat available = MAX(0, width - left - right - textPaddingX * 2);
    CGSize actionSize = [self.actionLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, lineHeight)];
    CGFloat actionWidth = MIN(available, ceil(actionSize.width));
    self.levelLabel.attributedText = [PLVUserBadgeRenderer levels:self.levels dark:YES maximumWidth:available * 0.35];
    CGFloat levelWidth = MIN(available * 0.35, ceil([self.levelLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, lineHeight)].width));
    self.levelLabel.frame = CGRectMake(textPaddingX, textPaddingY, levelWidth, lineHeight);
    CGFloat gap = self.nickLabel.text.length ? 4 : 0;
    CGSize nickSize = [self.nickLabel sizeThatFits:CGSizeMake(CGFLOAT_MAX, lineHeight)];
    CGFloat nickWidth = MIN(82, MIN(MAX(0, available - actionWidth - gap - levelWidth), ceil(nickSize.width)));
    CGFloat bubbleWidth = MIN(MAX(0, width - left - right), levelWidth + nickWidth + gap + actionWidth + textPaddingX * 2);
    self.bubble.frame = CGRectMake(left, 0, bubbleWidth, bubbleHeight);
    self.nickLabel.frame = CGRectMake(textPaddingX + levelWidth, textPaddingY, nickWidth, lineHeight);
    self.actionLabel.frame = CGRectMake(textPaddingX + levelWidth + nickWidth + gap, textPaddingY, actionWidth, lineHeight);
    return CGSizeMake(width, bubbleHeight + 5);
}

- (void)attachFooterToTable:(UITableView *)table
                     size:(CGSize)size
                 atBottom:(BOOL)atBottom
          alreadyAttached:(BOOL)attached {
    // UITableView 管理 footer 的位置，消息行变化引起的纵坐标变化不属于尺寸变化。
    BOOL resized = !CGSizeEqualToSize(self.footer.bounds.size, size);
    if (!attached || resized) {
        CGRect frame = self.footer.frame;
        frame.size = size;
        self.footer.frame = frame;
        table.tableFooterView = self.footer;
        [self.visibilityContainer setNeedsLayout];
        [table layoutIfNeeded];
        if (atBottom && !table.dragging && !table.decelerating) {
            CGFloat offset = MAX(-table.adjustedContentInset.top,
                                 table.contentSize.height + table.adjustedContentInset.bottom - CGRectGetHeight(table.bounds));
            [table setContentOffset:CGPointMake(table.contentOffset.x, offset) animated:NO];
        }
    }
}

- (void)detachFooterFromTable:(UITableView *)table {
    table.tableFooterView = nil;
    [self.visibilityContainer setNeedsLayout];
}

@end
