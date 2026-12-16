import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:namuna_kafel_erp/core/theme.dart';
import 'package:namuna_kafel_erp/data/mock_repositories.dart';
import 'package:namuna_kafel_erp/data/repositories.dart';
import 'package:namuna_kafel_erp/domain/models.dart';
import 'package:namuna_kafel_erp/state/auth_controller.dart';
import 'package:namuna_kafel_erp/state/cart_controller.dart';
import 'package:namuna_kafel_erp/state/currency_controller.dart';
import 'package:namuna_kafel_erp/ui/pos_screen.dart';

class _FakeSales implements SalesRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const kafel = Product(
    id: 1,
    sku: 'KAF-1',
    name: 'Kafel 60x60',
    category: 'Kafel',
    unit: 'm2',
    price: 120000,
    costPrice: 90000,
    stock: 100,
  );
  const kley = Product(
    id: 2,
    sku: 'KLEY-1',
    name: 'Kley',
    category: 'Kley',
    unit: 'dona',
    price: 50000,
    costPrice: 40000,
    stock: 100,
  );

  late CartController cart;
  setUp(() => cart = CartController(_FakeSales()));

  test('Qalamcha narxi: farq aksiya bo‘lib hisoblanadi va jami kamayadi', () {
    cart.add(kafel, quantity: 10);
    cart.add(kley, quantity: 2);
    expect(cart.total, 1300000);
    expect(cart.promoDiscount, 0);

    cart.setManualPrice(cart.lines.first, 100000); // 120 000 -> 100 000
    expect(cart.lines.first.unitPrice, 100000);
    expect(cart.lines.first.promoDiscount, 200000); // 20 000 x 10 m2
    expect(cart.promoDiscount, 200000);
    expect(cart.total, 1100000);
    expect(cart.total + cart.promoDiscount, 1300000); // asl summa

    // Miqdor o'zgarsa aksiya ham qayta hisoblanadi
    cart.update(cart.lines.first, quantity: 5);
    expect(cart.promoDiscount, 100000);
  });

  test('Asosiy narxga qaytarish aksiyani olib tashlaydi', () {
    cart.add(kafel, quantity: 3);
    final l = cart.lines.first;
    cart.setManualPrice(l, 110000);
    expect(cart.promoDiscount, 30000);

    cart.setManualPrice(l, l.basePrice);
    expect(l.manualPrice, isFalse);
    expect(l.unitPriceOverride, isNull);
    expect(cart.promoDiscount, 0);
    expect(cart.total, 360000);
  });

  test('Xizmat narxi (unitPriceOverride) aksiya hisoblanmaydi', () {
    cart.add(kafel, quantity: 2);
    cart.update(cart.lines.first, unitPriceOverride: 50000);
    expect(cart.lines.first.manualPrice, isFalse);
    expect(cart.promoDiscount, 0);
  });

  test('Kechiktirilgan savat va JSON qalamcha narxini saqlaydi', () {
    cart.add(kafel, quantity: 4);
    cart.setManualPrice(cart.lines.first, 100000);

    final restored = CartLine.fromJson(cart.lines.first.toJson());
    expect(restored.manualPrice, isTrue);
    expect(restored.promoDiscount, 80000);

    cart.holdCurrentCart();
    cart.restoreHeldCart(cart.heldCarts.first);
    expect(cart.promoDiscount, 80000);
  });

  test('Pachka/dona birliklarida aksiya va tannarxdan past holatni tekshirish', () async {
    const pachkaTile = Product(
      id: 3,
      sku: 'PACH-1',
      name: 'Kafel Pachka',
      category: 'Kafel',
      unit: 'm2',
      boxPieces: 4,
      boxM2: 1.44,
      price: 120000,
      costPrice: 90000,
      stock: 50,
    );
    cart.add(pachkaTile, quantity: 2);
    final line = cart.lines.first;
    cart.update(line, inPachka: true, quantity: 2); // 2 pachka = 2.88 m2
    expect(line.baseQty, 2.88);

    // 10 000 so'm pasaytirilsa -> 10 000 * 2.88 = 28 800 so'm aksiya
    cart.setManualPrice(line, 110000);
    expect(line.promoDiscount, closeTo(28800, 0.01));
    expect(cart.promoDiscount, closeTo(28800, 0.01));
    expect(line.isBelowCost, isFalse);
    expect(cart.hasBelowCost, isFalse);

    // Tannarxning o'zida (90 000) ruxsat etiladi
    cart.setManualPrice(line, 90000);
    expect(line.isBelowCost, isFalse);

    // Tannarxdan pastga (85 000 < 90 000) tushsa sotuv bloklanadi
    cart.setManualPrice(line, 85000);
    expect(line.isBelowCost, isTrue);
    expect(cart.hasBelowCost, isTrue);

    await expectLater(
      () => cart.checkout(paid: cart.total),
      throwsStateError,
    );
    expect(cart.lines, hasLength(1));
  });

  testWidgets('POS savatda qalamcha bilan narx tannarxdan pastga tushsa mahsulot qizil bo‘lib sotuv bloklanadi', (tester) async {
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = MockStore();
    final repos = AppRepositories(
      auth: MockAuthRepository(store),
      products: MockProductRepository(store),
      sales: MockSalesRepository(store),
      finance: MockFinanceRepository(store),
      production: MockProductionRepository(store),
      users: MockUserRepository(store),
      stock: MockStockRepository(store),
      notifications: MockNotificationRepository(store),
      customers: MockCustomerRepository(store),
      attendance: MockAttendanceRepository(store),
      deliveries: MockDeliveryRepository(store),
    );
    final cartCtrl = CartController(repos.sales);
    const tile = Product(
      id: 1,
      sku: 'KAF-1',
      name: 'Angola Marmar',
      category: 'Marmar',
      unit: 'm2',
      price: 180000,
      costPrice: 120000,
      stock: 50,
    );
    cartCtrl.add(tile, quantity: 5);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppRepositories>.value(value: repos),
          ChangeNotifierProvider(create: (_) => AuthController(repos.auth)),
          ChangeNotifierProvider<CartController>.value(value: cartCtrl),
          ChangeNotifierProvider(create: (_) => CurrencyController()),
        ],
        child: const MaterialApp(
          home: Scaffold(body: PosScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Savatdagi qalamcha ikonkasini bosish
    final editBtn = find.byIcon(Icons.edit_rounded);
    expect(editBtn, findsOneWidget);
    await tester.tap(editBtn);
    await tester.pumpAndSettle();

    // Tannarxdan (120 000) past narx (100 000) kiritish
    await tester.enterText(
      find.widgetWithText(TextField, 'Sotish narxi (1 m² uchun)'),
      '100000',
    );
    await tester.pump();

    expect(find.textContaining('tannarxdan past'), findsOneWidget);
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    // Aksiya yozuvi: (180 000 - 100 000) * 5 = 400 000 so'm
    expect(cartCtrl.promoDiscount, 400000);
    expect(cartCtrl.hasBelowCost, isTrue);

    // Mahsulot qizil tusda ko'rinadi va ogohlantirish chiqadi
    expect(find.textContaining('Tannarxdan past'), findsWidgets);
    final dangerContainers = tester.widgetList<Container>(find.byType(Container)).where((c) {
      final dec = c.decoration;
      return dec is BoxDecoration && dec.color == const Color(0xFFFEE2E2);
    });
    expect(dangerContainers, isNotEmpty);

    // "To'lovni qabul qilish" tugmasi o'chirilgan (null onPressed)
    final payBtnFinder = find.ancestor(
      of: find.text('To‘lovni qabul qilish'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    expect(payBtnFinder, findsOneWidget);
    final payBtn = tester.widget<ButtonStyleButton>(payBtnFinder);
    expect(payBtn.onPressed, isNull);
    expect(AppColors.danger, isNotNull);
  });

  testWidgets('Sotish narxi va ayriladigan summa inputlari o‘zaro proporsional o‘zgaradi', (tester) async {
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = MockStore();
    final repos = AppRepositories(
      auth: MockAuthRepository(store),
      products: MockProductRepository(store),
      sales: MockSalesRepository(store),
      finance: MockFinanceRepository(store),
      production: MockProductionRepository(store),
      users: MockUserRepository(store),
      stock: MockStockRepository(store),
      notifications: MockNotificationRepository(store),
      customers: MockCustomerRepository(store),
      attendance: MockAttendanceRepository(store),
      deliveries: MockDeliveryRepository(store),
    );
    final cartCtrl = CartController(repos.sales);
    const tile = Product(
      id: 2,
      sku: 'KAF-2',
      name: 'Toshkent kafel',
      category: 'Kafel',
      unit: 'm2',
      price: 80000,
      costPrice: 50000,
      stock: 100,
    );
    cartCtrl.add(tile, quantity: 10);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppRepositories>.value(value: repos),
          ChangeNotifierProvider(create: (_) => AuthController(repos.auth)),
          ChangeNotifierProvider<CartController>.value(value: cartCtrl),
          ChangeNotifierProvider(create: (_) => CurrencyController()),
        ],
        child: const MaterialApp(
          home: Scaffold(body: PosScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byIcon(Icons.edit_rounded));
    await tester.pumpAndSettle();

    final priceFieldFinder =
        find.widgetWithText(TextField, 'Sotish narxi (1 m² uchun)');
    final deductFieldFinder =
        find.widgetWithText(TextField, 'Ayriladigan summa (jami, 10 m²)');
    expect(priceFieldFinder, findsOneWidget);
    expect(deductFieldFinder, findsOneWidget);

    // 1-input (birlik narxi) 80 000 -> 75 000 qilinsa, 2-input (jami) 50 000 bo'ladi
    await tester.enterText(priceFieldFinder, '75000');
    await tester.pump();
    expect(tester.widget<TextField>(deductFieldFinder).controller?.text, '50000');

    // 2-input (ayriladigan summa) 100 000 qilinsa, 1-input 70 000 bo'ladi
    await tester.enterText(deductFieldFinder, '100000');
    await tester.pump();
    expect(tester.widget<TextField>(priceFieldFinder).controller?.text, '70000');

    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();

    expect(cartCtrl.lines.first.unitPrice, 70000);
    expect(cartCtrl.promoDiscount, 100000);
  });
}
