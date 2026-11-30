import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../ui/arena.dart';

import '../models/match_state.dart';
import '../services/match_sync_service.dart';
import 'battle_screen.dart';
import 'result_screen.dart';
import 'room_controls.dart';

class LobbyScreen extends StatefulWidget {
  final MatchSyncService syncService;
  final String roomCode;
  final String playerSlot; // 'player1' ou 'player2'

  const LobbyScreen({
    super.key,
    required this.syncService,
    required this.roomCode,
    required this.playerSlot,
  });

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  bool _navigated = false;
  late final Stream<MatchState> _roomStream;

  @override
  void initState() {
    super.initState();
    _roomStream = widget.syncService.watchRoom(widget.roomCode);
  }

  void _navigateIfReady(MatchState state) {
    if (_navigated || !mounted) return;

    if (state.status == MatchStatus.playing) {
      _navigated = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => BattleScreen(
              syncService: widget.syncService,
              roomCode: widget.roomCode,
              playerSlot: widget.playerSlot,
            ),
          ),
        );
      });
    } else if (state.status == MatchStatus.finished) {
      _navigated = true;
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
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Sala ${widget.roomCode}'),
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
            if (state != null) {
              _navigateIfReady(state);
            }

            return ArenaPage(children: [
              const SizedBox(height: 20), const Eyebrow('SALA PRIVADA  /  1 CONTRA 1'), const SizedBox(height: 10),
              const Text('Convide um rival', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10), const Text('Compartilhe o código com o outro jogador. A batalha começa automaticamente.', style: TextStyle(color: muted)),
              const SizedBox(height: 24), ArenaPanel(accent: mint, child: Column(children: [
                const Eyebrow('CÓDIGO DA SALA'), const SizedBox(height: 10),
                SelectableText(widget.roomCode, style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900, letterSpacing: 7, color: mint)),
                const SizedBox(height: 10), OutlinedButton.icon(onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: widget.roomCode));
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Código copiado!')));
                }, icon: const Icon(Icons.copy_rounded), label: const Text('Copiar código')),
              ])), const SizedBox(height: 18),
              ArenaPanel(child: Column(children: [
                ListTile(contentPadding: EdgeInsets.zero, leading: const CircleAvatar(backgroundColor: mint, foregroundColor: ink, child: Icon(Icons.person)), title: Text(state?.player1Name ?? 'Jogador 1'), subtitle: const Text('Anfitrião')),
                const Divider(), ListTile(contentPadding: EdgeInsets.zero, leading: const CircleAvatar(child: Icon(Icons.person_add_alt_1)), title: Text(state?.player2Name ?? 'Aguardando rival'), subtitle: Text(state?.hasBothPlayers == true ? 'Conectado' : 'Envie o código para um amigo')),
              ])), const SizedBox(height: 24), const Center(child: CircularProgressIndicator()), const SizedBox(height: 16),
              Text(state?.lastResultSummary ?? 'Conectando à sala...', textAlign: TextAlign.center, style: const TextStyle(color: muted)),
              const SizedBox(height: 24), RoomExitButton(syncService: widget.syncService, roomCode: widget.roomCode),
            ]);
          },
        ),
      ),
    );
  }
}
