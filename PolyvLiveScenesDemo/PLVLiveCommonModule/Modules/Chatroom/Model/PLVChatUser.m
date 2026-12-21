//
//  PLVChatUser.m
//  PLVLiveScenesDemo
//
//  Created by MissYasiky on 2020/11/25.
//  Copyright © 2020 PLV. All rights reserved.
//

#import "PLVChatUser.h"
#import <PLVFoundationSDK/PLVFdUtil.h>
#import <PLVFoundationSDK/PLVColorUtil.h>

@implementation PLVChatUser
@synthesize userLevels = _userLevels;

- (instancetype)initWithUserInfo:(NSDictionary *)userInfo {
    if (![userInfo isKindOfClass:NSDictionary.class]) {
        return nil;
    }
    
    self = [super init];
    if (self) {
        NSDictionary *classStatus = PLV_SafeDictionaryForDictKey(userInfo, @"classStatus");
        if (classStatus && [classStatus isKindOfClass:[NSDictionary class]]) {
            id classStatusBanned = classStatus[@"banned"];
            if ([classStatusBanned isKindOfClass:NSString.class]) {
                self.banned = [(NSString *)classStatusBanned boolValue];
            } else if ([classStatusBanned isKindOfClass:NSNumber.class]) {
                self.banned = [(NSNumber *)classStatusBanned boolValue];
            } else {
                self.banned = NO;
            }
            if ([classStatus.allKeys containsObject:@"cup"]) {
                NSInteger cupCount = PLV_SafeIntegerForDictKey(classStatus, @"cup");
                self.cupCount = cupCount;
            }
            
            if ([classStatus.allKeys containsObject:@"paint"]) {
                self.currentBrushAuth = PLV_SafeIntegerForDictKey(classStatus, @"paint") == 1;
            }
        } else {
            self.banned = PLV_SafeBoolForDictKey(userInfo, @"banned");
        }
        
        self.userLevels = [PLVUserLevel levelsWithValue:userInfo[@"userLevels"]];
        self.userId = PLV_SafeStringForDictKey(userInfo, @"userId");
        self.userName = PLV_SafeStringForDictKey(userInfo, @"nick");
        self.micId = PLV_SafeStringForDictKey(userInfo, @"micId");
        
        self.role = PLV_SafeStringForDictKey(userInfo, @"userType");
        self.userType = [PLVRoomUser userTypeWithUserTypeString:self.role];
        self.specialIdentity = [PLVRoomUser isSpecialIdentityWithUserType:self.userType];
        
        // 自定义参数
        NSDictionary *authorization = userInfo[@"authorization"];
        NSString *actor = PLV_SafeStringForDictKey(userInfo, @"actor");
        if ([authorization isKindOfClass:NSDictionary.class]) {
            self.actor = PLV_SafeStringForDictKey(authorization, @"actor");
            self.actorTextColor = [PLVColorUtil colorFromHexString:authorization[@"fColor"]];
            self.actorBackgroundColor = [PLVColorUtil colorFromHexString:authorization[@"bgColor"]];
        }else if (actor && actor.length) {
            self.actor = actor;
        }
        
        self.avatarUrl = PLV_SafeStringForDictKey(userInfo, @"pic");
        // 处理"//"类型开头的地址为 HTTPS
        // 不处理其他类型头像地址，如 “http://” 开头地址，此地址可能为第三方地址，无法判断是否支持 HTTPS
        if ([self.avatarUrl hasPrefix:@"//"]) {
            self.avatarUrl = [@"https:" stringByAppendingString:self.avatarUrl];
        }
        // URL percent-Encoding，头像地址中含有中文字符问题
        self.avatarUrl = [PLVFdUtil stringBySafeAddingPercentEncoding:self.avatarUrl];
    }
    return self;
}

- (BOOL)isUserSpecial {
    BOOL hasActor = (self.actor && [self.actor isKindOfClass:[NSString class]] && self.actor.length > 0);
    return (self.specialIdentity || hasActor);
}

