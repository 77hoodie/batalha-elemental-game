import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/crashlytics_service.dart';
import 'services/match_sync_service.dart';
import 'ui/arena.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BootstrapApp());
}

class BootstrapApp extends StatefulWidget {
  const BootstrapApp({super.key});
  @override
  State<BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<BootstrapApp> {
  late Future<MatchSyncService> _startup = _connect();
  Future<MatchSyncService> _connect() async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    await CrashlyticsService.instance.initialize(enableInDebug: true);
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
    if (user == null) throw StateError('Não foi possível iniciar a sessão anônima.');
    return FirestoreMatchSyncService(userId: user.uid);
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<MatchSyncService>(
    future: _startup,
    builder: (context, snapshot) {
      if (snapshot.hasData) return BattleElementsApp(syncService: snapshot.data!);
      return MaterialApp(debugShowCheckedModeBanner: false, theme: arenaTheme(), home: Scaffold(
        body: ArenaPage(children: [const SizedBox(height: 60), const Eyebrow('ARENA ELEMENTAL'), const SizedBox(height: 12),
          Text(snapshot.hasError ? 'Não foi possível conectar' : 'Preparando a arena', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
          const SizedBox(height: 18),
          if (snapshot.hasError) ...[
            const Text('Confira o google-services.json, a internet e se o login anônimo está habilitado no Firebase.'),
            const SizedBox(height: 12), SelectableText('${snapshot.error}', style: const TextStyle(color: muted)),
            const SizedBox(height: 20), FilledButton(onPressed: () => setState(() => _startup = _connect()), child: const Text('Tentar novamente')),
          ] else const Center(child: CircularProgressIndicator()),
        ]),
      ));
    },
  );
}

class BattleElementsApp extends StatelessWidget {
  final MatchSyncService syncService;
  const BattleElementsApp({super.key, required this.syncService});
  @override
  Widget build(BuildContext context) => MaterialApp(title: 'Batalha dos Elementos', debugShowCheckedModeBanner: false,
    theme: arenaTheme(), home: HomeScreen(syncService: syncService));
}
