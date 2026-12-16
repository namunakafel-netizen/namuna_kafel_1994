import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:namuna_kafel_erp/data/mock_repositories.dart';
import 'package:namuna_kafel_erp/data/repositories.dart';
import 'package:namuna_kafel_erp/data/work_state_store.dart';
import 'package:namuna_kafel_erp/domain/models.dart';
import 'package:namuna_kafel_erp/state/auth_controller.dart';
import 'package:namuna_kafel_erp/state/cart_controller.dart';
import 'package:namuna_kafel_erp/state/currency_controller.dart';
import 'package:namuna_kafel_erp/state/theme_controller.dart';
import 'package:namuna_kafel_erp/ui/dashboard_screen.dart';
import 'package:namuna_kafel_erp/ui/finance_screen.dart';
import 'package:namuna_kafel_erp/ui/home_shell.dart';
import 'package:namuna_kafel_erp/ui/pos_screen.dart';
import 'package:namuna_kafel_erp/ui/sales_history_screen.dart';
import 'package:namuna_kafel_erp/ui/debts_screen.dart';
import 'package:namuna_kafel_erp/ui/production_screen.dart';

AppRepositories _makeRepos() {
  final store = MockStore();
  return AppRepositories(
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
}

void main() {
  testWidgets('Asosiy oyna kartalari va tezkor tugmalar to‘g‘ri bo‘lim kalitlarini yuboradi', (tester) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repos = _makeRepos();
    final authCtrl = AuthController(repos.auth);
    await authCtrl.login('admin', 'admin123', Role.admin);
    final navLog = <String>[];

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppRepositories>.value(value: repos),
          ChangeNotifierProvider.value(value: authCtrl),
          ChangeNotifierProvider(create: (_) => CartController(repos.sales)),
          ChangeNotifierProvider(create: (_) => CurrencyController()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: DashboardScreen(onNavigate: navLog.add),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Top 4 stat cards
    await tester.tap(find.text('Jami Savdolar (Daromad)'));
    await tester.tap(find.text('Kassaga Tushgan Pul'));
    await tester.tap(find.text('Qarzdorlik (Nasiya)'));
    await tester.tap(find.text('Sof Foyda'));

    // Ombor Holati va Mahsulotlar -> "Barchasi →"
    await tester.ensureVisible(find.text('Barchasi →'));
    await tester.tap(find.text('Barchasi →'));

    // Savdolar & Buyurtmalar -> "Savdoga o‘tish" (sotuvlar bo‘sh bo‘lganda) yoki "Barchasi (...)"
    final goPos = find.text('Savdoga o‘tish');
    if (goPos.evaluate().isNotEmpty) {
      await tester.ensureVisible(goPos.first);
      await tester.tap(goPos.first);
    }

    // Topshiriqlar Nazorati -> "Barcha topshiriqlar"
    await tester.ensureVisible(find.text('Barcha topshiriqlar'));
    await tester.tap(find.text('Barcha topshiriqlar'));

    expect(
      navLog,
      [
        'sales',
        'finance',
        'debts',
        'finance',
        'products',
        if (goPos.evaluate().isNotEmpty) 'pos',
        'production',
      ],
    );
  });

  testWidgets('HomeShell ichida Asosiy oyna kartalari Savdo (POS) ga emas, tegishli sahifalarga o‘tadi', (tester) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repos = _makeRepos();
    final authCtrl = AuthController(repos.auth);
    await authCtrl.login('admin', 'admin123', Role.admin);
    final user = authCtrl.user!;
    WorkStateStore.clearTemporaryWorkState(user.id);
    addTearDown(() => WorkStateStore.clearTemporaryWorkState(user.id));

    Widget wrapShell() => MultiProvider(
          providers: [
            Provider<AppRepositories>.value(value: repos),
            ChangeNotifierProvider.value(value: authCtrl),
            ChangeNotifierProvider(create: (_) => CartController(repos.sales)),
            ChangeNotifierProvider(create: (_) => CurrencyController()),
            ChangeNotifierProvider(create: (_) => ThemeController()),
          ],
          child: MaterialApp(home: HomeShell(user: user)),
        );

    // 1. "Kassaga Tushgan Pul" -> FinanceScreen
    await tester.pumpWidget(wrapShell());
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find.text('Kassaga Tushgan Pul').evaluate().isNotEmpty) break;
    }
    expect(find.byType(DashboardScreen), findsOneWidget);
    await tester.tap(find.text('Kassaga Tushgan Pul'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(FinanceScreen), findsOneWidget);
    expect(find.byType(PosScreen), findsNothing);

    // Asosiy oynaga qaytib: 2. "Jami Savdolar (Daromad)" -> SalesHistoryScreen
    await tester.tap(find.text('Asosiy oyna').first);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find.text('Jami Savdolar (Daromad)').evaluate().isNotEmpty) break;
    }
    await tester.tap(find.text('Jami Savdolar (Daromad)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SalesHistoryScreen), findsOneWidget);
    expect(find.byType(PosScreen), findsNothing);

    // Asosiy oynaga qaytib: 3. "Qarzdorlik (Nasiya)" -> DebtsScreen
    await tester.tap(find.text('Asosiy oyna').first);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find.text('Qarzdorlik (Nasiya)').evaluate().isNotEmpty) break;
    }
    await tester.tap(find.text('Qarzdorlik (Nasiya)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(DebtsScreen), findsOneWidget);

    // Asosiy oynaga qaytib: 4. "Barcha topshiriqlar" -> ProductionScreen
    await tester.tap(find.text('Asosiy oyna').first);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find.text('Barcha topshiriqlar').evaluate().isNotEmpty) break;
    }
    await tester.ensureVisible(find.text('Barcha topshiriqlar'));
    await tester.tap(find.text('Barcha topshiriqlar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ProductionScreen), findsOneWidget);
  });

  testWidgets('Asosiy oyna davr tanlashda Bugun va Kalendar orqali ixtiyoriy kun ishlaydi', (tester) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repos = _makeRepos();
    final authCtrl = AuthController(repos.auth);
    await authCtrl.login('admin', 'admin123', Role.admin);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppRepositories>.value(value: repos),
          ChangeNotifierProvider.value(value: authCtrl),
          ChangeNotifierProvider(create: (_) => CartController(repos.sales)),
          ChangeNotifierProvider(create: (_) => CurrencyController()),
        ],
        child: const MaterialApp(
          home: Scaffold(body: DashboardScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 1. Savdo Dinamikasi menyusida Bugun va Kalendar mavjudligini tekshirish
    await tester.tap(find.byTooltip('Davrni tanlash'));
    await tester.pumpAndSettle();
    expect(find.text('Bugun'), findsWidgets);
    expect(find.text('Haftalik'), findsWidgets);
    expect(find.text('Oylik'), findsWidgets);
    expect(find.text('Yillik'), findsWidgets);
    expect(find.text('Kalendar'), findsWidgets);

    // "Bugun" ni tanlash -> Bugun bo'yicha soatbay sotuv ko'rinadi
    await tester.tap(find.text('Bugun').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Bugungi soatbay'), findsOneWidget);

    // 2. Kalendardan ixtiyoriy kun (kechagi kun: MockStore da 850 000 so'm sotuv bor) tanlash
    final now = DateTime.now();
    final yest = now.subtract(const Duration(days: 1));
    final yestStr =
        '${yest.day.toString().padLeft(2, '0')}.${yest.month.toString().padLeft(2, '0')}.${yest.year}';

    await tester.tap(find.byTooltip('Davrni tanlash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kalendar').last);
    await tester.pumpAndSettle();

    if (yest.month != now.month) {
      await tester.tap(find.byIcon(Icons.chevron_left).first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('${yest.day}').last);
    await tester.pump();
    await tester.tap(find.text('Tanlash'));
    await tester.pumpAndSettle();

    expect(find.textContaining('$yestStr bo‘yicha'), findsOneWidget);
    expect(find.textContaining('850 000'), findsWidgets);

    // 3. Yuqori KPI davr panelidan Kalendar tugmasini tanlash
    await tester.tap(find.text('Kalendar').first);
    await tester.pumpAndSettle();
    if (yest.month != now.month) {
      await tester.tap(find.byIcon(Icons.chevron_left).first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('${yest.day}').last);
    await tester.pump();
    await tester.tap(find.text('Tanlash'));
    await tester.pumpAndSettle();

    expect(find.text('$yestStr bo‘yicha tushum va sof foyda hisobi'), findsOneWidget);
  });
}
