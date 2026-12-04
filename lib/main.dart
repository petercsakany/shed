import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game.dart';
import 'results_overlay.dart';
import 'table_widgets.dart';

void main() => runApp(const ShedApp());

class ShedApp extends StatelessWidget {
  const ShedApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Shed',
    theme: ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: mint,
        brightness: Brightness.dark,
      ).copyWith(primary: mint, surface: panel, onPrimary: ink),
      scaffoldBackgroundColor: ink,
      useMaterial3: true,
    ),
    home: const TableScreen(),
  );
}

class TableScreen extends StatefulWidget {
  const TableScreen({super.key});

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  ShedGame? game;
  int opponents = 2;
  int round = 0;
  final selected = <PlayingCard>{};

  /// How many times each player has been the Shed this session.
  final sheds = <String, int>{};
  ShedGame? scored;
  Timer? timer;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void start() {
    timer?.cancel();
    setState(() {
      selected.clear();
      round++;
      game = ShedGame(opponents + 1);
    });
  }

  void leave() {
    timer?.cancel();
    setState(() {
      game = null;
      round = 0;
      sheds.clear();
      selected.clear();
    });
  }

  void action(VoidCallback move) {
    setState(() {
      move();
      selected.clear();
      score();
    });
    scheduleAi();
  }

  /// Records the loser once per game for the session tally.
  void score() {
    final match = game;
    final loser = match?.loser;
    if (match == null || loser == null || scored == match) return;
    scored = match;
    sheds[loser.name] = (sheds[loser.name] ?? 0) + 1;
  }

  /// Moves a hand card onto the table as a face-up pick. With three already
  /// picked, the newest pick is swapped out.
  void pickFaceUp(PlayingCard card) => setState(() {
    if (selected.length == 3) selected.remove(selected.last);
    selected.add(card);
  });

  void toggle(PlayingCard card) => setState(() {
    if (selected.remove(card)) return;
    if (selected.isNotEmpty && selected.first.rank != card.rank) {
      selected.clear();
    }
    selected.add(card);
  });

  void scheduleAi() {
    timer?.cancel();
    final match = game;
    if (match == null || match.turn == 0 || match.loser != null) return;
    // Once you're out there's nothing to decide, so the table plays faster.
    final delay = match.players.first.out ? 500 : 1050;
    timer = Timer(Duration(milliseconds: delay), () {
      if (!mounted || game != match) return;
      setState(() {
        match.playAi();
        score();
      });
      scheduleAi();
    });
  }

