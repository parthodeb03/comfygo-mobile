// Screen structure and layout from Phase 1; data wiring and validation from Phase 2.
// Visual design synced 1:1 with assets/UI/comfygo-mobile-gallery-grid.html
// (My bookings section).

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/comfy_design.dart';
import '../../../core/widgets/comfy_ui.dart';
import '../../../data/comfy_destinations.dart';
import '../../../models/booking_model.dart';
import '../../../state/service_providers.dart';

class BookingsScreen extends ConsumerStatefulWidget {
  // Phase 1 · Foundation and UI (20 Sep – 4 Oct 2026): project setup, theme, routes, widgets, mock-data screens.
  const BookingsScreen({super.key});

  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  static const List<String> _filters = ['All', 'Upcoming', 'Past'];

  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    // The provider loads on first watch; refresh explicitly so returning to
    // the tab always shows the latest status.
    Future.microtask(() => ref.read(bookingsProvider.notifier).loadBookings());
  }

  static bool _matches(String filter, BookingStatus status) {
    switch (filter) {
      case 'Upcoming':
        return status == BookingStatus.confirmed ||
            status == BookingStatus.pending;
      case 'Past':
        return status == BookingStatus.completed ||
            status == BookingStatus.cancelled;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    final data = ref.watch(bookingsProvider);
    final bookings = data.bookings
        .where((booking) => _matches(_filter, booking.status))
        .toList();

    return Scaffold(
      backgroundColor: c.bg,
      body: CgBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: c.primary,
            onRefresh: () => ref.read(bookingsProvider.notifier).loadBookings(),
            child: ListView(
              padding: const EdgeInsets.only(top: 24, bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My bookings',
                        style: CgType.h1Bold.copyWith(color: c.text),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${bookings.length} '
                        'trip${bookings.length == 1 ? '' : 's'}',
                        style: CgType.b14.copyWith(color: c.text2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _FilterTabs(
                    filters: _filters,
                    value: _filter,
                    onChanged: (value) => setState(() => _filter = value),
                  ),
                ),
                const SizedBox(height: 16),
                if (data.isLoading && data.bookings.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: Center(
                      child: CircularProgressIndicator(color: c.primary),
                    ),
                  )
                else if (bookings.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.error == null
                              ? 'No trips here yet. Pick a destination to '
                                    'start planning.'
                              : 'Unable to load bookings right now.',
                          style: CgType.b14.copyWith(color: c.text2),
                        ),
                        if (data.error != null) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => ref
                                .read(bookingsProvider.notifier)
                                .loadBookings(),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 40),
                              foregroundColor: c.primary,
                            ),
                            child: Text(
                              'Retry',
                              style: CgType.b14.copyWith(
                                fontWeight: FontWeight.w700,
                                color: c.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: AnimationLimiter(
                      child: Column(
                        children: [
                          for (var i = 0; i < bookings.length; i++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i == bookings.length - 1 ? 0 : 16,
                              ),
                              child: AnimationConfiguration.staggeredList(
                                position: i,
                                duration: const Duration(milliseconds: 400),
                                child: SlideAnimation(
                                  verticalOffset: .04,
                                  curve: Curves.easeOutCubic,
                                  child: FadeInAnimation(
                                    curve: Curves.easeOutCubic,
                                    child: _BookingCard(
                                      key: ValueKey(bookings[i].id),
                                      booking: bookings[i],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// All / Upcoming / Past pill switch from the reference.
class _FilterTabs extends StatelessWidget {
  const _FilterTabs({
    required this.filters,
    required this.value,
    required this.onChanged,
  });

  final List<String> filters;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        gradient: c.gMint,
        borderRadius: BorderRadius.circular(CgRadii.pill),
      ),
      child: Row(
        children: [
          for (final filter in filters)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == filter,
                label: filter,
                child: CgPressable(
                  onTap: () => onChanged(filter),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: value == filter ? c.gMain : null,
                      borderRadius: BorderRadius.circular(CgRadii.pill),
                    ),
                    child: Text(
                      filter,
                      style: CgType.l12.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: value == filter ? c.onPrimary : c.text2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    final place = _placeFor(booking);
    final status = AppColors.statusColors(context, booking.status.name);
    final pending = booking.status == BookingStatus.pending;
    final partner = _partnerName(booking);

    return CgCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 150,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CgImage(path: place.cover, cacheWidth: 600),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00081E14), Color(0xB8081E14)],
                      stops: [.45, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: _StatusPill(
                    status: booking.status,
                    foreground: status.foreground,
                    background: status.background,
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 12,
                  child: _ReferencePill(reference: _reference(booking)),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        place.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CgType.t20.copyWith(color: Colors.white),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${place.region}, Bangladesh',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: CgType.l12.copyWith(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MetaTile(
                        icon: Icons.calendar_today_outlined,
                        label: 'Dates',
                        value: _dateRange(booking),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetaTile(
                        icon: Icons.person_outline_rounded,
                        label: 'Guests',
                        value:
                            '${booking.guests} '
                            'guest${booking.guests == 1 ? '' : 's'}',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetaTile(
                        icon: Icons.schedule_rounded,
                        label: 'Stay',
                        value: _stay(booking),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            pending ? 'Amount due' : 'Total',
                            style: CgType.l12.copyWith(color: c.text2),
                          ),
                          Text(
                            _money(booking.totalPrice),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: CgType.t20.copyWith(color: c.primary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CgPressable(
                          onTap: () => context.push('/bookings/${booking.id}'),
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(CgRadii.pill),
                              border: Border.all(color: c.line, width: 1.5),
                            ),
                            child: Text(
                              'Details',
                              style: CgType.l12.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: c.text,
                              ),
                            ),
                          ),
                        ),
                        if (pending) ...[
                          const SizedBox(width: 8),
                          CgPillButton(
                            height: 40,
                            semanticLabel: 'Pay now',
                            onTap: () =>
                                context.push('/payments/${booking.id}'),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(
                                'Pay now',
                                style: CgType.l12.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: c.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: c.gMint,
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: Row(
              children: [
                _PartnerLogo(place: place, type: booking.type),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        partner,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CgType.t16.copyWith(fontSize: 14, color: c.text),
                      ),
                      Text(
                        _partnerLabel(booking.type),
                        style: CgType.l12.copyWith(color: c.text2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                CgRoundButton(
                  size: 40,
                  iconSize: 16,
                  icon: Icons.phone_outlined,
                  semanticLabel: 'Call $partner',
                  onTap: () => showCgToast(
                    context,
                    booking.type == BookingType.hotel
                        ? 'Calling hotel'
                        : 'Contacting partner',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _reference(Booking booking) =>
      '#CG-${booking.id.toString().padLeft(4, '0')}';

  static String _money(double amount) =>
      '৳${NumberFormat('#,##0').format(amount)}';

  static ComfyDestination _placeFor(Booking booking) {
    final match = comfyDestinationById(booking.itemId);
    if (match != null) return match;
    return comfyDestinations[booking.itemId.abs() % comfyDestinations.length];
  }

  static String _partnerLabel(BookingType type) {
    switch (type) {
      case BookingType.hotel:
        return 'Hotel partner';
      case BookingType.transport:
        return 'Transport partner';
      case BookingType.guide:
        return 'Local guide';
      case BookingType.destination:
        return 'Travel partner';
    }
  }

  static String _partnerName(Booking booking) {
    if (booking.itemName.trim().isNotEmpty) return booking.itemName.trim();
    switch (booking.type) {
      case BookingType.hotel:
        return 'ComfyGo Hotel';
      case BookingType.transport:
        return 'ComfyGo Transport';
      case BookingType.guide:
        return 'ComfyGo Guide';
      case BookingType.destination:
        return 'ComfyGo Travels';
    }
  }

  static String _dateRange(Booking booking) {
    final start = booking.checkIn;
    final end = booking.checkOut;
    if (end == null) return DateFormat('d MMM').format(start);
    if (start.month == end.month && start.year == end.year) {
      return '${start.day}–${end.day} ${DateFormat('MMM').format(start)}';
    }
    return '${DateFormat('d MMM').format(start)} – '
        '${DateFormat('d MMM').format(end)}';
  }

  static String _stay(Booking booking) {
    final end = booking.checkOut;
    if (end == null) return '1 night';
    final nights = end.difference(booking.checkIn).inDays;
    final count = nights < 1 ? 1 : nights;
    return '$count night${count == 1 ? '' : 's'}';
  }
}

/// Mint summary box for dates, guests and stay length.
class _MetaTile extends StatelessWidget {
  const _MetaTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: c.gMint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: c.text2),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CgType.l12.copyWith(fontSize: 11, color: c.text2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: CgType.family,
              fontFamilyFallback: CgType.fallback,
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w700,
              color: c.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.status,
    required this.foreground,
    required this.background,
  });

  final BookingStatus status;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(CgRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 13, color: foreground),
          const SizedBox(width: 4),
          Text(
            _label,
            style: CgType.l12.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  IconData get _icon {
    switch (status) {
      case BookingStatus.confirmed:
        return Icons.check_rounded;
      case BookingStatus.completed:
        return Icons.star_rounded;
      case BookingStatus.cancelled:
        return Icons.close_rounded;
      case BookingStatus.pending:
        return Icons.schedule_rounded;
    }
  }

  String get _label {
    final name = status.name;
    return name[0].toUpperCase() + name.substring(1);
  }
}

/// Frosted booking-reference chip shown over the photo.
class _ReferencePill extends StatelessWidget {
  const _ReferencePill({required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(CgRadii.pill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .28),
            borderRadius: BorderRadius.circular(CgRadii.pill),
            border: Border.all(color: Colors.white.withValues(alpha: .6)),
          ),
          child: Text(
            reference,
            style: CgType.l12.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// 40px partner mark tinted like the reference artwork logos.
class _PartnerLogo extends StatelessWidget {
  const _PartnerLogo({required this.place, required this.type});

  final ComfyDestination place;
  final BookingType type;

  @override
  Widget build(BuildContext context) {
    final visual = _visual;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: visual.colors,
        ),
        shape: BoxShape.circle,
      ),
      child: Icon(visual.icon, size: 20, color: Colors.white),
    );
  }

  ({List<Color> colors, IconData icon}) get _visual {
    switch (place.category) {
      case 'Beach':
        return (
          colors: const [Color(0xFF1F6F8B), Color(0xFF5FC2D6)],
          icon: Icons.waves_rounded,
        );
      case 'Mountain':
        return (
          colors: const [Color(0xFFB5651D), Color(0xFFF2A93B)],
          icon: Icons.landscape_rounded,
        );
      case 'Forest':
        return (
          colors: const [Color(0xFF164A36), Color(0xFF2FA89A)],
          icon: Icons.park_rounded,
        );
      case 'Tea':
        return (
          colors: const [Color(0xFF1B5239), Color(0xFF6FA34F)],
          icon: Icons.eco_rounded,
        );
      default:
        switch (type) {
          case BookingType.transport:
            return (
              colors: const [Color(0xFF1F6F8B), Color(0xFF5FC2D6)],
              icon: Icons.directions_bus_rounded,
            );
          case BookingType.guide:
            return (
              colors: const [Color(0xFFB5651D), Color(0xFFF2A93B)],
              icon: Icons.person_rounded,
            );
          case BookingType.hotel:
          case BookingType.destination:
            return (
              colors: const [Color(0xFF1B5239), Color(0xFF6FA34F)],
              icon: Icons.eco_rounded,
            );
        }
    }
  }
}
