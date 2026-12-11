// Admin panel payment approvals: filters + approve/reject/refund/void.
import 'package:comfygo/core/theme/theme.dart';
import 'package:comfygo/features/admin/screens/admin_panel_screen.dart';
import 'package:comfygo/models/models.dart';
import 'package:comfygo/services/admin_service.dart';
import 'package:comfygo/state/service_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Payment _payment({
  required int id,
  required PaymentMethod method,
  required PaymentStatus status,
  double amount = 5000,
  String? cardLastFour,
  String? walletNumber,
}) => Payment(
  id: id,
  bookingId: 100 + id,
  userId: 1,
  amount: amount,
  method: method,
  status: status,
  cardLastFour: cardLastFour,
  walletNumber: walletNumber,
  createdAt: DateTime(2026, 9, 3),
);

Payment _withStatus(Payment p, PaymentStatus status, {String? reason}) => Payment(
  id: p.id,
  bookingId: p.bookingId,
  userId: p.userId,
  amount: p.amount,
  method: p.method,
  status: status,
  transactionId: p.transactionId,
  cardLastFour: p.cardLastFour,
  walletNumber: p.walletNumber,
  notes: reason ?? p.notes,
  createdAt: p.createdAt,
);

/// Fake admin service: records approval calls, applies the same status
/// transitions the backend allows, and honors status/method filters.
class _FakeAdminService implements AdminService {
  _FakeAdminService(this.payments);

  List<Payment> payments;

  final List<(String, int, String?)> calls = [];
  String? lastStatusFilter;
  String? lastMethodFilter;

  Payment? _apply(String action, int id, String? reason, PaymentStatus next) {
    calls.add((action, id, reason));
    final index = payments.indexWhere((p) => p.id == id);
    if (index == -1) return null;
    final updated = _withStatus(payments[index], next, reason: reason);
    payments[index] = updated;
    return updated;
  }

  @override
  Future<Payment?> approvePayment(int id) async =>
      _apply('approve', id, null, PaymentStatus.completed);

  @override
  Future<Payment?> rejectPayment(int id, {String? reason}) async =>
      _apply('reject', id, reason, PaymentStatus.failed);

  @override
  Future<Payment?> refundPayment(int id, {String? reason}) async =>
      _apply('refund', id, reason, PaymentStatus.refunded);

  @override
  Future<Payment?> voidPayment(int id, {String? reason}) async =>
      _apply('void', id, reason, PaymentStatus.voided);

  @override
  Future<List<Payment>> getAllPayments({
    String? status,
    String? method,
    int page = 1,
    int limit = 20,
  }) async {
    lastStatusFilter = status;
    lastMethodFilter = method;
    return payments.where((p) {
      if (status != null && p.status.name != status) return false;
      if (method != null && p.method.name != method) return false;
      return true;
    }).toList();
  }

  @override
  Future<Map<String, dynamic>> getStats() async => {
    'users': 12,
    'bookings': 7,
    'hotels': 3,
    'guides': 2,
    'transports': 1,
    'revenue': 42500,
    'active_packages': 3,
    'pending_payments': payments
        .where((p) => p.status == PaymentStatus.pending)
        .length,
    'pending_bookings': 0,
    'tourists': 8,
    'hotel_managers': 2,
  };

  @override
  Future<List<User>> getUsers({
    String? search,
    String? role,
    int page = 1,
    int limit = 20,
  }) async => [];

  @override
  Future<List<Booking>> getAllBookings({
    String? status,
    String? type,
    int page = 1,
    int limit = 20,
  }) async => [];

  @override
  Future<List<Hotel>> getAllListings({
    String? type,
    bool? approved,
    int page = 1,
    int limit = 20,
  }) async => [];

