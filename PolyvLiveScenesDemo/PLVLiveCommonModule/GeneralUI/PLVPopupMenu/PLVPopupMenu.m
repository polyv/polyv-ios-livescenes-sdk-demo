//
//  PLVPopupMenu.m
//  PolyvLiveScenesDemo
//
//  Created by Polyv on 2026/11/26.
//  Copyright © 2026 PLV. All rights reserved.
//

#import "PLVPopupMenu.h"
#import <PLVFoundationSDK/PLVColorUtil.h>

static const CGFloat kPLVPopupMenuItemHeight = 44.0;
static const CGFloat kPLVPopupMenuMinWidth = 112.0;
static const CGFloat kPLVPopupMenuHorizontalPadding = 14.0;
static const CGFloat kPLVPopupMenuIconSize = 18.0;
static const CGFloat kPLVPopupMenuIconTextGap = 10.0;
static const CGFloat kPLVPopupMenuCornerRadius = 6.0;
static const CGFloat kPLVPopupMenuVerticalOffset = 6.0;
static const CGFloat kPLVPopupMenuEdgeMargin = 8.0;
static const NSUInteger kPLVPopupMenuDefaultMaxVisibleCount = 5;
static NSString * const kPLVPopupMenuCellIdentifier = @"PLVPopupMenuCell";

#pragma mark - PLVPopupMenuItem

@implementation PLVPopupMenuItem

+ (instancetype)itemWithTitle:(NSString *)title
                        image:(UIImage * _Nullable)image
                      handler:(void (^ _Nullable)(void))handler {
    return [self itemWithTitle:title image:image sortOrder:0 handler:handler];
}

+ (instancetype)itemWithTitle:(NSString *)title
                        image:(UIImage * _Nullable)image
                    sortOrder:(NSInteger)sortOrder
                      handler:(void (^ _Nullable)(void))handler {
    PLVPopupMenuItem *item = [[self alloc] init];
    item.title = title ?: @"";
    item.image = image;
    item.sortOrder = sortOrder;
    item.handler = handler;
    return item;
}

@end

#pragma mark - PLVPopupMenuCell

@interface PLVPopupMenuCell : UITableViewCell

@property (nonatomic, strong) UIImageView *iconImageView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIView *separatorLine;

- (void)configureWithItem:(PLVPopupMenuItem *)item showSeparator:(BOOL)showSeparator;

@end

@implementation PLVPopupMenuCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.contentView.backgroundColor = [UIColor clearColor];

        UIView *selectedBg = [[UIView alloc] init];
        selectedBg.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
        self.selectedBackgroundView = selectedBg;

        _iconImageView = [[UIImageView alloc] init];
        _iconImageView.contentMode = UIViewContentModeScaleAspectFit;
        [self.contentView addSubview:_iconImageView];

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:12.0];
        _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [self.contentView addSubview:_titleLabel];

        _separatorLine = [[UIView alloc] init];
        _separatorLine.backgroundColor = [PLVColorUtil colorFromHexString:@"#535A66"];
        [self.contentView addSubview:_separatorLine];
    }
    return self;
}

- (void)configureWithItem:(PLVPopupMenuItem *)item showSeparator:(BOOL)showSeparator {
    self.iconImageView.image = item.image;
    self.iconImageView.hidden = (item.image == nil);
    self.titleLabel.text = item.title;
    self.titleLabel.textColor = item.titleColor ?: [PLVColorUtil colorFromHexString:@"#F0F1F5"];
    self.separatorLine.hidden = !showSeparator;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGFloat width = CGRectGetWidth(self.contentView.bounds);
    CGFloat height = CGRectGetHeight(self.contentView.bounds);
    CGFloat textX = kPLVPopupMenuHorizontalPadding;

    if (!self.iconImageView.hidden) {
        self.iconImageView.frame = CGRectMake(kPLVPopupMenuHorizontalPadding,
                                              (height - kPLVPopupMenuIconSize) / 2.0,
                                              kPLVPopupMenuIconSize,
                                              kPLVPopupMenuIconSize);
        textX = CGRectGetMaxX(self.iconImageView.frame) + kPLVPopupMenuIconTextGap;
    }

    self.titleLabel.frame = CGRectMake(textX,
                                       0,
                                       MAX(0, width - textX - kPLVPopupMenuHorizontalPadding),
                                       height);
    self.separatorLine.frame = CGRectMake(0, height - 0.5, width, 0.5);
}

