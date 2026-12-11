// Statistical dashboard for guide accounts.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/comfy_design.dart';
import '../../../core/widgets/comfy_charts.dart';
import '../../../core/widgets/comfy_page.dart';
import '../../../core/widgets/comfy_ui.dart';
import '../../../models/booking_model.dart';
import '../../../models/guide_model.dart';
import '../../../models/payment_model.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../state/auth_provider.dart';
import '../../../state/service_providers.dart';

class GuideDashboardScreen extends ConsumerStatefulWidget {
  const GuideDashboardScreen({super.key});

  @override
  ConsumerState<GuideDashboardScreen> createState() =>
      _GuideDashboardScreenState();
}

class _GuideDashboardScreenState extends ConsumerState<GuideDashboardScreen> {
  Guide? _profile;
  List<Booking>? _bookings;
  List<Payment>? _payments;
  bool _loading = true;
  bool _acting = false;
  bool _savingAvailability = false;

  static const _monthNames = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    // Sign out instead of showing an empty dashboard when the stored token
    // belongs to a different role than the cached session.
    final session = await AuthService(ref.read(apiClientProvider)).getProfile();
    if (!mounted) return;
    if (session.isSuccess &&
        session.user != null &&
        session.user!.role != UserRole.guide) {
      await ref.read(authProvider.notifier).logout();
      if (mounted) context.go('/login');
      return;
    }

