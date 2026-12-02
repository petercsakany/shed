import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shed/game.dart';

PlayingCard c(int rank, [Suit suit = Suit.spades]) => PlayingCard(rank, suit);

/// A two-player game, set up and handed to the AI (Mira) with the given
/// hand and pile. The draw pile is emptied so no cards are drawn back.
(ShedGame, Player) aiTurn(
  List<PlayingCard> hand,
  List<PlayingCard> pile, {
  int seed = 1,
}) {
  final game = ShedGame(2, random: Random(seed));
  game.chooseOpen(game.suggestOpen(game.players.first));
  final ai = game.players[1];
  ai.hand
    ..clear()
    ..addAll(hand);
  game.pile
    ..clear()
    ..addAll(pile);
  game.stock.clear();
  game.turn = 1;
  return (game, ai);
}

void main() {
  test('AI completes four of a kind to burn the pile', () {
    final seven = c(7, Suit.spades);
    final (game, ai) = aiTurn(
      [c(4), seven, c(13)],
      [c(7, Suit.clubs), c(7, Suit.diamonds), c(7, Suit.hearts)],
    );
    game.playAi();
    expect(game.burned, contains(seven));
    expect(game.pile, isEmpty);
    expect(game.turn, 1, reason: 'a burn gives the AI another turn');
  });

  test('AI never spends a 2 or 10 when an ordinary card is playable', () {
    for (var seed = 0; seed < 60; seed++) {
      final (game, ai) = aiTurn(
        [c(2), c(10), c(6), c(8)],
        [c(4, Suit.hearts)],
        seed: seed,
      );
      game.playAi();
      expect(game.pile.last.rank, isNot(anyOf(2, 10)), reason: 'seed $seed');
    }
  });

  test('AI holds a 5 back instead of dumping it first', () {
    final (game, _) = aiTurn([c(5), c(7), c(12)], [c(3, Suit.hearts)]);
    game.playAi();
    expect(game.pile.last.rank, 7);
  });

  test('AI plays high when the next player is nearly out', () {
    final (game, _) = aiTurn([c(6), c(9), c(12)], [c(4, Suit.hearts)]);
    final human = game.players.first;
    human.open.clear();
    human.blind.clear();
    human.hand
      ..clear()
      ..addAll([c(3, Suit.clubs), c(4, Suit.clubs)]);
    game.playAi();
    expect(game.pile.last.rank, 12);
  });

  test('AI burns a big pile with a 10 when only high cards remain', () {
    final (game, ai) = aiTurn(
      [c(10), c(13)],
      [for (var r = 3; r <= 8; r++) c(r, Suit.hearts), c(11, Suit.hearts)],
    );
    game.playAi();
    expect(game.burned.map((card) => card.rank), contains(10));
    expect(ai.hand.map((card) => card.rank), [13]);
  });

  test('AI takes a small, strong pile rather than spending a 2', () {
    final king = c(13, Suit.diamonds);
    final (game, ai) = aiTurn([c(2), c(3)], [king]);
    game.playAi();
    expect(ai.hand, contains(king));
    expect(game.pile, isEmpty);
    expect(game.message, contains('chose to pick up'));
    expect(game.turn, 0);
  });

  test('Players may pick up the pile even with a legal play', () {
    final game = ShedGame(2, random: Random(3));
    final human = game.players.first;
    game.chooseOpen(game.suggestOpen(human));
    human.hand
      ..clear()
      ..addAll([c(9), c(11)]);
    game.pile.add(c(4, Suit.hearts));
    expect(game.mustPickup, isFalse);
    game.pickup();
    expect(human.hand.map((card) => card.rank), [4, 9, 11]);
    expect(game.turn, 1);
  });

  test('Nobody can pick up an empty pile', () {
    final game = ShedGame(2, random: Random(3));
    game.chooseOpen(game.suggestOpen(game.players.first));
    game.pickup();
    expect(game.turn, 0);
  });
}
