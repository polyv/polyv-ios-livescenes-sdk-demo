//
//  PLVECWelcomView.h
//  PLVLiveScenesDemo
//
//  Created by ftao on 2020/6/16.
//  Copyright © 2020 PLV. All rights reserved.
//

#import <UIKit/UIKit.h>
#import <PLVLiveScenesSDK/PLVUserLevel.h>

NS_ASSUME_NONNULL_BEGIN

/// 欢迎语视图
@interface PLVECWelcomView : UIView

@property (nonatomic, strong) UILabel *messageLB;
@property (nonatomic, strong) UIImageView *welcomImgView;

- (void)setMessage:(NSString *)message userLevels:(NSArray<PLVUserLevel *> *)userLevels;
@end

NS_ASSUME_NONNULL_END
