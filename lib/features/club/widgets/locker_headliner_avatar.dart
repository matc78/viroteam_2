import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_headliners.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/utils/name_initials.dart';
import 'package:viro_team_v2/features/club/widgets/locker_avatar.dart';
import 'package:viro_team_v2/features/club/widgets/locker_headliner_tie_avatar.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Tête d'affiche de la fiche club : nom court du trophée en avant, dans sa
/// couleur ([LockerTrophyDisplay.tone]), puis l'avatar rond cerclé d'un
/// anneau de cette couleur (teinte → teinte adoucie) et le prénom (ou le
/// nom d'équipe). Ex aequo en tête : mini-avatars groupés dans l'anneau
/// ([LockerHeadlinerTieAvatar]) et « n joueurs » (ou « n équipes »).
///
/// À l'arrivée ([play]) : petit rebond décalé par [order], puis un reflet
/// fait une fois le tour de l'anneau. « Réduire les animations » → fixe.
class LockerHeadlinerAvatar extends StatefulWidget {
  const LockerHeadlinerAvatar({
    super.key,
    required this.headliner,
    required this.order,
    required this.play,
    required this.onTap,
    this.teamToneColor,
  });

  final LockerHeadliner headliner;

  /// Rang dans la rangée (décale le rebond).
  final int order;
  final bool play;
  final VoidCallback onTap;

  /// Ton de catégorie de l'équipe détentrice (trophée d'équipe).
  final Color? teamToneColor;

  @override
  State<LockerHeadlinerAvatar> createState() => _LockerHeadlinerAvatarState();
}

class _LockerHeadlinerAvatarState extends State<LockerHeadlinerAvatar>
    with SingleTickerProviderStateMixin {
  late final Duration _delay = ViroMotion.headlinerStagger * widget.order;
  late final Duration _total =
      _delay + ViroMotion.headlinerPop + ViroMotion.rankShine;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _total,
  );
  late final Animation<double> _pop = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _fraction(_delay),
      _fraction(_delay + ViroMotion.headlinerPop),
      curve: ViroMotion.emphasis,
    ),
  );
  late final Animation<double> _shine = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _fraction(_delay + ViroMotion.headlinerPop),
      1,
      curve: ViroMotion.enter,
    ),
  );
  bool _started = false;

  double _fraction(Duration part) =>
      part.inMicroseconds / _total.inMicroseconds;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.play && !reduced) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final headliner = widget.headliner;
    final row = headliner.row;
    final trophy = LockerTrophyDisplay.shortTitle(headliner.key);
    final holders = headliner.holders;
    final copy = AppCopy.clubLocker;
    final name = headliner.isTie
        ? (headliner.isTeam
              ? copy.headlinerTiedTeams(holders.length)
              : copy.headlinerTiedPlayers(holders.length))
        : (headliner.isTeam ? row.name : _firstName(row.name));
    final isMe = holders.any((holder) => holder.isMe);
    const size = ViroClubShowcase.headlinerAvatar;
    const ring = ViroClubShowcase.headlinerRing;
    final accent = palette.readableAccent(palette.accent);
    // Une couleur par trophée : titre et anneau (teinte, puis reflet adouci).
    final tone = LockerTrophyDisplay.tone(headliner.key);
    final toneInk = LockerTrophyDisplay.softForeground(tone, palette);
    final ringTone = palette.readableAccent(tone);
    final ringSoft = Color.lerp(ringTone, palette.surfaceCard, 0.55)!;

    Widget avatarOf(LockerRow holder, double avatarSize) => headliner.isTeam
        ? _TeamAvatar(
            name: holder.name,
            size: avatarSize,
            tone: widget.teamToneColor ?? accent,
          )
        : LockerAvatar(
            name: holder.name,
            photoUrl: holder.photoUrl,
            isMe: holder.isMe,
            size: avatarSize,
          );

    final avatar = headliner.isTie
        ? LockerHeadlinerTieAvatar(
            holders: holders,
            size: size,
            avatarOf: avatarOf,
          )
        : avatarOf(row, size);

    final ringed = Container(
      padding: const EdgeInsets.all(ring),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(colors: [ringTone, ringSoft, ringTone]),
      ),
      child: Container(
        padding: const EdgeInsets.all(ring),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: palette.surfaceCard,
        ),
        child: avatar,
      ),
    );

    return ViroPressable(
      onTap: widget.onTap,
      floating: false,
      label: copy.headlinerSemantics(name, trophy),
      child: ExcludeSemantics(
        child: SizedBox(
          width: ViroClubShowcase.headlinerWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Libellé fixe : jamais tronqué (« … »), il rétrécit pour tenir.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  trophy,
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: theme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: toneInk,
                  ),
                ),
              ),
              const SizedBox(height: ViroSpacing.xs),
              ScaleTransition(
                scale: Tween<double>(
                  begin: ViroMotion.headlinerPopFromScale,
                  end: 1,
                ).animate(_pop),
                child: FadeTransition(
                  opacity: _pop.drive(Tween<double>(begin: 0, end: 1)),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ringed,
                      Positioned.fill(child: _Shine(progress: _shine)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: ViroSpacing.xs),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.labelSmall?.copyWith(
                  fontWeight: isMe ? FontWeight.w700 : FontWeight.w500,
                  color: isMe ? accent : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _firstName(String name) {
    final trimmed = name.trim();
    final space = trimmed.indexOf(' ');
    return space <= 0 ? trimmed : trimmed.substring(0, space);
  }
}

/// Reflet qui fait une fois le tour de l'anneau, puis s'efface.
class _Shine extends StatelessWidget {
  const _Shine({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          final t = progress.value;
          if (t <= 0 || t >= 1) return const SizedBox.shrink();
          return Opacity(
            opacity: 1 - t,
            child: Transform.rotate(
              angle: t * 2 * math.pi,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(
                    colors: [
                      context.viroPalette.surfaceCard.withValues(alpha: 0),
                      context.viroPalette.surfaceCard.withValues(alpha: 0.85),
                      context.viroPalette.surfaceCard.withValues(alpha: 0),
                    ],
                    stops: const [0.7, 0.85, 1],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Avatar d'une équipe détentrice : initiales sur le fond doux de son ton.
class _TeamAvatar extends StatelessWidget {
  const _TeamAvatar({
    required this.name,
    required this.size,
    required this.tone,
  });

  final String name;
  final double size;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: LockerTrophyDisplay.softBackground(tone, palette),
      ),
      child: Text(
        nameInitials(name),
        style: TextStyle(
          color: LockerTrophyDisplay.softForeground(tone, palette),
          fontWeight: FontWeight.w800,
          fontSize: size * 0.32,
        ),
      ),
    );
  }
}
