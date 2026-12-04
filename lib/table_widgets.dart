import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game.dart';

// Palette, taken from the table mockup.
const ink = Color(0xff10181b);
const panel = Color(0xff202b30);
const panelDeep = Color(0xff11191e);
const muted = Color(0xffaabdb6);
const caption = Color(0xff9bb0a8);
const mint = Color(0xff9ce0b1);
const gold = Color(0xffd9bc83);
const brass = Color(0xffc6ac76);
const highlight = Color(0xffd0b170);
const cardFace = Color(0xfff3efe3);
const redInk = Color(0xffb43e48);
const blackInk = Color(0xff253136);

const captionStyle = TextStyle(
  color: caption,
  fontSize: 10,
  letterSpacing: 1.2,
  fontWeight: FontWeight.w600,
  height: 1.4,
);

final felt = BoxDecoration(
  gradient: const RadialGradient(
    colors: [Color(0xff284943), Color(0xff101e20)],
    radius: .9,
  ),
  borderRadius: BorderRadius.circular(13),
  border: Border.all(color: const Color(0xff52605a)),
);

Widget goldButton(String text, VoidCallback? onPressed) => FilledButton(
  onPressed: onPressed,
  style: FilledButton.styleFrom(
    backgroundColor: brass,
    foregroundColor: const Color(0xff202820),
    disabledBackgroundColor: brass.withValues(alpha: .22),
    disabledForegroundColor: const Color(0x99c1d0ca),
    minimumSize: const Size(132, 38),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
    textStyle: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w800,
      letterSpacing: .8,
    ),
  ),
  child: Text(text, maxLines: 1),
);

Widget quietButton(String text, VoidCallback? onPressed) => OutlinedButton(
  onPressed: onPressed,
  style: OutlinedButton.styleFrom(
    backgroundColor: const Color(0xff172b28),
    foregroundColor: const Color(0xffc1d0ca),
    disabledForegroundColor: const Color(0x66c1d0ca),
    side: BorderSide(
      color: const Color(0xff748980)
          .withValues(alpha: onPressed == null ? .35 : 1),
    ),
    minimumSize: const Size(132, 36),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
  ),
  child: Text(text, maxLines: 1),
);

/// A single playing card, face up or face down. Height is 1.4 × [width].
class CardTile extends StatelessWidget {
  const CardTile({
    super.key,
    this.card,
    this.hidden = false,
    this.chosen = false,
    this.dimmed = false,
    this.onTap,
    this.semanticLabel,
    this.width = 55,
  });

  final PlayingCard? card;
  final bool hidden;
  final bool chosen;
  final bool dimmed;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final double width;

  @override
  Widget build(BuildContext context) {
    final k = width / 55;
    final face = card != null && !hidden;
    final radius = BorderRadius.circular(6 * k.clamp(.7, 1.2));
    final color = card?.suit.red == true ? redInk : blackInk;
    final body = face
        ? ExcludeSemantics(
            child: Stack(
              children: [
                Positioned(
                  left: 6 * k,
                  top: 3 * k,
                  child: Text(
                    card!.label,
                    style: TextStyle(
                      color: color,
                      fontSize: 15 * k,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                ),
                Align(
                  alignment: const Alignment(0, .32),
                  child: Text(
                    card!.suit.symbol,
                    style: TextStyle(color: color, fontSize: 31 * k, height: 1),
                  ),
                ),
                if (dimmed)
                  Positioned.fill(
                    child: ColoredBox(
                      color: const Color(0xff10181b).withValues(alpha: .32),
                    ),
                  ),
              ],
            ),
          )
        : Padding(
            padding: EdgeInsets.all(4 * k),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3 * k),
              child: const CustomPaint(
                painter: _CardBack(),
                size: Size.infinite,
              ),
            ),
          );
    final tile = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: width,
      height: width * 1.4,
      decoration: BoxDecoration(
        color: face ? cardFace : const Color(0xff101819),
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .35),
            offset: Offset(1, 3 * k),
            blurRadius: 3 * k,
          ),
          if (chosen)
            BoxShadow(color: highlight.withValues(alpha: .45), blurRadius: 12),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: chosen
              ? highlight
              : face
              ? const Color(0xffc6bcaa)
              : const Color(0xff778c8a),
          width: chosen ? 2.5 : .8,
        ),
      ),
      child: ClipRRect(borderRadius: radius, child: body),
    );
    return Semantics(
      label:
          semanticLabel ??
          (face ? '${card!.label} of ${card!.suit.name}' : 'Face-down card'),
      button: onTap != null,
      selected: onTap == null ? null : chosen,
      onTap: onTap,
      child: MouseRegion(
        cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          excludeFromSemantics: true,
          child: tile,
        ),
      ),
    );
  }
}

