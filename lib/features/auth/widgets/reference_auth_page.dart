// Shared sign-in / sign-up page frame from the reference UI.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/comfy_ui.dart';
import 'reference_art.dart';
import 'reference_theme.dart';

/// Full-bleed photo background + gradient + form on the photo.
///
/// The photo (`background image.jfif`) covers the entire page behind both
/// the brand header and the form — there is no solid sheet/block over it.
/// A dark-green linear gradient wash runs top to bottom, lighter in the
/// middle so the photo stays visible, and dark enough at the bottom for
/// the white form text to stay readable. Same full-screen [CgBackground]
/// style as the tourist sections (Ken Burns photo + wash + motes).
class CgAuthPage extends StatelessWidget {
  const CgAuthPage({
    super.key,
    required this.title,
    required this.body,
    this.onBack,
    this.onHeaderTap,
  });

  /// Sheet headline (`Welcome back`, `Create account`, …).
  final String title;

  final Widget body;
  final VoidCallback? onBack;

  /// Optional tap target over the artwork brand block (hidden admin login).
  final VoidCallback? onHeaderTap;

  static const _backgroundAsset = 'assets/images/background image.jfif';

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final topInset = media.padding.top;
    final bottomInset = media.padding.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFF123526),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: CgBackground(
          asset: _backgroundAsset,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF123526).withValues(alpha: .55),
              const Color(0xFF1B4A34).withValues(alpha: .30),
              const Color(0xFF123526).withValues(alpha: .62),
            ],
            stops: const [0, .45, 1],
          ),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CgPhotoHeader(
                  transparent: true,
                  height: 300 + topInset,
                  topPadding: topInset,
                  onBack: onBack,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onHeaderTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'ComfyGo',
                          style: CgRefType.display.copyWith(
                            color: CgRefColors.onArt,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Travel Bangladesh, comfortably.',
                          style: CgRefType.body.copyWith(
                            color: Colors.white.withValues(alpha: .90),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Form sits directly on the photo+gradient — no solid
                // sheet covering the lower half of the page.
                Padding(
                  padding: EdgeInsets.fromLTRB(24, 4, 24, 32 + bottomInset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        style: CgRefType.headline.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 20),
                      body,
                    ],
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
