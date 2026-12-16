import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:namuna_kafel_erp/data/local_security_store.dart';
import 'package:namuna_kafel_erp/data/local_storage_service.dart';
import 'package:namuna_kafel_erp/data/mock_repositories.dart';
import 'package:namuna_kafel_erp/data/repositories.dart';
import 'package:namuna_kafel_erp/data/work_state_store.dart';
import 'package:namuna_kafel_erp/state/app_lock_controller.dart';
import 'package:namuna_kafel_erp/state/auth_controller.dart';
import 'package:namuna_kafel_erp/state/cart_controller.dart';
import 'package:namuna_kafel_erp/state/currency_controller.dart';
import 'package:namuna_kafel_erp/state/theme_controller.dart';
import 'package:namuna_kafel_erp/ui/home_shell.dart';
import 'package:namuna_kafel_erp/ui/login_screen.dart';
import 'package:namuna_kafel_erp/ui/pin_lock_screen.dart';

AppRepositories _makeRepos(MockStore store) => AppRepositories(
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

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorageService.init();
  });

  test('PIN kodlar ochiq matnda emas, faqat xesh ko‘rinishida saqlanadi', () {
    const uid = 98765;
    LocalSecurityStore.removePin(uid);
    LocalSecurityStore.savePin(userId: uid, pin: '4829', enabled: true);

    final raw = LocalStorageService.getString('namuna_kafel_security_v1') ?? '';
    expect(raw, isNot(contains('4829')));
    expect(raw, contains('pin_hash'));
    expect(raw, contains('s256\$'));

    expect(LocalSecurityStore.verifyPin(uid, '4829'), isTrue);
    expect(LocalSecurityStore.verifyPin(uid, '1234'), isFalse);
    expect(LocalSecurityStore.verifyPin(uid, '0000'), isFalse);

    LocalSecurityStore.removePin(uid);
  });

  test('Eski ochiq matnli PIN avtomatik xeshga o‘tkaziladi', () {
    const uid = 98766;
    final seeded = jsonEncode({
      'pins': {
        '$uid': {'pin': '7319', 'enabled': true}
      }
    });
    LocalStorageService.setString('namuna_kafel_security_v1', seeded);

    expect(LocalSecurityStore.verifyPin(uid, '7319'), isTrue);
    final migrated = LocalStorageService.getString('namuna_kafel_security_v1') ?? '';
    expect(migrated, isNot(contains('7319')));
    expect(migrated, contains('pin_hash'));
    LocalSecurityStore.removePin(uid);
  });

  testWidgets('Admin xodimni bloklaganda 5 soniyaga yetmasdan ilovadan chiqarilib login so‘raladi', (tester) async {
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = MockStore();
    final repos = _makeRepos(store);
    final authCtrl = AuthController(repos.auth);
    final lockCtrl = AppLockController(inactiveDebounce: Duration.zero);
    addTearDown(() {
      authCtrl.dispose();
      lockCtrl.dispose();
    });

    // Kassir hisobiga kirish
    final cashierRec = store.users['kassir']!;
    await authCtrl.login(cashierRec.user.username, cashierRec.password);
    expect(authCtrl.user, isNotNull);
    final empId = authCtrl.user!.id;
    WorkStateStore.clearAll(empId);
    addTearDown(() => WorkStateStore.clearAll(empId));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppRepositories>.value(value: repos),
          ChangeNotifierProvider<AuthController>.value(value: authCtrl),
          ChangeNotifierProvider<AppLockController>.value(value: lockCtrl),
          ChangeNotifierProvider(create: (_) => CartController(repos.sales)),
          ChangeNotifierProvider(create: (_) => CurrencyController()),
          ChangeNotifierProvider(create: (_) => ThemeController()),
        ],
        child: MaterialApp(
          navigatorKey: rootNavigatorKey,
          home: Consumer<AuthController>(
            builder: (_, auth, __) => auth.user == null
                ? const LoginScreen()
                : HomeShell(user: auth.user!),
          ),
          builder: (_, child) => Consumer2<AuthController, AppLockController>(
            builder: (_, auth, lock, __) {
              if (lock.currentUser?.id != auth.user?.id) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  lock.syncUser(auth.user);
                });
              }
              final isLocked = auth.user != null && lock.isLocked;
              return Stack(
                children: [
                  if (child != null) child,
                  if (isLocked) PinLockScreen(user: auth.user!),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();

    // Hatto PIN qulf ekrani ochiq bo'lganida ham bloklash tekshiruvi ishlaydi
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(PinLockScreen), findsOneWidget);

    // Admin xodimni bloklaydi (isActive = false)
    await repos.users.update(empId, isActive: false);

    // 4 soniya ichida (< 5s!) HomeShell va PinLockScreen yopilib LoginScreen chiqishi shart
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();

    expect(authCtrl.user, isNull);
    expect(find.byType(HomeShell), findsNothing);
    expect(find.byType(PinLockScreen), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.textContaining('bloklangan'), findsOneWidget);

    // Xodim endi eski hisob bilan qayta kira olmaydi
    await authCtrl.login(cashierRec.user.username, cashierRec.password);
    expect(authCtrl.user, isNull);
  });
}