class _CardBack extends CustomPainter {
  const _CardBack();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..color = const Color(0xff263e49));
    final line = Paint()
      ..color = const Color(0xff69818b)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .55;
    for (double y = 0; y < size.height; y += 9) {
      for (double x = 0; x < size.width; x += 9) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y + 4.5)
            ..lineTo(x + 4.5, y)
            ..lineTo(x + 9, y + 4.5)
            ..lineTo(x + 4.5, y + 9)
            ..close(),
          line,
        );
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds.deflate(.4), const Radius.circular(3)),
      line
        ..color = const Color(0xffab9467)
        ..strokeWidth = .8,
    );
  }

  @override
  bool shouldRepaint(_CardBack oldDelegate) => false;
}

/// A rounded box with a dashed outline, used for pile slots.
class DashedSlot extends StatelessWidget {
  const DashedSlot({
    super.key,
    required this.width,
    required this.height,
    this.radius = 8,
    this.fill,
    this.color = const Color(0x5994a69a),
    this.child,
  });

  final double width;
  final double height;
  final double radius;
  final Color? fill;
  final Color color;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedPainter(radius, color),
    child: Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: child,
    ),
  );
}

class _DashedPainter extends CustomPainter {
  const _DashedPainter(this.radius, this.color);
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.5),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 8) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 4, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) =>
      old.radius != radius || old.color != color;
}

/// The three centre piles: draw stock, play pile and burned cards.
class CenterPiles extends StatelessWidget {
  const CenterPiles({
    super.key,
    required this.stock,
    required this.pile,
    required this.burned,
    required this.cardWidth,
  });

  final int stock;
  final List<PlayingCard> pile;
  final int burned;
  final double cardWidth;

  static double _tilt(int index, bool top) =>
      (top ? (((index * 7) % 5) - 2) * .8 : ((index * 37) % 27) - 13) *
      math.pi /
      180;

  @override
  Widget build(BuildContext context) {
    final w = cardWidth;
    final h = w * 1.4;
    final area = h * 1.3;
    final gap = w * .52;

    Widget column(Widget slot, String text) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: area,
          child: Center(child: slot),
        ),
        SizedBox(height: w * .14),
        Text(text, style: captionStyle),
      ],
    );

    final layers = stock > 12
        ? 3
        : stock > 4
        ? 2
        : stock > 0
        ? 1
        : 0;
    final draw = layers == 0
        ? DashedSlot(width: w, height: h, radius: 6)
        : SizedBox(
            width: w + 4,
            height: h + 5,
            child: Stack(
              children: [
                for (var i = layers - 1; i >= 0; i--)
                  Positioned(
                    left: 4 - i * 2,
                    top: i * 2.5,
                    child: CardTile(
                      hidden: true,
                      width: w,
                      semanticLabel: i == 0 ? 'Draw pile' : '',
                    ),
                  ),
              ],
            ),
          );

    final start = math.max(0, pile.length - 4);
    final play = DashedSlot(
      width: w * 1.75,
      height: area,
      radius: 12,
      fill: const Color(0xff112724).withValues(alpha: .45),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          for (var i = start; i < pile.length; i++)
            KeyedSubtree(
              key: ObjectKey(pile[i]),
              child: i == pile.length - 1
                  ? TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutBack,
                      builder: (context, t, child) => Opacity(
                        opacity: t.clamp(0, 1),
                        child: Transform.scale(
                          scale: 1.25 - .25 * t,
                          child: child,
                        ),
                      ),
                      child: Transform.rotate(
                        angle: _tilt(i, true),
                        child: CardTile(card: pile[i], width: w),
                      ),
                    )
                  : Transform.rotate(
                      angle: _tilt(i, false),
                      child: ExcludeSemantics(
                        child: CardTile(card: pile[i], width: w),
                      ),
                    ),
            ),
        ],
      ),
    );

    final burn = DashedSlot(
      width: w * .82,
      height: h * .77,
      radius: 6,
      color: const Color(0x4da8b5a9),
      child: Icon(
        Icons.local_fire_department_outlined,
        size: 22 * (w / 55),
        color: burned > 0 ? const Color(0xffd9a26a) : const Color(0xff9baea6),
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        column(draw, 'DRAW · $stock'),
        SizedBox(width: gap),
        column(play, 'PLAY PILE · ${pile.length}'),
        SizedBox(width: gap),
        column(burn, burned > 0 ? 'BURNED · $burned' : 'BURNED'),
      ],
    );
  }
}

