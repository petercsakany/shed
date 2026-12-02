import 'dart:math';

enum Suit {
  clubs('♣'),
  diamonds('♦'),
  hearts('♥'),
  spades('♠');

  const Suit(this.symbol);
  final String symbol;
  bool get red => this == hearts || this == diamonds;
}

class PlayingCard {
  const PlayingCard(this.rank, this.suit);
  final int rank;
  final Suit suit;

  String get label => switch (rank) {
    11 => 'J',
    12 => 'Q',
    13 => 'K',
    14 => 'A',
    _ => '$rank',
  };
}

enum Stage { hand, open, blind }

class Player {
  Player(this.name);
  final String name;
  final hand = <PlayingCard>[];
  final open = <PlayingCard>[];
  final blind = <PlayingCard>[];
  Stage get stage => hand.isNotEmpty
      ? Stage.hand
      : open.isNotEmpty
      ? Stage.open
      : Stage.blind;
  List<PlayingCard> get active => switch (stage) {
    Stage.hand => hand,
    Stage.open => open,
    Stage.blind => blind,
  };
  bool get out => hand.isEmpty && open.isEmpty && blind.isEmpty;
  int get cardCount => hand.length + open.length + blind.length;
}

class ShedGame {
  ShedGame(int count, {Random? random}) : random = random ?? Random() {
    const names = ['You', 'Mira', 'Jules', 'Remy'];
    players = List.generate(count, (index) => Player(names[index]));
    stock.addAll([
      for (final suit in Suit.values)
        for (var rank = 2; rank <= 14; rank++) PlayingCard(rank, suit),
    ]);
    stock.shuffle(this.random);
    for (var round = 0; round < 3; round++) {
      for (final player in players) {
        player.blind.add(stock.removeLast());
      }
    }
    for (var round = 0; round < 6; round++) {
      for (final player in players) {
        player.hand.add(stock.removeLast());
      }
    }
    for (final player in players) {
      _sort(player.hand);
      if (player != players.first) _placeOpen(player, suggestOpen(player));
    }
  }

  /// True until the human has chosen their three face-up cards.
  bool get choosing => _choosing;
  bool _choosing = true;

  /// The three strongest cards in [player]'s hand: 2s, 10s, then high ranks.
  List<PlayingCard> suggestOpen(Player player) {
    final ranked = [...player.hand]
      ..sort((a, b) => _cost(b).compareTo(_cost(a)));
    return ranked.take(3).toList();
  }

  /// The human places [cards] (three from their hand) face up and play begins.
  void chooseOpen(List<PlayingCard> cards) {
    final human = players.first;
    if (!choosing ||
        cards.length != 3 ||
        cards.toSet().length != 3 ||
        !cards.every(human.hand.contains)) {
      return;
    }
    _placeOpen(human, cards);
    _choosing = false;
    message = 'You lead. Play any rank.';
  }

  void _placeOpen(Player player, List<PlayingCard> cards) {
    player.hand.removeWhere(cards.contains);
    player.open.addAll(cards);
    _sort(player.open);
  }

  static int _cost(PlayingCard card) => switch (card.rank) {
    2 => 16,
    10 => 15,
    _ => card.rank,
  };

  final Random random;
  late final List<Player> players;
  final stock = <PlayingCard>[];
  final pile = <PlayingCard>[];
  final burned = <PlayingCard>[];
  final finishOrder = <Player>[];
  int turn = 0;
  String message = 'Pick 3 cards to place face up.';
  Player get current => players[turn];
  Player? get loser => finishOrder.length == players.length - 1
      ? players.firstWhere((player) => !player.out)
      : null;

  bool accepts(PlayingCard card) {
    if (card.rank == 2 || card.rank == 10 || pile.isEmpty) return true;
    final top = pile.last.rank;
    return top == 2 || (top == 5 ? card.rank < 5 : card.rank >= top);
  }

  void play(List<PlayingCard> cards) {
    final player = current;
    final active = player.active;
    if (choosing ||
        loser != null ||
        cards.isEmpty ||
        cards.toSet().length != cards.length ||
        !cards.every(active.contains) ||
        !cards.every((card) => card.rank == cards.first.rank)) {
      return;
    }
    final blind = player.stage == Stage.blind;
    if (blind && cards.length != 1) return;
    final legal = accepts(cards.first);
    if (!blind && !legal) return;
    active.removeWhere(cards.contains);
    pile.addAll(cards);
    final name = player.name;
    final cardLabel = cards
        .map((card) => '${card.label}${card.suit.symbol}')
        .join(' ');
    if (!legal) {
      _takePile(player);
      message = '$name flipped $cardLabel and picked up the pile.';
      _advance();
      return;
    }
    final rank = cards.first.rank;
    final burns =
        rank == 10 ||
        pile.reversed.take(4).where((card) => card.rank == rank).length == 4;
    if (burns) {
      burned.addAll(pile);
      pile.clear();
    }
    while (player.hand.length < 3 && stock.isNotEmpty) {
      player.hand.add(stock.removeLast());
    }
    _sort(player.hand);
    if (player.out) finishOrder.add(player);
    message = burns
        ? '$name played $cardLabel and burned the pile.'
        : '$name played $cardLabel.';
    if (loser == null && (!burns || player.out)) _advance();
  }

