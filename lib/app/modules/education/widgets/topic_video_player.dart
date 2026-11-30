import 'dart:async';

import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../../core/widgets/state_view.dart';

class TopicVideoPlayer extends StatefulWidget {
  final String videoId;
  final String? embedUrl;
  final String? title;

  const TopicVideoPlayer({
    super.key,
    required this.videoId,
    this.embedUrl,
    this.title,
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
  late final String _videoId;
  YoutubePlayerController? _controller;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    final id = TopicVideoPlayer.extractVideoId(widget.videoId);
    _videoId = id.isNotEmpty
        ? id
        : TopicVideoPlayer.extractVideoId(widget.embedUrl ?? '');
    _controller = _createController();
  }

  YoutubePlayerController? _createController() {
    if (_videoId.isEmpty) return null;
    try {
      final controller = YoutubePlayerController(
        key: _videoId,
        params: const YoutubePlayerParams(
          showControls: false,
          showFullscreenButton: false,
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
    final controller = _controller;
    if (controller == null || _loadFailed) return _errorView();

    return YoutubeValueBuilder(
      key: ObjectKey(controller),
      controller: controller,
      buildWhen: (previous, current) => previous.hasError != current.hasError,
      builder: (context, value) {
        if (value.hasError) return _errorView();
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

  Widget _errorView() {
    return StateView(
      isLoading: false,
      errorMessage: _videoId.isEmpty
          ? 'Tautan video materi tidak valid.'
          : 'Video materi gagal dimuat. Periksa koneksi dan coba lagi.',
      onRetry: _videoId.isEmpty ? null : _retry,
      child: const SizedBox.shrink(),
    );
  }
}
