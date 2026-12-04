import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';

void main() {
  group('correspondances de badges', () {
    test('MemberBadge.member → ViroRole.member, id de chat « member »', () {
      expect(viroRoleFromBadge(MemberBadge.member), ViroRole.member);
      expect(viroRoleFromChatSenderRole(ChatBadgeIds.member), ViroRole.member);
      expect(viroRoleFromChatSenderRole('inconnu'), isNull);
    });

    test('pas de bordure de bulle de chat pour un simple membre', () {
      expect(chatBubbleBorderForRole(ChatBadgeIds.member), isNull);
      expect(chatBubbleBorderForRole('coach'), ViroColors.roleCoach);
    });
  });

  group('viroRoleForClubSession', () {
    test('badge de la fiche, Parent à la place de Membre', () {
      expect(
        viroRoleForClubSession(memberBadge: MemberBadge.coach),
        ViroRole.coach,
      );
      expect(
        viroRoleForClubSession(
          memberBadge: MemberBadge.admin,
          hasFamilyLinks: true,
        ),
        ViroRole.admin,
      );
      expect(
        viroRoleForClubSession(memberBadge: MemberBadge.member),
        ViroRole.member,
      );
      expect(
        viroRoleForClubSession(
          memberBadge: MemberBadge.member,
          hasFamilyLinks: true,
        ),
        ViroRole.parent,
      );
      expect(viroRoleForClubSession(hasFamilyLinks: true), ViroRole.parent);
      expect(viroRoleForClubSession(), isNull);
    });
  });

  BoxDecoration badgeDecoration(WidgetTester tester) {
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(ViroRoleBadge),
            matching: find.byType(Container),
          )
          .first,
    );
    return container.decoration! as BoxDecoration;
  }

  Future<void> pumpBadge(WidgetTester tester, ViroRole role) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(body: Center(child: ViroRoleBadge(role: role))),
      ),
    );
  }

  testWidgets('badge doux : fond teinté, ni dégradé ni ombre', (tester) async {
    await pumpBadge(tester, ViroRole.coach);

    expect(find.text(AppCopy.common.roleCoach), findsOneWidget);
    final decoration = badgeDecoration(tester);
    expect(decoration.gradient, isNull);
    expect(decoration.boxShadow, isNull);
    expect(decoration.border, isNull);
    expect(decoration.color, isNot(ViroColors.roleCoach));
  });

  testWidgets('badge Membre : gris neutre teinté, sans liseré', (tester) async {
    await pumpBadge(tester, ViroRole.member);

    expect(find.text(AppCopy.common.roleMember), findsOneWidget);
    expect(badgeDecoration(tester).border, isNull);
    expect(RoleBadgeVisual.forRole(ViroRole.member).color, ViroColors.roleMember);
  });

  testWidgets('badge Sparring : gris argent avec liseré', (tester) async {
    await pumpBadge(tester, ViroRole.sparring);

    expect(find.text(AppCopy.common.roleSparring), findsOneWidget);
    expect(badgeDecoration(tester).border, isNotNull);
    final style = RoleBadgeVisual.forRole(ViroRole.sparring);
    expect(style.color, ViroColors.roleSparring);
    expect(style.outlined, isTrue);
  });

  testWidgets('icône seule : libellé du rôle pour les lecteurs d’écran',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: const Scaffold(
          body: Center(
            child: ViroRoleBadge(role: ViroRole.admin, iconOnly: true),
          ),
        ),
      ),
    );

    expect(find.text(AppCopy.common.roleAdmin), findsNothing);
    expect(find.bySemanticsLabel(AppCopy.common.roleAdmin), findsOneWidget);
  });
}
