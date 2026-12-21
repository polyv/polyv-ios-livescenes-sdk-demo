//
//  PLVTrialOccupiedAlertView.h
//  PolyvLiveScenesDemo
//
//  Created by PLV on 2026/11/26.
//  Copyright © 2026 PLV. All rights reserved.
//

#import <UIKit/UIKit.h>
#import <PLVLiveScenesSDK/PLVTrialLiveStatusModel.h>

NS_ASSUME_NONNULL_BEGIN

/// 试用版同时开播场次达上限提示弹窗（展示正在占用名额的频道名称与频道号列表）
@interface PLVTrialOccupiedAlertView : UIView

/// 展示同时开播超限弹窗
/// @param status 试用权益状态模型（含 maxConcurrentSessions 与 occupiedChannels）
/// @param containerView 承载视图（传 nil 时默认取 keyWindow）
+ (void)showWithStatus:(nullable PLVTrialLiveStatusModel *)status
                inView:(nullable UIView *)containerView;

@end

NS_ASSUME_NONNULL_END
