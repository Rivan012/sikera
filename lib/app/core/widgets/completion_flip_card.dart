import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tactile 3D flip card used to celebrate completed Pre-Test, Post-Test,
/// period logs, and BMI analyses. Automatically flips from cover to result
/// once, supports manual flip by tap or keyboard, and honors reduced motion.
class CompletionFlipCard extends StatefulWidget {
  /// Default width-to-height aspect ratio matching the 1250x850 cover artwork.
  static const double defaultAspectRatio = 1250 / 850;

  final IconData frontIcon;
  final String? frontEyebrow;
  final String frontTitle;
  final String? frontSubtitle;
  final String? frontImageAsset;
  final Color? frontImageBackgroundColor;
  final double aspectRatio;
  final Widget backChild;
  final Color? accentColor;
  final Color? backSurfaceColor;
  final Color? backBorderColor;
  final bool autoFlip;
  final bool showBurst;
  final VoidCallback? onFlipCompleted;
  final EdgeInsetsGeometry padding;

  const CompletionFlipCard({
    super.key,
    required this.frontIcon,
    this.frontEyebrow,
    required this.frontTitle,
    this.frontSubtitle,
    this.frontImageAsset,
    this.frontImageBackgroundColor,
    this.aspectRatio = defaultAspectRatio,
    required this.backChild,
    this.accentColor,
    this.backSurfaceColor,
    this.backBorderColor,
    this.autoFlip = true,
    this.showBurst = true,
    this.onFlipCompleted,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
  });

  @override
  State<CompletionFlipCard> createState() => _CompletionFlipCardState();
}

