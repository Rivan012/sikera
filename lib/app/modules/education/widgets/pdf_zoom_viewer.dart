import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../core/theme/app_theme.dart';

/// Shared zoom state controller for a single visible PDF page.
class PdfZoomController extends ChangeNotifier {
  PdfZoomController({this.minScale = 1.0, this.maxScale = 4.0});

  final double minScale;
  final double maxScale;

  double _scale = 1.0;
  void Function(double targetScale, {Offset? focalPoint, bool animate})?
  _scaleHandler;

  double get scale => _scale;
  bool get isZoomed => _scale > minScale + 0.01;
  bool get canZoomOut => _scale > minScale + 0.01;
  bool get canZoomIn => _scale < maxScale - 0.01;
  int get percent => (_scale * 100).round();

  void _attach(
    void Function(double targetScale, {Offset? focalPoint, bool animate})
    handler,
  ) {
    _scaleHandler = handler;
  }

  void _detach(
    void Function(double targetScale, {Offset? focalPoint, bool animate})
    handler,
  ) {
    if (_scaleHandler == handler) {
      _scaleHandler = null;
    }
  }

  void _syncScale(double value) {
    final clamped = value.clamp(minScale, maxScale);
    if ((clamped - _scale).abs() < 0.001) return;
    _scale = clamped;
    notifyListeners();
  }

  void setScale(double targetScale, {Offset? focalPoint, bool animate = true}) {
    final clamped = targetScale.clamp(minScale, maxScale);
    final handler = _scaleHandler;
    if (handler != null) {
      handler(clamped, focalPoint: focalPoint, animate: animate);
    } else {
      _syncScale(clamped);
    }
  }

  void zoomIn({double step = 0.5}) {
    final next = ((_scale + step) * 2).round() / 2;
    setScale(next.clamp(minScale, maxScale));
  }

  void zoomOut({double step = 0.5}) {
    final next = ((_scale - step) * 2).round() / 2;
    setScale(next <= minScale + 0.05 ? minScale : next);
  }

  void reset({bool animate = true}) {
    setScale(minScale, animate: animate);
  }

  void toggleDefaultZoom({Offset? focalPoint}) {
    if (isZoomed) {
      reset();
    } else {
      setScale(2.25, focalPoint: focalPoint);
    }
  }
}

/// Custom [ScaleGestureRecognizer] that yields single-pointer drags when not
/// zoomed so horizontal swipes still turn [PageView] pages and vertical drags
/// still scroll tall PDF pages, while 2-finger pinch gestures always engage.
class _PdfScaleGestureRecognizer extends ScaleGestureRecognizer {
  _PdfScaleGestureRecognizer({
    required this.isSinglePointerPanAllowed,
    super.debugOwner,
  });

  bool Function() isSinglePointerPanAllowed;
  final Set<int> _trackedPointers = <int>{};
  bool _hasPanZoomTrackpad = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _trackedPointers.add(event.pointer);
    super.addAllowedPointer(event);
  }

  @override
  void addAllowedPointerPanZoom(PointerPanZoomStartEvent event) {
    _hasPanZoomTrackpad = true;
    super.addAllowedPointerPanZoom(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _trackedPointers.remove(event.pointer);
    } else if (event is PointerPanZoomEndEvent) {
      _hasPanZoomTrackpad = false;
    }
  }

  @override
  void rejectGesture(int pointer) {
    _trackedPointers.remove(pointer);
    super.rejectGesture(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _trackedPointers.clear();
    _hasPanZoomTrackpad = false;
    super.didStopTrackingLastPointer(pointer);
  }

  @override
  void resolve(GestureDisposition disposition) {
    if (disposition == GestureDisposition.accepted &&
        !_hasPanZoomTrackpad &&
        _trackedPointers.length < 2 &&
        !isSinglePointerPanAllowed()) {
      super.resolve(GestureDisposition.rejected);
      return;
    }
    super.resolve(disposition);
  }
}

