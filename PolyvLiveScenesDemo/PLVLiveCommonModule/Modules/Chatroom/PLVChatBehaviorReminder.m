#import <PLVLiveScenesSDK/PLVUserLevel.h>
#import "PLVChatBehaviorReminder.h"
#import <math.h>

NSNotificationName const PLVChatBehaviorReminderDidChangeNotification = @"PLVChatBehaviorReminderDidChangeNotification";
static const uint64_t PLVChatBehaviorMaxCount = 9007199254740991ULL;

@interface PLVChatBehaviorItem ()
@property (nonatomic, assign) PLVChatBehaviorKind kind;
@property (nonatomic, copy, nullable) NSDictionary *user;
@property (nonatomic, assign) uint64_t count;
@end
@implementation PLVChatBehaviorItem
@end

@interface PLVChatBehaviorLikeWindow : NSObject
@property (nonatomic, copy) NSDictionary *user;
@property (nonatomic, assign) uint64_t count;
@property (nonatomic, assign) NSTimeInterval deadline;
@property (nonatomic, assign) NSUInteger sequence;
@end
@implementation PLVChatBehaviorLikeWindow
@end

@interface PLVChatBehaviorReminder ()
@property (nonatomic, copy) NSTimeInterval (^clock)(void);
@property (nonatomic, strong) NSMutableDictionary<NSString *, PLVChatBehaviorLikeWindow *> *likes;
@property (nonatomic, strong) NSMutableSet *visibleOwners;
@property (nonatomic, strong, nullable) PLVChatBehaviorItem *currentItem;
@property (nonatomic, strong, nullable) PLVChatBehaviorItem *pending;
@property (nonatomic, strong, nullable) NSTimer *timer;
@property (nonatomic, assign) NSTimeInterval shownAt;
@property (nonatomic, assign) NSTimeInterval occupiedUntil;
@property (nonatomic, assign) NSUInteger sequence;
@property (nonatomic, assign) BOOL connected;
@property (nonatomic, assign) BOOL hadDisconnect;
@property (nonatomic, assign) BOOL invalidated;
@property (nonatomic, assign) BOOL ticking;
@end

@implementation PLVChatBehaviorReminder

- (instancetype)init {
    return [self initWithClock:^NSTimeInterval {
        return NSProcessInfo.processInfo.systemUptime;
    }];
}

- (instancetype)initWithClock:(NSTimeInterval (^)(void))clock {
    if (self = [super init]) {
        _clock = [clock copy];
        _likes = [NSMutableDictionary dictionary];
        _visibleOwners = [NSMutableSet set];
    }
    return self;
}

- (void)dealloc {
    [_timer invalidate];
}

- (BOOL)visible {
    return self.visibleOwners.count > 0 && !self.chatRoomClosed && !self.invalidated;
}

- (BOOL)acceptsBehaviors {
    return self.enabled && self.visible && self.connected;
}

- (void)setEnabled:(BOOL)enabled {
    if (_enabled == enabled) {
        return;
    }
    _enabled = enabled;
    if (!enabled) {
        [self.likes removeAllObjects];
        self.pending = nil;
        if (self.currentItem.kind != PLVChatBehaviorKindReconnect) {
            [self clear];
        } else {
            [self schedule];
        }
    }
}

- (void)setChatRoomClosed:(BOOL)closed {
    if (_chatRoomClosed == closed) {
        return;
    }
    _chatRoomClosed = closed;
    if (closed) {
        [self clear];
    }
}

- (void)setVisible:(BOOL)visible forOwner:(id<NSCopying>)owner {
    if (self.invalidated) {
        return;
    }
    if (visible) {
        [self.visibleOwners addObject:owner];
    } else {
        [self.visibleOwners removeObject:owner];
    }
    if (!self.visible) {
        [self clear];
    }
}

- (void)removeOwner:(id<NSCopying>)owner {
    [self setVisible:NO forOwner:owner];
}

+ (BOOL)hasString:(id)value {
    return [value isKindOfClass:NSString.class] && [value length] > 0;
}