class _CompletionFlipCardState extends State<CompletionFlipCard>
    with TickerProviderStateMixin {
  late final AnimationController _flipController;
  late final AnimationController _burstController;
  bool _configured = false;
  bool _burstPlayed = false;
  bool _isFront = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 980),
    )..addListener(_onFlipTick);
    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 820),
    );
  }

  void _onFlipTick() {
    if (!_burstPlayed &&
        widget.showBurst &&
        !_reduceMotion &&
        _flipController.value >= 0.62 &&
        _flipController.status == AnimationStatus.forward) {
      _burstPlayed = true;
      _burstController.forward(from: 0);
    }
    final nextFront = _flipController.value < 0.5;
    if (nextFront != _isFront) {
      _isFront = nextFront;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_configured) return;
    _configured = true;

    if (!widget.autoFlip || _reduceMotion) {
      _flipController.value = 1.0;
      _isFront = false;
      _burstPlayed = true;
    } else {
      _isFront = true;
      _flipController.forward().whenComplete(() {
        if (mounted) widget.onFlipCompleted?.call();
      });
    }
  }

  void _toggleFlip() {
    if (_reduceMotion) {
      setState(() {
        final showBack = _flipController.value < 0.5;
        _flipController.value = showBack ? 1.0 : 0.0;
        _isFront = !showBack;
      });
      return;
    }
    _flipController.duration = const Duration(milliseconds: 560);
    if (_flipController.value >= 0.5) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
  }

  @override
  void dispose() {
    _flipController.removeListener(_onFlipTick);
    _flipController.dispose();
    _burstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent =
        widget.accentColor ??
        (isDark ? AppTheme.primary500 : AppTheme.primary700);
    final backSurface =
        widget.backSurfaceColor ??
        (isDark ? AppTheme.softAccentSurfaceDark : AppTheme.primary50);
    final backBorder =
        widget.backBorderColor ??
        (isDark
            ? AppTheme.primary500.withValues(alpha: 0.45)
            : AppTheme.strongBorderLight);

    return AnimatedBuilder(
      animation: Listenable.merge([_flipController, _burstController]),
      builder: (context, _) {
        final rawT = _flipController.value;
        // Brief anticipation on initial auto-flip keeps the motion tactile.
        final isInitialRun =
            _flipController.duration != const Duration(milliseconds: 560);
        final flipT = isInitialRun
            ? ((rawT - 0.16) / 0.84).clamp(0.0, 1.0)
            : rawT;
        final easedT = Curves.easeInOutCubic.transform(flipT);
        final angle = easedT * math.pi;
        final showBack = angle >= (math.pi / 2);

        // Card lifts slightly toward the viewer during the mid-flip turn.
        final lift = _reduceMotion ? 0.0 : math.sin(easedT * math.pi);
        final scale = 1.0 + (lift * 0.04);

        final matrix = Matrix4.identity();
        if (!_reduceMotion) {
          matrix.setEntry(3, 2, 0.0011);
          matrix.rotateY(showBack ? angle - math.pi : angle);
        }

        final dynamicShadow = isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22 + (lift * 0.20)),
                  blurRadius: 12 + (lift * 18),
                  offset: Offset(0, 2 + (lift * 8)),
                ),
              ]
            : [
                BoxShadow(
                  color: AppTheme.primary900.withValues(
                    alpha: 0.05 + (lift * 0.09),
                  ),
                  blurRadius: 10 + (lift * 16),
                  offset: Offset(0, 2 + (lift * 8)),
                ),
              ];

        final card = LayoutBuilder(
          builder: (context, constraints) {
            final minHeight = constraints.hasBoundedWidth && widget.aspectRatio > 0
                ? constraints.maxWidth / widget.aspectRatio
                : 0.0;
            final frontFace = _buildFrontFace(
              context,
              isDark: isDark,
              accent: accent,
              minHeight: minHeight,
            );
            final backFace = _buildBackFace(
              context,
              isDark: isDark,
              accent: accent,
              surface: backSurface,
              border: backBorder,
              minHeight: minHeight,
            );

            return Transform.scale(
              scale: scale,
              child: Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: Semantics(
                  button: true,
                  hint: 'Ketuk untuk membalik kartu',
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    child: InkWell(
                      key: const ValueKey('completion-flip-card-toggle'),
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      onTap: _toggleFlip,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                          boxShadow: dynamicShadow,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Keep both faces in layout sizing so neither can overflow.
                            IgnorePointer(
                              ignoring: !showBack,
                              child: ExcludeSemantics(
                                excluding: !showBack,
                                child: Visibility(
                                  visible: showBack,
                                  maintainSize: true,
                                  maintainAnimation: true,
                                  maintainState: true,
                                  child: backFace,
                                ),
                              ),
                            ),
                            if (widget.frontImageAsset != null)
                              Positioned.fill(
                                child: IgnorePointer(
                                  ignoring: showBack,
                                  child: ExcludeSemantics(
                                    excluding: showBack,
                                    child: Visibility(
                                      visible: !showBack,
                                      maintainSize: true,
                                      maintainAnimation: true,
                                      maintainState: true,
                                      child: frontFace,
                                    ),
                                  ),
                                ),
                              )
                            else
                              IgnorePointer(
                                ignoring: showBack,
                                child: ExcludeSemantics(
                                  excluding: showBack,
                                  child: Visibility(
                                    visible: !showBack,
                                    maintainSize: true,
                                    maintainAnimation: true,
                                    maintainState: true,
                                    child: frontFace,
                                  ),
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
        );

        if (!widget.showBurst || _reduceMotion || _burstController.value == 0) {
          return card;
        }

        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _BurstRingsPainter(
                    progress: _burstController.value,
                    primaryColor: accent,
                    secondaryColor: isDark
                        ? AppTheme.primary200
                        : AppTheme.success,
                  ),
                ),
              ),
            ),
            card,
          ],
        );
      },
    );
  }

  Widget _buildFrontFace(
    BuildContext context, {
    required bool isDark,
    required Color accent,
    required double minHeight,
  }) {
    final imageAsset = widget.frontImageAsset;
    if (imageAsset != null) {
      final semanticLabel = [
        if (widget.frontEyebrow != null &&
            widget.frontEyebrow!.trim().isNotEmpty)
          widget.frontEyebrow!.trim(),
        widget.frontTitle.trim(),
        if (widget.frontSubtitle != null &&
            widget.frontSubtitle!.trim().isNotEmpty)
          widget.frontSubtitle!.trim(),
      ].join('. ');
      final bgColor =
          widget.frontImageBackgroundColor ?? const Color(0xFFC6F2F5);

      return Semantics(
        image: true,
        label: semanticLabel,
        child: Container(
          key: const ValueKey('completion-flip-front'),
          width: double.infinity,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            border: Border.all(
              color: isDark
                  ? AppTheme.borderDark
                  : AppTheme.strongBorderLight,
              width: 1.2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final hasSize =
                  constraints.maxWidth > 0 && constraints.maxHeight > 0;
              final cardRatio = hasSize
                  ? constraints.maxWidth / constraints.maxHeight
                  : widget.aspectRatio;
              final useCover = (cardRatio - widget.aspectRatio).abs() <= 0.14;
              return Stack(
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFC6F2F5),
                          Color(0xFFD8F6FA),
                          Color(0xFFEDF9FD),
                        ],
                      ),
                    ),
                  ),
                  Image.asset(
                    imageAsset,
                    width: double.infinity,
                    height: double.infinity,
                    fit: useCover ? BoxFit.cover : BoxFit.contain,
                    alignment: Alignment.center,
                  ),
                ],
              );
            },
          ),
        ),
      );
    }

    final gradientColors = isDark
        ? const [Color(0xFF0B2E46), Color(0xFF005B8A), Color(0xFF0077B6)]
        : const [AppTheme.primary900, AppTheme.primary700, AppTheme.primary500];

    return Container(
      key: const ValueKey('completion-flip-front'),
      width: double.infinity,
      constraints: minHeight > 0 ? BoxConstraints(minHeight: minHeight) : null,
      alignment: Alignment.center,
      padding: widget.padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.24),
          width: 1.2,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _CardMotifPainter()),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                ),
                child: Icon(widget.frontIcon, size: 30, color: Colors.white),
              ),
              if (widget.frontEyebrow != null &&
                  widget.frontEyebrow!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  widget.frontEyebrow!.trim(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.88),
                    letterSpacing: 0.3,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                widget.frontTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              if (widget.frontSubtitle != null &&
                  widget.frontSubtitle!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  widget.frontSubtitle!.trim(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: Colors.white.withValues(alpha: 0.90),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBackFace(
    BuildContext context, {
    required bool isDark,
    required Color accent,
    required Color surface,
    required Color border,
    required double minHeight,
  }) {
    final hintColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;

    return Container(
      key: const ValueKey('completion-flip-back'),
      width: double.infinity,
      constraints: minHeight > 0 ? BoxConstraints(minHeight: minHeight) : null,
      alignment: Alignment.center,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: border, width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.backChild,
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.flip_rounded, size: 15, color: hintColor),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Ketuk kartu untuk membalik',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: hintColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardMotifPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.12);
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.15),
      size.shortestSide * 0.34,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.1, size.height * 0.85),
      size.shortestSide * 0.28,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CardMotifPainter oldDelegate) => false;
}