  @override
  Future<List<UserPackage>> getUserPackages({
    int page = 1,
    int limit = 100,
  }) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_FakeAdminService> _pumpAdmin(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final fake = _FakeAdminService([
    _payment(
      id: 1,
      method: PaymentMethod.cash,
      status: PaymentStatus.pending,
      amount: 12000,
    ),
    _payment(
      id: 2,
      method: PaymentMethod.card,
      status: PaymentStatus.completed,
      amount: 3500,
      cardLastFour: '4242',
    ),
    _payment(
      id: 3,
      method: PaymentMethod.bkash,
      status: PaymentStatus.pending,
      amount: 8000,
      walletNumber: '01712345678',
    ),
  ]);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [adminServiceProvider.overrideWithValue(fake)],
      child: MaterialApp(
        theme: OneUITheme.lightTheme,
        home: const AdminPanelScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  // The Payments tab sits off-screen in the scrollable TabBar at 390px.
  await tester.ensureVisible(find.text('Payments').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Payments').first);
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('pending payments show approve/reject/void; completed shows refund', (
    tester,
  ) async {
    await _pumpAdmin(tester);

    // Pending cash #1 and pending bKash #3.
    expect(find.byKey(const Key('approve-payment-1')), findsOneWidget);
    expect(find.byKey(const Key('reject-payment-1')), findsOneWidget);
    expect(find.byKey(const Key('void-payment-1')), findsOneWidget);
    expect(find.byKey(const Key('approve-payment-3')), findsOneWidget);
    // Completed card #2: refund only (void would 409 on the backend).
    expect(find.byKey(const Key('refund-payment-2')), findsOneWidget);
    expect(find.byKey(const Key('approve-payment-2')), findsNothing);
    expect(find.byKey(const Key('void-payment-2')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('approving a pending payment marks it completed', (tester) async {
    final fake = await _pumpAdmin(tester);

    await tester.tap(find.byKey(const Key('approve-payment-1')));
    await tester.pumpAndSettle();
    expect(find.text('Approve payment?'), findsOneWidget);

    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();

    expect(fake.calls, [('approve', 1, null)]);
    expect(
      fake.payments.firstWhere((p) => p.id == 1).status,
      PaymentStatus.completed,
    );
    expect(find.text('Payment approved'), findsOneWidget);
    // After reload the row offers refund instead of approve.
    expect(find.byKey(const Key('refund-payment-1')), findsOneWidget);
    expect(find.byKey(const Key('approve-payment-1')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rejecting prompts for a reason and marks it failed', (
    tester,
  ) async {
    final fake = await _pumpAdmin(tester);

    await tester.tap(find.byKey(const Key('reject-payment-3')));
    await tester.pumpAndSettle();
    expect(find.text('Reject payment?'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('payment-reason-input')),
      'wrong wallet reference',
    );
    await tester.tap(find.byKey(const Key('payment-reason-confirm')));
    await tester.pumpAndSettle();

    expect(fake.calls, [('reject', 3, 'wrong wallet reference')]);
    final rejected = fake.payments.firstWhere((p) => p.id == 3);
    expect(rejected.status, PaymentStatus.failed);
    expect(rejected.notes, 'wrong wallet reference');
    expect(find.text('Payment rejected'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refunding a completed payment marks it refunded', (tester) async {
    final fake = await _pumpAdmin(tester);

    await tester.tap(find.byKey(const Key('refund-payment-2')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('payment-reason-input')),
      'customer request',
    );
    await tester.tap(find.byKey(const Key('payment-reason-confirm')));
    await tester.pumpAndSettle();

    expect(fake.calls, [('refund', 2, 'customer request')]);
    expect(
      fake.payments.firstWhere((p) => p.id == 2).status,
      PaymentStatus.refunded,
    );
    expect(find.text('Payment refunded'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('status and method filters refetch payments', (tester) async {
    final fake = await _pumpAdmin(tester);

    // Filter to pending only.
    await tester.ensureVisible(
      find.byKey(const Key('payment-status-filter-Pending')),
    );
    await tester.tap(find.byKey(const Key('payment-status-filter-Pending')));
    await tester.pumpAndSettle();
    expect(fake.lastStatusFilter, 'pending');
    // Pending rows only: cash 12,000 + bKash 8,000; completed card 3,500 gone.
    // (Assert on amounts — 'Cash'/'bKash' also appear as filter chip labels.)
    expect(find.textContaining('12,000'), findsOneWidget);
    expect(find.textContaining('8,000'), findsOneWidget);
    expect(find.textContaining('3,500'), findsNothing);

    // Filter by method on top.
    await tester.ensureVisible(
      find.byKey(const Key('payment-method-filter-bKash')),
    );
    await tester.tap(find.byKey(const Key('payment-method-filter-bKash')));
    await tester.pumpAndSettle();
    expect(fake.lastMethodFilter, 'bkash');
    expect(fake.lastStatusFilter, 'pending');
    expect(find.textContaining('01712345678'), findsOneWidget);
    expect(find.textContaining('8,000'), findsOneWidget);
    expect(find.textContaining('12,000'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
