import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/features/chat/widgets/chat_thread/chat_thread_helpers.dart';
import 'package:viro_team_v2/models/chat_message.dart';

/// État et navigation de la recherche dans un fil de discussion : requête,
/// ouverture de la barre, résultats (ids, ordre chronologique) et résultat
/// courant. Extrait de `ChatThreadScreen` pour garder l'écran sous la limite
/// de taille ; l'écran reste propriétaire du `TextEditingController`.
class ChatThreadSearchController {
  ChatThreadSearchController({
    required List<ChatMessage> Function() readMessages,
    required bool Function() isMounted,
    required ScrollController scrollController,
    required Map<String, GlobalKey> messageAnchorKeys,
    required Future<void> Function(String messageId) revealMessageCallback,
  })  : _readMessages = readMessages,
        _isMounted = isMounted,
        _scrollController = scrollController,
        _messageAnchorKeys = messageAnchorKeys,
        _revealMessage = revealMessageCallback;

  final List<ChatMessage> Function() _readMessages;
  final bool Function() _isMounted;
  final ScrollController _scrollController;
  final Map<String, GlobalKey> _messageAnchorKeys;
  final Future<void> Function(String messageId) _revealMessage;

  /// Recherche isolée (pas de setState plein écran à chaque frappe).
  final ValueNotifier<String> query = ValueNotifier('');

  final ValueNotifier<bool> open = ValueNotifier(false);

  /// Résultats de la recherche (ids, ordre chronologique) et position
  /// sélectionnée (index dans `ids`, -1 = aucun).
  final ValueNotifier<({List<String> ids, int index})> matches =
      ValueNotifier((ids: const [], index: -1));
  final ValueNotifier<String?> currentMatchId = ValueNotifier(null);

  /// Réaction à la saisie dans la barre de recherche.
  void handleQuery(String trimmed) {
    if (trimmed == query.value) return;
    query.value = trimmed;
    refresh(selectLatest: true);
  }

  /// Recalcule les résultats de la recherche ; [selectLatest] sélectionne le
  /// plus récent (nouvelle saisie), sinon garde le résultat courant s’il existe.
  void refresh({bool selectLatest = false}) {
    final ids = chatThreadSearchMatches(_readMessages(), query.value);
    final currentId = currentMatchId.value;
    var index = selectLatest ? -1 : ids.indexOf(currentId ?? '');
    if (index < 0) index = ids.length - 1;
    matches.value = (ids: ids, index: index);
    final nextId = index >= 0 ? ids[index] : null;
    if (nextId == currentId) return;
    currentMatchId.value = nextId;
    if (nextId != null && selectLatest) _revealMessage(nextId);
  }

  /// Sélectionne le résultat [delta] crans plus loin (-1 = plus ancien).
  void step(int delta) {
    final current = matches.value;
    final index = current.index + delta;
    if (index < 0 || index >= current.ids.length) return;
    matches.value = (ids: current.ids, index: index);
    currentMatchId.value = current.ids[index];
    _revealMessage(current.ids[index]);
  }

  /// Ouvre / ferme la barre ; à la fermeture, réinitialise la recherche.
  /// (L'appelant encapsule dans `setState` : l'app bar lit `open.value`.)
  void toggle() {
    open.value = !open.value;
    if (!open.value) {
      resetQuery();
    }
  }

  /// Efface la requête et les résultats.
  void resetQuery() {
    query.value = '';
    matches.value = (ids: const [], index: -1);
    currentMatchId.value = null;
  }

  /// Amène le message [messageId] à l’écran, en faisant défiler le fil tant
  /// que sa bulle n’est pas construite (liste paresseuse).
  Future<void> revealMessage(String messageId) async {
    final messages = _readMessages();
    final targetIndex = messages.indexWhere((m) => m.id == messageId);
    if (targetIndex < 0) return;
    for (var attempt = 0; attempt < 40; attempt++) {
      if (!_isMounted() || !_scrollController.hasClients) return;
      final targetContext = _messageAnchorKeys[messageId]?.currentContext;
      if (targetContext != null && targetContext.mounted) {
        await Scrollable.ensureVisible(
          targetContext,
          duration: ViroMotion.fast,
          alignment: 0.5,
        );
        return;
      }
      final builtIndexes = [
        for (final entry in _messageAnchorKeys.entries)
          if (entry.value.currentContext != null)
            messages.indexWhere((m) => m.id == entry.key),
      ].where((i) => i >= 0);
      if (builtIndexes.isEmpty) return;
      final oldestBuilt = builtIndexes.reduce((a, b) => a < b ? a : b);
      final position = _scrollController.position;
      // Fil inversé : remonter dans l’historique = augmenter l’offset.
      final step = position.viewportDimension * 0.8;
      final next = targetIndex < oldestBuilt
          ? position.pixels + step
          : position.pixels - step;
      _scrollController.jumpTo(
        next.clamp(position.minScrollExtent, position.maxScrollExtent),
      );
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  void dispose() {
    query.dispose();
    open.dispose();
    matches.dispose();
    currentMatchId.dispose();
  }
}
