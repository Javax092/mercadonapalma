import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercado_na_palma/features/products/presentation/products_page.dart';
import 'package:mercado_na_palma/shared/providers/auth_providers.dart';
import 'package:mercado_na_palma/shared/providers/product_providers.dart';

import '../test_helpers.dart';

void main() {
  for (final width in [320.0, 360.0, 390.0, 430.0, 768.0, 1200.0]) {
    testWidgets('catálogo renderiza sem exceção em ${width.toInt()}px',
        (tester) async {
      await setTestSize(tester, width);
      await tester.pumpWidget(
        testApp(
          const ProductsPage(),
          overrides: <Override>[
            authControllerProvider.overrideWith(
              (ref) => TestAuthController(owner),
            ),
            productsProvider.overrideWith((ref) async => [rice, beans]),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Produtos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
