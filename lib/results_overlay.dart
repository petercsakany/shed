import 'package:flutter/material.dart';

import 'game.dart';
import 'table_widgets.dart';

String ordinal(int n) => switch (n) {
  1 => '1st',
  2 => '2nd',
  3 => '3rd',
  _ => '${n}th',
};

/// End-of-game panel shown over the table: outcome, standings, session tally.
class ResultsOverlay extends StatelessWidget {
  const ResultsOverlay({
    super.key,
    required this.match,
    required this.round,
    required this.sheds,
    required this.onPlayAgain,
    required this.onNewSetup,
  });

  final ShedGame match;
  final int round;
  final Map<String, int> sheds;
  final VoidCallback onPlayAgain;
  final VoidCallback onNewSetup;

  @override
  Widget build(BuildContext context) {
    final human = match.players.first;
    final loser = match.loser!;
    final order = [...match.finishOrder, loser];
    final place = order.indexOf(human) + 1;
    final lost = loser == human;
    final won = place == 1;

    final (icon, accent, headline, detail) = lost
        ? (
            Icons.sentiment_dissatisfied_rounded,
            const Color(0xffe09a8f),
            'You’re the Shed',
            'Left holding the cards this time. Shake it off and deal again.',
          )
        : won
        ? (
            Icons.emoji_events_rounded,
            gold,
            'You won!',
            'First to clear your cards. ${loser.name} is the Shed.',
          )
        : (
            Icons.verified_rounded,
            mint,
            'You’re safe!',
            'You went out ${ordinal(place)} of ${order.length}. '
                '${loser.name} is the Shed.',
          );

    final card = Container(
      width: 340,
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [panel, panelDeep],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: gold.withValues(alpha: .35)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .5),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'ROUND ${round.toString().padLeft(2, '0')}  ·  GAME OVER',
            style: captionStyle,
          ),
          const SizedBox(height: 16),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: .12),
              border: Border.all(color: accent.withValues(alpha: .6)),
            ),
            child: Icon(icon, size: 30, color: accent),
          ),
          const SizedBox(height: 12),
          Text(
            headline,
            style: TextStyle(
              color: accent,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 13, height: 1.35),
          ),
          const SizedBox(height: 18),
          for (final (i, player) in order.indexed)
            _Standing(
              place: i + 1,
              player: player,
              you: player == human,
              shed: player == loser,
            ),
          if (round > 1) ...[
            const SizedBox(height: 12),
            const Text('TIMES AS SHED THIS SESSION', style: captionStyle),
            const SizedBox(height: 6),
            Wrap(
              spacing: 14,
              alignment: WrapAlignment.center,
              children: [
                for (final player in match.players)
                  Text(
                    '${player.name} ${sheds[player.name] ?? 0}',
                    style: const TextStyle(
                      color: Color(0xffc1d0ca),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Row(
            spacing: 10,
            children: [
              Expanded(child: quietButton('New setup', onNewSetup)),
              Expanded(child: goldButton('PLAY AGAIN', onPlayAgain)),
            ],
          ),
        ],
      ),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 750),
      // Give the final card a beat on the table before the panel arrives.
      curve: const Interval(.3, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Stack(
        children: [
          Positioned.fill(
            child: AbsorbPointer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: ColoredBox(color: ink.withValues(alpha: .66 * t)),
              ),
            ),
          ),
          Center(
            child: Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, 24 * (1 - t)),
                child: child,
              ),
            ),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FittedBox(fit: BoxFit.scaleDown, child: card),
      ),
    );
  }
}

class _Standing extends StatelessWidget {
  const _Standing({
    required this.place,
    required this.player,
    required this.you,
    required this.shed,
  });

  final int place;
  final Player player;
  final bool you;
  final bool shed;

  @override
  Widget build(BuildContext context) {
    final tag = shed
        ? ('SHED', const Color(0xffe09a8f))
        : place == 1
        ? ('WINNER', gold)
        : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: you ? mint.withValues(alpha: .08) : const Color(0x14ffffff),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: you ? mint.withValues(alpha: .35) : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              shed ? '—' : ordinal(place),
              style: const TextStyle(
                color: caption,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Icon(
            you ? Icons.person_rounded : Icons.smart_toy_outlined,
            size: 16,
            color: const Color(0xffd4dcd8),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              player.name,
              style: TextStyle(
                color: you ? mint : const Color(0xffe1e6e2),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (tag != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: tag.$2.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                tag.$1,
                style: TextStyle(
                  color: tag.$2,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
