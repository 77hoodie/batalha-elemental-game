import 'package:flutter/material.dart';

import '../services/match_sync_service.dart';

class RoomExitButton extends StatefulWidget {
  final MatchSyncService syncService;
  final String roomCode;
  final bool alreadyClosed;

  const RoomExitButton({super.key, required this.syncService,
    required this.roomCode, this.alreadyClosed = false});

  @override
  State<RoomExitButton> createState() => _RoomExitButtonState();
}

class _RoomExitButtonState extends State<RoomExitButton> {
  bool _busy = false;

  Future<void> _exit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    try {
      if (!widget.alreadyClosed) {
        await widget.syncService.leaveRoom(widget.roomCode);
      }
      if (navigator.mounted && route?.isCurrent == true) {
        navigator.popUntil((route) => route.isFirst);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível sair. Verifique a conexão e tente novamente.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: _busy ? null : _exit,
    child: Text(widget.alreadyClosed ? 'Voltar ao início' : 'Sair da sala'),
  );
}

class RoomUnavailable extends StatelessWidget {
  final MatchSyncService syncService;
  final String roomCode;
  final bool closed;
  const RoomUnavailable({super.key, required this.syncService,
    required this.roomCode, required this.closed});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(closed ? 'A sala foi encerrada por um dos jogadores.'
              : 'Não foi possível acompanhar a sala. Verifique a conexão e as permissões do Firebase.',
            textAlign: TextAlign.center),
          const SizedBox(height: 16),
          RoomExitButton(syncService: syncService, roomCode: roomCode, alreadyClosed: closed),
          if (!closed)
            TextButton(onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('Voltar sem encerrar a sala')),
        ],
      ),
    ),
  );
}
