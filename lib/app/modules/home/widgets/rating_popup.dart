import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import 'posttest_countdown_popup.dart';

/// Hasil pengiriman penilaian pengguna ke API `/api/v1/rating`.
class RatingSubmitResult {
  const RatingSubmitResult({
    required this.success,
    this.message,
  });

  final bool success;
  final String? message;
}

/// Mengatur kelayakan dan jeda tampil 3 hari sekali per akun untuk pop-up
/// penilaian aplikasi di halaman Beranda.
class RatingPopupScheduler {
  const RatingPopupScheduler._();

  static const int cooldownDays = 3;

  static bool isEligible({
    required bool hasToken,
    required bool isAdmin,
  }) {
    return hasToken && !isAdmin;
  }

  static bool canShowNow(DateTime now) {
    final todayKey = PosttestPopupScheduler.formatLocalDateKey(now);
    if (StorageService.getRatingPopupLastShownDate() == todayKey) {
      return false;
    }
    final nextShowAt = StorageService.getRatingPopupNextShowAt();
    if (nextShowAt != null && now.isBefore(nextShowAt)) {
      return false;
    }
    return true;
  }

  static Future<DateTime> recordShown(DateTime now) async {
    final nextShowAt = now.add(const Duration(days: cooldownDays));
    await StorageService.setRatingPopupLastShownDate(
      PosttestPopupScheduler.formatLocalDateKey(now),
    );
    await StorageService.setRatingPopupNextShowAt(nextShowAt);
    return nextShowAt;
  }
}

