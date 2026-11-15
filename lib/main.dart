
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_colors.dart';
import 'core/theme/comfy_theme.dart';
import 'core/theme/theme.dart';
import 'core/widgets/offline_banner.dart';
import 'core/router/app_router.dart';
import 'core/services/network_service.dart';
import 'state/auth_provider.dart';
import 'state/theme_provider.dart';

Future<void> main() async { // Phase 2 · Core Features and Data (5 Oct – 1 Nov 2026): app entry point and health-check wiring.
  WidgetsFlutterBinding.ensureInitialized();

  // On Android, pick the host alias that actually answers (emulator vs USB
  // phone) before the first request goes out.
  await resolveBackendBaseUrl();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };

  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    return true;
  };

  runApp(const ProviderScope(child: ComfyGoApp()));
}

class ComfyGoApp extends ConsumerStatefulWidget {
  const ComfyGoApp({super.key});

  @override
  ConsumerState<ComfyGoApp> createState() => _ComfyGoAppState();
}

class _ComfyGoAppState extends ConsumerState<ComfyGoApp> {
  bool _backendHealthy = true; // Assume healthy first
  bool _showOfflineBanner = false;
  Timer? _healthTimer;

  @override
  void initState() {
    super.initState();
    // Start health check in background after a short delay
    _healthTimer = Timer(const Duration(seconds: 2), _checkBackend);
  }

  @override
  void dispose() {
    _healthTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkBackend() async {
    final healthy = await checkBackendHealth();
    if (!mounted) return;

    setState(() {
      _backendHealthy = healthy;
      _showOfflineBanner = !healthy;
    });

    // Auto-retry every 10 seconds if backend is down
    if (!healthy) {
      _healthTimer?.cancel();
      _healthTimer = Timer.periodic(
        const Duration(seconds: 10),
        (_) => _retryBackend(),
      );
    } else {
      _healthTimer?.cancel();
    }
  }

  Future<void> _retryBackend() async {
    final healthy = await checkBackendHealth();
    if (!mounted) return;

    if (healthy && !_backendHealthy) {
      // Backend came back online!
      setState(() {
        _backendHealthy = true;
        _showOfflineBanner = false;
      });
      _healthTimer?.cancel();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backend reconnected!'),
            backgroundColor: Color(0xFF4CAF50),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeState = ref.watch(themeProvider);
    final authState = ref.watch(authProvider);

    return MaterialApp.router(
      title: 'ComfyGo',
      debugShowCheckedModeBanner: false,
      theme: CgTheme.light,
      darkTheme: CgTheme.dark,
      themeMode: themeState.themeMode,
      routerConfig: router,
      builder: (context, child) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: themeState.isDarkMode
              ? const SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: Brightness.light,
                  statusBarBrightness: Brightness.dark,
                )
              : const SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: Brightness.dark,
                  statusBarBrightness: Brightness.light,
                ),
          child: Stack(
            children: [
              // Main app content
              authState.isInitialized ? child! : _buildLoadingScreen(),

              // Offline banner (non-blocking, at the top)
              if (_showOfflineBanner)
                Positioned(
                  top: MediaQuery.of(context).padding.top,
                  left: 0,
                  right: 0,
                  child: OfflineBanner(onRetry: _retryBackend),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: AppColors.background(context),
      body: Center(
        child: Semantics(
          label: 'Loading ComfyGo',
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: OneUISpacing.avatarXl,
                height: OneUISpacing.avatarXl,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer(context),
                  borderRadius: BorderRadius.circular(OneUISpacing.radiusXl),
                ),
                child: Icon(
                  Icons.flight_takeoff_rounded,
                  size: OneUISpacing.iconXl,
                  color: AppColors.onPrimaryContainer(context),
                ),
              ),
              const SizedBox(height: OneUISpacing.xxl),
              Text(
                'ComfyGo',
                style: Theme.of(context).textTheme.displaySmall
                    ?.copyWith(color: AppColors.textPrimary(context)),
              ),
              const SizedBox(height: OneUISpacing.lg),
              CircularProgressIndicator(color: AppColors.primary(context)),
            ],
          ),
        ),
      ),
    );
  }
}
