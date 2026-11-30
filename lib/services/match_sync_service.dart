import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../game/element_battle_engine.dart';
import '../models/match_state.dart';

abstract class MatchSyncService {
  Stream<MatchState> watchRoom(String roomCode);
  Future<MatchState> createRoom({required String player1Name, String? customCode});
  Future<MatchState> joinRoom({required String roomCode, required String player2Name});
  Future<void> submitChoice({
    required String roomCode,
    required String playerSlot,
    required ElementType choice,
    required ElementBattleEngine engine,
    required int matchNumber,
    required int round,
  });
  Future<void> nextRound(String roomCode, {required int matchNumber, required int round});
  Future<void> restartMatch(String roomCode, {required int matchNumber});
  Future<void> leaveRoom(String roomCode);
}

String _normalizeCode(String value) => value.trim().toUpperCase();

String _generateCode(Random random) {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  return List.generate(4, (_) => chars[random.nextInt(chars.length)]).join();
}

String? _customCode(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final code = _normalizeCode(value);
  if (!RegExp(r'^[A-Z0-9]{4}$').hasMatch(code)) {
    throw StateError('O código deve conter quatro letras ou números.');
  }
  return code;
}

MatchState _newRoom(String code, String name) => MatchState(
  roomCode: code,
  player1Name: name.trim().isEmpty ? 'Jogador 1' : name.trim(),
  lastResultSummary: 'Sala criada. Aguardando segundo jogador...',
);

MatchState _closedRoom(String code) => MatchState(
  roomCode: code,
  player1Name: 'Jogador 1',
  status: MatchStatus.closed,
  lastResultSummary: 'Esta sala foi encerrada.',
);

MatchState _join(MatchState current, String name) {
  if (current.status == MatchStatus.closed) {
    throw StateError('Esta sala foi encerrada.');
  }
  if (current.hasBothPlayers || current.status != MatchStatus.waiting) {
    throw StateError('Esta sala já está ocupada.');
  }
  return current.copyWith(
    player2Name: name.trim().isEmpty ? 'Jogador 2' : name.trim(),
    status: MatchStatus.playing,
    lastResultSummary: 'Ambos conectados! Escolha seu elemento.',
  );
}

MatchState _choose(MatchState current, String slot, ElementType choice,
    ElementBattleEngine engine, int matchNumber, int round) {
  if (slot != 'player1' && slot != 'player2') {
    throw ArgumentError.value(slot, 'playerSlot');
  }
  // Uma solicitação atrasada nunca pode modificar outra rodada ou revanche.
  if (current.status != MatchStatus.playing || !current.hasBothPlayers ||
      current.matchNumber != matchNumber || current.round != round) return current;
  final alreadyChosen = slot == 'player1'
      ? current.player1Choice != null : current.player2Choice != null;
  if (alreadyChosen) return current;
  final next = slot == 'player1'
      ? current.copyWith(player1Choice: choice)
      : current.copyWith(player2Choice: choice);
  if (!next.bothChoicesReady) {
    return next.copyWith(lastResultSummary: 'Jogada registrada. Aguardando oponente...');
  }
  final resolution = engine.resolveRound(next.player1Choice!, next.player2Choice!);
  final p1 = next.player1Score + (resolution.outcome == RoundOutcome.player1Win ? 1 : 0);
  final p2 = next.player2Score + (resolution.outcome == RoundOutcome.player2Win ? 1 : 0);
  final winner = engine.checkWinner(p1Score: p1, p2Score: p2);
  return next.copyWith(
    player1Score: p1,
    player2Score: p2,
    lastResultSummary: resolution.summary,
    status: winner == null ? MatchStatus.playing : MatchStatus.finished,
    winner: winner,
  );
}

MatchState _advance(MatchState current, int matchNumber, int round) {
  if (current.status != MatchStatus.playing || !current.bothChoicesReady ||
      current.matchNumber != matchNumber || current.round != round) return current;
  return current.copyWith(
    round: current.round + 1,
    clearPlayer1Choice: true,
    clearPlayer2Choice: true,
    lastResultSummary: 'Nova rodada! Escolha seu elemento.',
  );
}

MatchState _restart(MatchState current, int matchNumber) {
  if (current.status != MatchStatus.finished || !current.hasBothPlayers ||
      current.matchNumber != matchNumber) return current;
  return MatchState(
    roomCode: current.roomCode,
    player1Name: current.player1Name,
    player2Name: current.player2Name,
    matchNumber: current.matchNumber + 1,
    status: MatchStatus.playing,
    lastResultSummary: 'Partida reiniciada! Escolha seu elemento.',
  );
}

MatchState _close(MatchState current) => current.status == MatchStatus.closed
    ? current
    : current.copyWith(
        status: MatchStatus.closed,
        lastResultSummary: 'Um jogador saiu. A sala foi encerrada.',
      );

/// Implementação em memória para testes locais, sem conexão ao Firebase.
class InMemoryMatchSyncService implements MatchSyncService {
  final _rooms = <String, MatchState>{};
  final _controllers = <String, StreamController<MatchState>>{};
  final _random = Random();

  StreamController<MatchState> _controllerFor(String code) => _controllers.putIfAbsent(
    code, () => StreamController<MatchState>.broadcast(),
  );

  void _emit(MatchState state) {
    _rooms[state.roomCode] = state;
    _controllers[state.roomCode]?.add(state);
  }

  @override
  Stream<MatchState> watchRoom(String roomCode) {
    final code = _normalizeCode(roomCode);
    final controller = _controllerFor(code);
    Future<void>.microtask(() => controller.add(_rooms[code] ?? _closedRoom(code)));
    return controller.stream;
  }

