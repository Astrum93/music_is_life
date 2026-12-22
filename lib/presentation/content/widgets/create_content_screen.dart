import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/utils/blocked_words.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/presentation/music/widgets/content_track_search_screen.dart';

/// 해시태그 입력을 나눈다: 띄어쓰기·쉼표로 구분, # 제거, 중복 제거, 최대 3개
List<String> parseHashTags(String input) {
  final tags = <String>[];
  for (final raw in input.split(RegExp(r'[\s,]+'))) {
    final tag = raw.replaceAll('#', '').trim();
    if (tag.isEmpty || tags.contains(tag)) continue;
    tags.add(tag);
    if (tags.length == 3) break;
  }
  return tags;
}

/// 새 이야기 쓰기: 곡 고르기 → 제목 → 짧은 이야기 → 해시태그
///
/// 개인 사진은 올리지 않는다. 이야기의 이미지는 고른 곡의 앨범 아트뿐이다.
class CreateContentScreen extends StatefulWidget {
  const CreateContentScreen({super.key});

  @override
  State<CreateContentScreen> createState() => _CreateContentScreenState();
}

class _CreateContentScreenState extends State<CreateContentScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _tags = TextEditingController();

  ContentsController get _contents => Get.find<ContentsController>();
  MusicController get _music => Get.find<MusicController>();

  @override
  void initState() {
    super.initState();
    // 이전에 작성하다 만 이야기의 곡이 남아 있지 않도록 비운다.
    _music.clearPickedTrack();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _tags.dispose();
    super.dispose();
  }

  void _pickTrack() {
    // 곡 선택은 게시물당 한 곡이라, 이미 골랐으면 비우고 다시 고르게 한다. ([바꾸기])
    _music.clearPickedTrack();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ContentTrackSearchScreen()),
    );
  }

  Future<void> _submit() async {
    final track = _music.pickedTrack.value;
    if (track == null) {
      showErrorSnackBar(context, '이 이야기에 어울리는 곡을 골라 주세요');
      return;
    }
    if (_title.text.trim().isEmpty) {
      showErrorSnackBar(context, '제목을 적어 주세요');
      return;
    }
    if (_body.text.trim().isEmpty) {
      showErrorSnackBar(context, '짧은 이야기를 적어 주세요');
      return;
    }
    final hashTags = parseHashTags(_tags.text);
    final blocked = blockedMessage('제목에', _title.text) ??
        blockedMessage('이야기에', _body.text) ??
        blockedMessage('해시태그에', hashTags.join(' '));
    if (blocked != null) {
      showErrorSnackBar(context, blocked);
      return;
    }
    FocusScope.of(context).unfocus();

    final result = await _contents.post(NewContent(
      title: _title.text,
      body: _body.text,
      hashTags: hashTags,
      track: ContentTrack(
        id: track.id,
        name: track.name,
        artistsName: track.artistsName,
        imageUrl: track.imageUrl,
      ),
    ));
    if (!mounted) return;
    if (result case Failed(:final failure)) {
      showErrorSnackBar(context, failure.message);
      return;
    }
    _music.clearPickedTrack();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(
          builder: (context) {
            final c = context.colors;
            final t = context.textStyles;
            return Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    _TopBar(
                        onClose: () => Navigator.of(context).maybePop(),
                        onSubmit: _submit),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(16.w, 4.w, 16.w, 32.w),
                        children: [
                          Obx(() => Text(
                                '${formatCount(_contents.myContents.length + 1)}번째 이야기',
                                style: AppTypography.display(
                                    size: 13.w,
                                    weight: FontWeight.w700,
                                    color: c.accentText),
                              )),
                          SizedBox(height: AppSpacing.s),
                          Obx(() => _TrackPicker(
                              track: _music.pickedTrack.value,
                              onPick: _pickTrack)),
                          SizedBox(height: AppSpacing.l),
                          _Field(
                            child: TextField(
                              controller: _title,
                              maxLength: 40,
                              textInputAction: TextInputAction.next,
                              style: t.headlineSmall,
                              decoration: _plain(
                                  '제목',
                                  t.headlineSmall
                                      ?.copyWith(color: c.textTertiary)),
                            ),
                          ),
                          SizedBox(height: AppSpacing.s + 2.w),
                          _Field(
                            child: TextField(
                              controller: _body,
                              minLines: 6,
                              maxLines: null,
                              maxLength: 500,
                              keyboardType: TextInputType.multiline,
                              style: t.bodyMedium,
                              decoration: _plain(
                                '이 노래와 함께한 순간을 짧게 적어 보세요',
                                t.bodyMedium?.copyWith(color: c.textTertiary),
                              ),
                            ),
                          ),
                          SizedBox(height: AppSpacing.s + 2.w),
                          _Field(
                            child: TextField(
                              controller: _tags,
                              textInputAction: TextInputAction.done,
                              style: t.bodyLarge,
                              decoration: _plain(
                                '#새벽 #위로  (띄어쓰기로 구분, 최대 3개)',
                                t.bodyLarge?.copyWith(color: c.textTertiary),
                              ),
                            ),
                          ),
                          SizedBox(height: AppSpacing.m),
                          Row(
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  size: 16.w, color: c.textTertiary),
                              SizedBox(width: 6.w),
                              Expanded(
                                child: Text(
                                  '사진 대신 고른 곡의 앨범이 이야기의 이미지가 돼요',
                                  style: t.bodySmall
                                      ?.copyWith(color: c.textTertiary),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  InputDecoration _plain(String hint, TextStyle? hintStyle) => InputDecoration(
        hintText: hint,
        hintStyle: hintStyle,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        isCollapsed: true,
        counterText: '',
      );
}

/// 닫기 · "새 이야기" · [올리기]
class _TopBar extends StatelessWidget {
  const _TopBar({required this.onClose, required this.onSubmit});

  final VoidCallback onClose;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final posting = Get.find<ContentsController>().isPosting;
    return Padding(
      padding: EdgeInsets.fromLTRB(4.w, 4.w, 12.w, 4.w),
      child: Row(
        children: [
          IconButton(
            tooltip: '닫기',
            onPressed: onClose,
            icon: Icon(Icons.close_rounded, color: c.textPrimary),
          ),
          Expanded(
              child: Text('새 이야기',
                  style: context.textStyles.titleMedium
                      ?.copyWith(fontSize: 16.sp))),
          Obx(() => FilledButton(
                onPressed: posting.value ? null : onSubmit,
                style: FilledButton.styleFrom(
                  minimumSize: Size(72.w, 40.w),
                  shape:
                      RoundedRectangleBorder(borderRadius: AppRadius.borderS),
                ),
                child: posting.value
                    ? SizedBox.square(
                        dimension: 18.w,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: c.textTertiary),
                      )
                    : const Text('올리기'),
              )),
        ],
      ),
    );
  }
}

/// 곡 고르기: 고르기 전에는 점선 안내, 고른 뒤에는 앨범과 곡 정보
class _TrackPicker extends StatelessWidget {
  const _TrackPicker({required this.track, required this.onPick});

  final Track? track;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final picked = track;
    if (picked == null) {
      return Material(
        color: c.surface,
        borderRadius: AppRadius.borderXl,
        child: InkWell(
          onTap: onPick,
          borderRadius: AppRadius.borderXl,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 28.w, horizontal: 16.w),
            decoration: BoxDecoration(
              borderRadius: AppRadius.borderXl,
              border: Border.all(color: c.surfaceMuted, width: 2),
            ),
            child: Column(
              children: [
                Icon(Icons.album_outlined, size: 36.w, color: c.textPrimary),
                SizedBox(height: AppSpacing.s),
                Text('이 이야기에 어울리는 곡을 골라 주세요', style: t.titleMedium),
                SizedBox(height: 2.w),
                Text('곡의 앨범이 이야기 카드의 B면이 돼요', style: t.bodySmall),
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      padding: EdgeInsets.all(AppSpacing.m),
      decoration:
          BoxDecoration(color: c.surface, borderRadius: AppRadius.borderXl),
      child: Row(
        children: [
          AlbumArt(
            image: networkImageOrNull(picked.imageUrl),
            size: 72.w,
            radius: AppRadius.m,
            semanticLabel: '${picked.name} 앨범 커버',
          ),
          SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SIDE B · 추천곡',
                    style: AppTypography.display(
                        size: 11.w,
                        weight: FontWeight.w700,
                        color: c.textTertiary)),
                Text(picked.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleMedium?.copyWith(fontSize: 16.sp)),
                Text(picked.artistsName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall),
              ],
            ),
          ),
          TextButton(onPressed: onPick, child: const Text('바꾸기')),
        ],
      ),
    );
  }
}

/// 흰 입력 카드
class _Field extends StatelessWidget {
  const _Field({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: 14.w),
      decoration: BoxDecoration(
          color: context.colors.surface, borderRadius: AppRadius.borderL),
      child: child,
    );
  }
}