@end

#pragma mark - PLVPopupMenu

@interface PLVPopupMenu () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, copy) NSArray<PLVPopupMenuItem *> *items;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, assign) CGFloat preferredMenuWidth;

@end

@implementation PLVPopupMenu

#pragma mark - [ Life Cycle ]

+ (instancetype)menuWithItems:(NSArray<PLVPopupMenuItem *> *)items {
    return [[self alloc] initWithItems:items];
}

- (instancetype)initWithItems:(NSArray<PLVPopupMenuItem *> *)items {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _maxVisibleCount = kPLVPopupMenuDefaultMaxVisibleCount;
        _items = [self sortedItemsFromArray:items];
        self.backgroundColor = [UIColor clearColor];
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self setupUI];
    }
    return self;
}

#pragma mark - [ Public Method ]

- (void)showInView:(UIView *)superView sourceView:(UIView *)sourceView {
    if (!superView || !sourceView || self.items.count == 0) {
        return;
    }

    self.frame = superView.bounds;
    [superView addSubview:self];

    CGFloat maxMenuWidth = MAX(kPLVPopupMenuMinWidth, CGRectGetWidth(superView.bounds) - kPLVPopupMenuEdgeMargin * 2);
    CGFloat finalWidth = MIN(self.preferredMenuWidth, maxMenuWidth);

    CGRect sourceRect = [sourceView convertRect:sourceView.bounds toView:superView];
    CGFloat safeTop = 0;
    CGFloat safeBottom = 0;
    if (@available(iOS 11.0, *)) {
        safeTop = superView.safeAreaInsets.top;
        safeBottom = superView.safeAreaInsets.bottom;
    }

    CGFloat totalContentHeight = self.items.count * kPLVPopupMenuItemHeight;
    NSUInteger visibleLimit = MAX((NSUInteger)1, self.maxVisibleCount);
    CGFloat maxHeightByCount = visibleLimit * kPLVPopupMenuItemHeight;
    CGFloat spaceBelow = CGRectGetHeight(superView.bounds) - safeBottom - kPLVPopupMenuEdgeMargin - (CGRectGetMaxY(sourceRect) + kPLVPopupMenuVerticalOffset);
    CGFloat spaceAbove = CGRectGetMinY(sourceRect) - kPLVPopupMenuVerticalOffset - (safeTop + kPLVPopupMenuEdgeMargin);

    CGFloat desiredHeight = MIN(totalContentHeight, maxHeightByCount);
    BOOL showBelow = (spaceBelow >= desiredHeight) || (spaceBelow >= spaceAbove);
    CGFloat availableSpace = MAX(kPLVPopupMenuItemHeight, showBelow ? spaceBelow : spaceAbove);
    CGFloat finalHeight = MIN(desiredHeight, availableSpace);

    // 默认右对齐 sourceView，并在其下方 6pt 处展示；底部空间不足时翻至上方
    CGFloat originX = CGRectGetMaxX(sourceRect) - finalWidth;
    originX = MAX(kPLVPopupMenuEdgeMargin, MIN(originX, CGRectGetWidth(superView.bounds) - kPLVPopupMenuEdgeMargin - finalWidth));

    CGFloat originY = showBelow
        ? (CGRectGetMaxY(sourceRect) + kPLVPopupMenuVerticalOffset)
        : MAX(safeTop + kPLVPopupMenuEdgeMargin, CGRectGetMinY(sourceRect) - kPLVPopupMenuVerticalOffset - finalHeight);

    self.tableView.frame = CGRectMake(originX, originY, finalWidth, finalHeight);
    self.tableView.scrollEnabled = (totalContentHeight > finalHeight + 0.5);
    [self.tableView reloadData];
}

