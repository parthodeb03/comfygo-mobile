import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:comfygo/core/theme/theme.dart';
import 'package:comfygo/models/models.dart';
import 'package:comfygo/features/packages/screens/packages_screen.dart';
import 'package:comfygo/services/services.dart';
import 'package:comfygo/state/service_providers.dart';
import 'package:comfygo/state/auth_provider.dart';

class _NoPkg implements PackageService {
  @override
  dynamic noSuchMethod(Invocation i) =>
      Future<List<Package>>.value(Package.predefinedPackages);
  @override
  Future<UserPackage?> getMyPackage() async => null;
  @override
  Future<UserPackage?> subscribeToPackage({
    required int packageId,
    required String paymentMethod,
    String? cardNumber,
    String? expiryDate,
    String? cvv,
  }) async => UserPackage(
    id: 1,
    userId: 1,
    packageId: packageId,
    package: Package.predefinedPackages.firstWhere((p) => p.id == packageId),
    status: PackageStatus.active,
    startDate: DateTime(2026),
    endDate: DateTime(2027),
    createdAt: DateTime(2026),
  );
  @override
  Future<UserPackage?> upgradePackage({
    required int newPackageId,
    required String paymentMethod,
    String? cardNumber,
    String? expiryDate,
    String? cvv,
  }) async => subscribeToPackage(
    packageId: newPackageId,
    paymentMethod: paymentMethod,
  );
  @override
  Future<bool> cancelPackage() async => true;
}

Future<void> _pump(WidgetTester t, {double w = 320, double h = 900, double ts = 1.0, double kb = 0}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  t.view.viewInsets = FakeViewPadding(bottom: kb);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(t.view.resetViewInsets);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(User(
          id: 1, email: 'a@b.c', fullName: 'A B', phone: '', role: UserRole.tourist,
          createdAt: DateTime(2026), nationality: 'Bangladeshi')),
        packageServiceProvider.overrideWithValue(_NoPkg()),
      ],
      child: MaterialApp(
        theme: OneUITheme.lightTheme,
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(ts)),
          child: child!,
        ),
        home: const PackagesScreen(),
      ),
    ),
  );
  await t.pumpAndSettle();
  expect(t.takeException(), isNull, reason: 'initial');
}

void main() {
  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (call) async => call.method == 'check' ? <String>['wifi'] : null,
    );
  });

  testWidgets('card dialog overflow: 320w landscape 390h big text + keyboard',
      (t) async {
    await _pump(t, w: 844, h: 390, ts: 1.6);
    // select Pro (paid) then buy
    await t.ensureVisible(find.byKey(const Key('package-pro')));
    await t.ensureVisible(find.byKey(const Key('package-pro')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('package-pro')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('subscribe-button')));
    await t.pumpAndSettle();
    expect(find.text('Payment details'), findsOneWidget);
    expect(t.takeException(), isNull, reason: 'dialog small landscape');
    // simulate keyboard open
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: 'dialog keyboard open');
    // tap Pay with empty fields -> validation errors appear
    await t.tap(find.text('Pay'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: 'after failed validation');
    // scroll dialog content to bottom
    final scroll = find.byType(Scrollable).last;
    await t.drag(scroll, const Offset(0, -500));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: 'scrolled to bottom');
  });

  testWidgets('card dialog at 320w x 900h, text 1.6, keyboard open',
      (t) async {
    await _pump(t, ts: 1.6);
    await t.ensureVisible(find.byKey(const Key('package-pro')));
    await t.ensureVisible(find.byKey(const Key('package-pro')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('package-pro')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('subscribe-button')));
    await t.pumpAndSettle();
    t.view.viewInsets = const FakeViewPadding(bottom: 320);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: '320w keyboard');
    await t.tap(find.text('Pay'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: '320w validation');
    final scroll = find.byType(Scrollable).last;
    await t.drag(scroll, const Offset(0, -500));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: '320w scrolled');
  });

  testWidgets('buy flow completes: pay valid card, toast shown', (t) async {
    await _pump(t);
    await t.ensureVisible(find.byKey(const Key('package-pro')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('package-pro')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('subscribe-button')));
    await t.pumpAndSettle();
    await t.enterText(
        find.byKey(const Key('sub-card-number')), '4242 4242 4242 4242');
    await t.enterText(find.byKey(const Key('sub-card-expiry')), '12/28');
    await t.enterText(find.byKey(const Key('sub-card-cvv')), '123');
    await t.pumpAndSettle();
    await t.tap(find.text('Pay'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: 'after pay');
    expect(find.textContaining('Subscribed to'), findsOneWidget);
  });

  testWidgets('button labels capitalize tier names', (t) async {
    await _pump(t);
    expect(find.text('Subscribe to Basic'), findsOneWidget);
    await t.tap(find.byKey(const Key('package-pro')));
    await t.pumpAndSettle();
    expect(find.text('Subscribe to Pro'), findsOneWidget);
    expect(find.text('Subscribe to pro'), findsNothing);
    await t.ensureVisible(find.byKey(const Key('package-premium')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('package-premium')));
    await t.pumpAndSettle();
    expect(find.text('Subscribe to Premium'), findsOneWidget);
    expect(find.text('Subscribe to premium'), findsNothing);
  });

  testWidgets('sandbox fill button fills valid card and pays', (t) async {
    await _pump(t);
    await t.tap(find.byKey(const Key('package-pro')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('subscribe-button')));
    await t.pumpAndSettle();
    // Visible sandbox help in the dialog
    expect(find.textContaining('4242 4242 4242 4242'), findsWidgets);
    // Fill affordance populates all three fields locally
    await t.ensureVisible(find.byKey(const Key('sub-fill-sandbox-card')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('sub-fill-sandbox-card')));
    await t.pumpAndSettle();
    expect(
      t.widget<TextFormField>(find.byKey(const Key('sub-card-number')))
          .controller!.text,
      '4242 4242 4242 4242',
    );
    expect(
      t.widget<TextFormField>(find.byKey(const Key('sub-card-expiry')))
          .controller!.text,
      '12/28',
    );
    expect(
      t.widget<TextFormField>(find.byKey(const Key('sub-card-cvv')))
          .controller!.text,
      '123',
    );
    await t.tap(find.text('Pay'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.textContaining('Subscribed to Pro'), findsOneWidget);
  });

  testWidgets('basic free subscribe needs no dialog', (t) async {
    await _pump(t, w: 320, ts: 1.6);
    await t.tap(find.byKey(const Key('subscribe-button')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.textContaining('Subscribed to'), findsOneWidget);
  });
}