/// Face-up cards resting on top of face-down cards, as dealt on the table.
class TableStack extends StatelessWidget {
  const TableStack({
    super.key,
    required this.open,
    required this.blind,
    required this.cardWidth,
    this.chosen = const {},
    this.onOpen,
    this.onBlind,
    this.playable,
  });

  final List<PlayingCard> open;
  final List<PlayingCard> blind;
  final double cardWidth;
  final Set<PlayingCard> chosen;
  final ValueChanged<PlayingCard>? onOpen;
  final ValueChanged<PlayingCard>? onBlind;
  final bool Function(PlayingCard)? playable;

  @override
  Widget build(BuildContext context) {
    final w = cardWidth;
    final h = w * 1.4;
    final drop = w * .12;
    final slots = math.max(open.length, blind.length);
    if (slots == 0) {
      return DashedSlot(
        width: w * 3 + w * .44,
        height: h,
        child: const Text('No table cards', style: captionStyle),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: w * .22,
      children: [
        for (var i = 0; i < slots; i++)
          SizedBox(
            width: w,
            height: h + drop,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (i < blind.length)
                  Positioned(
                    top: drop,
                    child: CardTile(
                      key: ObjectKey(blind[i]),
                      hidden: true,
                      width: w,
                      semanticLabel: 'Face-down card ${i + 1}',
                      onTap: onBlind == null ? null : () => onBlind!(blind[i]),
                    ),
                  ),
                if (i < open.length)
                  AnimatedPositioned(
                    key: ObjectKey(open[i]),
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    top: chosen.contains(open[i]) ? -w * .25 : 0,
                    child: CardTile(
                      card: open[i],
                      width: w,
                      chosen: chosen.contains(open[i]),
                      dimmed: playable != null && !playable!(open[i]),
                      onTap:
                          onOpen == null ||
                              (playable != null && !playable!(open[i]))
                          ? null
                          : () => onOpen!(open[i]),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// An AI opponent in its own panel: avatar, name and hand-size badge on top,
/// table cards below. The panel outline turns mint on their turn.
class OpponentSeat extends StatelessWidget {
  const OpponentSeat({
    super.key,
    required this.player,
    required this.active,
    required this.cardWidth,
    this.compact = false,
  });

  final Player player;
  final bool active;
  final double cardWidth;

  /// Narrow screens: no avatar and tighter spacing, so the header is no
  /// wider than the cards and the panel isn't shrunk to fit.
  final bool compact;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    padding: EdgeInsets.all(compact ? 10 : 14),
    decoration: BoxDecoration(
      color: const Color(0xf00f1a1c),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: active
            ? mint.withValues(alpha: .75)
            : Colors.white.withValues(alpha: .14),
        width: active ? 1.6 : 1,
      ),
      boxShadow: active
          ? [BoxShadow(color: mint.withValues(alpha: .22), blurRadius: 18)]
          : null,
    ),
    // IntrinsicWidth lets the header and the card row share one width, so
    // the badge sits flush right above the last card.
    child: IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (!compact) ...[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xff273338),
                    border: Border.all(
                      color: active ? mint : const Color(0xffb39f74),
                      width: 1.6,
                    ),
                  ),
                  child: const Icon(
                    Icons.smart_toy_outlined,
                    size: 23,
                    color: Color(0xffd4dcd8),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Text(
                player.name,
                style: TextStyle(
                  color: active ? mint : const Color(0xfff4f1e6),
                  fontSize: compact ? 18 : 22,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              SizedBox(width: compact ? 8 : 18),
              const Spacer(),
              HandCount(count: player.hand.length),
            ],
          ),
          SizedBox(height: cardWidth * .3),
          Center(
            child: TableStack(
              open: player.open,
              blind: player.blind,
              cardWidth: cardWidth,
            ),
          ),
        ],
      ),
    ),
  );
}

/// The human player's hand, fanned like held cards.
class HandFan extends StatelessWidget {
  const HandFan({
    super.key,
    required this.cards,
    required this.cardWidth,
    this.chosen = const {},
    this.onTap,
    this.playable,
  });

  final List<PlayingCard> cards;
  final double cardWidth;
  final Set<PlayingCard> chosen;
  final ValueChanged<PlayingCard>? onTap;
  final bool Function(PlayingCard)? playable;

  static double heightFor(double cardWidth) => cardWidth * (1.4 + .32 + .12);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = cardWidth;
      final n = cards.length;
      final raise = w * .32;
      final step = n < 2
          ? 0.0
          : math.max(0.0, math.min(w * .86, (box.maxWidth - w) / (n - 1)));
      final start = (box.maxWidth - (w + step * (n - 1))) / 2;
      final spread = n < 2 ? 0.0 : math.min(7.0, 1.6 * (n - 1)) * math.pi / 180;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (i, card) in cards.indexed)
            () {
              final t = n < 2 ? 0.0 : i / (n - 1) * 2 - 1;
              final up = chosen.contains(card);
              final legal = playable?.call(card) ?? true;
              return AnimatedPositioned(
                key: ObjectKey(card),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: start + step * i,
                top: raise + t * t * w * .12 - (up ? raise : 0),
                child: Transform.rotate(
                  angle: t * spread,
                  child: CardTile(
                    card: card,
                    width: w,
                    chosen: up,
                    dimmed: playable != null && !legal,
                    onTap: onTap == null || !legal ? null : () => onTap!(card),
                  ),
                ),
              );
            }(),
        ],
      );
    },
  );
}