class _BurstRingsPainter extends CustomPainter {
  const _BurstRingsPainter({
    required this.progress,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final double progress;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    if (fade <= 0.01) return;

    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = math.min(size.width, size.height) * 0.38;

    // Subtle expanding accent ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0 * fade
      ..color = primaryColor.withValues(alpha: 0.36 * fade);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: size.width + (26 * t),
          height: size.height + (26 * t),
        ),
        Radius.circular(AppTheme.radiusXl + (10 * t)),
      ),
      ringPaint,
    );

    // Restrained radial celebration dots around the card perimeter
    const dotCount = 12;
    for (var i = 0; i < dotCount; i++) {
      final theta = (i * (2 * math.pi / dotCount)) - (math.pi / 2);
      final rx = (size.width * 0.50) + (28 + (i.isEven ? 14 : 4)) * t;
      final ry = (size.height * 0.48) + (24 + (i.isOdd ? 14 : 4)) * t;
      final pos = Offset(
        center.dx + math.cos(theta) * rx,
        center.dy + math.sin(theta) * ry,
      );
      final dotRadius = (i.isEven ? 4.8 : 3.4) * (1.0 - (0.35 * t));
      final color = i % 3 == 0
          ? secondaryColor
          : (i % 3 == 1 ? primaryColor : AppTheme.primary500);
      final paint = Paint()
        ..color = color.withValues(alpha: 0.85 * fade)
        ..style = PaintingStyle.fill;
      if (i.isEven && baseRadius > 0) {
        canvas.drawCircle(pos, dotRadius, paint);
      } else {
        final rect = Rect.fromCenter(
          center: pos,
          width: dotRadius * 2.1,
          height: dotRadius * 1.1,
        );
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(theta + (t * 0.8));
        canvas.translate(-pos.dx, -pos.dy);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(2)),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BurstRingsPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor;
}
