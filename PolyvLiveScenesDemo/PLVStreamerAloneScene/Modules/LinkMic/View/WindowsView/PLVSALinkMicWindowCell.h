//
//  PLVSALinkMicWindowCell.h
//  PLVLiveScenesDemo
//
//  Created by MissYasiky on 2021/5/28.
//  Copyright © 2021 PLV. All rights reserved.
//

#import <UIKit/UIKit.h>

#import "PLVLinkMicOnlineUser.h"

NS_ASSUME_NONNULL_BEGIN

@protocol PLVSALinkMicWindowCellDelegate;

@interface PLVSALinkMicWindowCell : UICollectionViewCell

@property (nonatomic, weak) id <PLVSALinkMicWindowCellDelegate> delegate;

/// 本机摄像头等比显示时的画布尺寸，CGSizeZero 表示沿用整格渲染。
@property (nonatomic, assign) CGSize localCameraFitSize;

/// 宫格完整画面模式下，摄像头画面在格子内的留白使用黑底。
@property (nonatomic, assign) BOOL usesBlackTileBackground;

#pragma mark 方法

/// 设置 cell 数据模型
/// @param onlineUser 数据模型
/// @param hide 是否需要隐藏昵称，同时当摄像头关闭时，是否要显示canvasView视图
- (void)setUserModel:(PLVLinkMicOnlineUser *)onlineUser hideCanvasViewWhenCameraClose:(BOOL)hide;

/// 更新当前连麦时长
///
/// @param show 表示是否显示连麦时长
- (void)updateLinkMicDuration:(BOOL)show;

@end

@protocol PLVSALinkMicWindowCellDelegate <NSObject>

- (void)linkMicWindowCellDidSelectCell:(PLVSALinkMicWindowCell *)collectionViewCell;

- (void)linkMicWindowCell:(PLVSALinkMicWindowCell *)collectionViewCell
              linkMicUser:(PLVLinkMicOnlineUser *)onlineUser
            didFullScreen:(BOOL)fullScreen;

- (void)linkMicWindowCell:(PLVSALinkMicWindowCell *)collectionViewCell didScreenShareForRemoteUser:(PLVLinkMicOnlineUser *)onlineUser;

- (void)linkMicWindowCellDidClickStopScreenSharing:(PLVSALinkMicWindowCell *)collectionViewCell;

@end

NS_ASSUME_NONNULL_END
