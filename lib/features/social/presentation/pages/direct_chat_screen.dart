import 'package:flixie_app/features/popcorn_catch/models/popcorn_challenge.dart';
import 'package:flixie_app/features/popcorn_catch/presentation/widgets/popcorn_challenge_card.dart';
import 'package:flixie_app/features/social/presentation/widgets/chat_back_button.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/core/widgets/load_failure_notice.dart';
import 'package:flixie_app/core/safety/safety_actions.dart';
import 'package:flixie_app/features/social/data/request_service.dart';
import 'package:flixie_app/features/social/presentation/controllers/direct_chat_plans.dart';
import 'package:flixie_app/features/social/data/group_service.dart';
import 'package:flixie_app/models/group_watch_request.dart';
import 'package:flixie_app/features/social/presentation/widgets/watch_request_chat_card.dart';
import 'package:flixie_app/features/social/presentation/widgets/chat_read_observer.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/social/data/chat_service.dart';
import 'package:flixie_app/features/social/presentation/widgets/paged_chat_builder.dart';
import 'package:flixie_app/features/social/presentation/widgets/chat_bubble.dart';
import 'package:flixie_app/features/social/presentation/widgets/chat_input.dart';
import 'package:flixie_app/features/social/presentation/utils/activity_reply_payload.dart';
import 'package:flixie_app/models/conversation.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/core/safety/safety_service.dart';

class DirectChatScreen extends StatelessWidget {
  const DirectChatScreen({
    super.key,
    required this.otherUserId,
    this.initialActivityReply,
  });

  final String otherUserId;
  final ActivityReplyPayload? initialActivityReply;

  @override
  Widget build(BuildContext context) {
    final viewer = context.select<AuthProvider, String?>((a) => a.dbUser?.id);
    if (viewer == null) return const SizedBox.shrink();
    return _DirectChat(
        key: ValueKey((viewer, otherUserId)),
        otherUserId: otherUserId,
        initialActivityReply: initialActivityReply);
  }
}

class _DirectChat extends StatefulWidget {
  const _DirectChat(
      {super.key, required this.otherUserId, this.initialActivityReply});

