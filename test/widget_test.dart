import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fogo_agua_terra_ou_ar/main.dart';
import 'package:fogo_agua_terra_ou_ar/services/match_sync_service.dart';

void main() {
  testWidgets('Renderiza a tela inicial da Batalha dos Elementos',
      (WidgetTester tester) async {
    final syncService = InMemoryMatchSyncService();

    await tester.pumpWidget(
      BattleElementsApp(syncService: syncService),
    );

    expect(find.text('Batalha dos Elementos'), findsOneWidget);
    expect(find.text('Criar nova sala'), findsOneWidget);
    expect(find.text('Entrar na sala'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('COMO JOGAR'), findsOneWidget);
  });
}