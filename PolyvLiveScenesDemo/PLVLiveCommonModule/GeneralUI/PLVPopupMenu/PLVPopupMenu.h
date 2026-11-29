//
//  PLVPopupMenu.h
//  PolyvLiveScenesDemo
//
//  Created by Polyv on 2026/11/26.
//  Copyright © 2026 PLV. All rights reserved.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// 通用下拉弹出菜单项模型
@interface PLVPopupMenuItem : NSObject

@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong, nullable) UIImage *image;
/// 自定义文字颜色（为空时默认 #F0F1F5）
@property (nonatomic, strong, nullable) UIColor *titleColor;
/// 排序权重（数值越小越靠前，相同时保持添加顺序，默认 0）
@property (nonatomic, assign) NSInteger sortOrder;
@property (nonatomic, copy, nullable) void (^handler)(void);

+ (instancetype)itemWithTitle:(NSString *)title
                        image:(UIImage * _Nullable)image
                      handler:(void (^ _Nullable)(void))handler;

+ (instancetype)itemWithTitle:(NSString *)title
                        image:(UIImage * _Nullable)image
                    sortOrder:(NSInteger)sortOrder
                      handler:(void (^ _Nullable)(void))handler;

@end

/// 通用深色下拉列表菜单（基于 UITableView，支持多项排序、自动分割线与超长滚动，样式对齐 Android 端 PopupWindow）
@interface PLVPopupMenu : UIView

/// 最大同时可见行数（默认 5，超过时自动开启滚动）
@property (nonatomic, assign) NSUInteger maxVisibleCount;

/// 菜单收起回调（点击外部或主动 dismiss 时触发）
@property (nonatomic, copy, nullable) void (^dismissHandler)(void);

/// 根据菜单项数组创建列表菜单（按 sortOrder 稳定升序排列）
+ (instancetype)menuWithItems:(NSArray<PLVPopupMenuItem *> *)items;

/// 相对于 sourceView 弹出菜单（默认右对齐 sourceView，在其下方 6pt 处展示；底部空间不足时自动翻至上方）
/// @param superView 承载菜单的父视图
/// @param sourceView 触发菜单的锚点视图
- (void)showInView:(UIView *)superView sourceView:(UIView *)sourceView;

/// 收起菜单
- (void)dismiss;

@end

NS_ASSUME_NONNULL_END