/// Turn indicator with the current rule hint and the last move.
class StatusBox extends StatelessWidget {
  const StatusBox({
    super.key,
    required this.title,
    required this.hint,
    required this.message,
    required this.live,
    this.wide = true,
    this.messageLabel = 'LAST MOVE',
  });

  /// Caption above [message], e.g. 'LAST MOVE' in play or 'TIP' during setup.
  final String messageLabel;

  final String title;
  final String hint;
  final String message;
  final bool live;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final dot = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: live ? const Color(0xff83d4a0) : const Color(0xff6f817c),
        boxShadow: live
            ? [
                BoxShadow(
                  color: const Color(0xff83d4a0).withValues(alpha: .6),
                  blurRadius: 6,
                ),
              ]
            : null,
      ),
    );
    final titleText = Text(
      title,
      style: TextStyle(
        color: live ? mint : Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    );
    const hintStyle = TextStyle(
      color: Color(0xffd5e3dc),
      fontSize: 13,
      fontWeight: FontWeight.w500,
    );
    // The last move gets its own labelled strip so it stands out.
    final last = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(9, 6, 9, 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .28),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            messageLabel,
            style: captionStyle.copyWith(
              color: gold,
              fontSize: 9.5,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
    return Container(
      width: wide ? 200 : double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xf0101e1c),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xff658675).withValues(alpha: .6),
        ),
      ),
      child: wide
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    dot,
                    Flexible(child: titleText),
                  ],
                ),
                const SizedBox(height: 4),
                Text(hint, style: hintStyle),
                const SizedBox(height: 8),
                last,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    dot,
                    titleText,
                    Expanded(
                      child: Text(
                        hint,
                        style: hintStyle,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                last,
              ],
            ),
    );
  }
}