- (NSString *)getDisplayNickname:(BOOL)hide loginUserId:(NSString *)loginUserId {
    if (![PLVFdUtil checkStringUseable:self.userName] || !hide) {
        return self.userName;
    }
    if (self.userType >= PLVRoomUserTypeGuest && self.userType <= PLVRoomUserTypeManager) { // 特殊身份不处理
        return self.userName;
    }
    
    if ([PLVFdUtil checkStringUseable:loginUserId] && [self.userId isEqualToString:loginUserId]) { // 不需要处理自己
        return self.userName;
    }
    
    NSString *firstChar = [self.userName substringToIndex:1];
    NSString *stars = [@"" stringByPaddingToLength:self.userName.length - 1 withString:@"*" startingAtIndex:0];
    return [firstChar stringByAppendingString:stars];
}

- (void)setWaitUser:(PLVLinkMicWaitUser *)waitUser{
    _waitUser = waitUser;
    if (self.waitUserChangedBlock) {
        __weak typeof(self) weakSelf = self;
        plv_dispatch_main_async_safe(^{
            weakSelf.waitUserChangedBlock(weakSelf.waitUser);
        })
    }
}

- (void)setOnlineUser:(PLVLinkMicOnlineUser *)onlineUser{
    _onlineUser = onlineUser;
    if (self.onlineUserChangedBlock) {
        __weak typeof(self) weakSelf = self;
        plv_dispatch_main_async_safe(^{
            weakSelf.onlineUserChangedBlock(weakSelf.onlineUser);
        })
    }
}

+ (PLVChatUser *)chatUserFromPlaybackMsgUser:(PLVPlaybackMsgUser *)playbackMsgUser {
    PLVChatUser *chatUser = [[PLVChatUser alloc] init];
    chatUser.userId = playbackMsgUser.userId;
    chatUser.userName = playbackMsgUser.userName;
    chatUser.avatarUrl = playbackMsgUser.avatarUrl;
    chatUser.actor = playbackMsgUser.actor;
    chatUser.userLevels = playbackMsgUser.userLevels;
    chatUser.role = playbackMsgUser.role;
    chatUser.userType = [PLVRoomUser userTypeWithUserTypeString:chatUser.role];
    chatUser.specialIdentity = [PLVRoomUser isSpecialIdentityWithUserType:chatUser.userType];
    return chatUser;
}

+ (PLVChatUser *)copyUser:(PLVChatUser *)user {
    PLVChatUser *chatUser = [[PLVChatUser alloc] init];
    chatUser.userId = user.userId;
    chatUser.userName = user.userName;
    chatUser.avatarUrl = user.avatarUrl;
    chatUser.actor = user.actor;
    chatUser.userLevels = user.userLevels;
    chatUser.actorTextColor = user.actorTextColor;
    chatUser.actorBackgroundColor = user.actorBackgroundColor;
    chatUser.role = user.role;
    chatUser.userType = [PLVFdUtil checkStringUseable:chatUser.role] ? [PLVRoomUser userTypeWithUserTypeString:chatUser.role] : user.userType;
    chatUser.specialIdentity = [PLVRoomUser isSpecialIdentityWithUserType:chatUser.userType];
    return chatUser;
}

- (PLVChatUser *)userByApplyingLoginInfo:(NSDictionary *)userInfo {
    PLVChatUser *result = [PLVChatUser copyUser:self];
    if (![userInfo isKindOfClass:NSDictionary.class] ||
        ![userInfo[@"userId"] isKindOfClass:NSString.class] ||
        ![self.userId isEqualToString:userInfo[@"userId"]]) { return result; }
    PLVChatUser *received = [[PLVChatUser alloc] initWithUserInfo:userInfo];
    if (userInfo[@"actor"] || userInfo[@"authorization"]) {
        result.actor = received.actor;
        result.actorTextColor = received.actorTextColor;
        result.actorBackgroundColor = received.actorBackgroundColor;
    }
    result.userLevels = received.userLevels;
    return result;
}

- (NSArray<PLVUserLevel *> *)userLevels { return _userLevels ?: @[]; }
- (void)setUserLevels:(NSArray<PLVUserLevel *> *)userLevels { _userLevels = [PLVUserLevel levelsWithValue:userLevels]; }

@end