- (void)dismiss {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self dismiss];
        });
        return;
    }
    if (!self.superview) {
        return;
    }
    void (^handler)(void) = self.dismissHandler;
    self.dismissHandler = nil;
    [self removeFromSuperview];
    if (handler) {
        handler();
    }
}

#pragma mark - [ Override ]

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *touch = [touches anyObject];
    CGPoint point = [touch locationInView:self];
    if (!CGRectContainsPoint(self.tableView.frame, point)) {
        [self dismiss];
    }
}

#pragma mark - [ Private Method ]

- (NSArray<PLVPopupMenuItem *> *)sortedItemsFromArray:(NSArray<PLVPopupMenuItem *> *)items {
    if (items.count <= 1) {
        return items ? [items copy] : @[];
    }
    return [items sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(PLVPopupMenuItem *a, PLVPopupMenuItem *b) {
        if (a.sortOrder < b.sortOrder) {
            return NSOrderedAscending;
        }
        if (a.sortOrder > b.sortOrder) {
            return NSOrderedDescending;
        }
        return NSOrderedSame;
    }];
}

- (void)setupUI {
    UIFont *titleFont = [UIFont systemFontOfSize:12.0];
    CGFloat maxRowWidth = kPLVPopupMenuMinWidth;
    for (PLVPopupMenuItem *item in self.items) {
        CGSize textSize = [item.title sizeWithAttributes:@{NSFontAttributeName: titleFont}];
        CGFloat rowWidth = kPLVPopupMenuHorizontalPadding * 2 + ceil(textSize.width);
        if (item.image) {
            rowWidth += kPLVPopupMenuIconSize + kPLVPopupMenuIconTextGap;
        }
        maxRowWidth = MAX(maxRowWidth, rowWidth);
    }
    self.preferredMenuWidth = maxRowWidth;

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.backgroundColor = [PLVColorUtil colorFromHexString:@"#373C46"];
    self.tableView.layer.borderColor = [PLVColorUtil colorFromHexString:@"#535A66"].CGColor;
    self.tableView.layer.borderWidth = 1.0;
    self.tableView.layer.cornerRadius = kPLVPopupMenuCornerRadius;
    self.tableView.layer.masksToBounds = YES;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = kPLVPopupMenuItemHeight;
    self.tableView.showsVerticalScrollIndicator = NO;
    self.tableView.bounces = NO;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    if (@available(iOS 11.0, *)) {
        self.tableView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    }
    if (@available(iOS 15.0, *)) {
        self.tableView.sectionHeaderTopPadding = 0;
    }
    [self.tableView registerClass:[PLVPopupMenuCell class] forCellReuseIdentifier:kPLVPopupMenuCellIdentifier];
    [self addSubview:self.tableView];
}

#pragma mark - [ UITableViewDataSource & UITableViewDelegate ]

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    PLVPopupMenuCell *cell = [tableView dequeueReusableCellWithIdentifier:kPLVPopupMenuCellIdentifier forIndexPath:indexPath];
    PLVPopupMenuItem *item = self.items[indexPath.row];
    BOOL showSeparator = (indexPath.row + 1 < (NSInteger)self.items.count);
    [cell configureWithItem:item showSeparator:showSeparator];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
    if (indexPath.row < 0 || indexPath.row >= (NSInteger)self.items.count) {
        [self dismiss];
        return;
    }
    void (^actionHandler)(void) = self.items[indexPath.row].handler;
    self.dismissHandler = nil;
    [self removeFromSuperview];
    if (actionHandler) {
        actionHandler();
    }
}

@end
