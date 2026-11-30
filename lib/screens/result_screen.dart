import 'package:flutter/material.dart';
import '../ui/arena.dart';

import '../models/match_state.dart';
import '../services/match_sync_service.dart';
import 'battle_screen.dart';
import 'room_controls.dart';

class ResultScreen extends StatefulWidget {
  final MatchSyncService syncService;
  final String roomCode;
  final String playerSlot;

  const ResultScreen({super.key, required this.syncService,
    required this.roomCode, required this.playerSlot});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late final Stream<MatchState> _roomStream;
  bool _restarting = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    _roomStream = widget.syncService.watchRoom(widget.roomCode);
  }

  String _winnerText(MatchState state) {
    if (state.winner == 'player1') return 'Vencedor: ${state.player1Name}';
    if (state.winner == 'player2') return 'Vencedor: ${state.player2Name ?? 'Jogador 2'}';
    return 'Partida encerrada';
  }

  void _openBattle() {
    if (_navigating) return;
    _navigating = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => BattleScreen(syncService: widget.syncService,
          roomCode: widget.roomCode, playerSlot: widget.playerSlot),
      ));
    });
  }

  Future<void> _restart(MatchState state) async {
    if (_restarting) return;
    setState(() => _restarting = true);
    try {
      await widget.syncService.restartMatch(widget.roomCode, matchNumber: state.matchNumber);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Não foi possível reiniciar. Verifique a conexão.'),
      ));
    } finally {
      if (mounted) setState(() => _restarting = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      appBar: AppBar(title: const Text('Fim da Partida'), automaticallyImplyLeading: false),
      body: StreamBuilder<MatchState>(
        stream: _roomStream,
        builder: (context, snapshot) {
          final state = snapshot.data;
          if (snapshot.hasError || state?.status == MatchStatus.closed) {
            return RoomUnavailable(syncService: widget.syncService,
              roomCode: widget.roomCode, closed: !snapshot.hasError);
          }
          if (state == null) return const Center(child: CircularProgressIndicator());
          if (state.status == MatchStatus.playing) {
            _openBattle();
            return const Center(child: CircularProgressIndicator());
          }
          final won = state.winner == widget.playerSlot;
          final tint = won ? mint : const Color(0xFFFFA77C);
          return ArenaPage(children: [
            const SizedBox(height: 24), const Eyebrow('RESULTADO FINAL'), const SizedBox(height: 20),
            Center(child: Container(width: 100, height: 100, decoration: BoxDecoration(shape: BoxShape.circle, color: tint.withValues(alpha: .13), border: Border.all(color: tint)), child: Icon(won ? Icons.emoji_events_rounded : Icons.shield_outlined, color: tint, size: 55))),
            const SizedBox(height: 18), Text(won ? 'Vitória!' : 'Derrota', textAlign: TextAlign.center, style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: tint)),
            Text(_winnerText(state), textAlign: TextAlign.center, style: const TextStyle(color: muted, fontSize: 16)),
            const SizedBox(height: 24), ScoreBoard(left: state.player1Name, right: state.player2Name ?? 'Jogador 2', a: state.player1Score, b: state.player2Score),
            const SizedBox(height: 14), ArenaPanel(child: Column(children: [const Eyebrow('ÚLTIMA RODADA'), const SizedBox(height: 12), Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [ElementOrb(element: state.player1Choice), const Text('VS'), ElementOrb(element: state.player2Choice)]), const SizedBox(height: 10), Text(state.lastResultSummary, textAlign: TextAlign.center), const SizedBox(height: 8), Text('${state.round} rodadas disputadas', style: const TextStyle(color: muted))])),
            const SizedBox(height: 24), FilledButton.icon(onPressed: _restarting || state.status != MatchStatus.finished ? null : () => _restart(state), icon: const Icon(Icons.replay_rounded), label: const Text('Jogar novamente')),
            const SizedBox(height: 10), if (!_restarting) RoomExitButton(syncService: widget.syncService, roomCode: widget.roomCode),
          ]);
        },
      ),
    ),
  );
}
