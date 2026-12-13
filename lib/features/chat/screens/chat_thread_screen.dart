import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_chat.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/chat/chat_thread_open_seed.dart';
import 'package:viro_team_v2/features/chat/providers/chat_providers.dart';
import 'package:viro_team_v2/features/chat/providers/chat_thread_controller.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_anchored_reactors_popup.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_app_bar.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_composer.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_helpers.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_jump_button.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_message_list.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_scroll_coordinator.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_search_controller.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_search_navigator.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_send_controller.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_skeleton.dart';
import 'package:viro_team_v2/models/chat_message.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// Thread d’une conversation.
///
/// L’état métier (historique, envois optimistes, non-lus) vit dans
/// [chatThreadControllerProvider] ; l’écran garde le scroll, la recherche et
/// le popup des réactions (voir `chat_thread_search_controller`,
/// `chat_thread_scroll_coordinator` et `chat_thread_send_controller`).
class ChatThreadScreen extends ConsumerStatefulWidget {
  const ChatThreadScreen({
    super.key,
    required this.clubId,
    required this.conversationId,
    this.openSeed,
  });

  final String clubId;
  final String conversationId;

  /// Chrome immédiat (titre / couleur) passé depuis l’inbox.
  final ChatThreadOpenSeed? openSeed;

  @override
  ConsumerState<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends ConsumerState<ChatThreadScreen> {
  final _controller = TextEditingController();
  final _composerFocusNode = FocusNode();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _messagesStackKey = GlobalKey();
  final Map<String, GlobalKey> _messageAnchorKeys = {};

  /// Popup « qui a réagi » ancré au message (null = fermé).
  String? _reactorsMessageId;
  String? _reactorsViewerUid;
  Map<String, String> _reactorsNameByUid = const {};
  Map<String, ClubMember> _reactorsMemberByUid = const {};

  /// Liste peinte seulement après le slide (évite jank pendant drill-in).
  ///
  /// GoRouter + [CustomTransitionPage] : `ModalRoute.animation` est déjà
  /// `completed` au 1er build — on s’appuie donc sur [ViroMotion.drillIn].
  bool _routeTransitionSettled = false;

  /// Recherche dans le fil (requête, résultats, navigation).
  late final ChatThreadSearchController _search = ChatThreadSearchController(
    readMessages: () =>
        ref.read(chatThreadMessagesViewProvider(_key)).value?.messages ??
        const <ChatMessage>[],
    isMounted: () => mounted,
    scrollController: _scrollController,
    messageAnchorKeys: _messageAnchorKeys,
    revealMessageCallback: (messageId) => _search.revealMessage(messageId),
  );

  /// Suivi du scroll (proximité du bas, recentrage, historique).
  late final ChatThreadScrollCoordinator _scroll =
      ChatThreadScrollCoordinator(
    scrollController: _scrollController,
    ref: ref,
    isMounted: () => mounted,
    context: () => context,
  );

  /// Envois et actions sur les messages.
  late final ChatThreadSendController _send = ChatThreadSendController(
    ref: ref,
    key: _key,
    textController: _controller,
    composerFocusNode: _composerFocusNode,
    isMounted: () => mounted,
    context: () => context,
    onAfterSend: () =>
        _scroll.requestScrollToBottomAfterSend(),
    onSetReplyTo: _setReplyTo,
    onStartEditing: _startEditing,
  );

  ChatThreadKey get _key => (
        clubId: widget.clubId,
        conversationId: widget.conversationId,
      );

  ChatThreadChromeKey get _chromeKey => (
        clubId: widget.clubId,
        conversationId: widget.conversationId,
        seed: widget.openSeed,
      );

  ChatThreadController get _thread =>
      ref.read(chatThreadControllerProvider(_key).notifier);

  /// Clé d’ancrage stable pour un message (popup / mesures).
  GlobalKey _anchorKeyFor(String messageId) =>
      _messageAnchorKeys.putIfAbsent(messageId, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scroll.onScroll);
    _searchController.addListener(() {
      _search.handleQuery(_searchController.text.trim());
    });
    Future<void>.delayed(ViroMotion.drillIn, _revealMessagesAfterTransition);
  }

  /// Affiche la liste + markRead une fois le slide terminé.
  void _revealMessagesAfterTransition() {
    if (!mounted || _routeTransitionSettled) return;
    setState(() => _routeTransitionSettled = true);
    _thread.markRead();
  }

  /// Ferme le clavier (comme WhatsApp : tap ou glissé vers le bas sur le fil).
  void _dismissKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

  /// Ferme le détail des réactions.
  void _dismissReactorsPopup() {
    if (_reactorsMessageId == null) return;
    setState(() {
      _reactorsMessageId = null;
      _reactorsViewerUid = null;
      _reactorsNameByUid = const {};
      _reactorsMemberByUid = const {};
    });
  }

