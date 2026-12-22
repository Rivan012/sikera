import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../routes/app_pages.dart';

/// Halaman pembuka SIKERA dengan logo dan indikator progres pemuatan.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  static const Duration _splashDuration = Duration(seconds: 3);

  late final AnimationController _controller;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _barProgress;
  bool _motionConfigured = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _splashDuration,
    );

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.14, curve: Curves.easeOutCubic),
    );

    _barProgress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );

    _navigateAfterDelay();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_motionConfigured) {
      _motionConfigured = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward();
      }
    }
  }

  Future<void> _navigateAfterDelay() async {
    await Future.delayed(_splashDuration);
    if (!mounted) return;

    final destination = StorageService.hasToken
        ? (StorageService.termsPrivacyAccepted
              ? Routes.HOME
              : Routes.TERMS_PRIVACY_CONSENT)
        : StorageService.onboardingCompleted
        ? Routes.LOGIN
        : Routes.ONBOARDING;
    Get.offAllNamed(destination);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.backgroundDark : AppTheme.backgroundLight;
    final accentColor = isDark ? AppTheme.primary500 : AppTheme.primary700;
    final trackColor = isDark
        ? AppTheme.softAccentSurfaceDark
        : AppTheme.primary50;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: bgColor,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(color: bgColor),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 480;
                final visibleWidth = math.min(
                  compact ? 176.0 : 244.0,
                  math.max(132.0, constraints.maxWidth * 0.64),
                );
                // Trim generous transparent padding around the 6250x6250 artwork.
                const widthCrop = 0.66;
                const heightCrop = 0.68;
                final rawImageSize = visibleWidth / widthCrop;
                final barWidth = math.min(220.0, visibleWidth * 0.92);

                final logoImage = SizedBox(
                  key: const ValueKey('splash-logo'),
                  width: visibleWidth,
                  height: visibleWidth * (heightCrop / widthCrop),
                  child: ClipRect(
                    child: OverflowBox(
                      maxWidth: rawImageSize,
                      maxHeight: rawImageSize,
                      minWidth: rawImageSize,
                      minHeight: rawImageSize,
                      alignment: Alignment.center,
                      child: Image.asset(
                        'assets/logo/sikera_logo_putih.png',
                        width: rawImageSize,
                        height: rawImageSize,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                        semanticLabel: 'Logo SIKERA',
                      ),
                    ),
                  ),
                );

                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: compact ? 16 : 32,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FadeTransition(
                          opacity: _logoOpacity,
                          child: isDark
                              ? Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 16 : 22,
                                    vertical: compact ? 12 : 18,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.textPrimaryDark,
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radius2Xl,
                                    ),
                                  ),
                                  child: logoImage,
                                )
                              : logoImage,
                        ),
                        SizedBox(height: compact ? 20 : 28),
                        AnimatedBuilder(
                          animation: _barProgress,
                          builder: (context, _) {
                            final progress = _barProgress.value.clamp(0.0, 1.0);
                            return SizedBox(
                              width: barWidth,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusPill,
                                ),
                                child: LinearProgressIndicator(
                                  key: const ValueKey('splash-loading-bar'),
                                  value: progress,
                                  minHeight: 6,
                                  backgroundColor: trackColor,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    accentColor,
                                  ),
                                  semanticsLabel: 'Memuat aplikasi',
                                  semanticsValue:
                                      '${(progress * 100).round()}%',
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
