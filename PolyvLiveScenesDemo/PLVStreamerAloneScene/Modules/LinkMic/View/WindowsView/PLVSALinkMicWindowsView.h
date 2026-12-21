//
//  PLVSALinkMicWindowsView.h
//  PLVLiveScenesDemo
//
//  Created by MissYasiky on 2021/5/25.
//  Copyright © 2021 PLV. All rights reserved.
//

#import <UIKit/UIKit.h>
#import "PLVLinkMicOnlineUser.h"
#import <PLVLiveScenesSDK/PLVLiveScenesSDK.h>

NS_ASSUME_NONNULL_BEGIN

@protocol PLVSALinkMicWindowsViewDelegate;
#if DEBUG
@class PLVSAMixWalkthrough;
#endif

@interface PLVSALinkMicWindowsView : UIView

/// delegate
@property (nonatomic, weak) id <PLVSALinkMicWindowsViewDelegate> delegate;
/// 全屏展示视图的容器
@property (nonatomic, strong, readonly) UIView *fullScreenContentView;
#if DEBUG
/// 仅在纯视频讲师调试页挂接本地预览。
@property (nonatomic, weak, nullable) PLVSAMixWalkthrough *walkthrough;
#endif

/// 同步纯视频讲师的布局、混流背景和本机摄像头适配方式，收起状态仅保留在本地。
- (void)applyLayoutResult:(PLVRTCStreamerLayoutResult *)result
       backgroundImageURL:(nullable NSURL *)backgroundImageURL
          fitsLocalCamera:(BOOL)fitsLocalCamera;

/// 刷新连麦窗口
- (void)reloadLinkMicUserWindows;

/// 更新在线用户到第一画面
/// @param linkMicUserId 连麦用户id
/// @param toFirstSite 是否到第一画面
- (void)updateFirstSiteCanvasViewWithUserId:(NSString *)linkMicUserId toFirstSite:(BOOL)toFirstSite;

/// 本地用户连麦状态发生改变
/// @param linkMicStatus 连麦状态
- (void)updateLocalUserLinkMicStatus:(PLVLinkMicUserLinkMicStatus)linkMicStatus;

/// 切换连麦窗口布局和主讲人
/// @note 切换连麦窗口的布局【仅当 speakerMode为YES时linkMicUserId有效】
/// @param speakerMode 连麦的布局模式是否为主讲模式
/// @param linkMicUserId 设置主讲模式时的主讲用户Id【当为空时会在内部设置连麦列表第一个人为主讲】
- (void)switchLinkMicWindowsLayoutSpeakerMode:(BOOL)speakerMode linkMicWindowMainSpeaker:(NSString * _Nullable)linkMicUserId;

/// 连麦用户全屏操作
/// @param onlineUser 连麦用户信息
- (void)fullScreenLinkMicUser:(PLVLinkMicOnlineUser *)onlineUser;

/// 下课（直播结束）
- (void)finishClass;

/// 更新所有连麦者的连麦时长（除讲师外）
- (void)updateAllCellLinkMicDuration;

@end

@protocol PLVSALinkMicWindowsViewDelegate <NSObject>

@required

/// 连麦窗口列表视图 需要获取本地用户数据
///
/// @param windowsView 连麦窗口列表视图
- (PLVLinkMicOnlineUser *)localUserInLinkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView;

/// 连麦窗口列表视图 需要获取当前用户数组
///
/// @param windowsView 连麦窗口列表视图
- (NSArray *)currentOnlineUserListInLinkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView;

/// 连麦窗口列表视图 获取当前是否正在展示设置页的预览视图
///
/// @param windowsView 连麦窗口列表视图
- (BOOL)localUserPreviewViewInLinkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView;

@optional

/// 连麦窗口列表视图 需要查询某个条件用户的下标值
///
/// @param windowsView 连麦窗口列表视图
/// @param filterBlock 筛选条件 Block
- (NSInteger)onlineUserIndexInLinkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView
                                     filterBlock:(BOOL(^)(PLVLinkMicOnlineUser * enumerateUser))filterBlock;

/// 连麦窗口列表视图 需要根据下标值获取对应用户
///
/// @param windowsView 连麦窗口列表视图
/// @param targetIndex 目标下标值
- (PLVLinkMicOnlineUser *)onlineUserInLinkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView
                                         withTargetIndex:(NSInteger)targetIndex;

/// 连麦窗口列表视图 点击【连麦窗口】回调
///
/// @param windowsView 连麦窗口列表视图
/// @param onlineUser 连麦用户信息
- (void)linkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView didSelectOnlineUser:(PLVLinkMicOnlineUser *)onlineUser;

/// 连麦窗口列表视图 初次连麦人数大于1时 需要外部显示连麦引导视图的回调
/// @param windowsView 连麦窗口列表视图
/// @param guideView 连麦引导视图
- (void)linkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView showGuideViewOnExternal:(UIView *)guideView;

/// 连麦窗口列表视图 需要获取当前是否已经开始上课
///
/// @param windowsView 连麦窗口列表视图
- (BOOL)classStartedInLinkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView;

/// 开启 或者 关闭全屏
/// @param windowsView 连麦窗口列表视图
/// @param onlineUser 连麦用户信息
/// @param isFullScreen 是否开启全屏(YES 开启 NO 关闭)
- (void)linkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView onlineUser:(PLVLinkMicOnlineUser *)onlineUser isFullScreen:(BOOL)isFullScreen;

/// 同意/取消 连麦邀请
/// @param windowsView 连麦窗口列表视图
/// @param accept 是否同意连麦邀请（YES同意，NO拒绝）
/// @param timeoutCancel 是否是超时拒绝，当accept 为NO时有效
- (void)plvSALinkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView acceptLinkMicInvitation:(BOOL)accept timeoutCancel:(BOOL)timeoutCancel;

/// 需要获取 连麦邀请 剩余的等待时间
/// @param windowsView 连麦窗口列表视图
/// @param callback 获取剩余时间的回调
- (void)plvSALinkMicWindowsView:(PLVSALinkMicWindowsView *)windowsView inviteLinkMicTTL:(void (^)(NSInteger ttl))callback;

/// 本地用户点击停止屏幕共享按钮
/// @param windowsView 连麦窗口列表视图
- (void)linkMicWindowsViewDidClickStopScreenSharing:(PLVSALinkMicWindowsView *)windowsView;

@end

NS_ASSUME_NONNULL_END
