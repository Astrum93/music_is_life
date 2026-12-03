import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';

/// 최신순 게시물 피드 하나 (라운지 전체·팔로잉·팔로워, 홈 피드)
///
/// 맨 앞 [pageSize]개는 실시간으로 지켜보고(새 글·울림이 바로 보이게),
/// 그 뒤는 [loadMore]로 마지막 게시물 다음 [pageSize]개씩 한 번만 읽어 이어 붙인다.
/// 그래서 아무리 내려도 실시간 구독은 [pageSize]개를 넘지 않는다.
class PagedFeed {
  PagedFeed({
    required Stream<List<Content>> latest,
    required Future<Result<List<Content>>> Function(Content after) fetchOlder,
    this.pageSize = 20,
  }) : _fetchOlder = fetchOlder {
    _subscription = latest.listen(_mergeLatest,
        // 읽기에 실패해도 불러오는 중 표시에 멈춰 있지 않게 한다.
        onError: (Object _) => loaded.value = true);
  }

  final Future<Result<List<Content>>> Function(Content after) _fetchOlder;
  final int pageSize;
  late final StreamSubscription<List<Content>> _subscription;

  /// 화면에 보여 줄 게시물 (최신순)
  final items = <Content>[].obs;

  /// 첫 묶음이 한 번이라도 왔는지. 오기 전에는 "이야기가 없어요" 대신 불러오는 중으로 보여 준다.
  final loaded = false.obs;

  /// 더 읽을 게시물이 남았는지 (읽은 수가 요청한 수보다 적으면 더 없다)
  final hasMore = true.obs;

  /// 이어 읽는 중이면 true. 끝에 가까워질 때 여러 번 불려도 한 번만 읽는다.
  bool _loadingMore = false;

  /// 실시간 첫 묶음이 바뀌면 앞부분만 갈아 끼우고, 이어 읽은 뒷부분은 그대로 둔다.
  ///
  /// 새 글이 올라와 첫 묶음 맨 끝 게시물이 밀려나도, 이미 보던 게시물이 사라지지 않도록
  /// 첫 묶음보다 오래된 것은 남긴다. (이어 읽기는 화면에 있는 마지막 게시물 다음부터라 빈틈도 없다)
  void _mergeLatest(List<Content> latest) {
    loaded.value = true;
    if (latest.isEmpty) {
      items.clear();
      hasMore.value = false;
      return;
    }
    final ids = {for (final c in latest) c.id};
    final oldest = latest.last.createdAt;
    final older = items
        .where((c) => !ids.contains(c.id) && c.createdAt.isBefore(oldest))
        .toList();
    items.assignAll([...latest, ...older]);
    if (older.isEmpty) hasMore.value = latest.length >= pageSize;
  }

  /// 마지막 게시물 다음 [pageSize]개를 읽어 이어 붙인다.
  Future<void> loadMore() async {
    if (!hasMore.value || _loadingMore || items.isEmpty) return;
    _loadingMore = true;
    try {
      final result = await _fetchOlder(items.last);
      if (result case Success(:final value)) {
        final ids = {for (final c in items) c.id};
        items.addAll(value.where((c) => !ids.contains(c.id)));
        hasMore.value = value.length >= pageSize;
      }
    } finally {
      _loadingMore = false;
    }
  }

  /// 같은 id의 게시물을 [content]로 바꾼다. (울림을 누른 직후 화면에 먼저 반영할 때)
  void replace(Content content) {
    final i = items.indexWhere((c) => c.id == content.id);
    if (i >= 0) items[i] = content;
  }

  void dispose() => _subscription.cancel();
}
