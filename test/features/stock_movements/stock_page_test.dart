import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mercado_na_palma/features/stock_movements/presentation/stock_page.dart';
import 'package:mercado_na_palma/features/products/data/products_repository.dart';
import 'package:mercado_na_palma/features/stock_movements/data/stock_movements_repository.dart';
import 'package:mercado_na_palma/features/stock_movements/domain/stock_service.dart';
import 'package:mercado_na_palma/shared/models/stock_movement.dart';
import 'package:mercado_na_palma/shared/providers/auth_providers.dart';
import 'package:mercado_na_palma/shared/providers/company_providers.dart';
import 'package:mercado_na_palma/shared/providers/product_providers.dart';
import 'package:mercado_na_palma/shared/providers/stock_providers.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../test_helpers.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  List<Override> overrides() => [
        authControllerProvider.overrideWith(
          (ref) => TestAuthController(owner),
        ),
        currentCompanyProvider.overrideWith((ref) async => company),
        activeProductsProvider.overrideWith((ref) async => [rice]),
        recentMovementsProvider.overrideWith(
          (ref) async => <StockMovement>[movement],
        ),
      ];

  testWidgets('apresenta entrada, saída e ajuste', (tester) async {
    await tester.pumpWidget(
      testApp(const StockPage(), overrides: overrides()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Entrada'), findsWidgets);
    expect(find.text('Saída'), findsOneWidget);
    expect(find.text('Ajuste'), findsOneWidget);
    expect(find.text('Arroz 5kg'), findsWidgets);
  });

  testWidgets('bloqueia visualmente saída superior ao saldo', (tester) async {
    await tester.pumpWidget(
      testApp(const StockPage(), overrides: overrides()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saída'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Quantidade'), '11');
    await tester.pump();

    expect(find.textContaining('Estoque insuficiente'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton).last);
    expect(button.onPressed, isNull);
  });

  testWidgets('ajuste redutor exige justificativa', (tester) async {
    await tester.pumpWidget(
      testApp(const StockPage(), overrides: overrides()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajuste'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Novo estoque'), '5');
    await tester.pump();

    expect(find.text('Justificativa necessária'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton).last);
    expect(button.onPressed, isNull);
  });

  testWidgets('quantidade zero é rejeitada antes do backend', (tester) async {
    await setTestSize(tester, 800, height: 1200);
    await tester.pumpWidget(
      testApp(const StockPage(), overrides: overrides()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Quantidade'), '0');
    await tester.tap(find.text('Registrar entrada').last);
    await tester.pump();
    expect(find.text('Informe uma quantidade maior que zero.'), findsOneWidget);
  });

  testWidgets('ajuste redutor permite cancelar a confirmação', (tester) async {
    final service = _RecordingStockService();
    await setTestSize(tester, 800, height: 1200);
    await tester.pumpWidget(
      testApp(
        const StockPage(),
        overrides: [
          ...overrides(),
          stockServiceProvider.overrideWithValue(service),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajuste'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Novo estoque'), '5');
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextField, 'Justificativa (obrigatória)'),
      'Contagem física',
    );
    final adjustButton = find.byKey(const Key('stock-submit-button'));
    await Scrollable.ensureVisible(tester.element(adjustButton.first));
    await tester.pump();
    await tester.tap(adjustButton.first);
    await tester.pumpAndSettle();
    expect(find.text('Confirmar redução de estoque?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(service.calls, 0);
  });

  testWidgets('ajuste redutor confirmado registra uma vez', (tester) async {
    final service = _RecordingStockService();
    await setTestSize(tester, 800, height: 1200);
    await tester.pumpWidget(
      testApp(
        const StockPage(),
        overrides: [
          ...overrides(),
          stockServiceProvider.overrideWithValue(service),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajuste'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Novo estoque'), '5');
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextField, 'Justificativa (obrigatória)'),
      'Contagem física',
    );
    final adjustButton = find.byKey(const Key('stock-submit-button'));
    await Scrollable.ensureVisible(tester.element(adjustButton.first));
    await tester.pump();
    await tester.tap(adjustButton.first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar ajuste'));
    await tester.pumpAndSettle();
    expect(service.calls, 1);
  });
}

class _RecordingStockService extends StockService {
  _RecordingStockService()
      : super(
          ProductsRepository(PocketBase('http://test.invalid')),
          StockMovementsRepository(PocketBase('http://test.invalid')),
        );

  int calls = 0;

  @override
  Future<void> registerMovement({
    required String companyId,
    required String productId,
    required String type,
    required double quantity,
    required String userId,
    String? reason,
    double? unitCost,
  }) async {
    calls++;
  }
}
