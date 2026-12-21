import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';

/// just_audio로 미리 듣기를 재생한다. 로그인한 사용자마다 MusicController가 한 개를 들고 있다.
///
/// 앱이 백그라운드로 가면 iOS가 소리를 멈춘다(백그라운드 오디오를 켜지 않았다).
class JustAudioPreviewPlayer implements PreviewPlayer {
  JustAudioPreviewPlayer() {
    _subscriptions = [
      _player.playerStateStream.listen((_) => _emit()),
      _player.positionStream.listen((_) => _emit()),
      _player.durationStream.listen((_) => _emit()),
    ];
  }

  final _player = AudioPlayer();
  final _states = StreamController<PreviewState>.broadcast();
  late final List<StreamSubscription<Object?>> _subscriptions;
  var _sessionReady = false;

  static const _fallbackLength = Duration(seconds: 30);

  bool get _completed => _player.processingState == ProcessingState.completed;

  void _emit() {
    if (_states.isClosed) return;
    final duration = _player.duration ?? _fallbackLength;
    _states.add((
      playing: _player.playing && !_completed,
      position: _completed ? duration : _player.position,
      duration: duration,
    ));
  }

  @override
  Stream<PreviewState> get states => _states.stream;

  @override
  Future<void> play(String url) async {
    if (!_sessionReady) {
      // 무음 모드에서도 들리게 음악 재생용 세션으로 둔다.
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      _sessionReady = true;
    }
    await _player.stop();
    await _player.setUrl(url);
    // play()는 재생이 끝날 때 완료되므로 기다리지 않는다.
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() async {
    if (_completed) await _player.seek(Duration.zero);
    unawaited(_player.play());
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() async {
    for (final s in _subscriptions) {
      await s.cancel();
    }
    await _states.close();
    await _player.dispose();
  }
}
