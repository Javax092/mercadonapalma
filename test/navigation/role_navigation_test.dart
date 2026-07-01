import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  test('owner possui permissões administrativas atuais', () {
    expect(owner.canManageProducts, isTrue);
    expect(owner.canManageUsers, isTrue);
    expect(owner.canRegisterMovements, isTrue);
  });

  test('employee não gerencia produtos mas registra movimentações', () {
    expect(employee.canManageProducts, isFalse);
    expect(employee.canManageUsers, isFalse);
    expect(employee.canRegisterMovements, isTrue);
  });

  test('viewer permanece somente leitura', () {
    expect(viewer.canManageProducts, isFalse);
    expect(viewer.canManageUsers, isFalse);
    expect(viewer.canRegisterMovements, isFalse);
  });
}
