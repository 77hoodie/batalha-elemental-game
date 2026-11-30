import '../game/element_battle_engine.dart';

enum MatchStatus {
  waiting,
  playing,
  finished,
  closed,
}

class MatchState {
  final String roomCode;
  final String player1Name;
  final String? player2Name;
  final int round;
  final int matchNumber;
  final ElementType? player1Choice;
  final ElementType? player2Choice;
  final int player1Score;
  final int player2Score;
  final String lastResultSummary;
  final MatchStatus status;
  final String? winner; // 'player1', 'player2' ou null

  const MatchState({
    required this.roomCode,
    required this.player1Name,
    this.player2Name,
    this.round = 1,
    this.matchNumber = 1,
    this.player1Choice,
    this.player2Choice,
    this.player1Score = 0,
    this.player2Score = 0,
    this.lastResultSummary = 'Partida pronta para iniciar.',
    this.status = MatchStatus.waiting,
    this.winner,
  });

  bool get hasBothPlayers =>
      player2Name != null && player2Name!.trim().isNotEmpty;

  bool get bothChoicesReady =>
      player1Choice != null && player2Choice != null;

  MatchState copyWith({
    String? roomCode,
    String? player1Name,
    String? player2Name,
    int? round,
    int? matchNumber,
    ElementType? player1Choice,
    bool clearPlayer1Choice = false,
    ElementType? player2Choice,
    bool clearPlayer2Choice = false,
    int? player1Score,
    int? player2Score,
    String? lastResultSummary,
    MatchStatus? status,
    String? winner,
    bool clearWinner = false,
  }) {
    return MatchState(
      roomCode: roomCode ?? this.roomCode,
      player1Name: player1Name ?? this.player1Name,
      player2Name: player2Name ?? this.player2Name,
      round: round ?? this.round,
      matchNumber: matchNumber ?? this.matchNumber,
      player1Choice:
          clearPlayer1Choice ? null : (player1Choice ?? this.player1Choice),
      player2Choice:
          clearPlayer2Choice ? null : (player2Choice ?? this.player2Choice),
      player1Score: player1Score ?? this.player1Score,
      player2Score: player2Score ?? this.player2Score,
      lastResultSummary: lastResultSummary ?? this.lastResultSummary,
      status: status ?? this.status,
      winner: clearWinner ? null : (winner ?? this.winner),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'roomCode': roomCode,
      'player1Name': player1Name,
      'player2Name': player2Name,
      'round': round,
      'matchNumber': matchNumber,
      'player1Choice': player1Choice?.name,
      'player2Choice': player2Choice?.name,
      'player1Score': player1Score,
      'player2Score': player2Score,
      'lastResultSummary': lastResultSummary,
      'status': status.name,
      'winner': winner,
    };
  }

  factory MatchState.fromMap(Map<String, dynamic> map) {
    ElementType? parseElement(dynamic raw) {
      if (raw is! String) return null;
      for (final item in ElementType.values) {
        if (item.name == raw) return item;
      }
      return null;
    }

    MatchStatus parseStatus(dynamic raw) {
      if (raw is! String) return MatchStatus.waiting;
      for (final item in MatchStatus.values) {
        if (item.name == raw) return item;
      }
      return MatchStatus.waiting;
    }

    return MatchState(
      roomCode: (map['roomCode'] as String?) ?? '',
      player1Name: (map['player1Name'] as String?) ?? 'Jogador 1',
      player2Name: map['player2Name'] as String?,
      round: (map['round'] as int?) ?? 1,
      matchNumber: (map['matchNumber'] as int?) ?? 1,
      player1Choice: parseElement(map['player1Choice']),
      player2Choice: parseElement(map['player2Choice']),
      player1Score: (map['player1Score'] as int?) ?? 0,
      player2Score: (map['player2Score'] as int?) ?? 0,
      lastResultSummary:
          (map['lastResultSummary'] as String?) ?? 'Aguardando jogadas.',
      status: parseStatus(map['status']),
      winner: map['winner'] as String?,
    );
  }
}