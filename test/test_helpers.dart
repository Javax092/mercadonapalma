import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercado_na_palma/shared/models/app_user.dart';
import 'package:mercado_na_palma/shared/models/company.dart';
import 'package:mercado_na_palma/shared/models/product.dart';
import 'package:mercado_na_palma/shared/models/stock_movement.dart';
import 'package:mercado_na_palma/shared/providers/auth_providers.dart';

const owner = AppUser(
  id: 'owner-1',
  email: 'owner@example.com',
  name: 'Dona Maria',
  role: 'owner',
  active: true,
  companyId: 'company-1',
);

const employee = AppUser(
  id: 'employee-1',
  email: 'employee@example.com',
  name: 'João',
  role: 'employee',
  active: true,
  companyId: 'company-1',
);

const viewer = AppUser(
  id: 'viewer-1',
  email: 'viewer@example.com',
  name: 'Ana',
  role: 'viewer',
  active: true,
  companyId: 'company-1',
);

const secondOwner = AppUser(
  id: 'owner-2',
  email: 'owner2@example.com',
  name: 'Carlos',
  role: 'owner',
  active: true,
  companyId: 'company-2',
);

const company = Company(
  id: 'company-1',
  name: 'Mercado Teste',
  ownerId: 'owner-1',
  active: true,
  plan: 'free',
);

const rice = Product(
  id: 'product-1',
  companyId: 'company-1',
  name: 'Arroz 5kg',
  barcode: '789100000001',
  category: 'Mercearia',
  costPrice: 20,
  salePrice: 28,
  currentStock: 10,
  minStock: 3,
  unit: 'un',
  active: true,
);

const beans = Product(
  id: 'product-2',
  companyId: 'company-1',
  name: 'Feijão 1kg',
  category: 'Mercearia',
  costPrice: 7,
  salePrice: 10,
  currentStock: 0,
  minStock: 4,
  unit: 'un',
  active: true,
);

final movement = StockMovement(
  id: 'movement-1',
  companyId: 'company-1',
  productId: rice.id,
  productName: rice.name,
  type: 'entrada',
  quantity: 5,
  createdById: owner.id,
  created: DateTime(2026, 6, 30, 10),
  previousStock: 5,
  resultingStock: 10,
  reason: 'Compra',
);

Widget testApp(
  Widget child, {
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(body: child),
    ),
  );
}

Future<void> setTestSize(
  WidgetTester tester,
  double width, {
  double height = 900,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class TestAuthController extends StateNotifier<AuthState>
    implements AuthController {
  TestAuthController(AppUser user) : super(AuthState(user: user));

  void setUser(AppUser? user) {
    state = AuthState(user: user);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
