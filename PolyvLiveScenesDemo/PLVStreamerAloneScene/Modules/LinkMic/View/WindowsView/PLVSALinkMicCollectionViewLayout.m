#import "PLVSALinkMicCollectionViewLayout.h"

#if DEBUG
#import <PLVFoundationSDK/PLVColorUtil.h>

static NSString *const PLVSAVirtualWindowKind = @"PLVSAVirtualWindow";

@interface PLVSAVirtualWindow : UICollectionReusableView
@property (nonatomic, strong) UILabel *label;
@end

@implementation PLVSAVirtualWindow
- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
        self.userInteractionEnabled = NO;
        _label = [[UILabel alloc] initWithFrame:self.bounds];
        _label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _label.textAlignment = NSTextAlignmentCenter;
        _label.textColor = UIColor.whiteColor;
        [self addSubview:_label];
    }
    return self;
}

- (void)applyLayoutAttributes:(UICollectionViewLayoutAttributes *)attributes {
    [super applyLayoutAttributes:attributes];
    NSUInteger index = attributes.indexPath.item;
    NSArray *colors = @[@"#254C78", @"#16605F", @"#564681", @"#844D44"];
    self.backgroundColor = [PLVColorUtil colorFromHexString:colors[index % colors.count]];
    self.label.text = [NSString stringWithFormat:NSLocalizedString(@"模拟 %lu", nil), (unsigned long)index + 1];
    CGFloat size = MIN(18, MIN(attributes.size.height * 0.35, attributes.size.width * 0.21));
    self.label.font = [UIFont systemFontOfSize:MAX(1, size)];
}
@end
#endif

@implementation PLVSALinkMicCollectionViewLayout

#if DEBUG
- (instancetype)init {
    if (self = [super init]) {
        [self registerClass:PLVSAVirtualWindow.class forDecorationViewOfKind:PLVSAVirtualWindowKind];
    }
    return self;
}

- (UICollectionViewLayoutAttributes *)layoutAttributesForDecorationViewOfKind:(NSString *)kind
                                                                  atIndexPath:(NSIndexPath *)indexPath {
    if (![kind isEqualToString:PLVSAVirtualWindowKind] || indexPath.item >= self.virtualItemCount ||
        self.virtualItemCount > self.layoutResult.items.count) { return nil; }
    NSUInteger offset = self.layoutResult.items.count - self.virtualItemCount;
    PLVRTCStreamerLayoutItem *item = self.layoutResult.items[offset + indexPath.item];
    UICollectionViewLayoutAttributes *attributes = [UICollectionViewLayoutAttributes
        layoutAttributesForDecorationViewOfKind:kind withIndexPath:indexPath];
    attributes.frame = [self viewFrameForCanvasFrame:item.frame];
    attributes.zIndex = item.zIndex;
    attributes.hidden = self.collapsed && self.layoutResult.supportsLocalCollapse;
    return attributes;
}
#endif

- (void)setLayoutResult:(PLVRTCStreamerLayoutResult *)layoutResult {
    _layoutResult = layoutResult;
    [self invalidateLayout];
}

- (void)setCollapsed:(BOOL)collapsed {
    _collapsed = collapsed;
    [self invalidateLayout];
}

- (CGSize)collectionViewContentSize { return self.collectionView.bounds.size; }

- (BOOL)shouldInvalidateLayoutForBoundsChange:(CGRect)newBounds {
    return !CGSizeEqualToSize(newBounds.size, self.collectionView.bounds.size);
}

- (CGRect)viewFrameForCanvasFrame:(CGRect)frame {
    CGSize canvas = self.layoutResult.canvasSize, view = self.collectionView.bounds.size;
    if (canvas.width <= 0 || canvas.height <= 0) { return CGRectZero; }
    CGFloat scale = MIN(view.width / canvas.width, view.height / canvas.height);
    CGFloat x = (view.width - canvas.width * scale) / 2;
    // 竖屏连麦画布底边贴合安全区，单人预览和横屏继续居中。
    BOOL alignBottom = canvas.height > canvas.width && self.layoutResult.items.count > 1;
    CGFloat y = (view.height - canvas.height * scale) * (alignBottom ? 1 : 0.5);
    return CGRectMake(x + frame.origin.x * scale, y + frame.origin.y * scale,
                      frame.size.width * scale, frame.size.height * scale);
}

- (UICollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.item >= self.layoutResult.items.count) { return nil; }
#if DEBUG
    if (indexPath.item + self.virtualItemCount >= self.layoutResult.items.count) { return nil; }
#endif
    PLVRTCStreamerLayoutItem *item = self.layoutResult.items[indexPath.item];
    UICollectionViewLayoutAttributes *attributes = [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:indexPath];
    BOOL collapsed = self.collapsed && self.layoutResult.supportsLocalCollapse;
    CGRect frame = item.frame;
    if (collapsed && item.isPrimary) {
        CGSize canvas = self.layoutResult.canvasSize;
        CGFloat width = MIN(canvas.width, canvas.height * 16.0 / 9.0);
        CGFloat height = width * 9.0 / 16.0;
        frame = CGRectMake((canvas.width - width) / 2, (canvas.height - height) / 2, width, height);
    }
    attributes.frame = [self viewFrameForCanvasFrame:frame];
    attributes.zIndex = item.zIndex;
    attributes.hidden = collapsed && !item.isPrimary;
    return attributes;
}

- (NSArray<UICollectionViewLayoutAttributes *> *)layoutAttributesForElementsInRect:(CGRect)rect {
    NSMutableArray *attributes = [NSMutableArray array];
    NSUInteger count = self.layoutResult.items.count;
#if DEBUG
    count -= MIN(count, self.virtualItemCount);
    for (NSUInteger i = 0; i < self.virtualItemCount; i++) {
        UICollectionViewLayoutAttributes *item = [self layoutAttributesForDecorationViewOfKind:PLVSAVirtualWindowKind
                                                                                atIndexPath:[NSIndexPath indexPathForItem:i inSection:0]];
        if (item && !item.hidden && CGRectIntersectsRect(item.frame, rect)) { [attributes addObject:item]; }
    }
#endif
    for (NSUInteger i = 0; i < count; i++) {
        UICollectionViewLayoutAttributes *item = [self layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:i inSection:0]];
        if (!item.hidden && CGRectIntersectsRect(item.frame, rect)) { [attributes addObject:item]; }
    }
    return attributes;
}

@end
