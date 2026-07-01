import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercado_na_palma/app/app.dart';

void main() {
  testWidgets('redireciona usuário não autenticado para o login',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MercadoNaPalmaApp()));
    await tester.pumpAndSettle();

    expect(find.text('Mercado na Palma da Mão'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Cadastrar empresa'), findsOneWidget);
  });
}