- (BOOL)isAudience:(NSDictionary *)user {
    if (![user isKindOfClass:NSDictionary.class] ||
        ![self.class hasString:user[@"userId"]] ||
        ![self.class hasString:user[@"nick"]] ||
        ![@[@"viewer", @"student", @"slice", @"listener"] containsObject:user[@"userType"] ?: @""]) {
        return NO;
    }
    // 与 Web 一致，这四种观众身份不会因自定义头衔而被排除。
    return YES;
}

- (NSDictionary *)snapshot:(NSDictionary *)user {
    NSMutableDictionary *copy = [NSMutableDictionary dictionary];
    for (NSString *key in @[@"userId", @"nick", @"userType", @"actor"]) {
        if ([self.class hasString:user[key]]) {
            copy[key] = [user[key] copy];
        }
    }
    NSMutableArray *levels = [NSMutableArray array];
    for (PLVUserLevel *level in [PLVUserLevel levelsWithValue:user[@"userLevels"]]) {
        [levels addObject:level.dictionaryRepresentation];
    }
    copy[@"userLevels"] = [levels copy];
    return [copy copy];
}

- (PLVChatBehaviorItem *)item:(PLVChatBehaviorKind)kind
                       user:(NSDictionary * _Nullable)user
                      count:(uint64_t)count {
    PLVChatBehaviorItem *item = [PLVChatBehaviorItem new];
    item.kind = kind;
    item.user = user ? [self snapshot:user] : nil;
    item.count = count;
    return item;
}

- (void)receiveVisit:(NSDictionary *)user {
    if (![self acceptsBehaviors] ||
        ![self isAudience:user] ||
        [user[@"userId"] isEqual:self.selfUserId]) {
        return;
    }
    [self enqueue:[self item:PLVChatBehaviorKindVisit user:user count:1]];
}

- (void)receiveLike:(NSDictionary *)user count:(id)count {
    if (![self acceptsBehaviors] ||
        ![self isAudience:user] ||
        ![count isKindOfClass:NSNumber.class] ||
        CFGetTypeID((__bridge CFTypeRef)count) == CFBooleanGetTypeID()) {
        return;
    }
    double value = [count doubleValue];
    if (!isfinite(value) || value <= 0 || floor(value) != value || value > PLVChatBehaviorMaxCount) {
        return;
    }
    NSString *key = user[@"userId"];
    PLVChatBehaviorLikeWindow *window = self.likes[key];
    if (window && self.clock() >= window.deadline) {
        [self.likes removeObjectForKey:key];
        [self enqueue:[self item:PLVChatBehaviorKindLike user:window.user count:window.count]];
        window = nil;
    }
    if (window) {
        window.count = MIN(PLVChatBehaviorMaxCount, window.count + (uint64_t)value);
    } else {
        window = [PLVChatBehaviorLikeWindow new];
        window.user = [self snapshot:user];
        window.count = (uint64_t)value;
        window.deadline = self.clock() + 2;
        window.sequence = self.sequence++;
        self.likes[key] = window;
    }
    [self schedule];
}

- (void)receiveBehaviorBroadcast:(id)broadcast {
    if (![self acceptsBehaviors] || ![broadcast isKindOfClass:NSArray.class]) {
        return;
    }
    for (id entry in broadcast) {
        if (![entry isKindOfClass:NSDictionary.class]) {
            continue;
        }
        NSString *type = entry[@"type"];
        id nick = entry[@"nick"];
        id time = entry[@"time"];
        if (![type isKindOfClass:NSString.class] ||
            ![@[@"follow", @"share"] containsObject:type] ||
            ![nick isKindOfClass:NSString.class] ||
            ![[nick stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] length] ||
            ![time isKindOfClass:NSNumber.class] ||
            CFGetTypeID((__bridge CFTypeRef)time) == CFBooleanGetTypeID() ||
            !isfinite([time doubleValue])) {
            continue;
        }
        // 标准化后的关注事件仅需要昵称，没有用户 ID 可用于过滤本人。
        NSDictionary *user = @{@"nick": nick, @"userLevels": entry[@"userLevels"] ?: @[]};
        [self enqueue:[self item:[type isEqualToString:@"share"] ? PLVChatBehaviorKindShare : PLVChatBehaviorKindFollow user:user count:1]];
    }
}