  /// Whether the current player has no legal play and must take the pile.
  bool get mustPickup =>
      pile.isNotEmpty &&
      current.stage != Stage.blind &&
      !current.active.any(accepts);

  /// Takes the pile into hand. Allowed any time the pile has cards (except
  /// while flipping face-down cards), not only when there's no legal play.
  void pickup() {
    if (choosing ||
        loser != null ||
        pile.isEmpty ||
        current.stage == Stage.blind) {
      return;
    }
    final player = current;
    final forced = mustPickup;
    _takePile(player);
    message = forced
        ? '${player.name} picked up the pile.'
        : '${player.name} chose to pick up the pile.';
    _advance();
  }

  void playAi() {
    if (choosing || turn == 0 || loser != null) return;
    final active = current.active;
    if (current.stage == Stage.blind) {
      play([active[random.nextInt(active.length)]]);
      return;
    }
    final legal = active.where(accepts).toList();
    final move = legal.isEmpty ? null : _aiMove(current, legal);
    if (move == null) {
      pickup();
    } else {
      play(move);
    }
  }

  /// Picks the AI's cards from its legal options, or null to pick up the pile.
  List<PlayingCard>? _aiMove(Player me, List<PlayingCard> legal) {
    final byRank = <int, List<PlayingCard>>{};
    for (final card in legal) {
      byRank.putIfAbsent(card.rank, () => []).add(card);
    }
    // Ordinary ranks, cheapest first. A 5 forces the next player to go
    // lower, so it is held back like a 9 rather than dumped early.
    int value(int rank) => rank == 5 ? 9 : rank;
    final normal = byRank.keys.where((r) => r != 2 && r != 10).toList()
      ..sort((a, b) => value(a).compareTo(value(b)));
    final twos = byRank[2];
    final tens = byRank[10];

    // 1. Complete four of a kind on the pile: it burns and we go again.
    for (final rank in byRank.keys) {
      if (rank == 10 || pile.isEmpty) continue;
      if (_topRun(rank) + byRank[rank]!.length >= 4) return byRank[rank];
    }

    // 2. The next player is nearly out: make their life hard.
    final next = _nextPlayer();
    if (next != null && next.cardCount <= 3 && normal.isNotEmpty) {
      return byRank[5] ?? byRank[normal.reduce(max)];
    }

    // 3. A big pile and only high cards left to play: burn it with a 10.
    if (tens != null &&
        pile.length >= 6 &&
        (normal.isEmpty || normal.first >= 12)) {
      return [tens.first];
    }

    // 4. Usually shed the cheapest ordinary rank; occasionally mix it up so
    // the AI isn't fully predictable. Specials are never played at random.
    if (normal.isNotEmpty) {
      final rank = normal.length > 1 && random.nextInt(10) == 0
          ? normal[1]
          : normal.first;
      return byRank[rank];
    }

    // 5. Only 2s or 10s can be played. If the pile is small and full of
    // decent cards, taking it is cheaper than spending a special card.
    if (me.stage == Stage.hand &&
        pile.length <= 3 &&
        pile.every((card) => card.rank >= 9 || card.rank == 2)) {
      return null;
    }
    if (tens != null && (pile.length >= 4 || twos == null)) return [tens.first];
    return [twos!.first];
  }

  /// How many cards of [rank] sit consecutively on top of the pile.
  int _topRun(int rank) =>
      pile.reversed.takeWhile((card) => card.rank == rank).length;

  /// The next player still in the game after the current one.
  Player? _nextPlayer() {
    for (var step = 1; step < players.length; step++) {
      final player = players[(turn + step) % players.length];
      if (!player.out) return player;
    }
    return null;
  }

  void _takePile(Player player) {
    player.hand.addAll(pile);
    pile.clear();
    _sort(player.hand);
  }

  void _advance() {
    do {
      turn = (turn + 1) % players.length;
    } while (current.out);
  }

  void _sort(List<PlayingCard> cards) =>
      cards.sort((a, b) => a.rank.compareTo(b.rank));
}
