import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/deep_links.dart';
import 'package:viro_team_v2/config/routes.dart';

void main() {
  group('deepLinkRouteFromUri', () {
    test('join avec code', () {
      expect(
        deepLinkRouteFromUri(Uri.parse('viroteam://join?code=ABC123')),
        '${AppRoutes.join}?code=ABC123',
      );
    });

    test('planning club + date', () {
      expect(
        deepLinkRouteFromUri(
          Uri.parse('viroteam://planning?clubId=c1&date=2026-09-15'),
        ),
        '${AppRoutes.clubPlanningPath('c1')}?date=2026-09-15',
      );
    });

    test('planning club + date + event à mettre en avant', () {
      expect(
        deepLinkRouteFromUri(
          Uri.parse(
            'viroteam://planning?clubId=c1&date=2026-09-15&eventId=e1&memberId=m1',
          ),
        ),
        '${AppRoutes.clubPlanningPath('c1')}?date=2026-09-15&eventId=e1',
      );
    });

    test('planning sans club : planning perso (récap hebdo)', () {
      expect(
        deepLinkRouteFromUri(Uri.parse('viroteam://planning')),
        AppRoutes.memberPlanning,
      );
    });

    test('home', () {
      expect(
        deepLinkRouteFromUri(Uri.parse('viroteam://home?clubId=c1')),
        AppRoutes.home,
      );
    });

    test('fees', () {
      expect(
        deepLinkRouteFromUri(Uri.parse('viroteam://fees?clubId=c1')),
        AppRoutes.clubMyFeePath('c1'),
      );
    });

    test('standings : classement de l’équipe, accueil si incomplet', () {
      expect(
        deepLinkRouteFromUri(
          Uri.parse('viroteam://standings?clubId=c1&teamId=t1'),
        ),
        AppRoutes.clubTeamStandingsPath('c1', 't1'),
      );
      expect(
        deepLinkRouteFromUri(Uri.parse('viroteam://standings?clubId=c1')),
        AppRoutes.home,
      );
    });

    test('chat ignoré sans accès messagerie', () {
      expect(
        deepLinkRouteFromUri(
          Uri.parse('viroteam://chat?clubId=c1&conversationId=x'),
        ),
        isNull,
      );
    });

    test('chat ouvert avec accès messagerie', () {
      expect(
        deepLinkRouteFromUri(
          Uri.parse('viroteam://chat?clubId=c1&conversationId=x'),
          chatMessagingLive: true,
        ),
        AppRoutes.conversationPath('c1', 'x'),
      );
    });
  });
}