  @override
  Future<MatchState> createRoom({required String player1Name, String? customCode}) async {
    final custom = _customCode(customCode);
    for (var i = 0; i < 20; i++) {
      final code = custom ?? _generateCode(_random);
      if (_rooms.containsKey(code)) {
        if (custom != null) throw StateError('Este código já está em uso.');
        continue;
      }
      final state = _newRoom(code, player1Name);
      _emit(state);
      return state;
    }
    throw StateError('Não foi possível gerar um código livre. Tente novamente.');
  }

  @override
  Future<MatchState> joinRoom({required String roomCode, required String player2Name}) async {
    final code = _normalizeCode(roomCode);
    final current = _rooms[code];
    if (current == null) throw StateError('Sala $code não encontrada.');
    final state = _join(current, player2Name);
    _emit(state);
    return state;
  }

  void _update(String roomCode, MatchState Function(MatchState) change) {
    final current = _rooms[_normalizeCode(roomCode)];
    if (current == null) return;
    final next = change(current);
    if (!identical(next, current)) _emit(next);
  }

  @override
  Future<void> submitChoice({required String roomCode, required String playerSlot,
    required ElementType choice, required ElementBattleEngine engine,
    required int matchNumber, required int round}) async {
    _update(roomCode, (s) => _choose(s, playerSlot, choice, engine, matchNumber, round));
  }

  @override
  Future<void> nextRound(String roomCode, {required int matchNumber, required int round}) async {
    _update(roomCode, (s) => _advance(s, matchNumber, round));
  }

  @override
  Future<void> restartMatch(String roomCode, {required int matchNumber}) async {
    _update(roomCode, (s) => _restart(s, matchNumber));
  }

  @override
  Future<void> leaveRoom(String roomCode) async => _update(roomCode, _close);
}

/// Operações de escrita atômicas no Firestore. O estado confirmado é a fonte de verdade.
class FirestoreMatchSyncService implements MatchSyncService {
  final FirebaseFirestore _firestore;
  final String userId;
  final _random = Random();

  FirestoreMatchSyncService({required this.userId, FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  late final _matchesCollection = _firestore.collection('matches');

  Map<String, dynamic> _toMap(MatchState state) => {
    ...state.toMap(),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  MatchState _fromMap(Map<String, dynamic> data, String id) =>
      MatchState.fromMap({...data, 'roomCode': id});

  @override
  Stream<MatchState> watchRoom(String roomCode) {
    final code = _normalizeCode(roomCode);
    return _matchesCollection.doc(code).snapshots(includeMetadataChanges: true)
        // Não confundir ausência no cache local com sala encerrada no servidor.
        .where((snapshot) => snapshot.exists || !snapshot.metadata.isFromCache)
        .map((snapshot) {
      final data = snapshot.data();
      return data == null ? _closedRoom(code) : _fromMap(data, snapshot.id);
    });
  }

  @override
  Future<MatchState> createRoom({required String player1Name, String? customCode}) async {
    final custom = _customCode(customCode);
    for (var i = 0; i < 20; i++) {
      final code = custom ?? _generateCode(_random);
      final doc = _matchesCollection.doc(code);
      final state = _newRoom(code, player1Name);
      final created = await _firestore.runTransaction<bool>((transaction) async {
        final snapshot = await transaction.get(doc);
        if (snapshot.exists) return false;
        transaction.set(doc, {..._toMap(state), 'player1Uid': userId, 'player2Uid': null});
        return true;
      });
      if (created) return state;
      if (custom != null) throw StateError('Este código já está em uso.');
    }
    throw StateError('Não foi possível gerar um código livre. Tente novamente.');
  }

  @override
  Future<MatchState> joinRoom({required String roomCode, required String player2Name}) async {
    final code = _normalizeCode(roomCode);
    _customCode(code);
    if (code.isEmpty) throw StateError('Informe o código da sala.');
    final doc = _matchesCollection.doc(code);
    return _firestore.runTransaction<MatchState>((transaction) async {
      final snapshot = await transaction.get(doc);
      final data = snapshot.data();
      if (data == null) throw StateError('Sala $code não encontrada.');
      if (data['player1Uid'] == userId) throw StateError('Use outro dispositivo para entrar na própria sala.');
      final state = _join(_fromMap(data, snapshot.id), player2Name);
      transaction.update(doc, {..._toMap(state), 'player2Uid': userId});
      return state;
    });
  }

  Future<void> _update(String roomCode, MatchState Function(MatchState) change, {String? slot}) async {
    final doc = _matchesCollection.doc(_normalizeCode(roomCode));
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(doc);
      final data = snapshot.data();
      if (data == null) return;
      final actualSlot = data['player1Uid'] == userId ? 'player1' : data['player2Uid'] == userId ? 'player2' : null;
      if (actualSlot == null || (slot != null && slot != actualSlot)) throw StateError('Você não participa desta sala.');
      final current = _fromMap(data, snapshot.id);
      final next = change(current);
      if (!identical(next, current)) transaction.update(doc, _toMap(next));
    });
  }

  @override
  Future<void> submitChoice({required String roomCode, required String playerSlot,
    required ElementType choice, required ElementBattleEngine engine,
    required int matchNumber, required int round}) => _update(roomCode,
      (s) => _choose(s, playerSlot, choice, engine, matchNumber, round), slot: playerSlot);

  @override
  Future<void> nextRound(String roomCode, {required int matchNumber, required int round}) =>
      _update(roomCode, (s) => _advance(s, matchNumber, round));

  @override
  Future<void> restartMatch(String roomCode, {required int matchNumber}) =>
      _update(roomCode, (s) => _restart(s, matchNumber));

  @override
  Future<void> leaveRoom(String roomCode) => _update(roomCode, _close);
}