Future<int?> showRatingPopup(
  BuildContext context, {
  required Future<RatingSubmitResult> Function(int rating) onSubmitRating,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);

  return showGeneralDialog<int>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup pop-up penilaian',
    barrierColor: Colors.black.withValues(alpha: 0.62),
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return RatingPopup(onSubmitRating: onSubmitRating);
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      if (reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class RatingPopup extends StatefulWidget {
  const RatingPopup({
    super.key,
    required this.onSubmitRating,
  });

  static const String bannerAssetPath = 'assets/banner/rating_banner.png';
  static const double bannerAspectRatio = 720 / 575;

  // Menutup 5 bintang stiker bawaan gambar dan memberi ruang sentuh nyaman.
  static const Rect _starPillRect = Rect.fromLTWH(
    0.22000,
    0.44800,
    0.56000,
    0.13200,
  );
  static const Rect _submitButtonRect = Rect.fromLTWH(
    0.24583,
    0.82261,
    0.51806,
    0.08348,
  );
  static const double _submitHitPadY = 0.0160;

  final Future<RatingSubmitResult> Function(int rating) onSubmitRating;

  @override
  State<RatingPopup> createState() => _RatingPopupState();
}

class _RatingPopupState extends State<RatingPopup> {
  static const Color _activeStarColor = Color(0xFFF5B400);
  static const Color _inactiveStarColor = Color(0xFF94A3B8);

  int _selectedRating = 0;
  bool _isSubmitting = false;
  bool _showValidation = false;
  String? _errorMessage;

  static String _ratingLabel(int rating) {
    return switch (rating) {
      1 => '1 dari 5 bintang: Sangat kurang',
      2 => '2 dari 5 bintang: Kurang',
      3 => '3 dari 5 bintang: Cukup baik',
      4 => '4 dari 5 bintang: Baik',
      5 => '5 dari 5 bintang: Sangat baik',
      _ => 'Ketuk bintang untuk memberi penilaian.',
    };
  }

  void _selectRating(int rating) {
    if (_isSubmitting) return;
    setState(() {
      _selectedRating = rating;
      _showValidation = false;
      _errorMessage = null;
    });
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;
    if (_selectedRating < 1 || _selectedRating > 5) {
      setState(() {
        _showValidation = true;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _showValidation = false;
      _errorMessage = null;
    });

    RatingSubmitResult result;
    try {
      result = await widget.onSubmitRating(_selectedRating);
    } catch (_) {
      result = const RatingSubmitResult(
        success: false,
        message: 'Penilaian belum dapat dikirim. Coba lagi nanti.',
      );
    }

    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(_selectedRating);
      return;
    }

    setState(() {
      _isSubmitting = false;
      _errorMessage = (result.message?.trim().isNotEmpty ?? false)
          ? result.message!.trim()
          : 'Penilaian belum dapat dikirim. Coba lagi nanti.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final closeBg = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final closeBorder = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final closeFg = isDark ? AppTheme.textPrimaryDark : AppTheme.primary900;

    final hasError = _errorMessage != null;
    final hasWarning = _showValidation && _selectedRating == 0;
    final captionBg = hasError
        ? (isDark ? const Color(0xFF4C252B) : AppTheme.errorLight)
        : hasWarning
        ? (isDark ? const Color(0xFF332615) : AppTheme.warningLight)
        : (isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight);
    final captionBorder = hasError
        ? (isDark
              ? const Color(0xFFFFB4AB).withValues(alpha: 0.45)
              : AppTheme.error.withValues(alpha: 0.35))
        : hasWarning
        ? (isDark
              ? AppTheme.warning.withValues(alpha: 0.55)
              : AppTheme.warning.withValues(alpha: 0.45))
        : (isDark ? AppTheme.borderDark : AppTheme.borderLight);
    final captionFg = hasError
        ? (isDark ? const Color(0xFFFFB4AB) : AppTheme.error)
        : hasWarning
        ? (isDark ? const Color(0xFFFCD34D) : const Color(0xFF7C4A03))
        : (isDark ? AppTheme.textPrimaryDark : AppTheme.primary900);
    final captionIcon = hasError
        ? Icons.error_outline_rounded
        : hasWarning
        ? Icons.info_outline_rounded
        : _selectedRating > 0
        ? Icons.star_rounded
        : Icons.touch_app_outlined;
    final captionIconColor = hasError
        ? (isDark ? const Color(0xFFFFB4AB) : AppTheme.error)
        : hasWarning
        ? (isDark ? const Color(0xFFFBBF24) : AppTheme.warning)
        : _selectedRating > 0
        ? _activeStarColor
        : (isDark ? AppTheme.primary200 : AppTheme.primary700);
    final captionText = hasError
        ? _errorMessage!
        : hasWarning
        ? 'Pilih 1 sampai 5 bintang terlebih dahulu.'
        : _ratingLabel(_selectedRating);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!_isSubmitting) Navigator.of(context).maybePop();
        },
      },
      child: Focus(
        autofocus: true,
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          namesRoute: true,
          label: 'Penilaian pengalaman belajar di SIKERA',
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            AspectRatio(
                              aspectRatio: RatingPopup.bannerAspectRatio,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final w = constraints.maxWidth;
                                  final h = constraints.maxHeight;
                                  return Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        RatingPopup.bannerAssetPath,
                                        fit: BoxFit.contain,
                                        excludeFromSemantics: true,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                _RatingBannerFallback(
                                                  selectedRating:
                                                      _selectedRating,
                                                  isSubmitting: _isSubmitting,
                                                  onSelectRating: _selectRating,
                                                  onSubmit: _handleSubmit,
                                                ),
                                      ),
                                      Positioned(
                                        left: RatingPopup._starPillRect.left * w,
                                        top: RatingPopup._starPillRect.top * h,
                                        width:
                                            RatingPopup._starPillRect.width * w,
                                        height:
                                            RatingPopup._starPillRect.height *
                                            h,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              AppTheme.radiusPill,
                                            ),
                                            border: Border.all(
                                              color: AppTheme.borderLight,
                                              width: 1.2,
                                            ),
                                            boxShadow: AppTheme.cardShadow,
                                          ),
                                          child: Row(
                                            children: [
                                              for (var star = 1; star <= 5; star++)
                                                Expanded(
                                                  child: _StarButton(
                                                    starValue: star,
                                                    filled:
                                                        star <= _selectedRating,
                                                    enabled: !_isSubmitting,
                                                    activeColor:
                                                        _activeStarColor,
                                                    inactiveColor:
                                                        _inactiveStarColor,
                                                    onTap: () =>
                                                        _selectRating(star),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      _RatingSubmitOverlay(
                                        rect: RatingPopup._submitButtonRect,
                                        containerWidth: w,
                                        containerHeight: h,
                                        hitPadY: RatingPopup._submitHitPadY,
                                        isSubmitting: _isSubmitting,
                                        onTap: _handleSubmit,
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 6,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: closeBg,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: closeBorder,
                                    width: 1.2,
                                  ),
                                  boxShadow: isDark
                                      ? null
                                      : AppTheme.elevatedCardShadow,
                                ),
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: IconButton(
                                    key: const ValueKey('rating-popup-close-btn'),
                                    tooltip: 'Tutup',
                                    onPressed: _isSubmitting
                                        ? null
                                        : () => Navigator.of(context).pop(),
                                    style: IconButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      foregroundColor: closeFg,
                                      shape: const CircleBorder(),
                                    ),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          liveRegion: hasError || hasWarning,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: captionBg,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusMd,
                              ),
                              border: Border.all(
                                color: captionBorder,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  captionIcon,
                                  size: 18,
                                  color: captionIconColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    captionText,
                                    key: const ValueKey('rating-popup-caption'),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      height: 1.35,
                                      color: captionFg,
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
            ),
          ),
        ),
      ),
    );
  }
}

