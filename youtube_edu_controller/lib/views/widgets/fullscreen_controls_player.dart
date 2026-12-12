import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

/// 전체화면에서만 패키지 재생 버튼을 보여주는 플레이어 (#121).
///
/// 일반 화면에서는 플레이어 아래 우리 재생 컨트롤로만 조작하므로, 플레이어 위
/// 가운데 ▶ 같은 패키지 버튼이 보이면 눌러도 반응이 없어 헷갈린다. 패키지는
/// 버튼 표시 여부를 컨트롤러 생성 시 [YoutubePlayerFlags.hideControls]로만 정하므로,
/// 컨트롤러는 `hideControls: true`로 만들고 전체화면일 때만 패키지가 공개한
/// 버튼 위젯들을 같은 배치로 직접 그린다.
///
/// [YoutubePlayerBuilder]가 [YoutubePlayer] 타입만 받으므로 상속해서 넘긴다.
class FullscreenControlsPlayer extends YoutubePlayer {
  const FullscreenControlsPlayer({
    super.key,
    required super.controller,
    super.progressColors,
    super.onReady,
    super.topActions,
  });

  @override
  State<YoutubePlayer> createState() => _FullscreenControlsPlayerState();
}

class _FullscreenControlsPlayerState extends State<YoutubePlayer> {
  YoutubePlayerController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant YoutubePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  bool _wasFullScreen = false;
  bool _wasControlsVisible = false;

  /// 전체화면·컨트롤 표시 상태가 바뀔 때만 다시 그린다.
  void _onControllerChanged() {
    final value = _controller.value;
    if (value.isFullScreen != _wasFullScreen ||
        value.isControlsVisible != _wasControlsVisible) {
      _wasFullScreen = value.isFullScreen;
      _wasControlsVisible = value.isControlsVisible;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final value = controller.value;
    final showControls = value.isFullScreen;
    final controlsVisible = value.isControlsVisible;

    // 패키지 버튼(배속 PopupMenuButton 등)은 Material 조상이 필요하다.
    // 패키지 플레이어 안쪽 Material 밖에 그리므로 투명 Material로 감싼다.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          YoutubePlayer(
            controller: controller,
            progressColors: widget.progressColors,
            onReady: widget.onReady,
          ),
          if (showControls) ...[
            Positioned.fill(
              child: TouchShutter(
                controller: controller,
                disableDragSeek: controller.flags.disableDragSeek,
                timeOut: widget.controlsTimeOut,
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !controlsVisible,
                child: AnimatedOpacity(
                  opacity: controlsVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Padding(
                    padding: widget.actionsPadding,
                    child: Row(children: widget.topActions ?? const []),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !controlsVisible,
                child: AnimatedOpacity(
                  opacity: controlsVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Row(
                    children: [
                      const SizedBox(width: 14.0),
                      CurrentPosition(controller: controller),
                      const SizedBox(width: 8.0),
                      ProgressBar(
                        controller: controller,
                        isExpanded: true,
                        colors: widget.progressColors,
                      ),
                      RemainingDuration(controller: controller),
                      PlaybackSpeedButton(controller: controller),
                      FullScreenButton(controller: controller),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Center(child: PlayPauseButton(controller: controller)),
            ),
          ],
        ],
      ),
    );
  }
}
