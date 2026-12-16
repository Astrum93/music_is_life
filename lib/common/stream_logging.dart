import 'dart:async';
import 'dart:developer' as developer;

/// 실시간 구독(Firestore snapshots 등)이 실패하면 어디서 났는지 로그로 남긴다.
///
/// 화면은 실패를 빈 목록처럼 보여 주는 곳이 많아서(StreamBuilder 등), 로그가 없으면
/// 색인이 아직 만들어지는 중이거나 보안 규칙에 막힌 것을 알아채기 어렵다.
/// 오류는 삼키지 않고 그대로 흘려보내므로 받는 쪽의 처리는 바뀌지 않는다.
extension LogStreamErrors<T> on Stream<T> {
  Stream<T> logErrors(String where) => transform(
        StreamTransformer<T, T>.fromHandlers(
          handleError: (error, stackTrace, sink) {
            logStreamError(where, error, stackTrace);
            sink.addError(error, stackTrace);
          },
        ),
      );
}

/// 기록된 실패를 테스트에서 확인할 수 있게 바꿔 끼우는 자리. 기본은 개발 로그.
void Function(String where, Object error, StackTrace stackTrace)
    logStreamError = _developerLog;

void _developerLog(String where, Object error, StackTrace stackTrace) =>
    developer.log(
      '$where 구독 실패: $error',
      name: 'music_is_life',
      level: 1000, // SEVERE
      error: error,
      stackTrace: stackTrace,
    );
