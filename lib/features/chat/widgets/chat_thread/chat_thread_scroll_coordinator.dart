import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/chat/providers/chat_thread_controller.dart';
import 'package:viro_team_v2/models/chat_message.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';

/// Suivi du scroll du fil : proximité du bas (FAB « derniers messages »),
/// recentrage après un envoi et chargement d'historique en gardant la
/// position de lecture. Extrait de `ChatThreadScreen` pour garder l'écran
/// sous la limite de taille.
class ChatThreadScrollCoordinator {
  ChatThreadScrollCoordinator({
    required ScrollController scrollController,
    required WidgetRef ref,
    required bool Function() isMounted,
    required BuildContext Function() context,
  })  : _scrollController = scrollController,
        _ref = ref,
        _isMounted = isMounted,
        _context = context;

  final ScrollController _scrollController;
  final WidgetRef _ref;
  final bool Function() _isMounted;
  final BuildContext Function() _context;

  /// Proximité du bas (FAB) sans setState plein écran.
  final ValueNotifier<bool> isNearBottom = ValueNotifier(true);

  /// Messages arrivés hors viewport (compteur du FAB).
  final ValueNotifier<int> newBelowCount = ValueNotifier(0);

  /// Après un envoi : recentrer le fil en bas quand le message arrive.
  bool _scrollToBottomAfterSend = false;

  static const double _nearBottomThreshold = 100;

  /// Suit la proximité du bas (FAB) sans setState plein écran.
  void onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final nearBottom = position.pixels <= _nearBottomThreshold;
    if (nearBottom != isNearBottom.value) {
      isNearBottom.value = nearBottom;
      if (nearBottom) newBelowCount.value = 0;
    }
  }

  /// Anime le fil jusqu’au dernier message (offset 0 en reverse).
  Future<void> animateToBottom() async {
    if (!_isMounted() || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels <= 1) return;
    await _scrollController.animateTo(
      0,
      duration: ViroMotion.modal,
      curve: ViroMotion.enter,
    );
  }

  /// Demande un scroll bas après envoi (immédiat + quand le stream pousse).
  void requestScrollToBottomAfterSend() {
    _scrollToBottomAfterSend = true;
    isNearBottom.value = true;
    newBelowCount.value = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isMounted()) animateToBottom();
    });
  }

  /// Tap sur le FAB : retour en bas et remise à zéro du compteur.
  void jumpToBottom() {
    newBelowCount.value = 0;
    isNearBottom.value = true;
    animateToBottom();
  }

  /// Suit l’arrivée des messages : recentre en bas après un envoi ou près du
  /// bas, sinon incrémente le compteur du bouton « derniers messages ».
  void onLiveMessages(
    AsyncValue<List<ChatMessage>>? previous,
    AsyncValue<List<ChatMessage>> next,
  ) {
    final messages = next.asData?.value;
    if (messages == null) return;
    final previousMessages = previous?.asData?.value;
    final previousLastId =
        (previousMessages == null || previousMessages.isEmpty)
            ? null
            : previousMessages.last.id;
    final lastId = messages.isEmpty ? null : messages.last.id;
    if (lastId == null || lastId == previousLastId) return;
    final shouldScroll = _scrollToBottomAfterSend || isNearBottom.value;
    if (!shouldScroll) {
      final uid = _ref.read(authStateProvider).value?.uid;
      if (uid == null || messages.last.senderUid != uid) {
        newBelowCount.value = newBelowCount.value + 1;
      }
      return;
    }
    _scrollToBottomAfterSend = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isMounted()) animateToBottom();
    });
  }

  /// Charge l’historique en gardant la position de lecture.
  Future<void> loadOlder(ChatThreadController thread) async {
    final position =
        _scrollController.hasClients ? _scrollController.position : null;
    final extentBefore = position?.maxScrollExtent ?? 0;
    final pixelsBefore = position?.pixels ?? 0;
    final ok = await thread.loadOlder();
    if (!_isMounted()) return;
    if (!ok) {
      ViroSnackBar.show(_context(), AppCopy.chat.loadOlderFailed);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isMounted() || !_scrollController.hasClients) return;
      final after = _scrollController.position;
      final delta = after.maxScrollExtent - extentBefore;
      if (delta > 0) after.jumpTo(pixelsBefore + delta);
    });
  }

  void dispose() {
    isNearBottom.dispose();
    newBelowCount.dispose();
  }
}
