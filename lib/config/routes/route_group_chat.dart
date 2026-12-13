import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/chat/chat_thread_open_seed.dart';
import 'package:viro_team_v2/features/chat/providers/chat_messaging_live_provider.dart';
import 'package:viro_team_v2/features/chat/screens/chat_thread_screen.dart';
import 'package:viro_team_v2/features/chat/screens/conversations_screen.dart';
import 'package:viro_team_v2/widgets/common/viro_bubble_expand_page.dart';
import 'package:viro_team_v2/widgets/common/viro_slide_page.dart';

/// Extra go_router : messagerie ouverte après swipe interactif home.
///
/// La révélation est déjà terminée → transition push à durée zéro.
class ConversationsSwipeCommit {
  const ConversationsSwipeCommit();
}

/// Routes de messagerie : liste des conversations et fil de discussion.
/// [ref] sert au redirect quand la messagerie en direct est coupée.
List<GoRoute> chatRoutes(Ref ref) {
  return [
    GoRoute(
      path: AppRoutes.conversations,
      redirect: (context, state) =>
          ref.read(chatMessagingLiveProvider) ? null : AppRoutes.home,
      pageBuilder: (context, state) {
        if (state.extra is ConversationsSwipeCommit) {
          return ViroSlidePage<void>(
            key: state.pageKey,
            name: state.path,
            transitionDuration: Duration.zero,
            child: const ConversationsScreen(),
          );
        }
        final origin = state.extra is Offset ? state.extra as Offset : null;
        return ViroBubbleExpandPage<void>(
          key: state.pageKey,
          name: state.path,
          origin: origin,
          child: const ConversationsScreen(),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.conversation,
      redirect: (context, state) =>
          ref.read(chatMessagingLiveProvider) ? null : AppRoutes.home,
      pageBuilder: (context, state) {
        final clubId = state.pathParameters['clubId']!;
        final conversationId = state.pathParameters['conversationId']!;
        final openSeed = state.extra is ChatThreadOpenSeed
            ? state.extra as ChatThreadOpenSeed
            : null;
        return ViroSlidePage<void>(
          key: state.pageKey,
          name: state.path,
          child: ChatThreadScreen(
            clubId: clubId,
            conversationId: conversationId,
            openSeed: openSeed,
          ),
        );
      },
    ),
  ];
}
