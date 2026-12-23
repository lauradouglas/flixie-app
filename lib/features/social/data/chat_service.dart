import 'package:flixie_app/core/auth/firebase_environment.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flixie_app/models/conversation.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/core/api/api_client.dart';

import 'live_chat_pages.dart';

typedef _ChatDoc = QueryDocumentSnapshot<Map<String, dynamic>>;
typedef _InboxCursor = ({_ChatDoc? after, bool legacy, int offset});

class ChatService {
  static final FirebaseFirestore _db = FirebaseEnvironment.firestore;

  static const messagePageSize = 20;
  static int? _identitySession;
  static Future<void>? _identity;

  /// Share both the pending sync and a successful result within this login.
  /// Membership checks still run in Firestore for each operation.
  static Future<void> ensureIdentity() {
    final session = ApiClient.sessionGeneration;
    if (_identitySession != session) {
      _identitySession = session;
      _identity = null;
    }
    return _identity ??= _syncIdentity(session);
  }

  static Future<void> _syncIdentity(int session) async {
    try {
      final data = await ApiClient.get('/users/me/chat-identity');
      if (session != ApiClient.sessionGeneration ||
          data is! Map ||
          data['ready'] != true) {
        throw StateError('Chat identity is unavailable');
      }
    } catch (_) {
      if (session == _identitySession) _identity = null;
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // REST - conversation management
  // ---------------------------------------------------------------------------

  /// Get or create the Firestore conversation linked to a Prisma group.
  static Future<Conversation> getOrCreateGroupConversation({
    required String creatorId,
    required String pgGroupId,
    required String name,
    required List<String> memberIds,
  }) async {
    final data = await ApiClient.post('/conversations/group', body: {
      'creatorId': creatorId,
      'pgGroupId': pgGroupId,
      'name': name,
      'memberIds': memberIds,
    });
    return Conversation.fromMap(data as Map<String, dynamic>);
  }

  /// Get or create a direct 1-to-1 conversation between two friends.
  static Future<Conversation> getOrCreateDirectConversation({
    required String userId,
    required String otherUserId,
  }) async {
    final data = await ApiClient.post('/conversations/direct', body: {
      'userId': userId,
      'otherUserId': otherUserId,
    });
    return Conversation.fromMap(data as Map<String, dynamic>);
  }

  /// Send a text message (backend writes to Firestore).
  static Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String text,
    String? replyToMessageId,
  }) async {
    await ApiClient.post('/conversations/$conversationId/messages', body: {
      'senderId': senderId,
      'text': text,
      if (replyToMessageId != null) 'replyToMessageId': replyToMessageId,
    });
  }

  /// Mark a conversation as read for the given user.
  static Future<void> markRead(String conversationId, String userId) async {
    await ApiClient.patch(
      '/conversations/$conversationId/read',
      body: {'userId': userId},
    );
  }

  static const readBatchSize = 30;

