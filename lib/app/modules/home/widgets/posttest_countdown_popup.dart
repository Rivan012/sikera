import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/module_model.dart';

/// Mengatur kelayakan dan jeda acak (sekitar 1 hari sekali) untuk pop-up
/// hitung mundur Post-Test Akhir di halaman Beranda.
class PosttestPopupScheduler {
  const PosttestPopupScheduler._();

  static const int minCooldownHours = 18;
  static const int maxCooldownHours = 30;
  static const int minTriggerDelayMs = 450;
  static const int maxTriggerDelayMs = 1150;

  static String formatLocalDateKey(DateTime dateTime) {
    final local = dateTime.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Hanya tampil ketika seluruh modul sudah tuntas, Post-Test belum selesai,
  /// dan terdapat jadwal hitung mundur nyata dari server atau status siap.
  static bool isStatusEligible(GlobalPosttestStatus? status, DateTime now) {
    if (status == null ||
        !status.allModulesCompleted ||
        status.hasCompletedPosttest) {
      return false;
    }
    final availability = status.availabilityAt(now);
    if (availability == PosttestAvailability.available) {
      return true;
    }
    if (availability == PosttestAvailability.waitingCooldown) {
      return status.effectiveAvailableAt != null ||
          status.serverRemaining != null;
    }
    return false;
  }

  static bool canShowNow(DateTime now) {
    final todayKey = formatLocalDateKey(now);
    if (StorageService.getPosttestPopupLastShownDate() == todayKey) {
      return false;
    }
    final nextShowAt = StorageService.getPosttestPopupNextShowAt();
    if (nextShowAt != null && now.isBefore(nextShowAt)) {
      return false;
    }
    return true;
  }

  static Future<DateTime> recordShown(
    DateTime now, {
    math.Random? random,
  }) async {
    final rng = random ?? math.Random();
    final hours =
        minCooldownHours +
        rng.nextInt(maxCooldownHours - minCooldownHours + 1);
    final minutes = rng.nextInt(60);
    final nextShowAt = now.add(Duration(hours: hours, minutes: minutes));
    await StorageService.setPosttestPopupLastShownDate(formatLocalDateKey(now));
    await StorageService.setPosttestPopupNextShowAt(nextShowAt);
    return nextShowAt;
  }

  static Duration nextTriggerDelay({math.Random? random}) {
    final rng = random ?? math.Random();
    final span = maxTriggerDelayMs - minTriggerDelayMs + 1;
    return Duration(milliseconds: minTriggerDelayMs + rng.nextInt(span));
  }
}

Future<void> showPosttestCountdownPopup(
  BuildContext context, {
  required GlobalPosttestStatus initialStatus,
  ValueListenable<GlobalPosttestStatus?>? statusListenable,
  required VoidCallback onReviewModules,
  required VoidCallback onStartPosttest,
  Future<void> Function()? onRefreshStatus,
  DateTime Function()? nowProvider,
  bool? enableTicker,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup pengingat Post-Test',
    barrierColor: Colors.black.withValues(alpha: 0.62),
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return PosttestCountdownPopup(
        initialStatus: initialStatus,
        statusListenable: statusListenable,
        onReviewModules: onReviewModules,
        onStartPosttest: onStartPosttest,
        onRefreshStatus: onRefreshStatus,
        nowProvider: nowProvider,
        enableTicker: enableTicker,
      );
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

class PosttestCountdownPopup extends StatefulWidget {
  const PosttestCountdownPopup({
    super.key,
    required this.initialStatus,
    this.statusListenable,
    required this.onReviewModules,
    required this.onStartPosttest,
    this.onRefreshStatus,
    this.nowProvider,
    this.enableTicker,
  });

  static const String bannerAssetPath =
      'assets/banner/posttest_countdown_banner.png';
  static const double bannerAspectRatio = 733 / 1008;

  // Koordinat ternormalisasi hasil pengukuran aset 733x1008.
  static const List<Rect> _countdownSlotRects = [
    Rect.fromLTWH(0.14598, 0.60119, 0.14325, 0.09722), // Hari
    Rect.fromLTWH(0.33834, 0.60119, 0.14325, 0.09722), // Jam
    Rect.fromLTWH(0.53206, 0.60119, 0.14325, 0.09722), // Menit
    Rect.fromLTWH(0.72306, 0.60119, 0.14325, 0.09722), // Detik
  ];

  static const Rect _reviewButtonRect = Rect.fromLTWH(
    0.12278,
    0.77778,
    0.75716,
    0.07937,
  );
  static const Rect _startButtonRect = Rect.fromLTWH(
    0.12142,
    0.87103,
    0.75580,
    0.07937,
  );
  static const double _buttonHitPadY = 0.0078;

  final GlobalPosttestStatus initialStatus;
  final ValueListenable<GlobalPosttestStatus?>? statusListenable;
  final VoidCallback onReviewModules;
  final VoidCallback onStartPosttest;
  final Future<void> Function()? onRefreshStatus;
  final DateTime Function()? nowProvider;
  final bool? enableTicker;

  @override
  State<PosttestCountdownPopup> createState() => _PosttestCountdownPopupState();
}

class _PosttestCountdownPopupState extends State<PosttestCountdownPopup>
    with WidgetsBindingObserver {
  Timer? _countdownTimer;
  late GlobalPosttestStatus _status;
  late DateTime _currentNow;
  bool _hasTriggeredExpirySync = false;
  bool _showLockedNotice = false;
  DateTime? _lastResumeSyncAt;

  bool get _shouldTick {
    final isTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    return widget.enableTicker ?? !isTestBinding;
  }

  DateTime _readNow() => widget.nowProvider?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _status = widget.statusListenable?.value ?? widget.initialStatus;
    _currentNow = _readNow();
    widget.statusListenable?.addListener(_handleStatusChanged);
    _syncCountdownTimer();
  }

  @override
  void didUpdateWidget(covariant PosttestCountdownPopup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.statusListenable != widget.statusListenable) {
      oldWidget.statusListenable?.removeListener(_handleStatusChanged);
      widget.statusListenable?.addListener(_handleStatusChanged);
      _handleStatusChanged();
    }
    if (oldWidget.initialStatus != widget.initialStatus &&
        widget.statusListenable == null) {
      _applyStatus(widget.initialStatus);
    }
    if (oldWidget.enableTicker != widget.enableTicker) {
      _syncCountdownTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (widget.onRefreshStatus == null || _status.hasCompletedPosttest) return;
    final now = DateTime.now();
    if (_lastResumeSyncAt != null &&
        now.difference(_lastResumeSyncAt!) < const Duration(seconds: 3)) {
      return;
    }
    _lastResumeSyncAt = now;
    widget.onRefreshStatus!();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.statusListenable?.removeListener(_handleStatusChanged);
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _handleStatusChanged() {
    final next = widget.statusListenable?.value;
    if (next == null || !mounted) return;
    _applyStatus(next);
  }

  void _applyStatus(GlobalPosttestStatus next) {
    final unlockedOrRescheduled =
        _status.effectiveAvailableAt != next.effectiveAvailableAt ||
        _status.isUnlocked != next.isUnlocked;
    setState(() {
      _status = next;
      _currentNow = _readNow();
      if (next.availabilityAt(_currentNow) == PosttestAvailability.available) {
        _showLockedNotice = false;
      }
      if (unlockedOrRescheduled) {
        _hasTriggeredExpirySync = false;
      }
    });
    _syncCountdownTimer();
  }

  void _syncCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;

    if (_status.hasCompletedPosttest ||
        !_status.allModulesCompleted ||
        _status.isUnlocked) {
      _hasTriggeredExpirySync = false;
      return;
    }
    if (_status.effectiveAvailableAt == null &&
        _status.serverRemaining == null) {
      return;
    }

    final remaining = _status.remainingDuration(_currentNow);
    if (remaining <= Duration.zero) {
      if (!_status.isWaitingServerUnlock &&
          !_hasTriggeredExpirySync &&
          widget.onRefreshStatus != null) {
        _hasTriggeredExpirySync = true;
        scheduleMicrotask(() {
          if (mounted) widget.onRefreshStatus?.call();
        });
      }
      return;
    }

    if (!_shouldTick) return;

    final nextDelay = remaining < const Duration(seconds: 1)
        ? remaining
        : const Duration(seconds: 1);

    _countdownTimer = Timer(nextDelay, () {
      if (!mounted) return;
      setState(() => _currentNow = _readNow());
      _syncCountdownTimer();
    });
  }

  void _handleReviewTap() {
    Navigator.of(context).pop();
    widget.onReviewModules();
  }

  void _handleStartTap(PosttestAvailability availability) {
    if (availability == PosttestAvailability.available) {
      Navigator.of(context).pop();
      widget.onStartPosttest();
      return;
    }
    setState(() => _showLockedNotice = true);
  }

  String _formatTwoDigits(int value) => value.toString().padLeft(2, '0');

  String _buildStatusCaption(PosttestAvailability availability) {
    if (availability == PosttestAvailability.available) {
      return 'Post-Test Akhir sudah terbuka dan siap dikerjakan.';
    }
    if (_status.isWaitingServerUnlock) {
      return 'Masa tunggu selesai. Menunggu konfirmasi pembukaan dari server.';
    }
    final unlockAt = _status.displayUnlockAt(_currentNow);
    if (unlockAt != null) {
      final formatted = DateFormat('d MMM yyyy, HH.mm').format(unlockAt);
      if (_showLockedNotice) {
        return 'Belum terbuka. Sisa ${_status.formatRemaining(_currentNow)} ($formatted).';
      }
      return 'Post-Test terbuka pada $formatted';
    }
    if (_showLockedNotice) {
      return 'Post-Test belum terbuka. Sisa ${_status.formatRemaining(_currentNow)}.';
    }
    return 'Gunakan waktu tunggu untuk mengulas kembali materi.';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final availability = _status.availabilityAt(_currentNow);
    final isUnlocked = availability == PosttestAvailability.available;
    final remaining = isUnlocked
        ? Duration.zero
        : _status.remainingDuration(_currentNow);
    final days = remaining.inDays;
    final hours = remaining.inHours.remainder(24);
    final minutes = remaining.inMinutes.remainder(60);
    final seconds = remaining.inSeconds.remainder(60);
    final digits = [
      _formatTwoDigits(days),
      _formatTwoDigits(hours),
      _formatTwoDigits(minutes),
      _formatTwoDigits(seconds),
    ];

    final closeBg = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final closeBorder = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final closeFg = isDark ? AppTheme.textPrimaryDark : AppTheme.primary900;

    final captionBg = _showLockedNotice && !isUnlocked
        ? (isDark ? const Color(0xFF332615) : AppTheme.warningLight)
        : (isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight);
    final captionBorder = _showLockedNotice && !isUnlocked
        ? (isDark
              ? AppTheme.warning.withValues(alpha: 0.55)
              : AppTheme.warning.withValues(alpha: 0.45))
        : (isDark ? AppTheme.borderDark : AppTheme.borderLight);
    final captionFg = _showLockedNotice && !isUnlocked
        ? (isDark ? const Color(0xFFFCD34D) : const Color(0xFF7C4A03))
        : (isDark ? AppTheme.textPrimaryDark : AppTheme.primary900);
    final captionIcon = isUnlocked
        ? Icons.check_circle_outline_rounded
        : Icons.schedule_rounded;
    final captionIconColor = isUnlocked
        ? (isDark ? const Color(0xFF4ADE80) : AppTheme.success)
        : (_showLockedNotice
              ? (isDark ? const Color(0xFFFBBF24) : AppTheme.warning)
              : (isDark ? AppTheme.primary200 : AppTheme.primary700));

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).maybePop();
        },
      },
      child: Focus(
        autofocus: true,
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          namesRoute: true,
          label: 'Pengingat dan hitung mundur Post-Test Akhir',
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            AspectRatio(
                              aspectRatio:
                                  PosttestCountdownPopup.bannerAspectRatio,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final w = constraints.maxWidth;
                                  final h = constraints.maxHeight;
                                  return Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        PosttestCountdownPopup.bannerAssetPath,
                                        fit: BoxFit.contain,
                                        excludeFromSemantics: true,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                _BannerFallback(
                                                  digits: digits,
                                                  isUnlocked: isUnlocked,
                                                  onReviewTap: _handleReviewTap,
                                                  onStartTap: () =>
                                                      _handleStartTap(
                                                        availability,
                                                      ),
                                                ),
                                      ),
                                      Semantics(
                                        label: isUnlocked
                                            ? 'Hitung mundur selesai, Post-Test Akhir siap dikerjakan'
                                            : 'Sisa waktu Post-Test: $days hari, $hours jam, $minutes menit, $seconds detik',
                                        child: ExcludeSemantics(
                                          child: Stack(
                                            children: [
                                              for (var i = 0; i < 4; i++)
                                                Positioned(
                                                  left:
                                                      PosttestCountdownPopup
                                                          ._countdownSlotRects[i]
                                                          .left *
                                                      w,
                                                  top:
                                                      PosttestCountdownPopup
                                                          ._countdownSlotRects[i]
                                                          .top *
                                                      h,
                                                  width:
                                                      PosttestCountdownPopup
                                                          ._countdownSlotRects[i]
                                                          .width *
                                                      w,
                                                  height:
                                                      PosttestCountdownPopup
                                                          ._countdownSlotRects[i]
                                                          .height *
                                                      h,
                                                  child: Center(
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                            4,
                                                          ),
                                                      child: FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        child: Text(
                                                          digits[i],
                                                          key: ValueKey(
                                                            'posttest-popup-digit-$i',
                                                          ),
                                                          style: const TextStyle(
                                                            color: AppTheme
                                                                .primary900,
                                                            fontSize: 30,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            height: 1.0,
                                                            fontFeatures: [
                                                              FontFeature.tabularFigures(),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      _BannerButtonOverlay(
                                        buttonKey: const ValueKey(
                                          'posttest-popup-review-btn',
                                        ),
                                        visualRect: PosttestCountdownPopup
                                            ._reviewButtonRect,
                                        containerWidth: w,
                                        containerHeight: h,
                                        hitPadY: PosttestCountdownPopup
                                            ._buttonHitPadY,
                                        label: 'Cek Materi Lagi',
                                        onTap: _handleReviewTap,
                                      ),
                                      _BannerButtonOverlay(
                                        buttonKey: const ValueKey(
                                          'posttest-popup-start-btn',
                                        ),
                                        visualRect: PosttestCountdownPopup
                                            ._startButtonRect,
                                        containerWidth: w,
                                        containerHeight: h,
                                        hitPadY: PosttestCountdownPopup
                                            ._buttonHitPadY,
                                        label: isUnlocked
                                            ? 'Mulai Post-Test Akhir'
                                            : 'Mulai Post-Test Akhir, belum terbuka',
                                        isLocked: !isUnlocked,
                                        onTap: () =>
                                            _handleStartTap(availability),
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
                                    key: const ValueKey(
                                      'posttest-popup-close-btn',
                                    ),
                                    tooltip: 'Tutup',
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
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
                          liveRegion: _showLockedNotice,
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
                                    _buildStatusCaption(availability),
                                    key: const ValueKey(
                                      'posttest-popup-caption',
                                    ),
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

class _BannerButtonOverlay extends StatefulWidget {
  const _BannerButtonOverlay({
    required this.buttonKey,
    required this.visualRect,
    required this.containerWidth,
    required this.containerHeight,
    required this.hitPadY,
    required this.label,
    required this.onTap,
    this.isLocked = false,
  });

  final Key buttonKey;
  final Rect visualRect;
  final double containerWidth;
  final double containerHeight;
  final double hitPadY;
  final String label;
  final VoidCallback onTap;
  final bool isLocked;

  @override
  State<_BannerButtonOverlay> createState() => _BannerButtonOverlayState();
}

class _BannerButtonOverlayState extends State<_BannerButtonOverlay> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final w = widget.containerWidth;
    final h = widget.containerHeight;
    final visualH = widget.visualRect.height * h;
    final padPx = widget.hitPadY * h;

    return Positioned(
      left: widget.visualRect.left * w,
      top: (widget.visualRect.top * h) - padPx,
      width: widget.visualRect.width * w,
      height: visualH + (padPx * 2),
      child: Semantics(
        button: true,
        label: widget.label,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: widget.buttonKey,
            onTap: widget.onTap,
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
                decoration: BoxDecoration(
                  color: widget.isLocked
                      ? const Color(0x66D6E4EB)
                      : (_hovered
                            ? AppTheme.primary700.withValues(alpha: 0.08)
                            : Colors.transparent),
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  border: _focused
                      ? Border.all(color: AppTheme.primary700, width: 2.5)
                      : null,
                ),
                child: widget.isLocked
                    ? Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: ExcludeSemantics(
                            child: Icon(
                              Icons.lock_outline_rounded,
                              size: (visualH * 0.46).clamp(14.0, 20.0),
                              color: AppTheme.primary900.withValues(
                                alpha: 0.85,
                              ),
                            ),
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

class _BannerFallback extends StatelessWidget {
  const _BannerFallback({
    required this.digits,
    required this.isUnlocked,
    required this.onReviewTap,
    required this.onStartTap,
  });

  final List<String> digits;
  final bool isUnlocked;
  final VoidCallback onReviewTap;
  final VoidCallback onStartTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final units = const ['Hari', 'Jam', 'Menit', 'Detik'];
    final surface = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final border = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;
    final bodyColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppTheme.radius2Xl),
        border: Border.all(color: border, width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Yakin Udah Siap Buat Post-Testnya?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: headingColor,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Ayo coba cek lagi, masih ada materi yang bikin ragu nggak? Yuk, ulas sebentar biar lancar!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, color: bodyColor, height: 1.45),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppTheme.softAccentSurfaceDark
                              : AppTheme.primary50,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                        ),
                        child: Text(
                          digits[i],
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: headingColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        units[i],
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: bodyColor,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: onReviewTap,
            child: const Text('Cek Materi Lagi'),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: onStartTap,
            child: Text(
              isUnlocked ? 'Mulai Post-Test' : 'Post-Test Belum Terbuka',
            ),
          ),
        ],
      ),
    );
  }
}