class _StarButton extends StatefulWidget {
  const _StarButton({
    required this.starValue,
    required this.filled,
    required this.enabled,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final int starValue;
  final bool filled;
  final bool enabled;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  State<_StarButton> createState() => _StarButtonState();
}

class _StarButtonState extends State<_StarButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget.filled,
      enabled: widget.enabled,
      label: '${widget.starValue} bintang',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: ValueKey('rating-star-${widget.starValue}'),
          onTap: widget.enabled ? widget.onTap : null,
          onFocusChange: (value) => setState(() => _focused = value),
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          splashColor: widget.activeColor.withValues(alpha: 0.22),
          highlightColor: widget.activeColor.withValues(alpha: 0.12),
          focusColor: Colors.transparent,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: _focused
                  ? Border.all(color: AppTheme.primary700, width: 2)
                  : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  widget.filled
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 32,
                  color: widget.filled
                      ? widget.activeColor
                      : widget.inactiveColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RatingSubmitOverlay extends StatefulWidget {
  const _RatingSubmitOverlay({
    required this.rect,
    required this.containerWidth,
    required this.containerHeight,
    required this.hitPadY,
    required this.isSubmitting,
    required this.onTap,
  });

  final Rect rect;
  final double containerWidth;
  final double containerHeight;
  final double hitPadY;
  final bool isSubmitting;
  final VoidCallback onTap;

  @override
  State<_RatingSubmitOverlay> createState() => _RatingSubmitOverlayState();
}

class _RatingSubmitOverlayState extends State<_RatingSubmitOverlay> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final w = widget.containerWidth;
    final h = widget.containerHeight;
    final visualH = widget.rect.height * h;
    final padPx = widget.hitPadY * h;

    return Positioned(
      left: widget.rect.left * w,
      top: (widget.rect.top * h) - padPx,
      width: widget.rect.width * w,
      height: visualH + (padPx * 2),
      child: Semantics(
        button: true,
        enabled: !widget.isSubmitting,
        label: widget.isSubmitting ? 'Mengirim penilaian' : 'Kirim Penilaian',
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const ValueKey('rating-popup-submit-btn'),
            onTap: widget.isSubmitting ? null : widget.onTap,
            onFocusChange: (value) => setState(() => _focused = value),
            onHover: (value) => setState(() => _hovered = value),
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            splashColor: AppTheme.primary700.withValues(alpha: 0.14),
            highlightColor: AppTheme.primary700.withValues(alpha: 0.08),
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: Center(
              child: Container(
                height: visualH,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: widget.isSubmitting
                      ? const Color(0xF5F4FAF8)
                      : (_hovered
                            ? AppTheme.primary700.withValues(alpha: 0.08)
                            : Colors.transparent),
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  border: _focused
                      ? Border.all(color: AppTheme.primary700, width: 2.5)
                      : null,
                ),
                child: widget.isSubmitting
                    ? const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.primary700,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Mengirim...',
                                style: TextStyle(
                                  color: AppTheme.primary900,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RatingBannerFallback extends StatelessWidget {
  const _RatingBannerFallback({
    required this.selectedRating,
    required this.isSubmitting,
    required this.onSelectRating,
    required this.onSubmit,
  });

  final int selectedRating;
  final bool isSubmitting;
  final ValueChanged<int> onSelectRating;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final border = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final bodyColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 44, 20, 20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppTheme.radius2Xl),
        border: Border.all(color: border, width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Suka Belajar di SIKERA?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: headingColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Yuk, beri penilaian untuk pengalamanmu!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: bodyColor),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var star = 1; star <= 5; star++)
                IconButton(
                  onPressed: isSubmitting ? null : () => onSelectRating(star),
                  icon: Icon(
                    star <= selectedRating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: star <= selectedRating
                        ? const Color(0xFFF5B400)
                        : const Color(0xFF94A3B8),
                    size: 32,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: isSubmitting ? null : onSubmit,
            child: Text(isSubmitting ? 'Mengirim...' : 'Kirim Penilaian'),
          ),
        ],
      ),
    );
  }
}