  final String otherUserId;
  final ActivityReplyPayload? initialActivityReply;
  @override
  State<_DirectChat> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<_DirectChat> {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocusNode = FocusNode();
  String? _conversationId;
  String? _error;
  bool _loading = true;
  bool _sending = false;
  User? _otherUser;
  Map<String, String> _memberUsernames = {};
  ActivityReplyPayload? _activityReply;
  DirectChatPlans? _plans;
  final Set<String> _respondingPlanIds = {};

  void _onPlansChanged() => setState(() {});

  Future<void> _respondToPlan(
      GroupWatchRequest plan, WatchResponseDecision decision) async {
    final userId = context.read<AuthProvider>().dbUser?.id;
    final conversationId = _conversationId;
    if (userId == null ||
        conversationId == null ||
        _respondingPlanIds.contains(plan.id)) {
      return;
    }
    setState(() => _respondingPlanIds.add(plan.id));
    try {
      if (_plans!.isDirect(plan.id)) {
        await RequestService.respondToDirectWatchPlan(plan.id, decision);
      } else {
        await GroupService.respondToWatchRequest(
            conversationId, plan.id, userId, decision);
      }
      if (mounted) await _plans!.refresh(plan.id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not save your reply. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _respondingPlanIds.remove(plan.id));
    }
  }

  @override
  void initState() {
    super.initState();
    SafetyService.changes.addListener(_onSafetyChanged);
    _activityReply = widget.initialActivityReply;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initConversation();
      }
    });
  }

  void _onSafetyChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    SafetyService.changes.removeListener(_onSafetyChanged);
    _plans?.dispose();
    _messageController.dispose();
    _messageFocusNode.dispose();
    super.dispose();
  }

  Future<void> _initConversation() async {
    final currentUser = context.read<AuthProvider>().dbUser;
    final currentUserId = currentUser?.id;
    if (currentUser == null || currentUserId == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        UserService.getUserById(widget.otherUserId),
        ChatService.getOrCreateDirectConversation(
          userId: currentUserId,
          otherUserId: widget.otherUserId,
        ),
      ]);
      if (!mounted) return;
      await SafetyService.blockedUsers();
      final otherUser = results[0] as User?;
      final conversation = results[1] as Conversation;
      if (!mounted) return;
      _plans?.dispose();
      _plans = DirectChatPlans(conversation.id, currentUserId)
        ..addListener(_onPlansChanged);
      setState(() {
        _otherUser = otherUser;
        _conversationId = conversation.id;
        _memberUsernames = {
          currentUserId: currentUser.username,
          if (otherUser != null) widget.otherUserId: otherUser.username,
        };
        _loading = false;
        _error = null;
      });

      if (_activityReply != null) {
        _messageFocusNode.requestFocus();
      }
    } catch (e) {
      logger.e('Direct chat init error: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load chat';
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    final conversationId = _conversationId;
    final userId = context.read<AuthProvider>().dbUser?.id;
    if (text.isEmpty || conversationId == null || userId == null) return;

    final outgoingText = _activityReply?.withMessage(text) ?? text;
    setState(() => _sending = true);
    _messageController.clear();
    try {
      await ChatService.sendMessage(
        conversationId: conversationId,
        senderId: userId,
        text: outgoingText,
      );
      if (mounted) setState(() => _activityReply = null);
    } catch (e) {
      logger.e('Direct chat send error: $e');
      if (mounted) {
        if (_messageController.text.isEmpty) {
          _messageController.text = text;
          _messageController.selection = TextSelection.collapsed(
            offset: text.length,
          );
        }
        ScaffoldMessenger.of(
          context,
        ).showFlixieToast(FlixieToast(
            type: FlixieToastType.error,
            content: const Text('Failed to send message')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(
          backgroundColor: context.colors.background,
          leading: const ChatBackButton(),
          title: const Text('Chat'),
        ),
        body: const ChatContentSkeleton(),
      );
    }

    if (_error != null || _conversationId == null) {
      return Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(
          backgroundColor: context.colors.background,
          leading: const ChatBackButton(),
          title: const Text('Chat'),
        ),
        body: Center(
          child: SingleChildScrollView(
              child: LoadFailureNotice(
                  message: 'Couldn’t load this chat.',
                  onRetry: _initConversation)),
        ),
      );
    }

    final conversationId = _conversationId!;
    final currentUserId = context.read<AuthProvider>().dbUser?.id;
    final otherUser = _otherUser;
    final title = otherUser?.username.isNotEmpty == true
        ? '@${otherUser!.username}'
        : 'Chat';

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        backgroundColor: context.colors.background,
        leading: const ChatBackButton(),
        titleSpacing: 0,
        title: Semantics(
          button: true,
          label: 'Open $title profile',
          child: InkWell(
            onTap: () => context.push('/friends/${widget.otherUserId}'),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
              child: Row(
                children: [
                  ProfileAvatarView(
                    avatar: otherUser?.avatar,
                    fallbackText: otherUser?.initials ??
                        (otherUser?.username.isNotEmpty == true
                            ? otherUser!.username[0].toUpperCase()
                            : '?'),
                    fallbackColor: FlixieColors.primary,
                    size: 34,
                    profileBadges: otherUser?.profileBadges ?? const [],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: PagedChatBuilder(
              source: (currentUserId, conversationId),
              onMessages: (messages) => _plans!.observe(messages.where((m) =>
                  m.senderId == currentUserId ||
                  !SafetyService.isBlocked(m.senderId))),
              createStream: () => ChatService.messagesStream(conversationId),
              loadPage: (before) =>
                  ChatService.olderMessages(conversationId, before),
              builder: (context, history, scroll) {
                if (history.loading) {
                  return const ChatContentSkeleton();
                }
                if (history.liveError != null && history.messages.isEmpty) {
                  return LoadFailureNotice(
                      message: 'Could not load messages',
                      onRetry: _initConversation);
                }
                final messages = history.messages;
                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      'No messages yet. Say hello!',
                      style: TextStyle(color: context.colors.medium),
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                return ChatReadObserver(
                    canMarkRead: () => history.isAtLatest,
                    conversationId: conversationId,
                    child: ListView.builder(
                      controller: scroll,
                      reverse: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 0,
                        vertical: 8,
                      ),
                      itemCount: messages.length + 1,
                      itemBuilder: (_, index) {
                        if (index == messages.length) {
                          return ChatHistoryFooter(history: history);
                        }
                        final msg = messages[index];
                        final isMe = msg.senderId == currentUserId;
                        // The list is reverse-rendered, so the visually first
                        // bubble in a sender run is the next item in data order.
                        final startsSenderRun = index == messages.length - 1 ||
                            messages[index + 1].senderId != msg.senderId;
                        if (!isMe && SafetyService.isBlocked(msg.senderId)) {
                          return const SizedBox.shrink();
                        }
                        if (msg.type == 'watch_request') {
                          final planId = _plans!.idFor(msg);
                          final plan = _plans!.planFor(msg);
                          return WatchRequestChatCard(
                            onLongPress: isMe
                                ? null
                                : () async {
                                    await SafetyActions.contentMenu(
                                      context,
                                      targetType: msg.type == 'watch_request'
                                          ? 'WATCH_REQUEST_MESSAGE'
                                          : 'DIRECT_MESSAGE',
                                      targetId: msg.id,
                                      reportedUserId: msg.senderId,
                                      username: msg.senderUsername ??
                                          otherUser?.username ??
                                          title,
                                      contentPreview: msg.text,
                                    );
                                    if (mounted) setState(() {});
                                  },
                            msg: msg,
                            senderAvatar: isMe
                                ? context.read<AuthProvider>().dbUser?.avatar
                                : otherUser?.avatar,
                            senderProfileBadges: isMe
                                ? context
                                        .read<AuthProvider>()
                                        .dbUser
                                        ?.profileBadges ??
                                    const []
                                : otherUser?.profileBadges ?? const [],
                            cachedRequest: plan,
                            currentUserId: currentUserId,
                            memberUsernames: _memberUsernames,
                            isResponding: _respondingPlanIds.contains(plan?.id),
                            onAccept: plan == null
                                ? null
                                : () => _respondToPlan(
                                    plan, WatchResponseDecision.accepted),
                            onDecline: plan == null
                                ? null
                                : () => _respondToPlan(
                                    plan, WatchResponseDecision.declined),
                            onTap: () async {
                              if (planId != null) {
                                await context.push(
                                    '/watch-requests/${Uri.encodeComponent(plan?.databaseRequestId ?? planId)}');
                              } else {
                                await context.push('/watch-requests');
                              }
                              if (mounted) await _plans!.refresh(planId);
                            },
                          );
                        }
                        Widget? gameCard;
                        if (currentUserId != null &&
                            (msg.type == 'popcorn_challenge' ||
                                msg.type == 'popcorn_result') &&
                            msg.game != null) {
                          try {
                            gameCard = PopcornChallengeCard(
                                challenge: PopcornChallenge.fromJson(msg.game!),
                                currentUserId: currentUserId,
                                result: msg.type == 'popcorn_result');
                          } catch (_) {
                            /* Older malformed cards keep their readable text fallback. */
                          }
                        }
                        return ChatBubble(
                          richContent: gameCard,
                          onLongPress: isMe
                              ? null
                              : () async {
                                  await SafetyActions.contentMenu(
                                    context,
                                    targetType: msg.type == 'watch_request'
                                        ? 'WATCH_REQUEST_MESSAGE'
                                        : 'DIRECT_MESSAGE',
                                    targetId: msg.id,
                                    reportedUserId: msg.senderId,
                                    username: msg.senderUsername ??
                                        otherUser?.username ??
                                        title,
                                    contentPreview: msg.text,
                                  );
                                  if (mounted) setState(() {});
                                },
                          currentUserId: currentUserId,
                          currentUsername:
                              context.read<AuthProvider>().dbUser?.username,
                          message: msg.text,
                          senderUsername: msg.senderUsername ??
                              _memberUsernames[msg.senderId] ??
                              (isMe ? 'You' : title),
                          isMe: isMe,
                          sentAt: msg.createdAt,
                          avatar: isMe
                              ? context.read<AuthProvider>().dbUser?.avatar
                              : otherUser?.avatar,
                          initials: isMe
                              ? context.read<AuthProvider>().dbUser?.initials
                              : (otherUser?.initials ??
                                  (otherUser?.username.isNotEmpty == true
                                      ? otherUser!.username[0].toUpperCase()
                                      : '?')),
                          profileBadges: isMe
                              ? context
                                      .read<AuthProvider>()
                                      .dbUser
                                      ?.profileBadges ??
                                  const []
                              : (otherUser?.profileBadges ?? const []),
                          showSenderLabel: !isMe && startsSenderRun,
                          onSenderTap: isMe
                              ? null
                              : () => context.push('/friends/${msg.senderId}'),
                        );
                      },
                    ));
              },
            ),
          ),
          if (_activityReply != null)
            _ActivityReplyComposerBanner(
              payload: _activityReply!,
              onCancel: () => setState(() => _activityReply = null),
            ),
          ChatInput(
            controller: _messageController,
            focusNode: _messageFocusNode,
            sending: _sending,
            onSend: _sendMessage,
          ),
        ],
      ),
    );
  }
}

class _ActivityReplyComposerBanner extends StatelessWidget {
  const _ActivityReplyComposerBanner({
    required this.payload,
    required this.onCancel,
  });

  final ActivityReplyPayload payload;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FlixieColors.primary.withValues(alpha: .55)),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 38,
            decoration: BoxDecoration(
              color: FlixieColors.primary,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Replying to @${payload.username}’s ${payload.activityLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.colors.primaryTint,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  payload.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.colors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cancel reply',
            onPressed: onCancel,
            icon: Icon(Icons.close, color: context.colors.medium, size: 19),
          ),
        ],
      ),
    );
  }
}
