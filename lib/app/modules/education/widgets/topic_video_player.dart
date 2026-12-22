import 'dart:async';

import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_view.dart';

class TopicVideoPlayer extends StatefulWidget {
  final String videoId;
  final String? embedUrl;
  final String? topicCode;
  final String? title;
  final String? description;
  final bool showHeader;
  final bool showEmptyDescription;
  final EdgeInsetsGeometry infoPadding;

  const TopicVideoPlayer({
    super.key,
    required this.videoId,
    this.embedUrl,
    this.topicCode,
    this.title,
    this.description,
    this.showHeader = true,
    this.showEmptyDescription = true,
    this.infoPadding = const EdgeInsets.fromLTRB(16, 16, 16, 0),
  });

  static final _idPattern = RegExp(r'^[a-zA-Z0-9_-]{11}$');
  static final _urlPattern = RegExp(
    r'^(?:https?://)?(?:(?:www\.|m\.)?youtube(?:-nocookie)?\.com/(?:watch\?(?:[^#\s]*&)?v=|(?:v|embed|shorts|live)/)|(?:www\.)?youtu\.be/)([a-zA-Z0-9_-]{11})(?:[?&#/]|$)',
    caseSensitive: false,
  );

  static String extractVideoId(String input) {
    final trimmed = input.trim();
    if (_idPattern.hasMatch(trimmed)) return trimmed;
    return _urlPattern.firstMatch(trimmed)?.group(1) ?? '';
  }

  @override
  State<TopicVideoPlayer> createState() => _TopicVideoPlayerState();
}

class _TopicVideoPlayerState extends State<TopicVideoPlayer> {
  late String _videoId;
  YoutubePlayerController? _controller;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _videoId = _resolveVideoId();
    _controller = _createController();
  }

  @override
  void didUpdateWidget(covariant TopicVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextVideoId = _resolveVideoId();
    if (nextVideoId != _videoId) {
      unawaited(_controller?.close());
      _videoId = nextVideoId;
      _loadFailed = false;
      _controller = _createController();
    }
  }

  String _resolveVideoId() {
    final id = TopicVideoPlayer.extractVideoId(widget.videoId);
    return id.isNotEmpty
        ? id
        : TopicVideoPlayer.extractVideoId(widget.embedUrl ?? '');
  }

  YoutubePlayerController? _createController() {
    if (_videoId.isEmpty) return null;
    try {
      final controller = YoutubePlayerController(
        key: _videoId,
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: true,
          showVideoAnnotations: false,
          strictRelatedVideos: true,
          interfaceLanguage: 'id',
          captionLanguage: 'id',
        ),
      );
      unawaited(_cueVideo(controller));
      return controller;
    } catch (_) {
      return null;
    }
  }

  Future<void> _cueVideo(YoutubePlayerController controller) async {
    try {
      await controller
          .cueVideoById(videoId: _videoId)
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      if (mounted && identical(controller, _controller)) {
        setState(() => _loadFailed = true);
      }
    }
  }

  void _retry() {
    unawaited(_controller?.close());
    setState(() {
      _loadFailed = false;
      _controller = _createController();
    });
  }

  @override
  void dispose() {
    unawaited(_controller?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final controller = _controller;

    final Widget playerWidget;
    if (controller == null || _loadFailed) {
      playerWidget = _errorView(isDark);
    } else {
      playerWidget = YoutubeValueBuilder(
        key: ObjectKey(controller),
        controller: controller,
        buildWhen: (previous, current) => previous.hasError != current.hasError,
        builder: (context, value) {
          if (value.hasError) return _errorView(isDark);
          return Semantics(
            label: widget.title ?? 'Video pembelajaran',
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 200),
              child: YoutubePlayer(
                controller: controller,
                backgroundColor: Colors.black,
                enableFullScreenOnVerticalDrag: false,
                autoFullScreen: false,
              ),
            ),
          );
        },
      );
    }

    final cleanCode = widget.topicCode?.trim() ?? '';
    final cleanTitle = widget.title?.trim() ?? '';
    final cleanDescription = widget.description?.trim() ?? '';
    final showTitleBlock =
        widget.showHeader && (cleanCode.isNotEmpty || cleanTitle.isNotEmpty);
    final showDescriptionBlock =
        cleanDescription.isNotEmpty || widget.showEmptyDescription;

    if (!showTitleBlock && !showDescriptionBlock) {
      return playerWidget;
    }

    final accentColor = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final headingColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.primary900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        playerWidget,
        Padding(
          padding: widget.infoPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showTitleBlock) ...[
                if (cleanCode.isNotEmpty) ...[
                  Text(
                    'Submateri $cleanCode',
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                if (cleanTitle.isNotEmpty)
                  Text(
                    cleanTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: headingColor,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
              ],
              if (showDescriptionBlock) ...[
                if (showTitleBlock) const SizedBox(height: 14),
                _VideoDescriptionCard(
                  description: cleanDescription,
                  isDark: isDark,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _errorView(bool isDark) {
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    return Container(
      constraints: const BoxConstraints(minHeight: 200),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: widget.showHeader
            ? null
            : BorderRadius.circular(AppTheme.radiusMd),
        border: widget.showHeader
            ? Border(bottom: BorderSide(color: borderColor))
            : Border.all(color: borderColor),
      ),
      child: StateView(
        isLoading: false,
        errorMessage: _videoId.isEmpty
            ? 'Tautan video materi tidak valid.'
            : 'Video materi gagal dimuat. Periksa koneksi dan coba lagi.',
        onRetry: _videoId.isEmpty ? null : _retry,
        child: const SizedBox.shrink(),
      ),
    );
  }
}

class _VideoDescriptionCard extends StatelessWidget {
  const _VideoDescriptionCard({
    required this.description,
    required this.isDark,
  });

  final String description;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final accentColor = isDark ? AppTheme.primary200 : AppTheme.primary700;
    final bodyColor = isDark
        ? AppTheme.textPrimaryDark
        : AppTheme.textPrimaryLight;
    final emptyColor = isDark
        ? AppTheme.textMutedDark
        : AppTheme.textMutedLight;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? AppTheme.pocketSurfaceDark
            : AppTheme.pocketSurfaceLight,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(
          color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Deskripsi Materi',
            style: TextStyle(
              color: accentColor,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (description.isNotEmpty)
            SelectableText(
              description,
              style: TextStyle(
                color: bodyColor,
                fontSize: 15,
                height: 1.55,
              ),
            )
          else
            Text(
              'Belum ada deskripsi untuk materi video ini.',
              style: TextStyle(
                color: emptyColor,
                fontSize: 14,
                height: 1.5,
              ),
            ),
        ],
      ),
    );
  }
}
