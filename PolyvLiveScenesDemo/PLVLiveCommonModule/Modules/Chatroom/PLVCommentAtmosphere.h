#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface PLVCommentAtmosphereItem : NSObject
@property (nonatomic, copy, readonly) NSString *content;
@property (nonatomic, assign, readonly) NSUInteger count;
@property (nonatomic, assign, readonly) NSTimeInterval enqueuedAt;
@end

/// Main-thread-only state machine. Uses a monotonic clock; historical and unconfirmed messages must not be passed in.
@interface PLVCommentAtmosphere : NSObject
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) NSInteger threshold;
@property (nonatomic, assign) BOOL suppressed;
@property (nonatomic, assign) BOOL paused;
@property (nonatomic, strong, readonly, nullable) PLVCommentAtmosphereItem *currentItem;
@property (nonatomic, assign, readonly) NSTimeInterval currentStartedAt;
@property (nonatomic, copy, nullable) void (^didChange)(void);
- (void)receiveContent:(NSString *)content messageId:(NSString *)messageId role:(NSString *)role actor:(nullable NSString *)actor;
/// Called by the visible card's display timer; also expires inactive counting windows.
- (void)tick;
/// Clear cards and windows on unmount/temporary hiding, retaining deduplication IDs.
- (void)clear;
+ (NSString *)normalizedContent:(NSString *)content;
@end

NS_ASSUME_NONNULL_END