  void rules() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('How to play'),
      content: const SingleChildScrollView(
        child: Text(
          'You get 3 face-down cards and 6 in hand. Pick 3 of the 6 to place '
          'face up on top of your face-down cards.\n\n'
          'Play one or more cards of the same rank. Match or beat the top card. '
          'After a 5, play strictly lower.\n\n'
          '2 resets the pile and can be played anytime. 10 can also be played anytime '
          'and burns the pile. Four consecutive cards of one rank burn it too. '
          'Burn the pile and play again if you still have cards.\n\n'
          'Draw back up to three while the stock lasts. You may take the pile '
          'instead of playing, and you must if you have no legal play. After your hand, play your face-up cards, then flip your '
          'face-down cards one at a time. If a flip fails, take the pile including '
          'the flipped card. The last player with cards loses.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final match = game;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header(match),
                  const SizedBox(height: 6),
                  Expanded(
                    child: match == null
                        ? ListView(children: lobby())
                        : DecoratedBox(
                            decoration: felt,
                            child: LayoutBuilder(
                              builder: (context, box) => table(match, box),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget header(ShedGame? match) {
    final wide = MediaQuery.sizeOf(context).width >= 560;
    final roundLabel = 'ROUND ${round.toString().padLeft(2, '0')}';
    const iconColor = Color(0xffc4cece);
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          const Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'SHED',
                style: TextStyle(
                  color: gold,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 5,
                ),
              ),
            ),
          ),
          if (match != null)
            Text(
              wide ? 'SINGLE PLAYER  /  $roundLabel' : roundLabel,
              style: const TextStyle(
                color: Color(0xff829698),
                fontSize: 11,
                letterSpacing: 2,
              ),
            ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Rules',
                  onPressed: rules,
                  color: iconColor,
                  icon: const Icon(Icons.help_outline_rounded),
                ),
                if (match != null)
                  IconButton(
                    tooltip: 'Leave table',
                    onPressed: leave,
                    color: iconColor,
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> lobby() => [
    Container(
      padding: EdgeInsets.symmetric(
        horizontal: 22,
        vertical: MediaQuery.sizeOf(context).width >= 740 ? 18 : 42,
      ),
      decoration: felt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Wrap(
            spacing: 10,
            children: [
              CardTile(card: PlayingCard(2, Suit.spades)),
              CardTile(card: PlayingCard(5, Suit.hearts)),
              CardTile(card: PlayingCard(10, Suit.clubs)),
            ],
          ),
          const SizedBox(height: 26),
          Text(
            'Empty your hand.\nOutlast the table.',
            style: Theme.of(context).textTheme.displaySmall
                ?.copyWith(fontWeight: FontWeight.w800, height: 1.04),
          ),
          const SizedBox(height: 12),
          const Text(
            'A solo card game against AI opponents.',
            style: TextStyle(color: muted),
          ),
        ],
      ),
    ),
    const SizedBox(height: 28),
    const Text('AI opponents', style: TextStyle(fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    Wrap(
      spacing: 10,
      children: [
        for (var n = 1; n <= 3; n++)
          ChoiceChip(
            label: Text('$n'),
            selected: opponents == n,
            onSelected: (_) => setState(() => opponents = n),
          ),
      ],
    ),
    const SizedBox(height: 20),
    Align(
      alignment: Alignment.centerLeft,
      child: goldButton('Deal cards', start),
    ),
  ];

  String requirement(ShedGame match) {
    final top = match.pile.lastOrNull;
    if (top == null || top.rank == 2) return 'Play any card';
    if (top.rank == 5) return 'Play below 5, or a 2 or 10';
    final article = top.label == '8' || top.label == 'A' ? 'an' : 'a';
    return 'Play $article ${top.label} or higher';
  }

  Widget table(ShedGame match, BoxConstraints box) {
    final human = match.players.first;
    final loser = match.loser;
    final choosing = match.choosing;
    final humanTurn = match.turn == 0 && loser == null && !choosing;
    final stage = human.stage;
    // Taking the pile is always allowed on your turn; it's forced only when
    // nothing in your active cards can be played.
    final canPickup =
        humanTurn && stage != Stage.blind && match.pile.isNotEmpty;
    final mustPickup = humanTurn && match.mustPickup;
    final wide = box.maxWidth >= 600;
    final s =
        (wide
                ? math.min(box.maxHeight / 420, box.maxWidth / 740)
                : math.min(box.maxWidth / 370, box.maxHeight / 620))
            .clamp(.62, 1.3)
            .toDouble();
    final cw = 55 * s;

    final (title, hint, live) = choosing
        ? ('Set your table', 'Pick 3 cards to place face up', true)
        : loser != null
        ? loser == human
              ? ('You’re the Shed', 'Last one holding cards', false)
              : ('You survived!', '${loser.name} is left holding cards', true)
        : human.out
        ? ('You’re out!', 'The table plays on', false)
        : !humanTurn
        ? ('${match.current.name}’s turn', 'Waiting for their move', false)
        : stage == Stage.blind
        ? ('Your turn', 'Flip a face-down card', true)
        : mustPickup
        ? ('Your turn', 'No play: pick up the pile', true)
        : ('Your turn', requirement(match), true);
    final status = StatusBox(
      title: title,
      hint: hint,
      message: choosing
          ? '${selected.length} of 3 chosen. 2s, 10s and high cards are safest.'
          : match.message,
      live: live,
      messageLabel: choosing ? 'TIP' : 'LAST MOVE',
      wide: wide,
    );

    final seats = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, player) in match.players.skip(1).indexed)
          Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : (wide ? 48 : 10)),
            child: OpponentSeat(
              player: player,
              active: match.current == player && loser == null,
              cardWidth: cw * (wide ? .78 : .66),
              compact: !wide,
            ),
          ),
      ],
    );

    final piles = CenterPiles(
      stock: match.stock.length,
      pile: match.pile,
      burned: match.burned.length,
      cardWidth: cw,
    );

    final myTable = TableStack(
      open: choosing ? selected.toList() : human.open,
      blind: human.blind,
      cardWidth: cw,
      chosen: choosing ? const <PlayingCard>{} : selected,
      onOpen: choosing
          ? (card) => setState(() => selected.remove(card))
          : humanTurn && stage == Stage.open
          ? toggle
          : null,
      onBlind: humanTurn && stage == Stage.blind
          ? (card) => action(() => match.play([card]))
          : null,
      playable: humanTurn && stage == Stage.open ? match.accepts : null,
    );
    final flipping = humanTurn && stage == Stage.blind;
    final tableLabel = Text(
      choosing
          ? (wide ? 'FACE-UP\nPICKS' : 'FACE-UP PICKS · TAP TO RETURN')
          : flipping
          ? (wide ? 'TAP TO\nFLIP' : 'TAP A CARD TO FLIP')
          : (wide ? 'TABLE\nCARDS' : 'TABLE CARDS'),
      textAlign: wide ? TextAlign.right : TextAlign.center,
      style: flipping || choosing
          ? captionStyle.copyWith(color: mint)
          : captionStyle,
    );

    final buttons = choosing
        ? [
            goldButton(
              selected.length == 3
                  ? 'CONFIRM'
                  : 'PICK ${3 - selected.length} MORE',
              selected.length == 3
                  ? () => action(() => match.chooseOpen(selected.toList()))
                  : null,
            ),
            quietButton(
              'Auto pick',
              () => setState(() {
                selected
                  ..clear()
                  ..addAll(match.suggestOpen(human));
              }),
            ),
          ]
        : mustPickup
        // Nothing playable: picking up becomes the main action.
        ? [
            goldButton('PICK UP PILE', () => action(match.pickup)),
            quietButton('Play cards', null),
          ]
        : [
            goldButton(
              selected.isEmpty
                  ? 'PLAY CARDS'
                  : 'PLAY ${selected.length} CARD${selected.length == 1 ? '' : 'S'}',
              humanTurn && selected.isNotEmpty
                  ? () => action(() => match.play(selected.toList()))
                  : null,
            ),
            quietButton(
              'Pick up pile',
              canPickup ? () => action(match.pickup) : null,
            ),
          ];

    final hand = choosing
        ? human.hand.where((card) => !selected.contains(card)).toList()
        : human.hand;
    final panelHeight = (wide ? 50 : 42) * s.clamp(.85, 1.2);
    final reserveLeft = wide ? 140.0 : 6.0;
    final reserveRight = wide && hand.length <= 10 ? 140.0 : 6.0;
    final handPanel = SizedBox(
      height: HandFan.heightFor(cw) + 6,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: panelHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [panel, panelDeep],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withValues(alpha: .05)),
              ),
            ),
          ),
          if (wide)
            Positioned(
              left: 16,
              bottom: 0,
              height: panelHeight,
              child: PlayerBadge(
                detail: human.out
                    ? 'Finished'
                    : '${hand.length} card${hand.length == 1 ? '' : 's'}',
                live: humanTurn,
              ),
            ),
          Positioned(
            left: reserveLeft,
            right: reserveRight,
            top: 0,
            bottom: 2,
            child: hand.isEmpty
                ? Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      height: panelHeight,
                      child: Center(
                        child: Text(
                          human.out
                              ? 'You’re out of cards'
                              : 'Hand empty: play your table cards',
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ),
                    ),
                  )
                : HandFan(
                    cards: hand,
                    cardWidth: cw,
                    chosen: choosing ? const <PlayingCard>{} : selected,
                    onTap: choosing
                        ? pickFaceUp
                        : humanTurn && stage == Stage.hand
                        ? toggle
                        : null,
                    playable: humanTurn && stage == Stage.hand
                        ? match.accepts
                        : null,
                  ),
          ),
        ],
      ),
    );

    Widget fit(Widget child) => FittedBox(fit: BoxFit.scaleDown, child: child);

    final rim = Positioned.fill(
      child: IgnorePointer(
        child: Container(
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(wide ? 80 : 36),
            border: Border.all(
              color: const Color(0xff839486).withValues(alpha: .19),
            ),
          ),
        ),
      ),
    );

    final content = wide
        ? Padding(
            padding: EdgeInsets.fromLTRB(18 * s, 12 * s, 18 * s, 12 * s),
            child: Column(
              children: [
                Expanded(flex: 32, child: fit(seats)),
                SizedBox(height: 6 * s),
                Expanded(
                  flex: 29,
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: fit(status),
                        ),
                      ),
                      fit(piles),
                      const Expanded(child: SizedBox()),
                    ],
                  ),
                ),
                Expanded(
                  flex: 25,
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: tableLabel,
                        ),
                      ),
                      SizedBox(width: 18 * s),
                      fit(myTable),
                      SizedBox(width: 18 * s),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: fit(
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 9,
                              children: buttons,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 4 * s),
                handPanel,
              ],
            ),
          )
        : Padding(
            padding: EdgeInsets.fromLTRB(10, 12 * s, 10, 10),
            child: Column(
              children: [
                Expanded(flex: 27, child: fit(seats)),
                SizedBox(height: 8 * s),
                status,
                Expanded(flex: 30, child: fit(piles)),
                Expanded(
                  flex: 24,
                  child: fit(
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        tableLabel,
                        SizedBox(height: 8 * s),
                        myTable,
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 8 * s),
                Row(
                  spacing: 10,
                  children: [
                    for (final button in buttons.reversed)
                      Expanded(child: button),
                  ],
                ),
                SizedBox(height: 10 * s),
                handPanel,
              ],
            ),
          );

    return Stack(
      children: [
        rim,
        content,
        if (loser != null)
          Positioned.fill(
            child: ResultsOverlay(
              key: ObjectKey(match),
              match: match,
              round: round,
              sheds: sheds,
              onPlayAgain: start,
              onNewSetup: leave,
            ),
          ),
      ],
    );
  }
}
