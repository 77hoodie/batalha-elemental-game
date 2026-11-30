import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game/element_battle_engine.dart';
import '../ui/arena.dart';

import '../models/match_state.dart';
import '../services/crashlytics_service.dart';
import '../services/match_sync_service.dart';
import 'lobby_screen.dart';

class HomeScreen extends StatefulWidget {
  final MatchSyncService syncService;

  const HomeScreen({
    super.key,
    required this.syncService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _roomCodeController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _roomCodeController.dispose();
    super.dispose();
  }

  String _playerNameOrDefault(String fallback) {
    final value = _nameController.text.trim();
    return value.isEmpty ? fallback : value;
  }

  Future<void> _handleCreateRoom() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final state = await widget.syncService.createRoom(
        player1Name: _playerNameOrDefault('Jogador 1'),
      );
      await CrashlyticsService.instance.setActiveRoom(state.roomCode);
      await CrashlyticsService.instance.logEvent(
        'Sala criada: ${state.roomCode}',
      );

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LobbyScreen(
            syncService: widget.syncService,
            roomCode: state.roomCode,
            playerSlot: 'player1',
          ),
        ),
      );
    } catch (error, stackTrace) {
      await CrashlyticsService.instance.recordNonFatalError(
        error,
        stackTrace,
        reason: 'Falha ao criar sala',
      );
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Não foi possível criar a sala: $error';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleJoinRoom() async {
    final code = _roomCodeController.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{4}$').hasMatch(code)) {
      setState(() {
        _errorMessage = 'Informe o código de quatro letras ou números.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final MatchState state = await widget.syncService.joinRoom(
        roomCode: code,
        player2Name: _playerNameOrDefault('Jogador 2'),
      );
      await CrashlyticsService.instance.setActiveRoom(state.roomCode);
      await CrashlyticsService.instance.logEvent(
        'Jogador 2 entrou na sala: ${state.roomCode}',
      );

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LobbyScreen(
            syncService: widget.syncService,
            roomCode: state.roomCode,
            playerSlot: 'player2',
          ),
        ),
      );
    } catch (error, stackTrace) {
      await CrashlyticsService.instance.recordNonFatalError(
        error,
        stackTrace,
        reason: 'Falha ao entrar na sala $code',
      );
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString().replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleCrashlyticsTest() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await CrashlyticsService.instance.triggerTestOccurrence(
        contextNote: 'Teste disparado na HomeScreen',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Ocorrência registrada localmente. Confira o console do Firebase após a sincronização.'),
      ));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Não foi possível registrar a ocorrência de teste.'),
      ));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ArenaPage(children: [
      const SizedBox(height: 12),
      const Eyebrow('ARENA  /  MULTIPLAYER ONLINE'),
      const SizedBox(height: 12),
      const Text('Batalha dos Elementos', style: TextStyle(fontSize: 36, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -1.4)),
      const SizedBox(height: 10),
      const Text('Quatro forças. Dois jogadores. Uma vitória.', style: TextStyle(color: muted, fontSize: 15)),
      const SizedBox(height: 22),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [for (final e in ElementType.values) Column(children: [ElementOrb(element: e, size: 57), const SizedBox(height: 7), Text(e.label, style: TextStyle(color: e.tint, fontSize: 12, fontWeight: FontWeight.bold))])]),
      const SizedBox(height: 24),
      ArenaPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Eyebrow('01  /  IDENTIDADE'), const SizedBox(height: 12),
        TextField(controller: _nameController, maxLength: 24, decoration: const InputDecoration(labelText: 'Seu apelido', prefixIcon: Icon(Icons.person_outline), counterText: '')),
        const SizedBox(height: 18), const Eyebrow('02  /  ENTRAR NA ARENA'), const SizedBox(height: 12),
        FilledButton.icon(onPressed: _isLoading ? null : _handleCreateRoom, icon: const Icon(Icons.add_rounded), label: const Text('Criar nova sala')),
        const SizedBox(height: 12), const Row(children: [Expanded(child: Divider()), Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('OU', style: TextStyle(color: muted, fontSize: 11))), Expanded(child: Divider())]),
        const SizedBox(height: 12),
        TextField(controller: _roomCodeController, textCapitalization: TextCapitalization.characters, maxLength: 4,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]'))],
          decoration: const InputDecoration(labelText: 'Código da sala', hintText: 'A7X9', prefixIcon: Icon(Icons.tag), counterText: '')),
        const SizedBox(height: 10), OutlinedButton.icon(onPressed: _isLoading ? null : _handleJoinRoom, icon: const Icon(Icons.login_rounded), label: const Text('Entrar na sala')),
        if (_isLoading) ...[const SizedBox(height: 12), const LinearProgressIndicator()],
        if (_errorMessage != null) ...[const SizedBox(height: 12), Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error))],
      ])),
      const SizedBox(height: 16), const RulesPanel(),
      if (CrashlyticsService.canTest) ...[const SizedBox(height: 16), OutlinedButton.icon(onPressed: _isLoading ? null : _handleCrashlyticsTest, icon: const Icon(Icons.bug_report_outlined), label: const Text('Testar Crashlytics · dev'))],
      const SizedBox(height: 12), const Text('2 jogadores  •  Primeiro a 3 pontos', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
    ]),
  );
}
