import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:namuna_kafel_erp/data/mock_repositories.dart';
import 'package:namuna_kafel_erp/data/repositories.dart';
import 'package:namuna_kafel_erp/domain/models.dart';
import 'package:namuna_kafel_erp/state/auth_controller.dart';
import 'package:namuna_kafel_erp/state/cart_controller.dart';
import 'package:namuna_kafel_erp/state/currency_controller.dart';
import 'package:namuna_kafel_erp/state/theme_controller.dart';
import 'package:namuna_kafel_erp/ui/finance_screen.dart';

void main() {
  testWidgets('Moliya jurnali: qidiruv va 2 tugma bir xil balandlikda, menyu belgili', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = MockStore();
    final repos = AppRepositories(
      auth: MockAuthRepository(store), products: MockProductRepository(store),
      sales: MockSalesRepository(store), finance: MockFinanceRepository(store),
      production: MockProductionRepository(store), users: MockUserRepository(store),
      stock: MockStockRepository(store), notifications: MockNotificationRepository(store),
      customers: MockCustomerRepository(store), attendance: MockAttendanceRepository(store),
      deliveries: MockDeliveryRepository(store),
    );
    final auth = AuthController(repos.auth);
    await auth.login('admin', 'admin12345', Role.admin);
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<AppRepositories>.value(value: repos),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => CartController(repos.sales)),
        ChangeNotifierProvider(create: (_) => CurrencyController()),
        ChangeNotifierProvider(create: (_) => ThemeController()),
      ],
      child: const MaterialApp(home: Scaffold(body: FinanceScreen())),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('📋 Kirim-chiqimlar jurnali'));
    await tester.pumpAndSettle();

    final search = find.widgetWithText(TextField, 'Izoh, kategoriya yoki mas’ul bo‘yicha qidiruv...');
    final type = find.byKey(const ValueKey('finance_type_menu'));
    final period = find.byKey(const ValueKey('finance_period_menu'));
    final h = tester.getSize(search).height;
    expect(h, 44);
    expect(tester.getSize(type).height, h);
    expect(tester.getSize(period).height, h);
    expect(tester.getTopLeft(type).dy, tester.getTopLeft(search).dy); // bir qatorda tekis
    // Ko'rinadigan chegara (InputDecorator) ham to'liq 44: tugmalar pastroq ko'rinmasin
    final border = find.descendant(of: search, matching: find.byType(InputDecorator));
    expect(tester.getSize(border).height, h);
    expect(tester.getTopLeft(border).dy, tester.getTopLeft(type).dy);

    await tester.tap(type);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_upward_rounded), findsWidgets); // menyuda belgilar
    await tester.tap(find.text('Faqat Chiqimlar').last);
    await tester.pumpAndSettle();
    expect(find.descendant(of: type, matching: find.text('Faqat Chiqimlar')), findsOneWidget);

    await tester.tap(period);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bugun').last);
    await tester.pumpAndSettle();
    expect(find.descendant(of: period, matching: find.text('Bugun')), findsOneWidget);
  });
}
