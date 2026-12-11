// Screen structure and layout from Phase 1; data wiring and validation from Phase 2.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/comfy_design.dart';
import '../../../core/widgets/comfy_charts.dart';
import '../../../core/widgets/comfy_page.dart';
import '../../../core/widgets/comfy_ui.dart';
import '../../../models/booking_model.dart';
import '../../../models/payment_model.dart';
import '../../../state/auth_provider.dart';
import '../../../state/service_providers.dart';
import '../../../state/theme_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  /// Quick links to every bookable section, mirroring the Home shortcuts.
  static const _explore = <({String label, IconData icon, String route})>[
    (
      label: 'Hotels',
      icon: Icons.hotel_rounded,
      route: '/hotels',
    ),
    (
      label: 'Transport',
      icon: Icons.directions_bus_rounded,
      route: '/transports',
    ),
    (
      label: 'Guides',
      icon: Icons.record_voice_over_rounded,
      route: '/guides',
    ),
    (
      label: 'Packages',
      icon: Icons.luggage_rounded,
      route: '/packages',
    ),
    (
      label: 'Spots',
      icon: Icons.camera_alt_outlined,
      route: '/spots',
    ),
  ];

  bool _loadingStats = true;
  int _bookings = 0;
  int _upcoming = 0;
  int _saved = 0;
  double _spent = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final results = await Future.wait([
        ref.read(bookingServiceProvider).getMyBookings(limit: 100),
        ref.read(paymentServiceProvider).getMyPayments(limit: 100),
        ref.read(favoriteServiceProvider).getFavorites(),
      ]);
      if (!mounted) return;

      final bookings = results[0] as List<Booking>;
      final payments = results[1] as List<Payment>;
      final favorites = results[2];
      final now = DateTime.now();

      setState(() {
        _bookings = bookings.length;
        _upcoming = bookings
            .where(
              (b) =>
                  b.status == BookingStatus.confirmed &&
                  b.checkIn.isAfter(now.subtract(const Duration(days: 1))),
            )
            .length;
        _saved = favorites.length;
        _spent = payments
            .where((p) => p.status == PaymentStatus.completed)
            .fold<double>(0, (sum, p) => sum + p.amount);
        _loadingStats = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    final user = ref.watch(currentUserProvider);
    final isDark = ref.watch(themeProvider).isDarkMode;
    final name = (user?.fullName.trim().isNotEmpty ?? false)
        ? user!.fullName.trim()
        : 'Partho';
    final email = (user?.email.trim().isNotEmpty ?? false)
        ? user!.email.trim()
        : 'partho@example.com';
    final initial = name.characters.first.toUpperCase();

    return Scaffold(
      backgroundColor: c.bg,
      body: CgBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(top: 40, bottom: 32),
            children: [
              Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      initial,
                      style: CgType.t20.copyWith(
                        fontSize: 24,
                        color: c.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CgType.t20.copyWith(color: c.text),
                  ),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CgType.b14.copyWith(color: c.text2),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: CgSection(title: 'Your travel snapshot'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: CgStatTile(
                            icon: Icons.receipt_long_rounded,
                            value: _loadingStats ? '—' : '$_bookings',
                            label: 'Bookings',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: CgStatTile(
                            icon: Icons.event_available_rounded,
                            value: _loadingStats ? '—' : '$_upcoming',
                            label: 'Upcoming',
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
                            value: _loadingStats ? '—' : '৳${_fmt(_spent)}',
                            label: 'Total spent',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: CgStatTile(
                            icon: Icons.favorite_rounded,
                            value: _loadingStats ? '—' : '$_saved',
                            label: 'Saved',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: CgSection(title: 'Explore'),
              ),
              SizedBox(
                height: 108,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  itemCount: _explore.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final item = _explore[index];
                    return CgPressable(
                      onTap: () => context.push(item.route),
                      child: CgCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: SizedBox(
                          width: 72,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: c.gMint,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  item.icon,
                                  size: 22,
                                  color: c.primary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: CgType.l12.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: c.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  children: [
                    CgPressable(
                      key: const Key('profile-settings'),
                      onTap: () => context.push('/profile/edit'),
                      child: CgCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.mint,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.settings_outlined,
                                size: 20,
                                color: c.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Profile settings',
                                    style: CgType.t16.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: c.text,
                                    ),
                                  ),
                                  Text(
                                    'Name, phone, nationality and photo',
                                    style: CgType.l12.copyWith(
                                      color: c.text2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: c.text2,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    CgPressable(
                      onTap: () =>
                          ref.read(themeProvider.notifier).toggleTheme(),
                      child: CgCard(
                        child: SizedBox(
                          height: 60,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.dark_mode_outlined,
                                  size: 22,
                                  color: c.primary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Dark mode',
                                    style: CgType.t16.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: c.text,
                                    ),
                                  ),
                                ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 46,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: isDark ? c.primary : c.line,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: AnimatedAlign(
                                    duration: const Duration(milliseconds: 200),
                                    alignment: isDark
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Container(
                                      width: 20,
                                      height: 20,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    CgPressable(
                      onTap: () async {
                        await ref.read(authProvider.notifier).logout();
                        if (context.mounted) context.go('/login');
                      },
                      child: CgCard(
                        child: SizedBox(
                          height: 60,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Sign out',
                                style: CgType.t16.copyWith(
                                  color: CgColorConstants.danger,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _fmt(num value) {
    final amount = value.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < amount.length; i++) {
      if (i > 0 && (amount.length - i) % 3 == 0) buffer.write(',');
      buffer.write(amount[i]);
    }
    return buffer.toString();
  }
}