  /// Return the number of failures, or null if the server predates batching.
  /// Never retry a potentially applied batch as individual writes.
  static Future<int?> markReadBatch(List<String> ids, String userId) async {
    try {
      final data = await ApiClient.patch('/conversations/read-batch',
          body: {'userId': userId, 'conversationIds': ids});
      final failures = data is Map ? data['failedIds'] : null;
      if (failures is! List || !failures.every(ids.contains)) {
        throw const FormatException('Invalid read acknowledgement');
      }
      return failures.toSet().length;
    } on ApiException catch (error) {
      if (error.statusCode == 404 || error.statusCode == 405) return null;
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Firestore - real-time streams
  // ---------------------------------------------------------------------------

  /// Real-time stream of messages (newest-first, capped at 20).
  static Stream<List<ChatMessage>> messagesStream(
      String conversationId) async* {
    await ensureIdentity();
    yield* _db
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .limit(messagePageSize)
        .snapshots()
        .map((snap) {
      logger.d('[ChatService] messagesStream got ${snap.docs.length} docs');
      if (snap.docs.isNotEmpty) {
        logger.d(
            '[ChatService] first message raw data: ${snap.docs.first.data()}');
      }
      return snap.docs.map((d) => ChatMessage.fromFirestore(d)).toList();
    });
  }

  /// After the live stream establishes identity, page with an exclusive cursor.
  /// Ties use document ID to avoid skipped messages; rules still enforce access.
  static Future<List<ChatMessage>> olderMessages(
      String conversationId, ChatMessage before) async {
    final snapshot = await _db
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .startAfter([
          before.firestoreCreatedAt ?? Timestamp.fromDate(before.createdAt),
          before.id
        ])
        .limit(messagePageSize)
        .get(const GetOptions(source: Source.server));
    return snapshot.docs.map(ChatMessage.fromFirestore).toList();
  }

  static const conversationPageSize = 30;

  static Query<Map<String, dynamic>> _membership(String userId) =>
      _db.collection('conversations').where('memberIds', arrayContains: userId);

  /// Newest messages first. The snapshot cursor includes the document ID,
  /// including when two messages have exactly the same Firestore timestamp.
  static Stream<ChatPage<Conversation>> conversationsStream(
      String userId) async* {
    await ensureIdentity();
    final membership = _membership(userId);
    final recent = membership.orderBy('lastMessageAt', descending: true);
    yield* liveChatPages<Conversation, _InboxCursor>(
      position: (cursor) => (
        cursor.legacy,
        cursor.after?.id,
        cursor.after?.data()['lastMessageAt'],
        cursor.offset
      ),
      watch: (cursor) async* {
        final legacy = cursor?.legacy ?? false;
        final after = cursor?.after;
        final base = legacy ? membership.orderBy(FieldPath.documentId) : recent;
        final query = after == null ? base : base.startAfterDocument(after);
        int? checkedSize;
        var hasMissing = false;
        await for (final snap in query
            .limit(conversationPageSize)
            .snapshots(includeMetadataChanges: true)) {
          final docs = snap.docs;
          final total = (cursor?.offset ?? 0) + docs.length;
          _InboxCursor? next;
          if (docs.length == conversationPageSize) {
            next = (after: docs.last, legacy: legacy, offset: total);
          } else if (!legacy && !snap.metadata.isFromCache) {
            // orderBy excludes empty conversations created without this field.
            // Check the count at the very end before walking membership by ID.
            if (checkedSize != total) {
              try {
                hasMissing =
                    ((await membership.count().get()).count ?? total) > total;
                checkedSize = total;
              } on FirebaseException {
                // Older deployments may not support aggregation.
                hasMissing = true;
              }
            }
            if (hasMissing) next = (after: null, legacy: true, offset: 0);
          }
          yield (
            items: [
              for (final doc in docs)
                if (!legacy || !doc.data().containsKey('lastMessageAt'))
                  Conversation.fromFirestore(doc)
            ],
            next: next
          );
        }
      },
    );
  }

  /// Used only on deployments without the collection-group index. All pages
  /// are needed because the global badge is independent of the visible inbox.
  static Stream<List<Conversation>> legacyMemberships(String userId) async* {
    await ensureIdentity();
    yield* _allPages(
            _membership(userId).orderBy(FieldPath.documentId), (doc) => doc.id)
        .map((docs) => docs.map(Conversation.fromFirestore).toList());
  }

  static Stream<List<_ChatDoc>> _allPages(Query<Map<String, dynamic>> query,
          Object Function(_ChatDoc) position) =>
      liveChatPages<_ChatDoc, _ChatDoc>(
        loadAll: true,
        position: position,
        watch: (after) =>
            (after == null ? query : query.startAfterDocument(after))
                .limit(conversationPageSize)
                .snapshots()
                .map((snap) => (
                      items: snap.docs,
                      next: snap.docs.length == conversationPageSize
                          ? snap.docs.last
                          : null
                    )),
      ).map((result) => result.items);

  /// Page positive counters independently of inbox pagination. Keep all
  /// positive counters live so mark-all and the global badge stay exact.
  static Stream<Map<String, int>> unreadConversationsStream(
      String userId) async* {
    await ensureIdentity();
    final query = _db
        .collectionGroup('members')
        .where('userId', isEqualTo: userId)
        .where('unreadCount', isGreaterThan: 0)
        .orderBy('unreadCount');
    yield* _allPages(
            query, (doc) => (doc.reference.path, doc.data()['unreadCount']))
        .map((docs) {
      final counts = <String, int>{};
      for (final doc in docs) {
        final path = doc.reference.path.split('/');
        final value = doc.data()['unreadCount'];
        if (path.length == 4 &&
            path[0] == 'conversations' &&
            path[2] == 'members' &&
            path[3] == userId &&
            value is num &&
            value > 0) {
          counts[path[1]] = value.toInt();
        }
      }
      return counts;
    });
  }

  /// Most names come from the group's existing roster. Only request missing
  /// members, keeping Firestore document-ID queries under the page limit.
  static Future<Map<String, String>> fetchMemberUsernames(
      String conversationId, List<String> ids) async {
    if (ids.isEmpty) return {};
    await ensureIdentity();
    final members = _db
        .collection('conversations')
        .doc(conversationId)
        .collection('members');
    final names = <String, String>{};
    for (var i = 0; i < ids.length; i += conversationPageSize) {
      final chunk = ids.skip(i).take(conversationPageSize).toList();
      final snap = await members
          .where(FieldPath.documentId, whereIn: chunk)
          .limit(chunk.length)
          .get();
      for (final doc in snap.docs) {
        final username = (doc.data()['username'] as String?)?.trim();
        names[doc.id] = username?.isNotEmpty == true ? username! : doc.id;
      }
    }
    return names;
  }

  /// Used by ChatUnreadController only after legacyMemberships has established
  /// this account's identity. Do not repeat that backend transaction for every
  /// chat. Firestore rules still check membership/deletion on each read.
  static Stream<int> unreadCountStream(
      String conversationId, String userId) async* {
    yield* _db
        .collection('conversations')
        .doc(conversationId)
        .collection('members')
        .doc(userId)
        .snapshots()
        .map((s) => (s.data()?['unreadCount'] as int?) ?? 0);
  }

  /// Each legacy request links to one timeline message. Resolve only links
  /// that could not be resolved from the already loaded plans.
  static Future<Map<String, String>> legacyPlanIds(
      String conversationId, List<String> messageIds) async {
    if (messageIds.isEmpty) return {};
    await ensureIdentity();
    final requests = _db
        .collection('conversations')
        .doc(conversationId)
        .collection('watchRequests');
    final result = <String, String>{};
    for (var i = 0; i < messageIds.length; i += conversationPageSize) {
      final chunk = messageIds.skip(i).take(conversationPageSize).toList();
      final snap = await requests
          .where('linkedMessageId', whereIn: chunk)
          .limit(chunk.length)
          .get();
      for (final doc in snap.docs) {
        final message = doc.data()['linkedMessageId'];
        final id = doc.data()['pgGroupRequestId'];
        if (message is String && id is String && id.isNotEmpty) {
          result[message] = id;
        }
      }
    }
    return result;
  }
}
