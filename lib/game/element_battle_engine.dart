enum ElementType {
  water('Água'),
  fire('Fogo'),
  air('Ar'),
  earth('Terra');

  final String label;
  const ElementType(this.label);
}

enum RoundOutcome {
  player1Win,
  player2Win,
  draw,
}

class RoundResolution {
  final ElementType player1Choice;
  final ElementType player2Choice;
  final RoundOutcome outcome;
  final String summary;

  const RoundResolution({
    required this.player1Choice,
    required this.player2Choice,
    required this.outcome,
    required this.summary,
  });
}

class ElementBattleEngine {
  final int targetScore;

  const ElementBattleEngine({this.targetScore = 3});

  /// Ciclo principal:
  /// Água > Fogo > Ar > Terra > Água
  /// Demais combinações (incluindo Água vs. Ar e Fogo vs. Terra) empatam na rodada.
  bool _beats(ElementType attacker, ElementType defender) {
    return (attacker == ElementType.water && defender == ElementType.fire) ||
        (attacker == ElementType.fire && defender == ElementType.air) ||
        (attacker == ElementType.air && defender == ElementType.earth) ||
        (attacker == ElementType.earth && defender == ElementType.water);
  }

  RoundResolution resolveRound(ElementType p1, ElementType p2) {
    if (_beats(p1, p2)) {
      return RoundResolution(
        player1Choice: p1,
        player2Choice: p2,
        outcome: RoundOutcome.player1Win,
        summary: '${p1.label} vence ${p2.label} (+1 para Jogador 1)',
      );
    }

    if (_beats(p2, p1)) {
      return RoundResolution(
        player1Choice: p1,
        player2Choice: p2,
        outcome: RoundOutcome.player2Win,
        summary: '${p2.label} vence ${p1.label} (+1 para Jogador 2)',
      );
    }

    return RoundResolution(
      player1Choice: p1,
      player2Choice: p2,
      outcome: RoundOutcome.draw,
      summary: '${p1.label} vs. ${p2.label}: empate na rodada',
    );
  }

  /// Retorna 'player1', 'player2' ou null caso a partida ainda não tenha acabado.
  String? checkWinner({
    required int p1Score,
    required int p2Score,
  }) {
    if (p1Score >= targetScore && p1Score > p2Score) {
      return 'player1';
    }
    if (p2Score >= targetScore && p2Score > p1Score) {
      return 'player2';
    }
    return null;
  }
}