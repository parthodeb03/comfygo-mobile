// Statistical dashboard for hotel manager accounts.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/comfy_design.dart';
import '../../../core/widgets/comfy_charts.dart';
import '../../../core/widgets/comfy_page.dart';
import '../../../core/widgets/comfy_ui.dart';
import '../../../models/booking_model.dart';
import '../../../models/hotel_model.dart';
import '../../../models/payment_model.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../state/auth_provider.dart';
import '../../../state/service_providers.dart';

class HotelManagerDashboardScreen extends ConsumerStatefulWidget {
  const HotelManagerDashboardScreen({super.key});

  @override
  ConsumerState<HotelManagerDashboardScreen> createState() =>
      _HotelManagerDashboardScreenState();
}

class _HotelManagerDashboardScreenState
    extends ConsumerState<HotelManagerDashboardScreen> {
  List<Hotel>? _hotels;
  List<Booking>? _bookings;
  List<Payment>? _payments;
  bool _loading = true;
  bool _acting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    // A cached session can disagree with the stored token (e.g. after signing
    // in with another account). Re-check the token's real role before loading
    // so the dashboard never half-works against a 403 session.
    final session = await AuthService(ref.read(apiClientProvider)).getProfile();
    if (!mounted) return;
    if (session.isSuccess &&
        session.user != null &&
        session.user!.role != UserRole.hotelManager) {
      await ref.read(authProvider.notifier).logout();
      if (mounted) context.go('/login');
      return;
    }

    final results = await Future.wait([
      ref.read(hotelServiceProvider).getMyHotels(),
      ref.read(bookingServiceProvider).getManagedBookings(),
      ref.read(paymentServiceProvider).getManagedPayments(),
    ]);
    if (!mounted) return;
    setState(() {
      _hotels = results[0] as List<Hotel>;
      _bookings = results[1] as List<Booking>;
      _payments = results[2] as List<Payment>;
      _loading = false;
    });
  }

  Future<void> _logout() async {
    await ref.read(authProvider.notifier).logout();
    if (mounted) context.go('/login');
  }

  // ── Actions ─────────────────────────────────────────────────────────

  Future<void> _setBookingStatus(Booking booking, BookingStatus status) async {
    if (_acting) return;
    setState(() => _acting = true);
    final result = await ref
        .read(bookingServiceProvider)
        .updateBookingStatus(booking.id, status.name);
    if (!mounted) return;
    setState(() => _acting = false);
    if (result == null) {
      showCgToast(context, 'Could not update the booking. Try again.');
      return;
    }
    showCgToast(
      context,
      status == BookingStatus.confirmed
          ? 'Booking confirmed.'
          : 'Booking declined.',
    );
    await _load();
  }

  Future<void> _approvePayment(Payment payment) async {
    if (_acting) return;
    setState(() => _acting = true);
    final result = await ref
        .read(paymentServiceProvider)
        .confirmPayment(payment.id);
    if (!mounted) return;
    setState(() => _acting = false);
    if (result == null) {
      showCgToast(context, 'Could not approve the payment. Try again.');
      return;
    }
    showCgToast(context, 'Payment approved.');
    await _load();
  }

  Future<void> _editRooms(Hotel hotel) async {
    final values = await showDialog<({int total, int available})>(
      context: context,
      builder: (_) => _RoomAvailabilityDialog(hotel: hotel),
    );
    if (values == null || !mounted) return;

    setState(() => _acting = true);
    Hotel? updated;
    try {
      updated = await ref.read(hotelServiceProvider).updateHotel(hotel.id, {
        'total_rooms': values.total,
        'available_rooms': values.available,
      });
    } catch (_) {
      updated = null;
    }
    if (!mounted) return;
    setState(() => _acting = false);
    showCgToast(
      context,
      updated == null ? 'Could not save room availability.' : 'Rooms updated.',
    );
    if (updated != null) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final hotels = _hotels ?? <Hotel>[];
    final subtitle = hotels.isEmpty
        ? 'Your hotels, rooms and reservations'
        : hotels.length == 1
        ? hotels.first.name
        : '${hotels.length} hotels under your management';

    return CgPageScaffold(
      child: Column(
        children: [
          CgPageTitle(
            title: 'Manager dashboard',
            subtitle: subtitle,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CgIconAction(
                  key: const Key('manager-dashboard-settings'),
                  icon: Icons.settings_outlined,
                  semanticLabel: 'Profile settings',
                  onTap: () => context.push('/profile/edit'),
                ),
                const SizedBox(width: 6),
                CgIconAction(
                  key: const Key('manager-dashboard-refresh'),
                  icon: Icons.refresh_rounded,
                  semanticLabel: 'Refresh',
                  onTap: _loading ? null : _load,
                ),
                const SizedBox(width: 6),
                CgIconAction(
                  key: const Key('manager-dashboard-logout'),
                  icon: Icons.logout_rounded,
                  semanticLabel: 'Sign out',
                  onTap: _logout,
                ),
              ],
            ),
          ),
          if (_loading)
            const Expanded(child: CgLoadingState())
          else
            Expanded(
              child: _buildBody(
                hotels,
                _bookings ?? <Booking>[],
                _payments ?? <Payment>[],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(
    List<Hotel> hotels,
    List<Booking> bookings,
    List<Payment> payments,
  ) {
    final c = CgColors.of(context);

    final pending = bookings
        .where((b) => b.status == BookingStatus.pending)
        .toList();
    final confirmed = bookings
        .where((b) => b.status == BookingStatus.confirmed)
        .length;
    final completed = bookings
        .where((b) => b.status == BookingStatus.completed)
        .length;
    final cancelled = bookings
        .where((b) => b.status == BookingStatus.cancelled)
        .length;

    final pendingPayments = payments
        .where((p) => p.status == PaymentStatus.pending)
        .toList();
    final approvedPayments = payments
        .where((p) => p.status == PaymentStatus.completed)
        .fold<double>(0, (sum, p) => sum + p.amount);

    final totalRooms = hotels.fold<int>(0, (sum, h) => sum + h.totalRooms);
    final availableRooms = hotels.fold<int>(
      0,
      (sum, h) => sum + h.availableRooms,
    );
    final occupancy = totalRooms == 0
        ? 0.0
        : (totalRooms - availableRooms) / totalRooms;

    final bookedValue = bookings
        .where((b) => b.status != BookingStatus.cancelled)
        .fold<double>(0, (sum, b) => sum + b.totalPrice);
    final completedValue = bookings
        .where((b) => b.status == BookingStatus.completed)
        .fold<double>(0, (sum, b) => sum + b.totalPrice);
    final averageValue = bookings.isEmpty
        ? 0.0
        : bookedValue / bookings.length;

    final now = DateTime.now();
    final upcoming = bookings
        .where(
          (b) =>
              b.status != BookingStatus.cancelled &&
              b.checkIn.isAfter(now.subtract(const Duration(days: 1))),
        )
        .length;

    final recent = bookings.take(5).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: CgStatTile(
                icon: Icons.business_rounded,
                value: '${hotels.length}',
                label: 'Hotels',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: CgStatTile(
                icon: Icons.book_rounded,
                value: '${bookings.length}',
                label: 'Bookings',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: CgStatTile(
                icon: Icons.hotel_rounded,
                value: '${(occupancy * 100).round()}%',
                label: 'Occupancy',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: CgStatTile(
                icon: Icons.payments_rounded,
                value: '৳${_fmt(bookedValue)}',
                label: 'Booked value',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _dashboardCard(
          title: 'Awaiting your approval',
          subtitle: 'Confirm bookings and approve payments',
          child: pending.isEmpty && pendingPayments.isEmpty
              ? Text(
                  'Nothing to review — every booking and payment is up to date.',
                  style: CgType.b14.copyWith(color: c.text2),
                )
              : Column(
                  children: [
                    for (final booking in pending)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CgTile(
                          icon: Icons.pending_actions_rounded,
                          title: booking.itemName.isEmpty
                              ? 'Booking #${booking.id}'
                              : booking.itemName,
                          subtitle:
                              '${booking.touristName} · '
                              '৳${_fmt(booking.totalPrice)} · '
                              '${_shortDate(booking.checkIn)}',
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CgIconAction(
                                key: Key(
                                  'manager-booking-approve-${booking.id}',
                                ),
                                icon: Icons.check_circle_outline_rounded,
                                semanticLabel: 'Confirm booking',
                                onTap: _acting
                                    ? null
                                    : () => _setBookingStatus(
                                        booking,
                                        BookingStatus.confirmed,
                                      ),
                              ),
                              const SizedBox(width: 4),
                              CgIconAction(
                                key: Key(
                                  'manager-booking-decline-${booking.id}',
                                ),
                                icon: Icons.highlight_off_rounded,
                                semanticLabel: 'Decline booking',
                                color: CgColorConstants.danger,
                                onTap: _acting
                                    ? null
                                    : () => _setBookingStatus(
                                        booking,
                                        BookingStatus.cancelled,
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    for (final payment in pendingPayments)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CgTile(
                          icon: Icons.account_balance_wallet_outlined,
                          title: '৳${_fmt(payment.amount)} · '
                              '${_paymentMethodLabel(payment.method)}',
                          subtitle:
                              payment.bookingId != null ? 'Booking #${payment.bookingId} · payment pending' : 'Package payment · payment pending',
                          trailing: CgIconAction(
                            key: Key('manager-payment-approve-${payment.id}'),
                            icon: Icons.verified_outlined,
                            semanticLabel: 'Approve payment',
                            onTap: _acting
                                ? null
                                : () => _approvePayment(payment),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        if (hotels.isEmpty) ...[
          const SizedBox(height: 12),
          CgCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: c.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No hotel is linked to this account yet. Create a listing '
                    'or contact an administrator to be assigned one.',
                    style: CgType.b14.copyWith(color: c.text2),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        _dashboardCard(
          title: 'Bookings by status',
          subtitle: 'Reservations across your properties',
          child: CgDonutChart(
            centerValue: '${bookings.length}',
            centerLabel: 'bookings',
            slices: [
              CgChartSlice(
                label: 'Pending',
                value: pending.length.toDouble(),
                color: const Color(0xFFFFC107),
              ),
              CgChartSlice(
                label: 'Confirmed',
                value: confirmed.toDouble(),
                color: const Color(0xFF4CAF50),
              ),
              CgChartSlice(
                label: 'Completed',
                value: completed.toDouble(),
                color: const Color(0xFF2F8F72),
              ),
              CgChartSlice(
                label: 'Cancelled',
                value: cancelled.toDouble(),
                color: const Color(0xFFF44336),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _dashboardCard(
          title: 'Room availability',
          subtitle: 'Tap the pencil to change bookable rooms',
          child: hotels.isEmpty
              ? Text(
                  'No hotels to report on yet.',
                  style: CgType.b14.copyWith(color: c.text2),
                )
              : Column(
                  children: [
                    for (final hotel in hotels)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: CgBarRow(
                                label: hotel.name,
                                valueLabel:
                                    '${hotel.availableRooms}/${hotel.totalRooms}',
                                fraction: hotel.totalRooms == 0
                                    ? 0
                                    : hotel.availableRooms / hotel.totalRooms,
                                color: hotel.availableRooms == 0
                                    ? CgColorConstants.danger
                                    : c.primary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            CgIconAction(
                              key: Key('manager-edit-rooms-${hotel.id}'),
                              icon: Icons.edit_outlined,
                              semanticLabel: 'Edit room availability',
                              onTap: _acting ? null : () => _editRooms(hotel),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _dashboardCard(
          title: 'Revenue summary',
          subtitle: 'Reservations and approved payments',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '৳${_fmt(bookedValue)}',
                style: CgType.h1Bold.copyWith(fontSize: 28, color: c.primary),
              ),
              const SizedBox(height: 10),
              CgInfoRow(
                label: 'Payments approved',
                value: '৳${_fmt(approvedPayments)}',
              ),
              CgInfoRow(
                label: 'Awaiting payment',
                value: '৳${_fmt(pendingPayments.fold<double>(0, (sum, p) => sum + p.amount))}',
              ),
              CgInfoRow(
                label: 'Completed stays',
                value: '৳${_fmt(completedValue)}',
              ),
              CgInfoRow(
                label: 'Average booking',
                value: '৳${_fmt(averageValue)}',
              ),
              CgInfoRow(label: 'Upcoming stays', value: '$upcoming'),
              CgInfoRow(
                label: 'Rooms available',
                value: '$availableRooms of $totalRooms',
                showDivider: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _dashboardCard(
          title: 'Recent bookings',
          subtitle: 'Newest reservations first',
          child: recent.isEmpty
              ? Text(
                  'No bookings on your hotels yet.',
                  style: CgType.b14.copyWith(color: c.text2),
                )
              : Column(
                  children: [
                    for (final booking in recent)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CgTile(
                          icon: Icons.receipt_long_rounded,
                          title: booking.itemName.isEmpty
                              ? 'Booking #${booking.id}'
                              : booking.itemName,
                          subtitle:
                              '${booking.touristName} · '
                              '৳${_fmt(booking.totalPrice)} · '
                              '${_shortDate(booking.checkIn)}',
                          trailingText: _statusLabel(booking.status),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _dashboardCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final c = CgColors.of(context);
    return CgCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: CgType.t16.copyWith(color: c.text)),
          const SizedBox(height: 2),
          Text(subtitle, style: CgType.l12.copyWith(color: c.text2)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  static String _statusLabel(BookingStatus status) {
    final name = status.name;
    return name[0].toUpperCase() + name.substring(1);
  }

  static String _paymentMethodLabel(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.card:
        return 'Card';
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.bkash:
        return 'bKash';
      case PaymentMethod.nagad:
        return 'Nagad';
    }
  }

  static String _shortDate(DateTime date) =>
      date.toLocal().toString().split(' ').first;

  static String _fmt(num value) {
    final amount = value.round().toString();
    final b = StringBuffer();
    for (var i = 0; i < amount.length; i++) {
      if (i > 0 && (amount.length - i) % 3 == 0) b.write(',');
      b.write(amount[i]);
    }
    return b.toString();
  }
}

/// Room availability editor. Owns its controllers so they are disposed once
/// the dialog is fully gone (holding them outside the route crashed on save).
class _RoomAvailabilityDialog extends StatefulWidget {
  const _RoomAvailabilityDialog({required this.hotel});

  final Hotel hotel;

  @override
  State<_RoomAvailabilityDialog> createState() =>
      _RoomAvailabilityDialogState();
}

class _RoomAvailabilityDialogState extends State<_RoomAvailabilityDialog> {
  late final TextEditingController _total;
  late final TextEditingController _available;
  String? _error;

  @override
  void initState() {
    super.initState();
    _total = TextEditingController(text: '${widget.hotel.totalRooms}');
    _available = TextEditingController(
      text: '${widget.hotel.availableRooms}',
    );
  }

  @override
  void dispose() {
    _total.dispose();
    _available.dispose();
    super.dispose();
  }

  void _save() {
    final total = int.tryParse(_total.text.trim());
    final available = int.tryParse(_available.text.trim());
    if (total == null || total < 0 || available == null || available < 0) {
      setState(() => _error = 'Enter whole numbers');
      return;
    }
    if (available > total) {
      setState(() => _error = 'Available cannot exceed total rooms');
      return;
    }
    Navigator.of(context).pop((total: total, available: available));
  }

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    return AlertDialog(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CgRadii.card),
      ),
      title: Text(
        widget.hotel.name,
        style: CgType.t16.copyWith(color: c.text),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Update how many rooms are bookable right now.',
              style: CgType.b14.copyWith(color: c.text2),
            ),
            const SizedBox(height: 14),
            CgTextField(
              key: const Key('room-total-field'),
              label: 'Total rooms',
              controller: _total,
              icon: Icons.meeting_room_outlined,
              hint: 'e.g. 50',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            CgTextField(
              key: const Key('room-available-field'),
              label: 'Available rooms',
              controller: _available,
              icon: Icons.check_circle_outline_rounded,
              hint: 'e.g. 12',
              keyboardType: TextInputType.number,
              errorText: _error,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: c.text2),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('room-save'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
