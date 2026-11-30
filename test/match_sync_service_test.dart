import 'package:flutter_test/flutter_test.dart';
import 'package:fogo_agua_terra_ou_ar/game/element_battle_engine.dart';
import 'package:fogo_agua_terra_ou_ar/models/match_state.dart';
import 'package:fogo_agua_terra_ou_ar/services/match_sync_service.dart';

void main() {
  late InMemoryMatchSyncService service;
  const code = 'AB12';
  const engine = ElementBattleEngine();

  Future<MatchState> state() => service.watchRoom(code).first;

  Future<void> play(String slot, ElementType choice, int round,
          {int match = 1}) =>
      service.submitChoice(roomCode: code, playerSlot: slot, choice: choice,
        engine: engine, matchNumber: match, round: round);

  setUp(() async {
    service = InMemoryMatchSyncService();
    await service.createRoom(player1Name: 'Ana', customCode: code);
    await service.joinRoom(roomCode: code, player2Name: 'Bruno');
  });

  test('sala existente não é sobrescrita nem aceita terceiro jogador', () async {
    await expectLater(service.createRoom(player1Name: 'Outro', customCode: code),
        throwsStateError);
    await expectLater(service.joinRoom(roomCode: code, player2Name: 'Outro'),
        throwsStateError);
    expect((await state()).player2Name, 'Bruno');
  });

  test('não avança rodada incompleta nem aceita escolha repetida', () async {
    await service.nextRound(code, matchNumber: 1, round: 1);
    expect((await state()).round, 1);
    await play('player1', ElementType.water, 1);
    await play('player1', ElementType.earth, 1);
    expect((await state()).player1Choice, ElementType.water);
    await play('player2', ElementType.fire, 1);
    await play('player2', ElementType.fire, 1);
    expect((await state()).player1Score, 1);
  });

  test('dois avanços simultâneos avançam apenas uma rodada', () async {
    await play('player1', ElementType.water, 1);
    await play('player2', ElementType.fire, 1);
    await Future.wait([
      service.nextRound(code, matchNumber: 1, round: 1),
      service.nextRound(code, matchNumber: 1, round: 1),
    ]);
    await play('player1', ElementType.water, 1); // jogada atrasada
    final current = await state();
    expect(current.round, 2);
    expect(current.player1Choice, isNull);
    expect(current.player1Score, 1);
  });

  test('empate não dá pontos e partida completa termina aos três pontos', () async {
    await play('player1', ElementType.water, 1);
    await play('player2', ElementType.air, 1);
    expect((await state()).player1Score, 0);
    expect((await state()).player2Score, 0);
    for (var round = 2; round <= 4; round++) {
      await service.nextRound(code, matchNumber: 1, round: round - 1);
      await play('player1', ElementType.water, round);
      await play('player2', ElementType.fire, round);
    }
    final finished = await state();
    expect(finished.status, MatchStatus.finished);
    expect(finished.player1Score, 3);
    expect(finished.winner, 'player1');
    await Future.wait([
      service.restartMatch(code, matchNumber: 1),
      service.restartMatch(code, matchNumber: 1),
    ]);
    await play('player1', ElementType.fire, 1); // partida antiga
    final reset = await state();
    expect(reset.matchNumber, 2);
    expect(reset.round, 1);
    expect(reset.player1Score, 0);
    expect(reset.player2Score, 0);
    expect(reset.winner, isNull);
    expect(reset.player1Choice, isNull);
    expect(reset.status, MatchStatus.playing);
  });

  test('sair encerra a sala para os dois e não permite novas jogadas', () async {
    final events1 = service.watchRoom(code).where((s) => s.status == MatchStatus.closed).first;
    final events2 = service.watchRoom(code).where((s) => s.status == MatchStatus.closed).first;
    await service.leaveRoom(code);
    expect((await events1).status, MatchStatus.closed);
    expect((await events2).status, MatchStatus.closed);
    await play('player1', ElementType.fire, 1);
    expect((await state()).player1Choice, isNull);
    await expectLater(service.joinRoom(roomCode: code, player2Name: 'Outro'),
        throwsStateError);
  });

  test('serialização preserva número da partida e status fechado', () async {
    const original = MatchState(roomCode: code, player1Name: 'Ana',
      matchNumber: 2, status: MatchStatus.closed);
    final decoded = MatchState.fromMap(original.toMap());
    expect(decoded.matchNumber, 2);
    expect(decoded.status, MatchStatus.closed);
  });
}
