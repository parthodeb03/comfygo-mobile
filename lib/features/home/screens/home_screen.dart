// Screen structure and layout from Phase 1; data wiring and validation from Phase 2.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/comfy_design.dart';
import '../../../core/widgets/comfy_page.dart';
import '../../../core/widgets/comfy_ui.dart';
import '../../../data/comfy_destinations.dart';
import '../../../state/saved_destinations_provider.dart';
import '../../../state/theme_provider.dart';

class HomeScreen extends ConsumerWidget {
  // Phase 1 · Foundation and UI (20 Sep – 4 Oct 2026): project setup, theme, routes, widgets, mock-data screens.
  const HomeScreen({super.key});

  static const _categoryIcons = <String, IconData>{
    'All': Icons.grid_view_rounded,
    'Beach': Icons.wb_sunny_outlined,
    'Mountain': Icons.terrain_rounded,
    'Forest': Icons.forest_outlined,
    'Tea': Icons.eco_outlined,
  };

  /// Direct links to every bookable section of the app.
  static const _services = <({String label, IconData icon, String route})>[
    (label: 'Hotels', icon: Icons.hotel_rounded, route: '/hotels'),
    (
      label: 'Transport',
      icon: Icons.directions_bus_rounded,
      route: '/transports',
    ),
    (label: 'Guides', icon: Icons.record_voice_over_rounded, route: '/guides'),
    (label: 'Packages', icon: Icons.luggage_rounded, route: '/packages'),
    (label: 'Spots', icon: Icons.camera_alt_outlined, route: '/spots'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = CgColors.of(context);
    final category = ref.watch(selectedCategoryProvider);
    final items = comfyDestinationsFor(category);

    return Scaffold(
      backgroundColor: c.bg,
      body: CgBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(top: 24, bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 14,
                                color: c.text,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Sylhet, Bangladesh',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: CgType.l12.copyWith(color: c.text),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: 'Where Do You\n',
                                  style: CgType.h1.copyWith(color: c.text),
                                ),
                                TextSpan(
                                  text: 'Want To Go?',
                                  style: CgType.h1Bold.copyWith(color: c.text),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    CgRoundButton(
                      icon: Icons.notifications_none_rounded,
                      semanticLabel: 'Toggle dark mode',
                      onTap: () {
                        ref.read(themeProvider.notifier).toggleTheme();
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: CgPressable(
                  onTap: () => context.go('/destinations'),
                  child: CgCard(
                    radius: CgRadii.pill,
                    child: SizedBox(
                      height: 56,
                      child: Row(
                        children: [
                          const SizedBox(width: 16),
                          Text(
                            'Sylhet',
                            style: CgType.b14.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: c.text,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(height: 20, width: 1, color: c.line),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Search destination',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: CgType.b14.copyWith(
                                fontSize: 13,
                                color: c.text2,
                              ),
                            ),
                          ),
                          Icon(Icons.search_rounded, size: 20, color: c.text),
                          const SizedBox(width: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Text(
                  'Category',
                  style: CgType.t16.copyWith(fontSize: 18, color: c.text),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 60,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  itemCount: comfyCategories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final name = comfyCategories[index];
                    return CgChip(
                      label: name,
                      icon: _categoryIcons[name] ?? Icons.grid_view_rounded,
                      selected: category == name,
                      onTap: () =>
                          ref.read(selectedCategoryProvider.notifier).state =
                              name,
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: CgSection(
                  title: 'Services',
                  actionLabel: 'See all',
                  onAction: () => context.push('/packages'),
                ),
              ),
              SizedBox(
                height: 116,
                child: AnimationLimiter(
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _services.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final service = _services[index];
                      return AnimationConfiguration.staggeredList(
                        position: index,
                        duration: const Duration(milliseconds: 400),
                        child: SlideAnimation(
                          horizontalOffset: .05,
                          curve: Curves.easeOutCubic,
                          child: FadeInAnimation(
                            curve: Curves.easeOutCubic,
                            child: CgPressable(
                              onTap: () => context.push(service.route),
                              child: CgCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                                child: SizedBox(
                                  width: 76,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          gradient: c.gMint,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          service.icon,
                                          size: 22,
                                          color: c.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        service.label,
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
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Popular Destinations',
                        style: CgType.t16.copyWith(fontSize: 18, color: c.text),
                      ),
                    ),
                    CgPressable(
                      onTap: () => context.go('/destinations'),
                      child: SizedBox(
                        height: 40,
                        child: Center(
                          child: Text(
                            'View all ${items.length}',
                            style: CgType.b14.copyWith(
                              fontWeight: FontWeight.w700,
                              color: c.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _DestinationMosaic(
                  items: items,
                  onOpen: (item) => context.push('/trip/${item.id}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gallery-style mosaic from the reference: one 2×2 lead tile with square
/// tiles filling the rest of the three-column grid.
class _DestinationMosaic extends StatelessWidget {
  const _DestinationMosaic({required this.items, required this.onOpen});

  final List<ComfyDestination> items;
  final ValueChanged<ComfyDestination> onOpen;

  static const double _gap = 8;
  static const double _radius = 18;

  @override
  Widget build(BuildContext context) {
    final c = CgColors.of(context);
    if (items.isEmpty) {
      return Text(
        'No places here yet. Try another filter.',
        style: CgType.b14.copyWith(color: c.text2),
      );
    }

    final shown = items.take(6).toList();
    final extra = items.length - shown.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cell = (constraints.maxWidth - _gap * 2) / 3;
        final big = cell * 2 + _gap;
        final rows = shown.length <= 3 ? 2 : 3;

        return AnimationLimiter(
          child: SizedBox(
            height: rows * cell + (rows - 1) * _gap,
            child: Stack(
              children: [
                for (var i = 0; i < shown.length; i++)
                  Positioned(
                    left: _leftFor(i, cell),
                    top: _topFor(i, cell),
                    width: _widthFor(i, shown.length, cell, big),
                    height: _heightFor(i, shown.length, cell, big),
                    child: AnimationConfiguration.staggeredList(
                      position: i,
                      duration: const Duration(milliseconds: 400),
                      child: SlideAnimation(
                        verticalOffset: .04,
                        curve: Curves.easeOutCubic,
                        child: FadeInAnimation(
                          curve: Curves.easeOutCubic,
                          child: _MosaicTile(
                            item: shown[i],
                            overlayCount: i == shown.length - 1 ? extra : 0,
                            onTap: () => onOpen(shown[i]),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  static double _leftFor(int index, double cell) {
    if (index == 0) return 0;
    if (index <= 2) return (cell + _gap) * 2;
    if (index == 4) return cell + _gap;
    if (index == 5) return (cell + _gap) * 2;
    return 0;
  }

  static double _topFor(int index, double cell) {
    if (index <= 1) return 0;
    if (index == 2) return cell + _gap;
    return (cell + _gap) * 2;
  }

  static double _widthFor(int index, int count, double cell, double big) {
    if (index == 0) return count == 1 ? cell * 3 + _gap * 2 : big;
    if (index == 3 && count == 4) return cell * 3 + _gap * 2;
    if (index == 4 && count == 5) return cell * 2 + _gap;
    return cell;
  }

  static double _heightFor(int index, int count, double cell, double big) {
    if (index == 0) return big;
    if (index == 1 && count == 2) return big;
    return cell;
  }
}

class _MosaicTile extends StatelessWidget {
  const _MosaicTile({
    required this.item,
    required this.onTap,
    this.overlayCount = 0,
  });

  final ComfyDestination item;
  final VoidCallback onTap;
  final int overlayCount;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${item.name}, ${item.region}',
      child: CgPressable(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_DestinationMosaic._radius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CgImage(path: item.cover, cacheWidth: 600),
              if (overlayCount > 0)
                ColoredBox(
                  color: const Color(0x8C081E14),
                  child: Center(
                    child: Text(
                      '+$overlayCount',
                      style: CgType.t20.copyWith(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
