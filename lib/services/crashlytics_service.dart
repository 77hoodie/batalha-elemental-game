import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

class CrashlyticsService {
  CrashlyticsService._();

  static final CrashlyticsService instance = CrashlyticsService._();
  static bool _initialized = false;

  static bool get isSupported => !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
       defaultTargetPlatform == TargetPlatform.iOS ||
       defaultTargetPlatform == TargetPlatform.macOS);

  static bool get canTest => isSupported && kDebugMode && _initialized;

  FirebaseCrashlytics get _crashlytics => FirebaseCrashlytics.instance;

  /// Inicializa o Crashlytics e conecta os erros globais do Flutter.
  /// Deve ser chamado após `Firebase.initializeApp(...)`.
  Future<void> initialize({
    bool enableInDebug = true,
    String? roomCode,
  }) async {
    if (!isSupported || _initialized) return;

    final shouldCollect = !kDebugMode || enableInDebug;
    await _crashlytics.setCrashlyticsCollectionEnabled(shouldCollect);

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      if (shouldCollect) {
        _crashlytics.recordFlutterFatalError(details);
      }
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      if (shouldCollect) {
        _crashlytics.recordError(error, stack, fatal: true);
      }
      return true;
    };

    _initialized = true;

    if (roomCode != null && roomCode.isNotEmpty) {
      await setActiveRoom(roomCode);
    }
  }

  /// Registra o código da sala ativa para facilitar o diagnóstico de partidas.
  Future<void> setActiveRoom(String roomCode) async {
    if (!isSupported || !_initialized) return;
    await _crashlytics.setCustomKey('active_room', roomCode);
  }

  /// Registra um log de contexto (breadcrumb) sem gerar ocorrência de erro.
  Future<void> logEvent(String message) async {
    if (!isSupported || !_initialized) return;
    await _crashlytics.log(message);
  }

  /// Registra um erro não fatal com contexto opcional.
  Future<void> recordNonFatalError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {
    if (!isSupported || !_initialized) return;
    await _crashlytics.recordError(
      error,
      stackTrace,
      reason: reason,
      fatal: false,
    );
  }

  /// Gatilho exclusivo de desenvolvimento para validar a recepção no console
  /// do Firebase (tipo de erro, momento, versão do app e stack trace).
  Future<void> triggerTestOccurrence({
    String contextNote = 'Teste manual de ocorrência - Batalha dos Elementos',
  }) async {
    if (!canTest) {
      throw StateError('Teste disponível apenas em builds debug compatíveis.');
    }

    await _crashlytics.setCrashlyticsCollectionEnabled(true);
    await _crashlytics.log(contextNote);

    try {
      throw StateError(
        'Ocorrencia de teste controlada no Firebase Crashlytics ($contextNote)',
      );
    } catch (error, stackTrace) {
      await _crashlytics.recordError(
        error,
        stackTrace,
        reason: 'Teste de integracao do Crashlytics em desenvolvimento',
        fatal: false,
      );
    }
  }
}