  /// Après un changement de la liste : purge les ancres hors fenêtre et
  /// ferme le popup si son message n’a plus de réactions.
  void _onMessagesViewChanged(List<ChatMessage> messages) {
    final liveIds = {for (final message in messages) message.id};
    _messageAnchorKeys.removeWhere((id, _) => !liveIds.contains(id));
    if (_search.open.value && _search.query.value.isNotEmpty) {
      _search.refresh();
    }
    final reactorsId = _reactorsMessageId;
    if (reactorsId == null) return;
    final stillHasReactions = messages.any(
      (message) =>
          message.id == reactorsId &&
          message.reactions.values.any((uids) => uids.isNotEmpty),
    );
    if (!stillHasReactions) _dismissReactorsPopup();
  }

  void _setReplyTo(ChatMessage message) {
    _leaveEditing();
    _thread.setReplyTo(message);
    _composerFocusNode.requestFocus();
  }

  /// Ouvre la modification de [message] dans le composer (texte prérempli).
  void _startEditing(ChatMessage message) {
    if (!_thread.canEdit(message)) return;
    _thread.startEditing(message);
    final text = message.text ?? '';
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _composerFocusNode.requestFocus();
  }

  /// Quitte la modification en vidant le champ (le brouillon était le texte
  /// du message modifié).
  void _leaveEditing() {
    if (ref.read(chatThreadControllerProvider(_key)).editing == null) return;
    _thread.cancelEditing();
    _controller.clear();
  }

  /// Affiche qui a réagi, ancré sous/au-dessus du message (suit le scroll).
  void _showReactionReactors({
    required ChatMessage message,
    required String? viewerUid,
    required Map<String, String> nameByUid,
    required Map<String, ClubMember> memberByUid,
  }) {
    final hasReactions = message.reactions.values.any((e) => e.isNotEmpty);
    if (!hasReactions) return;
    setState(() {
      _reactorsMessageId = message.id;
      _reactorsViewerUid = viewerUid;
      _reactorsNameByUid = Map<String, String>.from(nameByUid);
      _reactorsMemberByUid = Map<String, ClubMember>.from(memberByUid);
    });
  }

  /// Popup des réactions du message ouvert, s’il en a encore.
  Widget? _buildReactorsPopup(List<ChatMessage> messages, String? uid) {
    final reactorsId = _reactorsMessageId;
    if (reactorsId == null) return null;
    final message = messages.where((m) => m.id == reactorsId).firstOrNull;
    if (message == null ||
        !message.reactions.values.any((uids) => uids.isNotEmpty)) {
      return null;
    }
    return ChatAnchoredReactorsPopup(
      stackKey: _messagesStackKey,
      anchorKey: _anchorKeyFor(message.id),
      message: message,
      mine: message.senderUid == uid,
      viewerUid: _reactorsViewerUid,
      nameByUid: _reactorsNameByUid,
      memberByUid: _reactorsMemberByUid,
      scrollController: _scrollController,
      onDismiss: _dismissReactorsPopup,
      onAddReaction: () {
        final viewerUid = _reactorsViewerUid;
        final myEmojis = <String>{
          for (final e in message.reactions.entries)
            if (viewerUid != null && e.value.contains(viewerUid)) e.key,
        };
        _dismissReactorsPopup();
        _send.showEmojiPicker(message, myEmojis: myEmojis);
      },
      onToggleReaction: (emoji) {
        _dismissReactorsPopup();
        _thread.react(message, emoji);
      },
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scroll.onScroll);
    _controller.dispose();
    _composerFocusNode.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final uid = ref.watch(authStateProvider).value?.uid;
    ref.listen(chatMessagesProvider(_key), _scroll.onLiveMessages);
    ref.listen(chatThreadMessagesViewProvider(_key), (_, next) {
      final messages = next.value?.messages;
      if (messages == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onMessagesViewChanged(messages);
      });
    });
    final chrome = ref.watch(chatThreadChromeProvider(_chromeKey));
    final viewAsync = ref.watch(chatThreadMessagesViewProvider(_key));
    final replyTo = ref.watch(
      chatThreadControllerProvider(_key).select((thread) => thread.replyTo),
    );
    final editing = ref.watch(
      chatThreadControllerProvider(_key)
          .select((thread) => thread.editing != null),
    );
    final conv = chrome.conversation;