    final results = await Future.wait([
      ref.read(guideServiceProvider).getMyGuideProfile(),
      ref.read(bookingServiceProvider).getManagedBookings(),
      ref.read(paymentServiceProvider).getManagedPayments(),
    ]);
    if (!mounted) return;
    setState(() {
      _profile = results[0] as Guide?;
      _bookings = results[1] as List<Booking>;
      _payments = results[2] as List<Payment>;
      _loading = false;
    });
  }

  Future<void> _logout() async {
    await ref.read(authProvider.notifier).logout();
    if (mounted) context.go('/login');
  }

  Future<void> _toggleAvailability(bool value) async {
    final profile = _profile;
    if (profile == null || _savingAvailability) return;
    setState(() => _savingAvailability = true);
    final updated = await ref
        .read(guideServiceProvider)
        .updateGuide(profile.id, {'is_available': value});
    if (!mounted) return;
    setState(() {
      _savingAvailability = false;
      if (updated != null) _profile = updated;
    });
    showCgToast(
      context,
      updated == null
          ? 'Could not update availability.'
          : value
          ? 'You are available for new tours.'
          : 'You are marked unavailable.',
    );
  }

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
          ? 'Tour confirmed.'
          : 'Tour declined.',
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

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return CgPageScaffold(
      child: Column(
        children: [
          CgPageTitle(
            title: 'Guide dashboard',
            subtitle: profile?.location?.isNotEmpty == true
                ? '${profile!.specialization} · ${profile.location}'
                : 'Your tours, bookings and earnings',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CgIconAction(
                  key: const Key('guide-dashboard-settings'),
                  icon: Icons.settings_outlined,
                  semanticLabel: 'Guide profile settings',
                  onTap: () => context.push('/guide-dashboard/settings'),
                ),
                const SizedBox(width: 6),
                CgIconAction(
                  key: const Key('guide-dashboard-refresh'),
                  icon: Icons.refresh_rounded,
                  semanticLabel: 'Refresh',
                  onTap: _loading ? null : _load,
                ),
                const SizedBox(width: 6),
                CgIconAction(
                  key: const Key('guide-dashboard-logout'),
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
                profile,
                _bookings ?? <Booking>[],
                _payments ?? <Payment>[],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(
    Guide? profile,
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

    final earnings = bookings
        .where((b) => b.status == BookingStatus.completed)
        .fold<double>(0, (sum, b) => sum + b.totalPrice);
    final upcoming = bookings
        .where((b) => b.status == BookingStatus.confirmed)
        .length;

    // Last six months of demand, oldest first.
    final now = DateTime.now();
    final months = List.generate(
      6,
      (i) => DateTime(now.year, now.month - (5 - i)),
    );
    final counts = [
      for (final month in months) month,
    ].map((month) {
      return bookings.where((b) {
        final created = b.createdAt.toLocal();
        return b.status != BookingStatus.cancelled &&
            created.year == month.year &&
            created.month == month.month;
      }).length;
    }).toList();
    final maxCount = counts.fold<int>(0, (max, value) => value > max ? value : max);

    final recent = bookings.take(5).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: CgStatTile(
                icon: Icons.star_rounded,
                value: profile == null
                    ? '—'
                    : profile.rating.toStringAsFixed(1),
                label: 'Rating',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: CgStatTile(
                icon: Icons.rate_review_rounded,
                value: '${profile?.reviewCount ?? 0}',
                label: 'Reviews',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: CgStatTile(
                icon: Icons.payments_rounded,
                value: '৳${_fmt(profile?.dailyRate ?? 0)}',
                label: 'Daily rate',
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
        const SizedBox(height: 12),
        CgCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (profile?.isAvailable ?? false)
                      ? c.mint
                      : c.line,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.wifi_tethering_rounded,
                  size: 18,
                  color: (profile?.isAvailable ?? false)
                      ? c.primary
                      : c.text2,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Available for tours',
                      style: CgType.t16.copyWith(color: c.text),
                    ),
                    Text(
                      profile == null
                          ? 'Set up your guide profile first'
                          : profile.isAvailable
                          ? 'Tourists can book you right now'
                          : 'New bookings are paused',
                      style: CgType.l12.copyWith(color: c.text2),
                    ),
                  ],
                ),
              ),
              Switch(
                key: const Key('guide-availability-switch'),
                value: profile?.isAvailable ?? false,
                onChanged: profile == null || _savingAvailability
                    ? null
                    : _toggleAvailability,
              ),
            ],
          ),
        ),
        if (profile == null) ...[
          const SizedBox(height: 12),
          CgCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: c.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your guide listing is not set up yet. Complete your '
                    'guide profile to start receiving bookings.',
                    style: CgType.b14.copyWith(color: c.text2),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        _dashboardCard(
          title: 'Awaiting your approval',
          subtitle: 'Confirm tours and approve payments',
          child: pending.isEmpty && pendingPayments.isEmpty
              ? Text(
                  'Nothing to review — every tour and payment is up to date.',
                  style: CgType.b14.copyWith(color: c.text2),
                )
              : Column(
                  children: [
                    for (final booking in pending)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CgTile(
                          icon: Icons.pending_actions_rounded,
                          title: booking.touristName.isEmpty
                              ? 'Booking #${booking.id}'
                              : booking.touristName,
                          subtitle:
                              '৳${_fmt(booking.totalPrice)} · '
                              '${_shortDate(booking.checkIn)} · '
                              '${booking.guests} guest'
                              '${booking.guests == 1 ? '' : 's'}',
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CgIconAction(
                                key: Key('guide-booking-approve-${booking.id}'),
                                icon: Icons.check_circle_outline_rounded,
                                semanticLabel: 'Confirm tour',
                                onTap: _acting
                                    ? null
                                    : () => _setBookingStatus(
                                        booking,
                                        BookingStatus.confirmed,
                                      ),
                              ),
                              const SizedBox(width: 4),
                              CgIconAction(
                                key: Key('guide-booking-decline-${booking.id}'),
                                icon: Icons.highlight_off_rounded,
                                semanticLabel: 'Decline tour',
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
                            key: Key('guide-payment-approve-${payment.id}'),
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
        const SizedBox(height: 12),
        _dashboardCard(
          title: 'Bookings by status',
          subtitle: 'Every tour booked with you',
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
          title: 'Bookings per month',
          subtitle: 'Last six months of demand',
          child: Column(
            children: [
              for (var i = 0; i < months.length; i++)
                CgBarRow(
                  label: _monthNames[months[i].month - 1],
                  valueLabel: '${counts[i]}',
                  fraction: maxCount == 0 ? 0 : counts[i] / maxCount,
                  color: c.primary,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _dashboardCard(
          title: 'Earnings summary',
          subtitle: 'Tours and approved payments',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '৳${_fmt(earnings)}',
                style: CgType.h1Bold.copyWith(fontSize: 28, color: c.primary),
              ),
              const SizedBox(height: 10),
              CgInfoRow(
                label: 'Payments approved',
                value: '৳${_fmt(approvedPayments)}',
              ),
              CgInfoRow(
                label: 'Awaiting payment',
                value:
                    '৳${_fmt(pendingPayments.fold<double>(0, (sum, p) => sum + p.amount))}',
              ),
              CgInfoRow(label: 'Confirmed tours', value: '$upcoming'),
              CgInfoRow(label: 'Completed tours', value: '$completed'),
              CgInfoRow(
                label: 'Specialization',
                value: profile?.specialization ?? '—',
              ),
              CgInfoRow(
                label: 'Experience',
                value: '${profile?.experience ?? 0} years',
                showDivider: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _dashboardCard(
          title: 'Recent bookings',
          subtitle: 'Newest tours first',
          child: recent.isEmpty
              ? Text(
                  'No tour bookings yet.',
                  style: CgType.b14.copyWith(color: c.text2),
                )
              : Column(
                  children: [
                    for (final booking in recent)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CgTile(
                          icon: Icons.person_rounded,
                          title: booking.touristName.isEmpty
                              ? 'Booking #${booking.id}'
                              : booking.touristName,
                          subtitle:
                              '৳${_fmt(booking.totalPrice)} · '
                              '${_shortDate(booking.checkIn)} · '
                              '${booking.guests} guest'
                              '${booking.guests == 1 ? '' : 's'}',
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
