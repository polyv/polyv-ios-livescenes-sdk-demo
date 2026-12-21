#import "PLVCommentAtmosphere.h"

@interface PLVCommentAtmosphereItem ()
@property (nonatomic, copy) NSString *content;
@property (nonatomic, assign) NSUInteger count;
@property (nonatomic, assign) NSTimeInterval enqueuedAt;
@end
@implementation PLVCommentAtmosphereItem
@end

@interface PLVCommentAtmosphereWindow : NSObject
@property (nonatomic, assign) NSUInteger count;
@property (nonatomic, assign) NSUInteger triggerCount;
@property (nonatomic, assign) NSTimeInterval deadline;
@end
@implementation PLVCommentAtmosphereWindow
@end

@interface PLVCommentAtmosphere ()
@property (nonatomic, copy) NSTimeInterval (^clock)(void);
@property (nonatomic, strong) NSMutableDictionary<NSString *, PLVCommentAtmosphereWindow *> *windows;
@property (nonatomic, strong) NSMutableOrderedSet<NSString *> *messageIds;
@property (nonatomic, strong) NSMutableArray<PLVCommentAtmosphereItem *> *queue;
@property (nonatomic, strong, nullable) PLVCommentAtmosphereItem *currentItem;
@property (nonatomic, assign) NSTimeInterval currentStartedAt;
@end

@implementation PLVCommentAtmosphere

- (instancetype)init {
    if (self = [super init]) {
        _clock = ^NSTimeInterval { return NSProcessInfo.processInfo.systemUptime; };
        _threshold = 10;
        _windows = [NSMutableDictionary dictionary];
        _messageIds = [NSMutableOrderedSet orderedSet];
        _queue = [NSMutableArray array];
    }
    return self;
}

+ (NSString *)normalizedContent:(NSString *)content {
    if (![content isKindOfClass:NSString.class]) { return @""; }
    NSString *text = [content stringByReplacingOccurrencesOfString:@"&nbsp;" withString:@" "];
    // ECMAScript whitespace (including BOM), rather than Foundation's slightly different set.
    NSString *pattern = @"[\\u0009-\\u000D\\u0020\\u00A0\\u1680\\u2000-\\u200A\\u2028\\u2029\\u202F\\u205F\\u3000\\uFEFF]+";
    text = [text stringByReplacingOccurrencesOfString:pattern withString:@" " options:NSRegularExpressionSearch range:NSMakeRange(0, text.length)];
    return [text stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@" "]];
}

- (void)setEnabled:(BOOL)enabled {
    if (_enabled == enabled) { return; }
    _enabled = enabled;
    if (!enabled) { [self.messageIds removeAllObjects]; [self clear]; }
}

- (void)setThreshold:(NSInteger)threshold {
    NSInteger valid = threshold >= 2 && threshold <= 999 ? threshold : 10;
    if (_threshold == valid) { return; }
    _threshold = valid;
    for (PLVCommentAtmosphereWindow *window in self.windows.allValues) {
        window.triggerCount = 0;
        window.deadline = 0;
    }
}

- (void)setSuppressed:(BOOL)suppressed {
    if (_suppressed == suppressed) { return; }
    _suppressed = suppressed;
    if (suppressed) { [self clear]; }
}

- (void)setPaused:(BOOL)paused {
    if (_paused == paused) { return; }
    _paused = paused;
    if (!paused) {
        // Resume only the most recently queued fresh card, never replay a backlog.
        NSMutableArray *items = [NSMutableArray array];
        if (self.currentItem) { [items addObject:self.currentItem]; }
        [items addObjectsFromArray:self.queue];
        if (!items.count) { [self tick]; return; }
        PLVCommentAtmosphereItem *latest = items.lastObject;
        if (latest && self.clock() - latest.enqueuedAt > 15) { latest = nil; }
        if (latest == self.currentItem && self.queue.count == 0 && latest) { [self tick]; return; }
        for (NSString *content in self.windows.allKeys) {
            if (![content isEqualToString:latest.content]) { [self.windows removeObjectForKey:content]; }
        }
        [self.queue removeAllObjects];
        self.currentItem = latest;
        self.currentStartedAt = self.clock();
        [self notifyChange];
        [self tick];
    }
}

- (void)receiveContent:(NSString *)content messageId:(NSString *)messageId role:(NSString *)role actor:(NSString *)actor {
    if (!self.enabled || self.suppressed || self.paused) { return; }
    BOOL audience = [@[@"student", @"slice", @"viewer", @"listener"] containsObject:role ?: @""];
    if ([role isEqualToString:@"dummy"]) { audience = !actor.length || [actor isEqualToString:@"观众"]; }
    if (!audience || ![messageId isKindOfClass:NSString.class] || !messageId.length) { return; }
    NSString *key = [self.class normalizedContent:content];
    if (!key.length || [self.messageIds containsObject:messageId]) { return; }
    [self.messageIds addObject:messageId];
    if (self.messageIds.count > 5000) { [self.messageIds removeObjectAtIndex:0]; }
    [self tick];
    PLVCommentAtmosphereItem *item = [self itemForContent:key];
    PLVCommentAtmosphereWindow *window = self.windows[key];
    if (!window) {
        window = [PLVCommentAtmosphereWindow new];
        window.count = item.count;
        self.windows[key] = window;
    }
    window.count++;
    window.triggerCount++;
    if (window.triggerCount == 1) { window.deadline = self.clock() + 30; }
    if (item) { item.count = window.count; [self notifyChange]; }
    if (window.triggerCount < (NSUInteger)self.threshold) { return; }
    window.triggerCount = 0;
    window.deadline = 0;
    if (item) { return; }
    item = [PLVCommentAtmosphereItem new];
    item.content = key;
    item.count = window.count;
    item.enqueuedAt = self.clock();
    if (!self.currentItem) {
        self.currentItem = item;
        self.currentStartedAt = self.clock();
    } else {
        if (self.queue.count >= 3) {
            [self.windows removeObjectForKey:self.queue.firstObject.content];
            [self.queue removeObjectAtIndex:0];
        }
        [self.queue addObject:item];
    }
    [self notifyChange];
}

- (PLVCommentAtmosphereItem *)itemForContent:(NSString *)content {
    if ([self.currentItem.content isEqualToString:content]) { return self.currentItem; }
    for (PLVCommentAtmosphereItem *item in self.queue) {
        if ([item.content isEqualToString:content]) { return item; }
    }
    return nil;
}

- (void)tick {
    if (!self.enabled || self.paused || self.suppressed) { return; }
    NSTimeInterval now = self.clock();
    for (NSString *key in self.windows.allKeys) {
        PLVCommentAtmosphereWindow *window = self.windows[key];
        if (window.deadline > 0 && now >= window.deadline) { [self.windows removeObjectForKey:key]; }
    }
    if (self.currentItem && now - self.currentStartedAt >= 10) {
        [self.windows removeObjectForKey:self.currentItem.content];
        self.currentItem = nil;
        while (self.queue.count) {
            PLVCommentAtmosphereItem *next = self.queue.firstObject;
            [self.queue removeObjectAtIndex:0];
            if (now - next.enqueuedAt > 15) { [self.windows removeObjectForKey:next.content]; continue; }
            self.currentItem = next;
            self.currentStartedAt = now;
            break;
        }
        [self notifyChange];
    }
}

- (void)clear {
    [self.windows removeAllObjects];
    [self.queue removeAllObjects];
    self.currentItem = nil;
    [self notifyChange];
}

- (void)notifyChange { if (self.didChange) { self.didChange(); } }
@end
