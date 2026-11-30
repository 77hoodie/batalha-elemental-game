import 'package:flutter/material.dart';
import '../ui/arena.dart';

import '../game/element_battle_engine.dart';
import '../models/match_state.dart';
import '../services/match_sync_service.dart';
import 'result_screen.dart';
import 'room_controls.dart';

class BattleScreen extends StatefulWidget {
  final MatchSyncService syncService;
  final String roomCode;
  final String playerSlot; // 'player1' ou 'player2'

  const BattleScreen({
    super.key,
    required this.syncService,
    required this.roomCode,
    required this.playerSlot,
  });

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen> {
  final ElementBattleEngine _engine = const ElementBattleEngine(targetScore: 3);
  bool _submitting = false;
  bool _navigatedToResult = false;
  late final Stream<MatchState> _roomStream;

  @override
  void initState() {
    super.initState();
    _roomStream = widget.syncService.watchRoom(widget.roomCode);
  }

  Future<void> _selectElement(ElementType choice, MatchState state) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.syncService.submitChoice(
        roomCode: widget.roomCode,
        playerSlot: widget.playerSlot,
        choice: choice,
        engine: _engine,
        matchNumber: state.matchNumber,
        round: state.round,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Não foi possível atualizar a partida. Verifique a conexão.'),
        ));
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _goNextRound(MatchState state) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.syncService.nextRound(widget.roomCode,
        matchNumber: state.matchNumber, round: state.round);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Não foi possível atualizar a partida. Verifique a conexão.'),
        ));
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _openResultIfFinished(MatchState state) {
    if (_navigatedToResult || !mounted) return;
    if (state.status == MatchStatus.finished) {
      _navigatedToResult = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ResultScreen(
              syncService: widget.syncService,
              roomCode: widget.roomCode,
              playerSlot: widget.playerSlot,
            ),
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPlayer1 = widget.playerSlot == 'player1';

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Batalha • Sala ${widget.roomCode}'),
          automaticallyImplyLeading: false,
        ),
        body: StreamBuilder<MatchState>(
          stream: _roomStream,
          builder: (context, snapshot) {
            if (snapshot.hasError || snapshot.data?.status == MatchStatus.closed) {
              return RoomUnavailable(syncService: widget.syncService,
                roomCode: widget.roomCode, closed: !snapshot.hasError);
            }
            final state = snapshot.data;
            if (state == null) {
              return const Center(child: CircularProgressIndicator());
            }

            _openResultIfFinished(state);

            final myChoice =
                isPlayer1 ? state.player1Choice : state.player2Choice;
            final opponentChoice =
                isPlayer1 ? state.player2Choice : state.player1Choice;
            final revealed = state.bothChoicesReady;

            final myName = isPlayer1 ? state.player1Name : state.player2Name ?? 'Jogador 2';
            final rivalName = isPlayer1 ? state.player2Name ?? 'Jogador 2' : state.player1Name;
            final canChoose = myChoice == null && !revealed && !_submitting && state.status == MatchStatus.playing;
            return ArenaPage(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Eyebrow('RODADA ${state.round}'), Text('Duelo ${state.matchNumber} • Meta 3', style: const TextStyle(color: muted, fontSize: 12))]),
              const SizedBox(height: 10), ScoreBoard(left: '$myName (você)', right: rivalName, a: isPlayer1 ? state.player1Score : state.player2Score, b: isPlayer1 ? state.player2Score : state.player1Score),
              const SizedBox(height: 14), ArenaPanel(child: Column(children: [
                Row(children: [
                  Expanded(child: Column(children: [ElementOrb(element: myChoice, size: 62), const SizedBox(height: 6), Text(myChoice?.label ?? 'Sua jogada', textAlign: TextAlign.center)])),
                  const Icon(Icons.bolt_rounded, color: mint, size: 28),
                  Expanded(child: Column(children: [ElementOrb(element: revealed ? opponentChoice : null, locked: opponentChoice != null, size: 62), const SizedBox(height: 6), Text(revealed ? opponentChoice!.label : opponentChoice != null ? 'Confirmada' : 'Aguardando', textAlign: TextAlign.center)])),
                ]), const SizedBox(height: 12),
                Text(revealed ? state.lastResultSummary : myChoice != null ? 'Jogada confirmada. Aguardando o rival.' : 'Escolha um elemento para atacar.', textAlign: TextAlign.center, style: TextStyle(color: revealed ? mint : muted, fontWeight: FontWeight.w600)),
              ])), const SizedBox(height: 18), Eyebrow(revealed ? 'RODADA CONCLUÍDA' : 'ESCOLHA SEU ELEMENTO'), const SizedBox(height: 10),
              GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: 112,
                children: [for (final e in ElementType.values) Material(
                  color: panel, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: myChoice == e ? e.tint : line, width: myChoice == e ? 2 : 1)),
                  clipBehavior: Clip.antiAlias, child: InkWell(onTap: canChoose ? () => _selectElement(e, state) : null,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(e.glyph, size: 32, color: e.tint), const SizedBox(height: 5), Text(e.label, style: TextStyle(fontSize: 16, color: e.tint, fontWeight: FontWeight.w800)),
                      Text(myChoice == e ? 'Confirmado' : 'Vence ${e.beats}', style: const TextStyle(color: muted, fontSize: 11)),
                    ]),
                  ),
                )]),
              if (_submitting) ...[const SizedBox(height: 12), const LinearProgressIndicator()],
              if (revealed && state.status == MatchStatus.playing) ...[const SizedBox(height: 16), FilledButton.icon(onPressed: _submitting ? null : () => _goNextRound(state), icon: const Icon(Icons.arrow_forward), label: const Text('Próxima rodada'))],
              const SizedBox(height: 14), if (!_submitting) RoomExitButton(syncService: widget.syncService, roomCode: widget.roomCode),
            ]);
          },
        ),
      ),
    );
  }
}