/// The human player's avatar and card count in the bottom panel.
class PlayerBadge extends StatelessWidget {
  const PlayerBadge({super.key, required this.detail, required this.live});
  final String detail;
  final bool live;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xff36594d),
          border: Border.all(color: const Color(0xff85bb9c)),
          boxShadow: live
              ? [BoxShadow(color: mint.withValues(alpha: .45), blurRadius: 12)]
              : null,
        ),
        child: const Text(
          'Y',
          style: TextStyle(
            color: Color(0xffd9eee1),
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
      const SizedBox(width: 9),
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'You',
            style: TextStyle(
              color: Color(0xffe1e8e4),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          Text(
            detail,
            style: const TextStyle(color: Color(0xff92a59f), fontSize: 10),
          ),
        ],
      ),
    ],
  );
}

/// Hand size as a badge: two outlined cards and a big number. The colour warns
/// how close the player is to going out, and it pops when the count changes.
class HandCount extends StatefulWidget {
  const HandCount({super.key, required this.count});
  final int count;

  static const normal = gold;
  static const amber = Color(0xfff0a63c);
  static const red = Color(0xffef5f5f);
  static const empty = Color(0xff7d8b88);

  static Color colorFor(int count) => switch (count) {
    0 => empty,
    1 => red,
    2 => amber,
    _ => normal,
  };

  @override
  State<HandCount> createState() => _HandCountState();
}

class _HandCountState extends State<HandCount>
    with SingleTickerProviderStateMixin {
  late final pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  @override
  void didUpdateWidget(HandCount old) {
    super.didUpdateWidget(old);
    if (old.count != widget.count) pop.forward(from: 0);
  }

  @override
  void dispose() {
    pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = HandCount.colorFor(widget.count);
    return Semantics(
      label: '${widget.count} card${widget.count == 1 ? '' : 's'} in hand',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: pop,
        // A quick swell and settle: 1 → 1.2 → 1.
        builder: (context, child) => Transform.scale(
          scale: 1 + .2 * math.sin(math.pi * pop.value),
          child: child,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              color.withValues(alpha: .12),
              const Color(0xff1c2422),
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: .7), width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(size: const Size(22, 24), painter: _CardsIcon(color)),
              const SizedBox(width: 8),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: TextStyle(
                  color: color,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
                child: Text('${widget.count}'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two outlined cards, the back one tilted, like a small hand of cards.
class _CardsIcon extends CustomPainter {
  const _CardsIcon(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeJoin = StrokeJoin.round;
    final card = Size(size.width * .62, size.height * .82);
    RRect shape(Offset at) =>
        RRect.fromRectAndRadius(at & card, const Radius.circular(3));

    // Back card, tilted left and peeking out behind.
    canvas.save();
    canvas.translate(size.width * .3, size.height * .95);
    canvas.rotate(-.24);
    canvas.drawRRect(shape(Offset(-card.width * .5, -card.height)), stroke);
    canvas.restore();

    // Front card, upright; filled with the badge colour first so it hides
    // the back card's outline where they overlap.
    final front = shape(Offset(size.width - card.width - 1, 1));
    canvas.drawRRect(front, Paint()..color = const Color(0xff1c2422));
    canvas.drawRRect(front, Paint()..color = color.withValues(alpha: .12));
    canvas.drawRRect(front, stroke);
  }

  @override
  bool shouldRepaint(_CardsIcon old) => old.color != color;
}
