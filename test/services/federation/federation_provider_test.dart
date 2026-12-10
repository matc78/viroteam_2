import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';

void main() {
  group('FederationProvider.forSport', () {
    test('handball -> ffhb', () {
      expect(FederationProvider.forSport('Handball'), FederationProvider.ffhb);
    });

    test('volley et beach-volley -> ffvb', () {
      expect(
        FederationProvider.forSport('Volleyball'),
        FederationProvider.ffvb,
      );
      expect(
        FederationProvider.forSport('Beach volley'),
        FederationProvider.ffvb,
      );
    });

    test('tolère casse, accents et tirets', () {
      expect(FederationProvider.forSport('Hand-ball'), FederationProvider.ffhb);
      expect(FederationProvider.forSport('HANDBALL'), FederationProvider.ffhb);
      expect(
        FederationProvider.forSport('Volley-ball'),
        FederationProvider.ffvb,
      );
    });

    test('rugby -> ffr', () {
      expect(FederationProvider.forSport('Rugby'), FederationProvider.ffr);
      expect(FederationProvider.forSport('rugby à XV'), FederationProvider.ffr);
    });

    test('autre sport ou null -> null', () {
      expect(FederationProvider.forSport('Football'), isNull);
      expect(FederationProvider.forSport(null), isNull);
    });
  });

  test('fromId lit l’identifiant stocké', () {
    expect(FederationProvider.fromId('ffvb'), FederationProvider.ffvb);
    expect(FederationProvider.fromId('ffhb'), FederationProvider.ffhb);
    expect(FederationProvider.fromId('ffr'), FederationProvider.ffr);
    expect(FederationProvider.fromId('autre'), isNull);
    expect(FederationProvider.fromId(null), isNull);
  });

  test('libellés et capacités', () {
    expect(FederationProvider.ffvb.label, 'FFVB');
    expect(FederationProvider.ffhb.label, 'FFHandball');
    expect(FederationProvider.ffr.label, 'FFR');
    expect(FederationProvider.ffvb.hasSets, isTrue);
    expect(FederationProvider.ffhb.hasSets, isFalse);
    expect(FederationProvider.ffr.hasSets, isFalse);
    expect(FederationProvider.ffhb.allowsDraws, isTrue);
    expect(FederationProvider.ffr.allowsDraws, isTrue);
    expect(FederationProvider.ffvb.allowsDraws, isFalse);
    expect(FederationProvider.ffr.hasBonusPoints, isTrue);
    expect(FederationProvider.ffhb.hasBonusPoints, isFalse);
    expect(FederationProvider.ffvb.hasBonusPoints, isFalse);
    expect(FederationProvider.ffr.providesVenues, isFalse);
    expect(FederationProvider.ffhb.providesVenues, isTrue);
    expect(FederationProvider.ffvb.providesVenues, isTrue);
  });

  group('looksLikePoolLink', () {
    const hand =
        'https://www.ffhandball.fr/competitions/saison-2026-2027-22/regional/'
        'regionale-2-masculine-32418/poule-190525/';
    const volley =
        'https://www.ffvbbeach.org/ffvbapp/resu/vbspo_calendrier.php'
        '?saison=2025/2026&codent=ABC';
    const regionale =
        'https://monclubhouse.ffr.fr/regionales/occitanie/'
        'occitanie-regionale-2-championnat-territorial/qualification-50089/72886';
    const nationale =
        'https://monclubhouse.ffr.fr/nationales/federale-1/'
        'qualification-50112/72959';
    const elite1f =
        'https://monclubhouse.ffr.fr/nationales/elite-1-feminine/'
        'qualification-50150';

    test('lien FFHB : slug de compétition aligné sur le serveur', () {
      expect(
        FederationProvider.ffhb.looksLikePoolLink(
          'https://www.ffhandball.fr/competitions/saison-2026-2027-22/regional/'
          'Regionale_2-32418/poule-190525/',
        ),
        isFalse,
      );
    });

    test('lien de poule FFHB', () {
      expect(FederationProvider.ffhb.looksLikePoolLink(hand), isTrue);
      expect(
        FederationProvider.ffhb.looksLikePoolLink(
          hand.substring(0, hand.length - 1),
        ),
        isTrue,
      );
      expect(
        FederationProvider.ffhb.looksLikePoolLink('${hand}journee-3/'),
        isTrue,
      );
      expect(
        FederationProvider.ffhb.looksLikePoolLink('${hand}classements/'),
        isTrue,
      );
      expect(FederationProvider.ffhb.looksLikePoolLink(volley), isFalse);
      expect(
        FederationProvider.ffhb.looksLikePoolLink('https://ffhandball.fr/'),
        isFalse,
      );
    });

    test('lien de poule FFVB', () {
      expect(FederationProvider.ffvb.looksLikePoolLink(volley), isTrue);
      expect(FederationProvider.ffvb.looksLikePoolLink(hand), isFalse);
    });

    test('lien de poule FFR', () {
      expect(FederationProvider.ffr.looksLikePoolLink(regionale), isTrue);
      expect(
        FederationProvider.ffr.looksLikePoolLink('$regionale/classements'),
        isTrue,
      );
      expect(FederationProvider.ffr.looksLikePoolLink(nationale), isTrue);
      expect(FederationProvider.ffr.looksLikePoolLink(elite1f), isTrue);
      expect(
        FederationProvider.ffr.looksLikePoolLink('$elite1f/classements'),
        isTrue,
      );
      expect(
        FederationProvider.ffr.looksLikePoolLink(
          'https://monclubhouse.ffr.fr/regionales/occitanie/'
          'occitanie-regionale-2-championnat-territorial/match/1578072',
        ),
        isFalse,
      );
      expect(FederationProvider.ffr.looksLikePoolLink(hand), isFalse);
    });
  });

  test('textes de liaison hand : FFHandball, jamais FFVB', () {
    final copy = AppCopy.standings;
    const p = FederationProvider.ffhb;
    final texts = [
      copy.linkAction(p),
      copy.federationBadge(p),
      copy.sheetTitle(p),
      copy.sheetHelper(p),
      copy.exampleImageLabel(p),
      copy.urlHint(p),
      copy.convocationStepHelper(p),
      copy.invalidLink(p),
      copy.siteUnavailable(p),
      copy.linkedSummary(p, 'Poule A'),
      copy.refreshing(p),
      copy.unlinkTitle(p),
      copy.unlinked(p),
      copy.unlinkedWithMatches(p, 2),
      copy.updatedAt(DateTime(2026, 1, 1), DateTime(2026, 1, 2), p),
      copy.federationEditHint(p),
    ].join('\n');
    expect(texts, contains('FFHandball'));
    expect(texts, isNot(contains('FFVB')));
    expect(copy.linkAction(p), 'Lier le calendrier FFHandball');
    expect(
      copy.urlHint(p),
      startsWith('https://www.ffhandball.fr/competitions/'),
    );
  });
}
