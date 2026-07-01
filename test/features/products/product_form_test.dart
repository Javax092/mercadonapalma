import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercado_na_palma/features/products/presentation/product_form_page.dart';
import 'package:mercado_na_palma/shared/providers/auth_providers.dart';

import '../../test_helpers.dart';

void main() {
  testWidgets('formulário novo apresenta os campos existentes', (tester) async {
    await setTestSize(tester, 800, height: 1200);
    await tester.pumpWidget(
      testApp(
        const ProductFormPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
        ],
      ),
    );

    expect(find.text('Novo produto'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Nome'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Código de barras'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Preço de custo'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Preço de venda'), findsOneWidget);
    expect(find.byIcon(Icons.save_outlined), findsOneWidget);
  });

  testWidgets('nome vazio é bloqueado antes de acessar o backend',
      (tester) async {
    await setTestSize(tester, 800, height: 1200);
    await tester.pumpWidget(
      testApp(
        const ProductFormPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
        ],
      ),
    );

    await tester.tap(find.byIcon(Icons.save_outlined));
    await tester.pump();
    expect(find.text('Informe o nome do produto.'), findsOneWidget);
  });

  testWidgets('valor numérico inválido apresenta mensagem inline',
      (tester) async {
    await setTestSize(tester, 800, height: 1200);
    await tester.pumpWidget(
      testApp(
        const ProductFormPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
        ],
      ),
    );
    await tester.enterText(find.widgetWithText(TextField, 'Nome'), 'Café');
    await tester.enterText(
      find.widgetWithText(TextField, 'Preço de custo'),
      'valor',
    );
    await tester.tap(find.byIcon(Icons.save_outlined));
    await tester.pump();
    expect(find.text('Informe um número válido.'), findsOneWidget);
  });

  testWidgets('formulário permanece utilizável com teclado aberto em 320px',
      (tester) async {
    await setTestSize(tester, 320, height: 640);
    await tester.pumpWidget(
      testApp(
        const ProductFormPage(),
        overrides: [
          authControllerProvider.overrideWith(
            (ref) => TestAuthController(owner),
          ),
        ],
      ),
    );
    await tester.showKeyboard(find.widgetWithText(TextField, 'Nome'));
    await tester.pump();
    expect(find.text('Novo produto'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final list = tester.widget<ListView>(find.byType(ListView));
    expect(
      list.keyboardDismissBehavior,
      ScrollViewKeyboardDismissBehavior.onDrag,
    );
  });
}
