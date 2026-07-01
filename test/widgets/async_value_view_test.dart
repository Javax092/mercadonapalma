import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercado_na_palma/shared/widgets/async_value_view.dart';

import '../test_helpers.dart';

void main() {
  testWidgets('exibe estado de loading', (tester) async {
    await tester.pumpWidget(
      testApp(
        const AsyncValueView<String>(
          value: AsyncLoading(),
          data: Text.new,
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('exibe estado vazio fornecido pela tela', (tester) async {
    await tester.pumpWidget(
      testApp(
        AsyncValueView<List<String>>(
          value: const AsyncData([]),
          data: (items) => Text(items.isEmpty ? 'Nenhum item' : 'Com itens'),
        ),
      ),
    );
    expect(find.text('Nenhum item'), findsOneWidget);
  });

  testWidgets('exibe estado de erro', (tester) async {
    await tester.pumpWidget(
      testApp(
        AsyncValueView<String>(
          value: AsyncError(Exception('falha controlada'), StackTrace.empty),
          data: Text.new,
        ),
      ),
    );
    expect(
      find.textContaining('Não foi possível carregar'),
      findsOneWidget,
    );
    expect(find.textContaining('falha controlada'), findsNothing);
    expect(find.textContaining('Verifique sua conexão'), findsOneWidget);
  });

  testWidgets('retry ignora toques repetidos enquanto está em andamento',
      (tester) async {
    final completer = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      testApp(
        AsyncValueView<String>(
          value: AsyncError(Exception('rede'), StackTrace.empty),
          data: Text.new,
          onRetry: () {
            calls++;
            return completer.future;
          },
        ),
      ),
    );

    await tester.tap(find.text('Tentar novamente'));
    await tester.pump();
    await tester.tap(find.text('Tentando novamente...'));
    expect(calls, 1);

    completer.complete();
    await tester.pump();
  });

  testWidgets('conclusão do retry após desmontagem não gera exceção',
      (tester) async {
    final completer = Completer<void>();
    await tester.pumpWidget(
      testApp(
        AsyncValueView<String>(
          value: AsyncError(Exception('rede'), StackTrace.empty),
          data: Text.new,
          onRetry: () => completer.future,
        ),
      ),
    );
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpWidget(const SizedBox());
    completer.complete();
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
