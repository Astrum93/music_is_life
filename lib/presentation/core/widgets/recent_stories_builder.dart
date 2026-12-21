import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';

/// 한 사용자의 최근 이야기([ContentsController.spectrumLimit]개)를 오래된 순으로 넘겨준다.
///
/// 다른 사람의 인생 스펙트럼처럼 최근 것만 있으면 되는 곳에 쓴다.
/// 다시 그려질 때마다 스트림을 새로 만들지 않도록 사용자가 바뀔 때만 다시 구독한다.
class RecentStoriesBuilder extends StatefulWidget {
  const RecentStoriesBuilder({
    super.key,
    required this.uid,
    required this.builder,
  });

  final String uid;
  final Widget Function(BuildContext context, List<Content> stories) builder;

  @override
  State<RecentStoriesBuilder> createState() => _RecentStoriesBuilderState();
}

class _RecentStoriesBuilderState extends State<RecentStoriesBuilder> {
  late Stream<List<Content>> _stories = _watch();

  Stream<List<Content>> _watch() => Get.find<ContentsController>()
      .watchContentsOf(widget.uid, limit: ContentsController.spectrumLimit);

  @override
  void didUpdateWidget(RecentStoriesBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) _stories = _watch();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Content>>(
        stream: _stories,
        builder: (context, snapshot) => widget.builder(
          context,
          // 최신순으로 오므로 스펙트럼처럼 오래된 순으로 뒤집는다.
          (snapshot.data ?? const <Content>[]).reversed.toList(),
        ),
      );
}
