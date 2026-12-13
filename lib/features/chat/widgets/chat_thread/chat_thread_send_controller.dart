import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/chat/providers/chat_providers.dart';
import 'package:viro_team_v2/features/chat/providers/chat_thread_controller.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_message_actions.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_dialogs.dart';
import 'package:viro_team_v2/features/chat/widgets/create_poll_sheet.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/chat_conversation.dart';
import 'package:viro_team_v2/models/chat_message.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';

/// Envois et actions sur les messages d'un fil : texte, photo, sondage,
/// votes, renommage, avatar de groupe, suppression et feuille d'actions.
/// Extrait de `ChatThreadScreen` pour garder l'écran sous la limite de
/// taille ; l'écran reste propriétaire du composer (champ + focus).
class ChatThreadSendController {
  ChatThreadSendController({
    required WidgetRef ref,
    required ChatThreadKey key,
    required TextEditingController textController,
    required FocusNode composerFocusNode,
    required bool Function() isMounted,
    required BuildContext Function() context,
    required void Function() onAfterSend,
    required void Function(ChatMessage message) onSetReplyTo,
    required void Function(ChatMessage message) onStartEditing,
  })  : _ref = ref,
        _key = key,
        _textController = textController,
        _composerFocusNode = composerFocusNode,
        _isMounted = isMounted,
        _context = context,
        _onAfterSend = onAfterSend,
        _onSetReplyTo = onSetReplyTo,
        _onStartEditing = onStartEditing;

  final WidgetRef _ref;
  final ChatThreadKey _key;
  final TextEditingController _textController;
  final FocusNode _composerFocusNode;
  final bool Function() _isMounted;
  final BuildContext Function() _context;
  final void Function() _onAfterSend;
  final void Function(ChatMessage message) _onSetReplyTo;
  final void Function(ChatMessage message) _onStartEditing;

  ChatThreadController get _thread =>
      _ref.read(chatThreadControllerProvider(_key).notifier);

  Future<void> sendText() async {
    final text = _textController.text.trimRight();
    if (text.trim().isEmpty) return;
    if (_ref.read(chatThreadControllerProvider(_key)).editing != null) {
      _textController.clear();
      await _thread.submitEdit(text);
      return;
    }
    final pending = _thread.enqueueText(text);
    if (pending == null) return;
    _textController.clear();
    _composerFocusNode.requestFocus();
    _onAfterSend();
    await deliver(pending);
  }

  Future<void> sendPhoto({required ImageSource source}) async {
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 75,
      maxWidth: 1600,
    );
    if (file == null) return;
    final bytes = Uint8List.fromList(await file.readAsBytes());
    final pending = _thread.enqueueImage(bytes);
    if (pending == null) return;
    _composerFocusNode.requestFocus();
    _onAfterSend();
    await deliver(pending);
  }

  /// Envoie (ou relance) [pending] ; snackbar en cas d’échec.
  Future<void> deliver(ChatMessage pending) async {
    final ok = await _thread.deliver(pending);
    if (ok || !_isMounted()) return;
    ViroSnackBar.show(
      _context(),
      pending.type == ChatMessageTypes.image
          ? AppCopy.chat.photoFailed
          : AppCopy.chat.sendFailed,
    );
  }

  Future<void> openPollSheet() async {
    final sent = await showCreatePollSheet(
      _context(),
      ref: _ref,
      clubId: _key.clubId,
      conversationId: _key.conversationId,
    );
    if (sent && _isMounted()) _onAfterSend();
  }

  Future<void> votePoll(ChatMessage message, String optionId) async {
    final ok = await _thread.votePoll(message, optionId);
    if (!ok && _isMounted()) {
      ViroSnackBar.show(_context(), AppCopy.chat.pollVoteFailed);
    }
  }

  Future<void> rename(ChatConversation conv) async {
    final peerTitles = _ref.read(chatDmPeerTitlesProvider);
    final peerName = peerTitles['${conv.clubId}|${conv.id}'];
    final next = await showChatRenameConversationDialog(
      context: _context(),
      initialTitle: conv.displayTitle(peerDisplayName: peerName),
    );
    if (next == null) return;
    await _thread.rename(next);
  }

  /// Choisit une source puis upload l’avatar du groupe.
  Future<void> changeGroupAvatar(ChatConversation conv) async {
    if (!conv.canEditGroupAvatar) return;
    if (_ref.read(authStateProvider).value?.uid == null) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: _context(),
      builder: (ctx) {
        final palette = ctx.viroPalette;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: ViroIcon(
                  ViroIcons.camera,
                  color: palette.accent,
                ),
                title: Text(AppCopy.chat.changeGroupAvatarCamera),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: ViroIcon(
                  ViroIcons.image,
                  color: palette.accent,
                ),
                title: Text(AppCopy.chat.changeGroupAvatarGallery),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        );
      },
    );
    if (source == null || !_isMounted()) return;

    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (file == null || !_isMounted()) return;

    final ok = await _thread.updateGroupAvatar(
      await file.readAsBytes(),
      fileName: file.path,
    );
    if (!_isMounted()) return;
    ViroSnackBar.show(
      _context(),
      ok
          ? AppCopy.chat.groupAvatarUpdated
          : AppCopy.chat.groupAvatarUploadFailed,
    );
  }

  Future<void> deleteMessage(ChatMessage message) async {
    if (_ref.read(authStateProvider).value?.uid == null) return;
    final ok = await showChatDeleteMessageDialog(_context());
    if (!ok) return;
    await _thread.deleteMessage(message);
  }

  void showMessageActions(ChatMessage message, {required bool mine}) {
    showChatMessageActionsSheet(
      context: _context(),
      message: message,
      mine: mine,
      viewerUid: _ref.read(authStateProvider).value?.uid,
      onReply: () => _onSetReplyTo(message),
      onCopy: () => copyChatMessageText(
        context: _context(),
        text: message.text ?? '',
      ),
      onEdit: () => _onStartEditing(message),
      onDelete: () => deleteMessage(message),
      onReact: (emoji) => _thread.react(message, emoji),
      onOpenEmojiPicker: (msg, myEmojis) =>
          showEmojiPicker(msg, myEmojis: myEmojis),
    );
  }

  /// Grille d’émojis élargie pour réagir au message.
  void showEmojiPicker(
    ChatMessage message, {
    required Set<String> myEmojis,
  }) {
    showChatEmojiPickerSheet(
      context: _context(),
      myEmojis: myEmojis,
      onReact: (emoji) => _thread.react(message, emoji),
    );
  }
}
