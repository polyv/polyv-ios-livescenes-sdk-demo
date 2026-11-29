//
//  PLVECPlayerContolView.m
//  PLVLiveEcommerceDemo
//
//  Created by ftao on 2020/5/21.
//  Copyright © 2020 PLV. All rights reserved.
//

#import "PLVECPlayerContolView.h"
#import "PLVECUtils.h"
#import "PLVRoomDataManager.h"
#import "PLVPlaybackSeekIcon.h"

@interface PLVECPlayerContolView ()
@property (nonatomic, strong) UIButton *seekBackwardButton;
@property (nonatomic, strong) UIButton *seekForwardButton;
@property (nonatomic, assign) NSTimeInterval renderedSeekStep;
@end

@implementation PLVECPlayerContolView

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        self.seekBackwardButton = [UIButton buttonWithType:UIButtonTypeCustom];
        self.seekForwardButton = [UIButton buttonWithType:UIButtonTypeCustom];
        for (UIButton *button in @[self.seekBackwardButton, self.seekForwardButton]) {
            button.tintColor = UIColor.whiteColor;
            button.imageView.contentMode = UIViewContentModeScaleAspectFit;
            [button addTarget:self action:@selector(stepPlayback:) forControlEvents:UIControlEventTouchUpInside];
            button.hidden = YES;
            [self addSubview:button];
        }
        self.playButton = [UIButton buttonWithType:UIButtonTypeCustom];
        [self.playButton setImage:[PLVECUtils imageForWatchResource:@"plv_player_play_btn"] forState:UIControlStateNormal];
        [self.playButton setImage:[PLVECUtils imageForWatchResource:@"plv_player_pause_btn"] forState:UIControlStateSelected];
        [self.playButton addTarget:self action:@selector(playButtonAction:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:self.playButton];
        
        self.currentTimeLabel = [[UILabel alloc] init];
        self.currentTimeLabel.text = @"00:00";
        self.currentTimeLabel.textColor = UIColor.whiteColor;
        self.currentTimeLabel.textAlignment = NSTextAlignmentRight;
        self.currentTimeLabel.font = [UIFont systemFontOfSize:12];
        [self addSubview:self.currentTimeLabel];
        
        self.totalTimeLabel = [[UILabel alloc] init];
        self.totalTimeLabel.text = @"00:00";
        self.totalTimeLabel.textColor = UIColor.whiteColor;
        self.totalTimeLabel.textAlignment = NSTextAlignmentLeft;
        self.totalTimeLabel.font = [UIFont systemFontOfSize:12];
        [self addSubview:self.totalTimeLabel];
        
        self.progressSlider = [[UISlider alloc] init];
        self.progressSlider.minimumTrackTintColor = [UIColor colorWithRed:1 green:200/255.0 blue:21/255.0 alpha:1];
        self.progressSlider.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.4];
        [self.progressSlider setThumbImage:[PLVECUtils imageForWatchResource:@"plv_player_slider_img"] forState:UIControlStateNormal];
        [self.progressSlider addTarget:self action:@selector(sliderTouchDownAction:) forControlEvents:UIControlEventTouchDown | UIControlEventTouchDownRepeat | UIControlEventTouchDragInside | UIControlEventTouchDragOutside | UIControlEventTouchDragEnter | UIControlEventTouchDragExit];
        [self.progressSlider addTarget:self action:@selector(sliderTouchEndAction:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
        [self.progressSlider addTarget:self action:@selector(sliderValueChangedAction:) forControlEvents:UIControlEventValueChanged];
        [self addSubview:self.progressSlider];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    
    PLVRoomData *room = [PLVRoomDataManager sharedManager].roomData;
    BOOL show = room.playbackSeekButtonsEnabled && !self.seekControlsSuppressed;
    self.seekBackwardButton.hidden = self.seekForwardButton.hidden = !show;
    CGFloat seekCenterY = self.seekButtonsCenterY > 0 ? self.seekButtonsCenterY : 57;
    self.seekBackwardButton.frame = CGRectMake(63, seekCenterY - 16, 32, 32);
    self.seekForwardButton.frame = CGRectMake(105, seekCenterY - 16, 32, 32);
    NSString *step = [NSString stringWithFormat:@"%.0f", room.playbackSeekStep];
    if (self.renderedSeekStep != room.playbackSeekStep) {
        self.renderedSeekStep = room.playbackSeekStep;
        [self.seekBackwardButton setImage:PLVPlaybackSeekImage(NO, step, 32) forState:UIControlStateNormal];
        [self.seekForwardButton setImage:PLVPlaybackSeekImage(YES, step, 32) forState:UIControlStateNormal];
    }
    self.seekBackwardButton.accessibilityLabel = [NSString stringWithFormat:@"后退%@秒", step];
    self.seekForwardButton.accessibilityLabel = [NSString stringWithFormat:@"快进%@秒", step];
    CGFloat originY = 9;
    self.playButton.frame = CGRectMake(15, originY, 20, 20);
    
    CGFloat currentTimeWidth = [self getLabelTextWidth:self.currentTimeLabel];
    self.currentTimeLabel.frame = CGRectMake(CGRectGetMaxX(self.playButton.frame)+10, originY+4, currentTimeWidth, 12);
    
    CGFloat totalTimeWidth = [self getLabelTextWidth:self.totalTimeLabel];
    self.totalTimeLabel.frame = CGRectMake(CGRectGetWidth(self.bounds)-totalTimeWidth, originY+4, totalTimeWidth, 12);
    
    self.progressSlider.frame  = CGRectMake(CGRectGetMaxX(self.currentTimeLabel.frame)+4, originY-10, CGRectGetMinX(self.totalTimeLabel.frame)-CGRectGetMaxX(self.currentTimeLabel.frame)-8, 40);
}

- (void)setSeekButtonsCenterY:(CGFloat)seekButtonsCenterY {
    _seekButtonsCenterY = seekButtonsCenterY;
    [self setNeedsLayout];
}

- (CGFloat)getLabelTextWidth:(UILabel *)label {
    CGFloat minWidth = 41;
    CGFloat resultWidth = minWidth;
    if (label) {
        resultWidth = [label.text boundingRectWithSize:CGSizeMake(MAXFLOAT, 1)
                                               options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                                            attributes:@{NSFontAttributeName:label.font}
                                               context:nil].size.width + 3;
        if (resultWidth < minWidth) {
            resultWidth = minWidth;
        }
    }
    
    return resultWidth;
}

- (void)updatePlayButtonWithPlaying:(BOOL)playing {
    self.playButton.selected = playing;
    [self.playButton setImage:[PLVECUtils imageForWatchResource:@"plv_player_play_btn"] forState:UIControlStateNormal];
    if (!self.playButton.enabled) {
        UIImage *buttonImg = self.playButton.selected ? [PLVECUtils imageForWatchResource:@"plv_player_pause_btn"] : [PLVECUtils imageForWatchResource:@"plv_player_play_btn"];
        [self.playButton setImage:buttonImg forState:UIControlStateNormal];
    }
}

- (void)setSeekControlsSuppressed:(BOOL)seekControlsSuppressed {
    _seekControlsSuppressed = seekControlsSuppressed;
    [self setNeedsLayout];
}

- (void)stepPlayback:(UIButton *)sender {
    if (self.seekControlsSuppressed || ![PLVRoomDataManager sharedManager].roomData.playbackSeekButtonsEnabled) {
        return;
    }
    if ([self.delegate respondsToSelector:@selector(playerContolView:stepForward:)]) {
        [self.delegate playerContolView:self stepForward:sender == self.seekForwardButton];
    }
}

#pragma mark - Actions

- (void)playButtonAction:(UIButton *)sender {
    sender.selected = !sender.isSelected;
    if ([self.delegate respondsToSelector:@selector(playerContolView:switchPause:)]) {
        [self.delegate playerContolView:self switchPause:!sender.isSelected];
    }
}

- (void)sliderTouchDownAction:(UISlider *)sender {
    self.sliderDragging = YES;
}

- (void)sliderTouchEndAction:(UISlider *)sender {
    if (self.delegate && [self.delegate respondsToSelector:@selector(playerContolViewSeeking:)]) {
        [self.delegate playerContolViewSeeking:self];
    }
    self.sliderDragging = NO;
}

- (void)sliderValueChangedAction:(UISlider *)sender {
    if (self.duration == 0.0) {
        sender.value = 0.0;
    }
}

@end
