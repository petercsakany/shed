import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shed/game.dart';
import 'package:shed/main.dart';
import 'package:shed/table_widgets.dart';

Future<dynamic> deal(
  WidgetTester tester,
  Size size, {
  String opponents = '3',
  bool choose = true,
}) async {
  tester.view.physicalSize = const Size(800, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const ShedApp());
  await tester.tap(find.widgetWithText(ChoiceChip, opponents));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Deal cards'));
  tester.view.physicalSize = size;
  await tester.pumpAndSettle();
  final dynamic state = tester.state(find.byType(TableScreen));
  if (choose) {
    final match = state.game as ShedGame;
    state.action(
      () => match.chooseOpen(match.suggestOpen(match.players.first)),
    );
    await tester.pumpAndSettle();
  }
  return state;
}

Finder cardTile(PlayingCard card) =>
    find.byWidgetPredicate((w) => w is CardTile && w.card == card);

void main() {
  testWidgets(
    'Wide table fits with a large hand and reveals blind cards last',
    (tester) async {
      final dynamic state = await deal(tester, const Size(800, 480));
      final match = state.game as ShedGame;
      final human = match.players.first;
      human.hand.addAll(match.stock);
      match.stock.clear();
      state.action(() {});
      await tester.pumpAndSettle();

      expect(find.text('TABLE\nCARDS'), findsOneWidget);
      expect(tester.getRect(find.text('PLAY CARDS')).bottom, lessThan(480));
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(1280, 720);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('PLAY CARDS')).bottom, lessThan(720));
      expect(tester.takeException(), isNull);

      state.action(human.hand.clear);
      await tester.pumpAndSettle();
      expect(find.text('Hand empty: play your table cards'), findsOneWidget);

      state.action(human.open.clear);
      await tester.pumpAndSettle();
      expect(find.text('TAP TO\nFLIP'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in const [Size(390, 844), Size(360, 640), Size(844, 390)]) {
    testWidgets('Table fits at ${size.width}x${size.height}', (tester) async {
      await deal(tester, size);
      expect(find.byType(OpponentSeat), findsNWidgets(3));
      expect(
        tester.getRect(find.text('PLAY CARDS')).bottom,
        lessThan(size.height),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Player picks three face-up cards before play starts', (
    tester,
  ) async {
    final dynamic state = await deal(
      tester,
      const Size(800, 600),
      opponents: '2',
      choose: false,
    );
    final match = state.game as ShedGame;
    final human = match.players.first;
    expect(match.choosing, isTrue);
    expect(human.hand, hasLength(6));
    expect(human.blind, hasLength(3));
    for (final ai in match.players.skip(1)) {
      expect(ai.open, hasLength(3));
      expect(ai.hand, hasLength(3));
    }
    expect(find.text('PICK 3 MORE'), findsOneWidget);
    expect(find.text('TIP'), findsOneWidget);
    expect(find.text('LAST MOVE'), findsNothing);

    final picks = human.hand.take(4).toList();
    for (final card in picks) {
      await tester.tap(cardTile(card).first);
      await tester.pumpAndSettle();
    }
    // A fourth pick swaps out the most recent one.
    final chosen = [picks[0], picks[1], picks[3]];
    await tester.tap(find.text('CONFIRM'));
    await tester.pumpAndSettle();

    expect(match.choosing, isFalse);
    expect(human.open.toSet(), chosen.toSet());
    expect(human.hand, hasLength(3));
    expect(find.text('PLAY CARDS'), findsOneWidget);
    expect(find.text('LAST MOVE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Results screen appears when the game ends', (tester) async {
    final dynamic state = await deal(
      tester,
      const Size(800, 600),
      opponents: '1',
    );
    final match = state.game as ShedGame;
    final human = match.players.first;
    const ace = PlayingCard(14, Suit.spades);
    state.action(() {
      human.hand
        ..clear()
        ..add(ace);
      human.open.clear();
      human.blind.clear();
      match.pile.clear();
      match.stock.clear();
    });
    await tester.pumpAndSettle();

    await tester.tap(cardTile(ace));
    await tester.pump();
    await tester.tap(find.text('PLAY 1 CARD'));
    await tester.pumpAndSettle();

    expect(match.loser, match.players[1]);
    expect(find.text('You won!'), findsOneWidget);
    expect(find.text('SHED'), findsWidgets);
    expect(state.sheds, {'Mira': 1});
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('PLAY AGAIN'));
    await tester.pumpAndSettle();
    expect(find.text('You won!'), findsNothing);
    expect((state.game as ShedGame).choosing, isTrue);
    expect(state.round, 2);
  });

  testWidgets('Selecting same-rank cards updates the play button', (
    tester,
  ) async {
    final dynamic state = await deal(
      tester,
      const Size(800, 600),
      opponents: '1',
    );
    final match = state.game as ShedGame;
    const a = PlayingCard(9, Suit.clubs);
    const b = PlayingCard(9, Suit.diamonds);
    const c = PlayingCard(4, Suit.spades);
    state.action(() {
      match.players.first.hand
        ..clear()
        ..addAll([c, a, b]);
      match.pile.clear();
      match.stock.clear();
    });
    await tester.pumpAndSettle();

    await tester.tap(cardTile(a));
    await tester.pump();
    await tester.tap(cardTile(b));
    await tester.pumpAndSettle();
    expect(find.text('PLAY 2 CARDS'), findsOneWidget);

    await tester.tap(find.text('PLAY 2 CARDS'));
    await tester.pump();
    expect(match.pile, [a, b]);
    expect(match.players.first.hand, [c]);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });
}