/// Full-width, vertically scrollable and pinch/double-tap zoomable single PDF
/// page view built on top of `pdfrx`'s [PdfPageView].
class ZoomablePdfPageView extends StatefulWidget {
  const ZoomablePdfPageView({
    super.key,
    required this.document,
    required this.pageNumber,
    this.controller,
    this.isActive = true,
    this.minScale = 1.0,
    this.maxScale = 4.0,
    this.maxBaseWidth = 860.0,
    this.onTap,
  });

  final PdfDocument document;
  final int pageNumber;
  final PdfZoomController? controller;
  final bool isActive;
  final double minScale;
  final double maxScale;
  final double maxBaseWidth;
  final VoidCallback? onTap;

  @override
  State<ZoomablePdfPageView> createState() => _ZoomablePdfPageViewState();
}

class _ZoomablePdfPageViewState extends State<ZoomablePdfPageView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  Animation<double>? _scaleAnim;
  Animation<Offset>? _offsetAnim;

  double _scale = 1.0;
  double _settledScale = 1.0;
  Offset _offset = Offset.zero;
  bool _hasInitialPosition = false;

  Size _viewportSize = Size.zero;
  Size _basePageSize = Size.zero;

  double _gestureStartScale = 1.0;
  Offset _gestureStartOffset = Offset.zero;
  Offset _gestureStartFocalPoint = Offset.zero;
  Offset _lastDoubleTapPosition = Offset.zero;

  double get _minScale => widget.controller?.minScale ?? widget.minScale;
  double get _maxScale => widget.controller?.maxScale ?? widget.maxScale;
  bool get _isZoomed => _scale > _minScale + 0.01;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )
      ..addListener(_onAnimationTick)
      ..addStatusListener(_onAnimationStatus);
    if (widget.isActive) {
      widget.controller?._attach(_handleExternalScale);
    }
  }

  @override
  void didUpdateWidget(covariant ZoomablePdfPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.isActive != widget.isActive) {
      oldWidget.controller?._detach(_handleExternalScale);
      if (widget.isActive) {
        widget.controller?._attach(_handleExternalScale);
        widget.controller?._syncScale(_scale);
      }
    }

    final pageChanged =
        oldWidget.document != widget.document ||
        oldWidget.pageNumber != widget.pageNumber;
    if (pageChanged || (oldWidget.isActive && !widget.isActive)) {
      _resetImmediate();
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(_handleExternalScale);
    _animController.dispose();
    super.dispose();
  }

  void _resetImmediate() {
    _animController.stop();
    _scale = _minScale;
    _settledScale = _minScale;
    _hasInitialPosition = false;
    _offset = Offset.zero;
    if (widget.isActive) {
      widget.controller?._syncScale(_scale);
    }
  }

  double _pageAspectRatio() {
    if (widget.pageNumber < 1 ||
        widget.pageNumber > widget.document.pages.length) {
      return 1 / 1.414;
    }
    final page = widget.document.pages[widget.pageNumber - 1];
    final isQuarterTurn =
        page.rotation == PdfPageRotation.clockwise90 ||
        page.rotation == PdfPageRotation.clockwise270;
    final rawW = isQuarterTurn ? page.height : page.width;
    final rawH = isQuarterTurn ? page.width : page.height;
    if (rawW <= 0 || rawH <= 0) return 1 / 1.414;
    return rawW / rawH;
  }

  Size _computeBaseSize(Size viewport) {
    if (viewport.isEmpty) return Size.zero;
    final aspect = _pageAspectRatio();
    final targetW = viewport.width <= 720
        ? viewport.width
        : math.min(viewport.width, widget.maxBaseWidth);
    final targetH = targetW / aspect;
    return Size(targetW, targetH);
  }

  Offset _clampOffset(Offset offset, double scale, Size viewport, Size base) {
    final scaledW = base.width * scale;
    final scaledH = base.height * scale;
    final double x;
    if (scaledW <= viewport.width) {
      x = (viewport.width - scaledW) / 2;
    } else {
      x = offset.dx.clamp(viewport.width - scaledW, 0.0);
    }

    final double y;
    if (scaledH <= viewport.height) {
      y = (viewport.height - scaledH) / 2;
    } else {
      y = offset.dy.clamp(viewport.height - scaledH, 0.0);
    }
    return Offset(x, y);
  }

  Offset _defaultOffset(Size viewport, Size base) {
    final x = (viewport.width - base.width) / 2;
    final y = base.height <= viewport.height
        ? (viewport.height - base.height) / 2
        : 0.0;
    return Offset(x, y);
  }

  void _handleExternalScale(
    double targetScale, {
    Offset? focalPoint,
    bool animate = true,
  }) {
    if (!mounted) return;
    final clampedScale = targetScale.clamp(_minScale, _maxScale);
    final center =
        focalPoint ?? Offset(_viewportSize.width / 2, _viewportSize.height / 2);
    final currentOffset = _hasInitialPosition
        ? _offset
        : _defaultOffset(_viewportSize, _basePageSize);

    final Offset targetOffset;
    if (_viewportSize.isEmpty || _basePageSize.isEmpty) {
      targetOffset = Offset.zero;
    } else if (clampedScale <= _minScale + 0.001) {
      // Preserve vertical scroll position smoothly when resetting tall pages.
      final contentY = (center.dy - currentOffset.dy) / _scale;
      final preservedY = center.dy - contentY * _minScale;
      targetOffset = _clampOffset(
        Offset(0, preservedY),
        _minScale,
        _viewportSize,
        _basePageSize,
      );
    } else {
      final contentPoint = (center - currentOffset) / _scale;
      final rawTarget = center - contentPoint * clampedScale;
      targetOffset = _clampOffset(
        rawTarget,
        clampedScale,
        _viewportSize,
        _basePageSize,
      );
    }

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (!animate || disableAnimations) {
      _animController.stop();
      setState(() {
        _scale = clampedScale;
        _settledScale = clampedScale;
        _offset = targetOffset;
        _hasInitialPosition = true;
      });
      if (widget.isActive) {
        widget.controller?._syncScale(_scale);
      }
      return;
    }

    _animController.stop();
    _scaleAnim = Tween<double>(begin: _scale, end: clampedScale).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _offsetAnim = Tween<Offset>(begin: currentOffset, end: targetOffset)
        .animate(
          CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
        );
    _animController.forward(from: 0);
  }

  void _onAnimationTick() {
    if (!mounted || _scaleAnim == null || _offsetAnim == null) return;
    setState(() {
      _scale = _scaleAnim!.value;
      _offset = _offsetAnim!.value;
      _hasInitialPosition = true;
    });
    if (widget.isActive) {
      widget.controller?._syncScale(_scale);
    }
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        _settledScale = _scale;
      });
    }
  }

  void _onScaleStart(ScaleStartDetails details) {
    _animController.stop();
    _gestureStartScale = _scale;
    _gestureStartOffset = _hasInitialPosition
        ? _offset
        : _defaultOffset(_viewportSize, _basePageSize);
    _gestureStartFocalPoint = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_viewportSize.isEmpty || _basePageSize.isEmpty) return;
    final nextScale = (_gestureStartScale * details.scale).clamp(
      _minScale,
      _maxScale,
    );
    final contentPoint =
        (_gestureStartFocalPoint - _gestureStartOffset) / _gestureStartScale;
    final rawOffset = details.localFocalPoint - contentPoint * nextScale;
    final clampedOffset = _clampOffset(
      rawOffset,
      nextScale,
      _viewportSize,
      _basePageSize,
    );

    setState(() {
      _scale = nextScale;
      _offset = clampedOffset;
      _hasInitialPosition = true;
    });
    if (widget.isActive) {
      widget.controller?._syncScale(_scale);
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (!mounted) return;
    final snapped = _scale < _minScale + 0.04 ? _minScale : _scale;
    final clamped = _clampOffset(_offset, snapped, _viewportSize, _basePageSize);
    setState(() {
      _scale = snapped;
      _settledScale = snapped;
      _offset = clamped;
      _hasInitialPosition = true;
    });
    if (widget.isActive) {
      widget.controller?._syncScale(_scale);
    }
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_isZoomed || _viewportSize.isEmpty || _basePageSize.isEmpty) return;
    if (_basePageSize.height <= _viewportSize.height) return;
    final current = _hasInitialPosition
        ? _offset
        : _defaultOffset(_viewportSize, _basePageSize);
    final next = _clampOffset(
      Offset(current.dx, current.dy + details.delta.dy),
      _scale,
      _viewportSize,
      _basePageSize,
    );
    if ((next.dy - current.dy).abs() < 0.01) return;
    setState(() {
      _offset = next;
      _hasInitialPosition = true;
    });
  }

  void _onDoubleTap() {
    if (_isZoomed) {
      _handleExternalScale(_minScale, focalPoint: _lastDoubleTapPosition);
    } else {
      _handleExternalScale(2.25, focalPoint: _lastDoubleTapPosition);
    }
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final keys = HardwareKeyboard.instance.logicalKeysPressed;
    final ctrlHeld =
        keys.contains(LogicalKeyboardKey.controlLeft) ||
        keys.contains(LogicalKeyboardKey.controlRight) ||
        keys.contains(LogicalKeyboardKey.metaLeft) ||
        keys.contains(LogicalKeyboardKey.metaRight);

    if (ctrlHeld) {
      final delta = event.scrollDelta.dy > 0 ? -0.35 : 0.35;
      _handleExternalScale(
        (_scale + delta).clamp(_minScale, _maxScale),
        focalPoint: event.localPosition,
        animate: false,
      );
      return;
    }

    if (_viewportSize.isEmpty || _basePageSize.isEmpty) return;
    final current = _hasInitialPosition
        ? _offset
        : _defaultOffset(_viewportSize, _basePageSize);
    final next = _clampOffset(
      Offset(
        current.dx - event.scrollDelta.dx,
        current.dy - event.scrollDelta.dy,
      ),
      _scale,
      _viewportSize,
      _basePageSize,
    );
    if (next != current) {
      setState(() {
        _offset = next;
        _hasInitialPosition = true;
      });
    }
  }

  /// Quantized render multiplier so zooming stays sharp without re-rendering
  /// on every pinch frame.
  double _renderQualityMultiplier() {
    if (_settledScale > 2.35) return 3.2;
    if (_settledScale > 1.35) return 2.2;
    return 1.35;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AppTheme.backgroundDark : const Color(0xFFE8F1F6);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        final baseSize = _computeBaseSize(viewport);
        _viewportSize = viewport;
        _basePageSize = baseSize;

        final effectiveOffset = _hasInitialPosition
            ? _clampOffset(_offset, _scale, viewport, baseSize)
            : _defaultOffset(viewport, baseSize);

        final canScrollVerticallyAtRest =
            !_isZoomed && baseSize.height > viewport.height + 1.0;

        final gestures = <Type, GestureRecognizerFactory>{
          _PdfScaleGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<_PdfScaleGestureRecognizer>(
                () => _PdfScaleGestureRecognizer(
                  isSinglePointerPanAllowed: () => _isZoomed,
                  debugOwner: this,
                ),
                (instance) {
                  instance.isSinglePointerPanAllowed = () => _isZoomed;
                  instance
                    ..onStart = _onScaleStart
                    ..onUpdate = _onScaleUpdate
                    ..onEnd = _onScaleEnd;
                },
              ),
          DoubleTapGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<DoubleTapGestureRecognizer>(
                () => DoubleTapGestureRecognizer(debugOwner: this),
                (instance) {
                  instance
                    ..onDoubleTapDown = (details) {
                      _lastDoubleTapPosition = details.localPosition;
                    }
                    ..onDoubleTap = _onDoubleTap;
                },
              ),
          if (canScrollVerticallyAtRest)
            VerticalDragGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  VerticalDragGestureRecognizer
                >(
                  () => VerticalDragGestureRecognizer(debugOwner: this),
                  (instance) {
                    instance.onUpdate = _onVerticalDragUpdate;
                  },
                ),
          if (widget.onTap != null)
            TapGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  () => TapGestureRecognizer(debugOwner: this),
                  (instance) {
                    instance.onTap = widget.onTap;
                  },
                ),
        };

        final transform = Matrix4(
          _scale,
          0,
          0,
          0,
          0,
          _scale,
          0,
          0,
          0,
          0,
          1,
          0,
          effectiveOffset.dx,
          effectiveOffset.dy,
          0,
          1,
        );

        final qualityMult = _renderQualityMultiplier();

        return ColoredBox(
          color: canvasBg,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerSignal: _onPointerSignal,
            child: RawGestureDetector(
              behavior: HitTestBehavior.opaque,
              gestures: gestures,
              child: ClipRect(
                child: SizedBox.expand(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Transform(
                      alignment: Alignment.topLeft,
                      transform: transform,
                      child: SizedBox(
                        width: baseSize.width,
                        height: baseSize.height,
                        child: PdfPageView(
                          document: widget.document,
                          pageNumber: widget.pageNumber,
                          maximumDpi: 300,
                          pageSizeCallback:
                              (biggestSize, page, rotationOverride) {
                                final swapWH =
                                    ((rotationOverride ?? page.rotation).index -
                                            page.rotation.index) &
                                        1 ==
                                    1;
                                final w = swapWH ? page.height : page.width;
                                final h = swapWH ? page.width : page.height;
                                if (w <= 0 || h <= 0) return biggestSize;

                                final targetW = biggestSize.width * qualityMult;
                                final targetH =
                                    biggestSize.height * qualityMult;
                                final dpiCap = 300.0 / 72.0;
                                final maxPixelCap =
                                    2600.0 / math.max(w, h);
                                final renderScale = math.min(
                                  math.min(dpiCap, maxPixelCap),
                                  math.min(targetW / w, targetH / h),
                                );
                                return Size(
                                  (w * renderScale).roundToDouble().clamp(
                                    1.0,
                                    2600.0,
                                  ),
                                  (h * renderScale).roundToDouble().clamp(
                                    1.0,
                                    2600.0,
                                  ),
                                );
                              },
                          decorationBuilder:
                              (context, pageSize, page, pageImage) {
                                return Container(
                                  width: baseSize.width,
                                  height: baseSize.height,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.symmetric(
                                      vertical: viewport.width > baseSize.width
                                          ? BorderSide(
                                              color: isDark
                                                  ? AppTheme.borderDark
                                                  : const Color(0xFFCBDCE4),
                                            )
                                          : BorderSide.none,
                                    ),
                                  ),
                                  child: pageImage ?? const SizedBox.shrink(),
                                );
                              },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Compact floating zoom toolbar (`-`, `100%` reset/toggle, `+`).
class PdfZoomControlsPill extends StatelessWidget {
  const PdfZoomControlsPill({
    super.key,
    required this.controller,
  });

  final PdfZoomController controller;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark
        ? AppTheme.surfaceDark.withValues(alpha: 0.94)
        : AppTheme.surfaceLight.withValues(alpha: 0.95);
    final border = isDark ? AppTheme.borderDark : AppTheme.strongBorderLight;
    final fg = isDark ? AppTheme.textPrimaryDark : AppTheme.primary900;
    final mutedFg = isDark
        ? AppTheme.textMutedDark.withValues(alpha: 0.5)
        : AppTheme.textMutedLight.withValues(alpha: 0.45);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Material(
          key: const ValueKey('pdf-zoom-controls'),
          color: bg,
          elevation: 2,
          shadowColor: Colors.black.withValues(alpha: isDark ? 0.35 : 0.14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            side: BorderSide(color: border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: const ValueKey('pdf-zoom-out-btn'),
                tooltip: 'Perkecil PDF',
                onPressed: controller.canZoomOut ? controller.zoomOut : null,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.zoom_out_rounded,
                  size: 20,
                  color: controller.canZoomOut ? fg : mutedFg,
                ),
              ),
              Semantics(
                button: true,
                label: controller.isZoomed
                    ? 'Zoom ${controller.percent} persen. Ketuk untuk reset ke 100 persen'
                    : 'Zoom 100 persen. Ketuk untuk perbesar',
                child: InkWell(
                  key: const ValueKey('pdf-zoom-reset-btn'),
                  onTap: () {
                    if (controller.isZoomed) {
                      controller.reset();
                    } else {
                      controller.zoomIn();
                    }
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 50,
                      minHeight: 44,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          '${controller.percent}%',
                          style: TextStyle(
                            color: fg,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('pdf-zoom-in-btn'),
                tooltip: 'Perbesar PDF',
                onPressed: controller.canZoomIn ? controller.zoomIn : null,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.zoom_in_rounded,
                  size: 20,
                  color: controller.canZoomIn ? fg : mutedFg,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Entry descriptor for [FullscreenPdfViewerPage].
class FullscreenPdfPageEntry {
  const FullscreenPdfPageEntry({
    required this.document,
    required this.pageNumber,
    required this.title,
    this.metaLabel,
    this.description,
  });

  final PdfDocument document;
  final int pageNumber;
  final String title;
  final String? metaLabel;
  final String? description;
}

/// Dedicated full-screen PDF reader with pinch/double-tap/button zoom and
/// tap-to-toggle floating HUD bars. Returns the last viewed page index on pop.
class FullscreenPdfViewerPage extends StatefulWidget {
  const FullscreenPdfViewerPage({
    super.key,
    required this.pages,
    required this.initialIndex,
    this.onShowDescription,
  });

  final List<FullscreenPdfPageEntry> pages;
  final int initialIndex;
  final void Function(BuildContext context, String title, String description)?
  onShowDescription;

  @override
  State<FullscreenPdfViewerPage> createState() =>
      _FullscreenPdfViewerPageState();
}

class _FullscreenPdfViewerPageState extends State<FullscreenPdfViewerPage> {
  late final PageController _pageController;
  late final PdfZoomController _zoomController;
  late int _currentIndex;
  bool _showHud = true;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.pages.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
    _zoomController = PdfZoomController()..addListener(_onZoomChanged);
  }

  @override
  void dispose() {
    _zoomController
      ..removeListener(_onZoomChanged)
      ..dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onZoomChanged() {
    final zoomed = _zoomController.isZoomed;
    if (zoomed != _isZoomed && mounted) {
      setState(() => _isZoomed = zoomed);
    }
  }

  void _goToPage(int index) {
    if (index < 0 || index >= widget.pages.length || !_pageController.hasClients) {
      return;
    }
    _zoomController.reset(animate: false);
    if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(index);
    } else {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _exit() {
    Navigator.of(context).pop(_currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hudBg = isDark
        ? AppTheme.surfaceDark.withValues(alpha: 0.94)
        : AppTheme.surfaceLight.withValues(alpha: 0.95);
    final hudBorder = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final primaryText = isDark ? AppTheme.textPrimaryDark : AppTheme.primary900;
    final secondaryText = isDark
        ? AppTheme.textSecondaryDark
        : AppTheme.textSecondaryLight;
    final entry = widget.pages[_currentIndex];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return PopScope<int>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _exit();
        }
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _exit,
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              _goToPage(_currentIndex - 1),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              _goToPage(_currentIndex + 1),
          const SingleActivator(LogicalKeyboardKey.equal):
              _zoomController.zoomIn,
          const SingleActivator(LogicalKeyboardKey.add): _zoomController.zoomIn,
          const SingleActivator(LogicalKeyboardKey.minus):
              _zoomController.zoomOut,
          const SingleActivator(LogicalKeyboardKey.digit0):
              _zoomController.reset,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            key: const ValueKey('pdf-fullscreen-page'),
            backgroundColor: isDark
                ? AppTheme.backgroundDark
                : const Color(0xFFE8F1F6),
            body: SafeArea(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: PageView.builder(
                      controller: _pageController,
                      physics: _isZoomed
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      itemCount: widget.pages.length,
                      onPageChanged: (index) {
                        _zoomController.reset(animate: false);
                        setState(() => _currentIndex = index);
                      },
                      itemBuilder: (context, index) {
                        final pageEntry = widget.pages[index];
                        return ZoomablePdfPageView(
                          document: pageEntry.document,
                          pageNumber: pageEntry.pageNumber,
                          controller: index == _currentIndex
                              ? _zoomController
                              : null,
                          isActive: index == _currentIndex,
                          maxBaseWidth: 1080.0,
                          onTap: () => setState(() => _showHud = !_showHud),
                        );
                      },
                    ),
                  ),
                  AnimatedPositioned(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    top: _showHud ? 0 : -80,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      ignoring: !_showHud,
                      child: AnimatedOpacity(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 160),
                        opacity: _showHud ? 1 : 0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: hudBg,
                            border: Border(bottom: BorderSide(color: hudBorder)),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                key: const ValueKey('pdf-fullscreen-exit-btn'),
                                tooltip: 'Keluar layar penuh',
                                onPressed: _exit,
                                icon: Icon(
                                  Icons.fullscreen_exit_rounded,
                                  color: primaryText,
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      entry.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: primaryText,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (entry.metaLabel != null &&
                                        entry.metaLabel!.isNotEmpty)
                                      Text(
                                        entry.metaLabel!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: secondaryText,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (entry.description != null &&
                                  entry.description!.trim().isNotEmpty &&
                                  widget.onShowDescription != null)
                                IconButton(
                                  tooltip: 'Lihat catatan materi PDF',
                                  onPressed: () => widget.onShowDescription!(
                                    context,
                                    entry.title,
                                    entry.description!,
                                  ),
                                  icon: Icon(
                                    Icons.info_outline_rounded,
                                    color: isDark
                                        ? AppTheme.primary200
                                        : AppTheme.primary700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    bottom: _showHud ? 0 : -100,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      ignoring: !_showHud,
                      child: AnimatedOpacity(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 160),
                        opacity: _showHud ? 1 : 0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: hudBg,
                            border: Border(top: BorderSide(color: hudBorder)),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: LayoutBuilder(
                            builder: (context, barConstraints) {
                              final narrow = barConstraints.maxWidth < 360;
                              final pageLabel = Text(
                                '${_currentIndex + 1} / ${widget.pages.length}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: secondaryText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              );
                              if (narrow) {
                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PdfZoomControlsPill(
                                      controller: _zoomController,
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        IconButton.filledTonal(
                                          tooltip: 'Halaman sebelumnya',
                                          onPressed: _currentIndex == 0
                                              ? null
                                              : () =>
                                                    _goToPage(_currentIndex - 1),
                                          icon: const Icon(
                                            Icons.chevron_left_rounded,
                                          ),
                                        ),
                                        Expanded(child: pageLabel),
                                        IconButton.filledTonal(
                                          tooltip: 'Halaman berikutnya',
                                          onPressed:
                                              _currentIndex ==
                                                  widget.pages.length - 1
                                              ? null
                                              : () =>
                                                    _goToPage(_currentIndex + 1),
                                          icon: const Icon(
                                            Icons.chevron_right_rounded,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              }
                              return Row(
                                children: [
                                  IconButton.filledTonal(
                                    tooltip: 'Halaman sebelumnya',
                                    onPressed: _currentIndex == 0
                                        ? null
                                        : () => _goToPage(_currentIndex - 1),
                                    icon: const Icon(Icons.chevron_left_rounded),
                                  ),
                                  Expanded(child: pageLabel),
                                  IconButton.filledTonal(
                                    tooltip: 'Halaman berikutnya',
                                    onPressed:
                                        _currentIndex == widget.pages.length - 1
                                        ? null
                                        : () => _goToPage(_currentIndex + 1),
                                    icon: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  PdfZoomControlsPill(
                                    controller: _zoomController,
                                  ),
                                ],
                              );
                            },
                          ),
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
    );
  }
}