    return ViroScaffold(
      fallbackRoute: AppRoutes.conversations,
      appBar: ChatThreadAppBar(
        title: chrome.title,
        avatarInitial: chrome.avatarInitial,
        avatarColor: chrome.clubColor ?? palette.accent,
        avatarUrl: chrome.avatarUrl,
        isGroup: chrome.isGroup,
        isChannel: chrome.isChannel,
        avatarHeroTag: ChatThreadOpenSeed.avatarHeroTag(
          widget.clubId,
          widget.conversationId,
        ),
        searchOpen: _search.open.value,
        searchController: _searchController,
        isAdminOnly: chrome.isAdminOnly,
        clubId: widget.clubId,
        conversation: conv,
        state: chrome.userState,
        members: chrome.members,
        mergedMessages: _routeTransitionSettled
            ? viewAsync.value?.messages ?? const <ChatMessage>[]
            : const <ChatMessage>[],
        onToggleSearch: () {
          setState(_search.toggle);
        },
        onToggleMute: () => _thread.toggleMute(chrome.userState),
        onToggleFavorite: () => _thread.toggleFavorite(chrome.userState),
        onRename: () {
          if (conv != null) _send.rename(conv);
        },
        onChangeAvatar: conv != null && conv.canEditGroupAvatar
            ? () => _send.changeGroupAvatar(conv)
            : null,
      ),
      body: Column(
        children: [
          if (chrome.readonlyHint != null)
            Material(
              color: palette.accentSofter,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ViroSpacing.screenHorizontal,
                  vertical: ViroSpacing.xs,
                ),
                child: Text(
                  chrome.readonlyHint!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: palette.accent,
                      ),
                ),
              ),
            ),
          ListenableBuilder(
            listenable: Listenable.merge([
              _search.open,
              _search.query,
              _search.matches,
            ]),
            builder: (context, _) {
              if (!_search.open.value || _search.query.value.isEmpty) {
                return const SizedBox.shrink();
              }
              final matches = _search.matches.value;
              // Comme le portail : 1 = résultat le plus récent.
              return ChatThreadSearchNavigator(
                current: matches.ids.length - matches.index,
                total: matches.ids.length,
                onPrevious: () => _search.step(-1),
                onNext: () => _search.step(1),
              );
            },
          ),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.surface,
                    image: DecorationImage(
                      image: AssetImage(ViroChat.threadBackgroundAsset),
                      repeat: ImageRepeat.repeat,
                      alignment: Alignment.topLeft,
                      scale: 2.5,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
                ColoredBox(
                  color: palette.background.withValues(alpha: 0.62),
                ),
                // Fil vide / chargement : tap ou glissé vers le bas ferme le
                // clavier (la liste, au-dessus, gère elle-même ces gestes).
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _dismissKeyboard,
                  onVerticalDragUpdate: (details) {
                    if (details.delta.dy > 0) _dismissKeyboard();
                  },
                ),
                viewAsync.when(
                  loading: () => const ChatThreadSkeleton(),
                  error: (_, _) => ViroErrorState(
                    message: AppCopy.chat.threadLoadError,
                    onRetry: () => ref.invalidate(chatMessagesProvider(_key)),
                  ),
                  data: (view) {
                    // Pendant le slide : chrome seul (fond + app bar), pas de ListView.
                    if (!_routeTransitionSettled) {
                      return const SizedBox.expand();
                    }
                    if (view.messages.isEmpty) {
                      return ViroEmptyState(
                        message: AppCopy.chat.emptyThread,
                        hint: chrome.canWrite
                            ? AppCopy.chat.emptyThreadHint
                            : null,
                        icon: ViroIcons.chat,
                      );
                    }
                    final reactorsPopup =
                        _buildReactorsPopup(view.messages, uid);
                    return Stack(
                      key: _messagesStackKey,
                      fit: StackFit.expand,
                      children: [
                        ChatThreadMessageList(
                          view: view,
                          chrome: chrome,
                          clubId: widget.clubId,
                          conversationId: widget.conversationId,
                          viewerUid: uid,
                          scrollController: _scrollController,
                          searchOpen: _search.open,
                          searchQuery: _search.query,
                          currentSearchMatchId: _search.currentMatchId,
                          anchorKeyFor: _anchorKeyFor,
                          messageAnchorKeys: _messageAnchorKeys,
                          reactorsMessageId: _reactorsMessageId,
                          onLoadOlder: () =>
                              _scroll.loadOlder(_thread),
                          onDismissReactors: _dismissReactorsPopup,
                          onShowActions: _send.showMessageActions,
                          onReact: _thread.react,
                          onOpenReactors: _showReactionReactors,
                          onVotePoll: _send.votePoll,
                          onRetrySend: (message) {
                            if (message.isSendFailed) _send.deliver(message);
                          },
                          onReply: chrome.canWrite ? _setReplyTo : null,
                        ),
                        ?reactorsPopup,
                        Positioned(
                          right: ViroSpacing.screenHorizontal,
                          bottom: ViroSpacing.md,
                          child: ChatThreadJumpButton(
                            isNearBottom: _scroll.isNearBottom,
                            newBelowCount: _scroll.newBelowCount,
                            onPressed: _scroll.jumpToBottom,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          if (chrome.canWrite)
            ChatThreadComposer(
              controller: _controller,
              focusNode: _composerFocusNode,
              canPoll: chrome.canPoll,
              showReplyBar: replyTo != null,
              replyToSenderName: replyTo == null
                  ? ''
                  : chatThreadSenderFirstName(replyTo.senderUid, chrome.members),
              replyPreview:
                  replyTo == null ? '' : chatThreadReplyPreviewText(replyTo),
              onClearReply: _thread.clearReply,
              editing: editing,
              onCancelEdit: _leaveEditing,
              onSend: _send.sendText,
              onCamera: () => _send.sendPhoto(source: ImageSource.camera),
              onGallery: () => _send.sendPhoto(source: ImageSource.gallery),
              onPoll: chrome.canPoll ? _send.openPollSheet : null,
            ),
        ],
      ),
    );
  }
}
