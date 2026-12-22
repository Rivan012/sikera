import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/module_model.dart';

class GlobalPosttestCard extends StatefulWidget {
  const GlobalPosttestCard({
    super.key,
    required this.status,
    required this.now,
    required this.onStartPosttest,
    this.onViewModules,
    this.nowProvider,
    this.onRefreshStatus,
    this.isSyncing = false,
    this.syncError,
    this.onRetrySync,
    this.enableTicker,
    this.isReminderEnabled = true,
    this.isReminderScheduled = false,
    this.scheduledReminderAt,
    this.isTogglingReminder = false,
    this.onToggleReminder,
  });

  final GlobalPosttestStatus status;
  final DateTime now;
  final VoidCallback onStartPosttest;
  final VoidCallback? onViewModules;
  final DateTime Function()? nowProvider;
  final Future<void> Function()? onRefreshStatus;
  final bool isSyncing;
  final String? syncError;
  final VoidCallback? onRetrySync;
  final bool? enableTicker;
  final bool isReminderEnabled;
  final bool isReminderScheduled;
  final DateTime? scheduledReminderAt;
  final bool isTogglingReminder;
  final VoidCallback? onToggleReminder;

  @override
  State<GlobalPosttestCard> createState() => _GlobalPosttestCardState();
}

class _GlobalPosttestCardState extends State<GlobalPosttestCard>
    with WidgetsBindingObserver {
  Timer? _countdownTimer;
  bool _ticked = false;
  bool _hasTriggeredExpirySync = false;
  DateTime? _lastResumeSyncAt;

  bool get _shouldTick {
    final isTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    return widget.enableTicker ?? !isTestBinding;
  }

  DateTime get _effectiveNow =>
      _ticked ? (widget.nowProvider?.call() ?? DateTime.now()) : widget.now;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncCountdownTimer();
  }

  @override
  void didUpdateWidget(covariant GlobalPosttestCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status ||
        oldWidget.now != widget.now ||
        oldWidget.enableTicker != widget.enableTicker) {
      _ticked = false;
      if (oldWidget.status.effectiveAvailableAt !=
              widget.status.effectiveAvailableAt ||
          oldWidget.status.isUnlocked != widget.status.isUnlocked) {
        _hasTriggeredExpirySync = false;
      }
      _syncCountdownTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (widget.onRefreshStatus == null || widget.status.hasCompletedPosttest) {
      return;
    }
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
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _syncCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;

    final status = widget.status;
    if (status.hasCompletedPosttest ||
        !status.allModulesCompleted ||
        status.isUnlocked) {
      _hasTriggeredExpirySync = false;
      return;
    }
    if (status.effectiveAvailableAt == null && status.serverRemaining == null) {
      return;
    }

    final now = _effectiveNow;
    final remaining = status.remainingDuration(now);
    if (remaining <= Duration.zero) {
      if (!status.isWaitingServerUnlock &&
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

    final interval = remaining <= const Duration(hours: 1)
        ? const Duration(seconds: 1)
        : const Duration(seconds: 30);
    final nextDelay = remaining < interval ? remaining : interval;

    _countdownTimer = Timer(nextDelay, () {
      if (!mounted) return;
      setState(() => _ticked = true);
      _syncCountdownTimer();
    });
  }

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    return DateFormat('d MMM yyyy, HH.mm').format(local);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = _effectiveNow;
    final status = widget.status;
    final hasSyncError =
        (widget.syncError?.trim().isNotEmpty ?? false) &&
        status.allModulesCompleted &&
        !status.hasKnownSchedule &&
        !status.hasCompletedPosttest;
    final isInitialSyncing =
        widget.isSyncing &&
        status.allModulesCompleted &&
        !status.hasKnownSchedule &&
        !status.hasCompletedPosttest;
    final availability = status.availabilityAt(now);
    final secondaryColor = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;

    final Color accentColor;
    final Color surfaceColor;
    final Color borderColor;
    final IconData statusIcon;
    final String statusLabel;
    final String description;

    if (isInitialSyncing) {
      accentColor = isDark ? AppTheme.primary200 : AppTheme.primary700;
      surfaceColor = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
      borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
      statusIcon = Icons.sync_rounded;
      statusLabel = 'Menyinkronkan';
      description =
          'Memeriksa jadwal dan masa tunggu Post-Test Akhir dari server.';
    } else if (hasSyncError) {
      accentColor = isDark ? const Color(0xFFFFB4AB) : AppTheme.error;
      surfaceColor = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
      borderColor = accentColor.withValues(alpha: isDark ? 0.45 : 0.35);
      statusIcon = Icons.cloud_off_rounded;
      statusLabel = 'Belum Tersinkron';
      description = widget.syncError!.trim();
    } else {
      switch (availability) {
        case PosttestAvailability.completed:
          accentColor = isDark ? const Color(0xFF4ADE80) : AppTheme.success;
          surfaceColor = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
          borderColor = isDark
              ? const Color(0xFF065F46)
              : const Color(0xFFA7F3D0);
          statusIcon = Icons.verified_rounded;
          statusLabel = 'Post-Test Selesai';
          final scoreText = status.posttestScore != null
              ? 'Skor: ${status.posttestScore}/100'
              : 'Evaluasi akhir telah diselesaikan.';
          final nGainText = status.nGainScore != null
              ? ' | N-Gain: ${status.nGainScore!.toStringAsFixed(2)}${status.effectivenessCategory != null ? ' (${status.effectivenessCategory})' : ''}'
              : '';
          description = '$scoreText$nGainText';
        case PosttestAvailability.available:
          accentColor = isDark ? AppTheme.primary200 : AppTheme.primary700;
          surfaceColor = isDark
              ? AppTheme.softAccentSurfaceDark
              : AppTheme.primary50;
          borderColor = isDark ? AppTheme.primary500 : AppTheme.strongBorderLight;
          statusIcon = Icons.quiz_rounded;
          statusLabel = 'Tersedia Sekarang';
          final delayLabel = status.formatDelayLabel();
          description = delayLabel.isNotEmpty
              ? 'Masa tunggu $delayLabel setelah menuntaskan semua modul sudah selesai. Kerjakan Post-Test Akhir untuk mengevaluasi peningkatan pemahamanmu.'
              : 'Semua modul sudah selesai. Kerjakan Post-Test Akhir untuk mengevaluasi peningkatan pemahamanmu.';
        case PosttestAvailability.waitingCooldown:
          accentColor = isDark ? const Color(0xFFFBBF24) : AppTheme.warning;
          surfaceColor = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
          borderColor = isDark
              ? AppTheme.warning.withValues(alpha: 0.45)
              : AppTheme.warning.withValues(alpha: 0.35);
          statusIcon = Icons.schedule_rounded;
          final delayLabelTitle = status.formatDelayLabel(titleCase: true);
          statusLabel = delayLabelTitle.isNotEmpty
              ? 'Menunggu $delayLabelTitle'
              : 'Menunggu Jadwal';
          final unlockAt = status.effectiveAvailableAt;
          final remaining = status.formatRemaining(now);
          final remainingDuration = status.remainingDuration(now);
          if (status.isWaitingServerUnlock && unlockAt != null) {
            description =
                'Masa tunggu telah selesai menurut jadwal (${_formatDateTime(unlockAt)}). Menunggu konfirmasi pembukaan dari server.';
          } else if (unlockAt != null && remainingDuration > Duration.zero) {
            description =
                'Semua modul telah selesai. Post-Test Akhir akan terbuka dalam $remaining (mulai ${_formatDateTime(unlockAt)}).';
          } else if (unlockAt != null) {
            description =
                'Masa tunggu hingga ${_formatDateTime(unlockAt)} hampir berakhir. Menyinkronkan status terbaru dengan server.';
          } else if (status.remainingLabel != null) {
            description =
                'Semua modul telah selesai. Post-Test Akhir akan terbuka dalam ${status.remainingLabel}.';
          } else {
            description =
                'Semua modul telah selesai. Post-Test Akhir belum dapat dikerjakan dan sedang menunggu jadwal buka dari server.';
          }
        case PosttestAvailability.lockedIncompleteModules:
          accentColor = secondaryColor;
          surfaceColor = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
          borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
          statusIcon = Icons.lock_outline_rounded;
          statusLabel = 'Belum Terbuka';
          final progressHint = status.totalModules > 0
              ? '${status.completedModules} dari ${status.totalModules} modul selesai. '
              : '';
          final delayLabel = status.formatDelayLabel();
          description = delayLabel.isNotEmpty
              ? '${progressHint}Post-Test Akhir akan muncul $delayLabel setelah kamu menyelesaikan seluruh modul.'
              : '${progressHint}Post-Test Akhir akan terbuka setelah kamu menyelesaikan seluruh modul.';
      }
    }

    final showRefreshWaitBtn =
        !isInitialSyncing &&
        !hasSyncError &&
        availability == PosttestAvailability.waitingCooldown &&
        widget.onRefreshStatus != null &&
        (status.isWaitingServerUnlock ||
            !status.hasKnownSchedule ||
            status.remainingDuration(now) == Duration.zero);

    final reminderTargetAt = status.targetDeviceUnlockAt(now);
    final reminderDisplayAt =
        (widget.scheduledReminderAt ?? status.displayUnlockAt(now))?.toLocal();
    final showReminderControls =
        !isInitialSyncing &&
        !hasSyncError &&
        availability == PosttestAvailability.waitingCooldown &&
        !status.isWaitingServerUnlock &&
        reminderTargetAt != null &&
        widget.onToggleReminder != null;
    final String reminderStatusText;
    if (widget.isReminderScheduled && reminderDisplayAt != null) {
      reminderStatusText =
          'Pengingat lokal aktif untuk ${_formatDateTime(reminderDisplayAt)}.';
    } else if (!widget.isReminderEnabled) {
      reminderStatusText = 'Pengingat lokal Post-Test dimatikan.';
    } else {
      reminderStatusText =
          'Aktifkan izin notifikasi untuk menerima pengingat saat Post-Test terbuka.';
    }

    return Container(
      key: const ValueKey('global-posttest-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: isDark ? null : AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(statusIcon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Post-Test Akhir',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: headingColor,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusSm,
                            ),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isInitialSyncing) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                minHeight: 4,
                color: accentColor,
                backgroundColor: isDark
                    ? AppTheme.borderDark
                    : AppTheme.borderLight,
              ),
            ),
          ] else if (hasSyncError) ...[
            if (widget.onRetrySync != null || widget.onRefreshStatus != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const ValueKey('posttest-retry-sync-btn'),
                onPressed: widget.isSyncing
                    ? null
                    : () {
                        if (widget.onRetrySync != null) {
                          widget.onRetrySync!();
                        } else {
                          widget.onRefreshStatus?.call();
                        }
                      },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi', textAlign: TextAlign.center),
              ),
            ],
          ] else if (availability == PosttestAvailability.available) ...[
            const SizedBox(height: 14),
            ElevatedButton.icon(
              key: const ValueKey('start-global-posttest-btn'),
              onPressed: widget.onStartPosttest,
              icon: const Icon(Icons.quiz_outlined, size: 20),
              label: const Text(
                'Mulai Post-Test Akhir',
                textAlign: TextAlign.center,
              ),
            ),
          ] else if (showRefreshWaitBtn) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const ValueKey('posttest-refresh-status-btn'),
              onPressed: widget.isSyncing
                  ? null
                  : () => widget.onRefreshStatus!(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text(
                'Perbarui Status',
                textAlign: TextAlign.center,
              ),
            ),
          ] else if (showReminderControls) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    widget.isReminderScheduled
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    size: 16,
                    color: widget.isReminderScheduled
                        ? (isDark ? AppTheme.primary200 : AppTheme.primary700)
                        : secondaryColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    reminderStatusText,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: secondaryColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey('posttest-toggle-reminder-btn'),
              onPressed: widget.isTogglingReminder
                  ? null
                  : widget.onToggleReminder,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              icon: Icon(
                widget.isReminderScheduled
                    ? Icons.notifications_off_outlined
                    : Icons.notifications_active_outlined,
                size: 18,
              ),
              label: Text(
                widget.isReminderScheduled
                    ? 'Matikan Pengingat'
                    : 'Ingatkan Saat Terbuka',
                textAlign: TextAlign.center,
              ),
            ),
          ] else if (availability ==
                  PosttestAvailability.lockedIncompleteModules &&
              widget.onViewModules != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const ValueKey('posttest-view-modules-btn'),
              onPressed: widget.onViewModules,
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: const Text(
                'Lihat Daftar Modul',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
