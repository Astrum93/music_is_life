import 'package:cloud_functions/cloud_functions.dart';

/// 서버 함수(appleMusicToken)에서 Apple Music 개발자 토큰을 받아 만료 전까지 들고 있는다.
///
/// MusicKit 개인 키는 서버(Secret Manager)에만 있고, 앱은 로그인한 상태로 토큰만 받는다.
class CloudFunctionsAppleMusicToken {
  CloudFunctionsAppleMusicToken({
    Future<Map<String, dynamic>> Function()? fetch,
    DateTime Function()? now,
  })  : _fetch = fetch ?? _callFunction,
        _now = now ?? DateTime.now;

  final Future<Map<String, dynamic>> Function() _fetch;
  final DateTime Function() _now;

  String? _token;
  DateTime? _expiresAt;
  Future<String>? _pending;

  /// 만료 5분 전부터는 새로 받는다.
  static const _margin = Duration(minutes: 5);

  Future<String> call({bool forceRefresh = false}) {
    final token = _token;
    final expiresAt = _expiresAt;
    if (!forceRefresh &&
        token != null &&
        expiresAt != null &&
        _now().isBefore(expiresAt.subtract(_margin))) {
      return Future.value(token);
    }
    // 검색이 동시에 여러 번 와도 함수는 한 번만 부른다.
    return _pending ??= _refresh().whenComplete(() => _pending = null);
  }

  Future<String> _refresh() async {
    final data = await _fetch();
    final token = data['token'] as String;
    _token = token;
    _expiresAt =
        DateTime.fromMillisecondsSinceEpoch((data['expiresAt'] as num).toInt());
    return token;
  }

  static Future<Map<String, dynamic>> _callFunction() async {
    final result =
        await FirebaseFunctions.instanceFor(region: 'asia-northeast3')
            .httpsCallable('appleMusicToken')
            .call<Object?>();
    // 플랫폼에 따라 Map<Object?, Object?>로 오므로 직접 바꾼다.
    return Map<String, dynamic>.from(result.data! as Map);
  }
}