- (void)selfDidSendMessage {
    if (!self.currentItem ||
        self.currentItem.kind == PLVChatBehaviorKindReconnect ||
        self.clock() - self.shownAt < 5) {
        return;
    }
    self.currentItem = nil;
    PLVChatBehaviorItem *next = self.pending;
    self.pending = nil;
    if (next) {
        [self show:next];
    } else {
        [self notifyChange];
        [self schedule];
    }
}

- (void)socketDidDisconnect {
    self.hadDisconnect = YES;
    [self socketDidFail];
}

- (void)socketDidFail {
    self.connected = NO;
    [self clear];
}

- (void)socketDidConnect {
    self.connected = !self.invalidated;
}

- (void)socketDidLogin {
    if (self.invalidated) {
        return;
    }
    self.connected = YES;
    BOOL reconnect = self.hadDisconnect;
    self.hadDisconnect = NO;
    if (reconnect && self.visible) {
        [self clear];
        [self show:[self item:PLVChatBehaviorKindReconnect user:nil count:1]];
    }
}

- (void)enqueue:(PLVChatBehaviorItem *)item {
    if (self.currentItem && self.clock() < self.occupiedUntil) {
        self.pending = item;
        [self schedule];
    } else {
        self.pending = nil;
        [self show:item];
    }
}

- (void)show:(PLVChatBehaviorItem *)item {
    self.currentItem = item;
    self.shownAt = self.clock();
    self.occupiedUntil = self.shownAt + (item.kind == PLVChatBehaviorKindReconnect ? 2 : 1);
    [self notifyChange];
    [self schedule];
}

- (void)tick {
    if (self.ticking || !self.visible || !self.connected) {
        return;
    }
    self.ticking = YES;
    NSTimeInterval now = self.clock();
    if (self.pending && now >= self.occupiedUntil) {
        PLVChatBehaviorItem *next = self.pending;
        self.pending = nil;
        [self show:next];
    }
    NSArray *windows = [self.likes.allValues sortedArrayUsingComparator:^NSComparisonResult(
        PLVChatBehaviorLikeWindow *a, PLVChatBehaviorLikeWindow *b) {
        if (a.deadline != b.deadline) {
            return a.deadline < b.deadline ? NSOrderedAscending : NSOrderedDescending;
        }
        if (a.sequence == b.sequence) {
            return NSOrderedSame;
        }
        return a.sequence < b.sequence ? NSOrderedAscending : NSOrderedDescending;
    }];
    for (PLVChatBehaviorLikeWindow *window in windows) {
        if (window.deadline > now) {
            break;
        }
        if (![self acceptsBehaviors] || self.likes[window.user[@"userId"]] != window) {
            continue;
        }
        [self.likes removeObjectForKey:window.user[@"userId"]];
        [self enqueue:[self item:PLVChatBehaviorKindLike user:window.user count:window.count]];
    }
    self.ticking = NO;
    [self schedule];
}

- (void)schedule {
    [self.timer invalidate];
    self.timer = nil;
    if (self.invalidated) {
        return;
    }
    NSTimeInterval deadline = self.pending ? self.occupiedUntil : DBL_MAX;
    for (PLVChatBehaviorLikeWindow *window in self.likes.allValues) {
        deadline = MIN(deadline, window.deadline);
    }
    if (deadline == DBL_MAX) {
        return;
    }
    __weak typeof(self) weakSelf = self;
    self.timer = [NSTimer timerWithTimeInterval:MAX(0.001, deadline - self.clock()) repeats:NO block:^(NSTimer *timer) {
        (void)timer;
        [weakSelf tick];
    }];
    [NSRunLoop.mainRunLoop addTimer:self.timer forMode:NSRunLoopCommonModes];
}

- (void)clear {
    [self.timer invalidate];
    self.timer = nil;
    BOOL changed = self.currentItem != nil;
    [self.likes removeAllObjects];
    self.pending = nil;
    self.currentItem = nil;
    if (changed) {
        [self notifyChange];
    }
}

- (void)invalidate {
    self.invalidated = YES;
    self.connected = NO;
    self.hadDisconnect = NO;
    [self.visibleOwners removeAllObjects];
    [self clear];
}

- (void)notifyChange {
    [NSNotificationCenter.defaultCenter postNotificationName:PLVChatBehaviorReminderDidChangeNotification object:self];
}
@end
