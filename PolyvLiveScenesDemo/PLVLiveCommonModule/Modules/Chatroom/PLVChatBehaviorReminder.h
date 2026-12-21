#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 当前提醒变化时在主线程同步发送，object 为对应的 PLVChatBehaviorReminder，userInfo 为空。
FOUNDATION_EXPORT NSNotificationName const PLVChatBehaviorReminderDidChangeNotification;

typedef NS_ENUM(NSUInteger, PLVChatBehaviorKind) {
    PLVChatBehaviorKindVisit,
    PLVChatBehaviorKindLike,
    PLVChatBehaviorKindFollow,
    PLVChatBehaviorKindReconnect,
    PLVChatBehaviorKindShare
};

@interface PLVChatBehaviorItem : NSObject
/// 提醒类型。
@property (nonatomic, assign, readonly) PLVChatBehaviorKind kind;
/// 事件接收时的用户信息快照；重连提醒不带用户信息。
@property (nonatomic, copy, readonly, nullable) NSDictionary *user;
/// 本条提醒的累计次数；只有点赞提醒会展示大于 1 的次数。
@property (nonatomic, assign, readonly) uint64_t count;
@end

/// 独立于聊天历史的行为提醒状态，同一 presenter 的多个列表可共享。
/// 所有属性访问和方法调用均须在主线程执行，通知也在主线程同步发送。
/// 占用时间仅限制提醒替换频率，不代表到时自动消失。
@interface PLVChatBehaviorReminder : NSObject
/// 普通行为提醒开关，缺省关闭；关闭时清空普通行为及点赞窗口，保留当前重连提醒。
@property (nonatomic, assign) BOOL enabled;
/// 聊天室关闭状态，缺省为 NO；关闭时清空全部提醒。
@property (nonatomic, assign) BOOL chatRoomClosed;
/// 当前观众 ID，用于过滤本人入场；不会过滤本人点赞。
@property (nonatomic, copy, nullable) NSString *selfUserId;
/// 当前 Socket 是否已连接，不代表本次登录已经成功。
@property (nonatomic, assign, readonly) BOOL connected;
/// 至少有一个可见列表、聊天室未关闭且实例未销毁时为 YES。
@property (nonatomic, assign, readonly) BOOL visible;
/// 历史消息是否初始化成功；界面在就绪后才挂载提醒，不影响行为接收和调度。
@property (nonatomic, assign) BOOL historyReady;
/// 当前保留的提醒；没有提醒时为 nil，不属于普通聊天消息数据。
@property (nonatomic, strong, readonly, nullable) PLVChatBehaviorItem *currentItem;

/// 使用系统单调时钟创建状态实例。
- (instancetype)init;

/// 使用注入的单调时钟创建状态实例，便于验证调度规则。
/// @param clock 在主线程同步调用，返回以秒为单位、单调递增的时间；不能为 nil。
- (instancetype)initWithClock:(NSTimeInterval (^)(void))clock;

/// 更新一个列表的业务可见性；全部列表不可见时清空状态，恢复后不补播。
/// @param visible 是否可见。仅向上浏览历史时仍应传 YES，由界面控制提醒隐藏。
/// @param owner 列表独有且生命周期内保持不变的标识；不同列表使用不同标识。
- (void)setVisible:(BOOL)visible forOwner:(id<NSCopying>)owner;

/// 移除列表的可见性登记；列表销毁时调用，不影响其他可见列表。
- (void)removeOwner:(id<NSCopying>)owner;

/// 接收入场广播的完整用户字典；过滤本人和不合格身份，无效数据忽略。
- (void)receiveVisit:(nullable NSDictionary *)user;

/// 接收点赞广播，按用户合并固定 2 秒内的次数；不会直接处理本地点赞点击。
/// @param user 广播中的完整用户字典，校验规则与入场一致，但不排除本人。
/// @param count 正的安全整数 NSNumber；布尔值、字符串及其他无效值忽略。
- (void)receiveLike:(nullable NSDictionary *)user count:(nullable id)count;

/// 接收已解析的 behavior 广播数组，处理 type 为 follow/share 的合法项。
- (void)receiveBehaviorBroadcast:(nullable id)broadcast;

/// 本人消息发送成功后调用；普通提醒已展示满 5 秒时清理，重连提醒保留。
/// 不满 5 秒时不会额外启动自动清理定时器。
- (void)selfDidSendMessage;

/// 记录断线并清空状态；原生 Socket 开始重连时也调用此方法。
- (void)socketDidDisconnect;

/// 连接出错时清空状态并标记未连接；不将首次连接失败视为一次断线。
- (void)socketDidFail;

/// 恢复 Socket 连接标记，不生成重连成功提醒。
- (void)socketDidConnect;

/// 仅在收到登录成功回调后调用；此前记录过断线且聊天可见时展示重连成功提醒。
/// 原生 Socket 的 reconnect 事件表示开始重连，不能据此调用本方法。
- (void)socketDidLogin;

/// 推进已到期的点赞窗口和等待项；内部定时器和界面均可在主线程调用。
- (void)tick;

/// 清空当前项、等待项、点赞窗口和调度定时器。
/// 保留配置、列表登记、连接及历史就绪状态，之后仍可继续接收事件。
- (void)clear;

/// 永久销毁当前实例：清空状态、定时器和列表登记，后续事件及可见性登记忽略。
/// 与 clear 不同，调用后不能复用，应在 presenter 销毁时调用。
- (void)invalidate;
@end

NS_ASSUME_NONNULL_END
