import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/utils/blocked_words.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/core/utils/keep_all.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/music/widgets/life_song_search_screen.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';
import 'package:music_is_life/presentation/my_page/widgets/edit_profile_parts.dart';
import 'package:music_is_life/presentation/my_page/widgets/taste_editor.dart';

/// 프로필 수정 화면: 프로필 사진(앨범) · 나의 인생곡 · 소개 · 나의 취향(아티스트·장르·분위기·듣는 시간)
///
/// 프로필 사진은 기본으로 인생곡 앨범을 따라가고, [다른 앨범 고르기] 시트에서 바꾼다.
///
/// 개인 사진은 받지 않는다. 프로필 사진은 인생곡 앨범(기본)이나
/// 내가 이야기에 붙인 곡의 앨범 중에서 고른다.
/// 모든 항목은 [완료]를 눌러야 저장된다. 바꾼 채로 뒤로 가면 버릴지 묻는다.
/// 항목이 늘어날 것을 생각해 다이얼로그 대신 전체 화면으로 연다.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  /// 소개 최대 줄 수. 내 레코드 카드에서 늘 전부 보이는 만큼이다.
  static const maxLines = 3;

  /// 내 레코드 카드에서 소개를 그리는 글자 모양
  static TextStyle? cardStyle(BuildContext context) => Theme.of(context)
      .textTheme
      .bodyMedium
      ?.copyWith(fontSize: 14.sp, height: 1.55);

  /// 내 레코드에서 소개가 차지하는 폭 (검정 영역 안쪽 여백 20×2, 소개 카드 안쪽 여백 14×2)
  static double cardTextWidth(BuildContext context) =>
      MediaQuery.sizeOf(context).width - 32.w - 36.w;

  /// [text]가 내 레코드 카드에서 몇 줄로 그려지는지.
  /// 줄바꿈뿐 아니라 긴 문장이 자동으로 줄을 바꾸는 것도 센다.
  ///
  /// 입력 자체를 막지는 않는다. (한글은 조합 중에 입력을 되돌리면 글자가 지워진다)
  /// 대신 [maxLines]줄을 넘으면 경고를 보여 주고 저장을 막는다.
  static int cardLineCount(BuildContext context, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    final painter = TextPainter(
      text: TextSpan(text: trimmed, style: cardStyle(context)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: cardTextWidth(context));
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines;
  }

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  ProfileController get _controller => Get.find<ProfileController>();

  late final UserProfile? _initial = _controller.profile.value;

  /// 소개 칸 안내: 닉네임이 없으면(불러오기 전 등) '나'로 쓴다
  String get _introHint {
    final name = _initial?.userName ?? '';
    return '어떤 노래를 좋아하나요?\n${name.isEmpty ? '나' : '$name님'}을 소개해 보세요';
  }

  late final _intro = TextEditingController(text: _initial?.introduction ?? '');

  /// 화면에서 고른 인생곡 (완료 전까지는 저장하지 않는다)
  late ProfileTrack? _track = _initial?.track;

  /// 화면에서 고른 프로필 사진 앨범. null이면 인생곡 앨범을 따라간다.
  late ProfileTrack? _avatar = _initial?.avatar;

  /// 화면에서 고른 나의 취향
  late ProfileTaste _taste = _initial?.taste ?? const ProfileTaste();

  /// 프로필 사진으로 고를 수 있는 내 이야기의 앨범 (최근 것부터, 같은 곡은 한 번만)
  late final List<ProfileTrack> _storyAlbums = _albumsFromStories();

  /// 카드에 그렸을 때 3줄을 넘는지 (입력할 때마다 다시 잰다)
  var _tooLong = false;

  bool get _trackChanged => _track?.id != _initial?.track?.id;
  bool get _introChanged =>
      _intro.text.trim() != (_initial?.introduction ?? '').trim();
  bool get _avatarChanged => _avatar?.id != _initial?.avatar?.id;
  bool get _tasteChanged => _taste != (_initial?.taste ?? const ProfileTaste());
  bool get _dirty =>
      _trackChanged || _avatarChanged || _introChanged || _tasteChanged;

  List<ProfileTrack> _albumsFromStories() {
    final stories = Get.isRegistered<ContentsController>()
        ? [...Get.find<ContentsController>().myContents]
        : <Content>[];
    stories.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final seen = <String>{};
    final albums = <ProfileTrack>[];
    for (final story in stories) {
      final track = story.track;
      if (track == null || track.imageUrl.isEmpty) continue;
      // 곡 id가 없는 예전 이야기는 앨범 주소로 구분한다.
      final id = track.id.isEmpty ? track.imageUrl : track.id;
      if (!seen.add(id)) continue;
      albums.add(ProfileTrack(
        id: id,
        name: track.name,
        artistsName: track.artistsName,
        imageUrl: track.imageUrl,
      ));
    }
    // 지금 고른 앨범의 이야기를 지웠어도 선택된 채로 보이게 맨 앞에 둔다.
    final saved = _initial?.avatar;
    if (saved != null && !seen.contains(saved.id)) albums.insert(0, saved);
    return albums;
  }

  void _onIntroChanged() {
    final tooLong = EditProfileScreen.cardLineCount(context, _intro.text) >
        EditProfileScreen.maxLines;
    // 완료 버튼은 바뀐 것이 있을 때만 켜지므로 입력마다 다시 그린다.
    setState(() => _tooLong = tooLong);
  }

  @override
  void initState() {
    super.initState();
    _intro.addListener(_onIntroChanged);
    // 예전에 길게 저장된 소개면 열자마자 안내한다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onIntroChanged();
    });
  }

  @override
  void dispose() {
    _intro.removeListener(_onIntroChanged);
    _intro.dispose();
    super.dispose();
  }

  Future<void> _pickTrack() async {
    FocusScope.of(context).unfocus();
    final track = await Navigator.of(context).push<Track>(
        MaterialPageRoute(builder: (_) => const LifeSongSearchScreen()));
    if (track == null || !mounted) return;
    setState(() => _track = ProfileTrack(
          id: track.id,
          name: track.name,
          artistsName: track.artistsName,
          imageUrl: track.imageUrl,
        ));
  }

  /// 인생곡 카드의 ▶: 내 레코드와 같은 방식(30초 미리 듣기)으로 튼다.
  void _playTrack() {
    final track = _track;
    if (track == null) return;
    playTrackPreview(
      context,
      title: track.name,
      artist: track.artistsName,
      cover: networkImageOrNull(track.imageUrl),
    );
  }

  /// [다른 앨범 고르기]: 시트에서 고르면 바로 닫고 검정 카드에 보여 준다. (저장은 [완료])
  Future<void> _pickAvatar() async {
    FocusScope.of(context).unfocus();
    // 인생곡(null)을 고른 것과 그냥 닫은 것을 구분하려고 한 칸짜리 레코드로 받는다.
    final picked = await showModalBottomSheet<(ProfileTrack?,)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Theme(
        data: AppTheme.light,
        child: _AvatarSheet(
            track: _track, albums: _storyAlbums, selected: _avatar),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _avatar = picked.$1);
  }

  Future<void> _save() async {
    final blocked = _introChanged ? blockedMessage('소개에', _intro.text) : null;
    if (blocked != null) {
      showErrorSnackBar(context, blocked);
      return;
    }
    FocusScope.of(context).unfocus();
    final result = await _controller.saveProfile(
      introduction: _introChanged ? _intro.text.trim() : null,
      track: _trackChanged ? _track : null,
      avatarChanged: _avatarChanged,
      avatar: _avatar,
      taste: _tasteChanged ? _taste : null,
    );
    if (!mounted) return;
    switch (result) {
      case Success():
        Navigator.of(context).pop();
      case Failed(:final failure):
        showErrorSnackBar(context, failure.message);
    }
  }

  /// 바꾼 채로 뒤로 가면 버릴지 묻는다.
  Future<void> _back() async {
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (_) =>
          Theme(data: AppTheme.light, child: const _DiscardDialog()),
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: PopScope(
          // 바꾼 것이 있으면 밀어서 뒤로 가기도 막고 버릴지 묻는다.
          canPop: !_dirty,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back();
          },
          child: Builder(builder: (context) {
            final c = context.colors;
            final t = context.textStyles;
            return Scaffold(
              body: SafeArea(
                child: StickyHeader(
                  header: ScreenTopBar(
                    title: '프로필 수정',
                    onBack: _back,
                    trailing: Obx(() {
                      final saving = _controller.isSaving.value;
                      return TextButton(
                        onPressed: saving || _tooLong || !_dirty ? null : _save,
                        style: TextButton.styleFrom(
                          foregroundColor: c.accentText,
                          textStyle: t.titleSmall,
                        ),
                        child: saving
                            ? SizedBox.square(
                                dimension: 18.w,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: c.textPrimary),
                              )
                            : const Text('완료'),
                      );
                    }),
                  ),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(20.w, 16.w, 20.w, 32.w),
                    children: [
                      _AvatarPreview(
                          profile: _initial,
                          introduction: _intro.text.trim(),
                          avatar: _avatar,
                          track: _track,
                          onPick: _pickAvatar),
                      SizedBox(height: AppSpacing.xxl),
                      ProfileSectionHeader(
                        title: '나의 인생곡',
                        tag: 'LIFE SONG',
                        trailing: ProfileHeaderAction(
                          label: _track == null ? '정하기' : '바꾸기',
                          semanticLabel: _track == null ? '인생곡 정하기' : '인생곡 바꾸기',
                          onPressed: _pickTrack,
                        ),
                      ),
                      SizedBox(height: AppSpacing.m),
                      _LifeSongCard(track: _track, onPlay: _playTrack),
                      SizedBox(height: AppSpacing.xxl),
                      ProfileSectionHeader(
                        title: '소개',
                        tag: 'ABOUT ME',
                        trailing: Text(
                          '${EditProfileScreen.cardLineCount(context, _intro.text)}'
                          ' / ${EditProfileScreen.maxLines}줄',
                          style: t.labelMedium?.copyWith(
                              color: _tooLong ? c.danger : c.textTertiary),
                        ),
                      ),
                      SizedBox(height: AppSpacing.m),
                      TextField(
                        controller: _intro,
                        minLines: EditProfileScreen.maxLines,
                        maxLines: EditProfileScreen.maxLines,
                        keyboardType: TextInputType.multiline,
                        style: t.bodyMedium?.copyWith(height: 1.55),
                        decoration: InputDecoration(
                          hintText: keepAll(_introHint),
                          fillColor: c.surface,
                          contentPadding: EdgeInsets.all(AppSpacing.l),
                          border: OutlineInputBorder(
                              borderRadius: AppRadius.borderXl,
                              borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: AppRadius.borderXl,
                              borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: AppRadius.borderXl,
                              borderSide:
                                  BorderSide(color: c.border, width: 1.2)),
                          errorText: _tooLong ? '내 소개 입력 가능 글자 수를 초과했어요' : null,
                        ),
                      ),
                      SizedBox(height: AppSpacing.xxl),
                      TasteEditSections(
                        taste: _taste,
                        onChanged: (taste) => setState(() => _taste = taste),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// 검정 카드 묶음: 지금 고른 프로필 사진이 앱 곳곳에서 어떻게 보일지 카드째 옆으로 넘기며 본다.
///
/// 첫 장은 큰 앨범·곡 이름·가수, 그 뒤로 홈·라운지·채팅·레코드의 대표 위젯을
/// 실제 화면과 같은 크기·배치로 흉내 낸다. (누를 수는 없는 예시)
/// 카드 높이는 장마다 같게 고정한다.
/// 흰 바탕 앨범도 모서리가 또렷하게 보이도록 검정 위에 둔다. 검정 앨범과 구분되게 살짝 비친다.
class _AvatarPreview extends StatefulWidget {
  const _AvatarPreview({
    required this.profile,
    required this.introduction,
    required this.avatar,
    required this.track,
    required this.onPick,
  });

  /// 이름·칭호·기록 수를 예시에 쓴다.
  final UserProfile? profile;

  /// 입력 중인 소개 (레코드 예시에 바로 보여 준다)
  final String introduction;
  final ProfileTrack? avatar;
  final ProfileTrack? track;
  final VoidCallback onPick;

  /// 카드 높이 (가장 큰 첫 장 기준)
  static double get _cardHeight => 312.0.w;

  /// 카드 사이 틈의 절반
  static double get _gap => 5.0.w;

  @override
  State<_AvatarPreview> createState() => _AvatarPreviewState();
}

class _AvatarPreviewState extends State<_AvatarPreview> {
  var _page = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final now = DateTime.now();
    final profile = widget.profile;
    final shown = widget.avatar ?? widget.track;
    final image = networkImageOrNull(shown?.imageUrl);
    final name = (profile?.userName ?? '').isEmpty ? '나' : profile!.userName;
    final dayCount = profile.dayCount(now);
    final title = profile.recordTitle(now);
    final storyIndex = profile.storyCount < 1 ? 1 : profile.storyCount;
    // 예시 이야기: 내가 남긴 가장 최근 이야기. 없으면 예시 문장.
    final stories = Get.isRegistered<ContentsController>()
        ? ([...Get.find<ContentsController>().myContents]
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt)))
        : <Content>[];
    final latest = stories.isEmpty ? null : stories.last;
    final story = _SampleStory(
      title: latest?.title.isNotEmpty == true ? latest!.title : '오늘의 한 곡',
      body: latest?.body.isNotEmpty == true
          ? latest!.body
          : '오늘 하루도 이 노래로 버텼어요. 같은 노래로 버틴 누군가에게 닿기를.',
      hashTags: latest == null || latest.hashTags.isEmpty
          ? const ['위로', '새벽']
          : latest.hashTags,
      resonance: latest?.likeCount ?? 12,
      cover: networkImageOrNull(latest?.track?.imageUrl) ?? image,
    );
    final relations = Get.isRegistered<FriendsController>()
        ? Get.find<FriendsController>().relations.value
        : null;
    final volume = currentRecordVolume(stories, now);
    final header = AuthorHeader(
      name: name,
      avatar: image,
      storyIndex: storyIndex,
      dayCount: dayCount,
      title: title,
      onImage: true,
    );
    final pages = <(String, Widget, ImageProvider?)>[
      // (제목, 내용, 흐리게 깔 배경 앨범)
      ('프로필 사진', _BigAlbum(track: shown, image: image), null),
      (
        '홈 · 지금 공감받는 이야기',
        _HomeStorySample(header: header, story: story),
        null,
      ),
      ('라운지', _LoungeSample(header: header, story: story), story.cover),
      ('채팅', _ChatSample(name: name, image: image), null),
      (
        '레코드',
        _RecordSample(
          name: name,
          title: volume?.title ?? title,
          dayCount: dayCount,
          recordedDays: recordedDayCount(stories),
          followers: relations?.followers.length ?? 0,
          following: relations?.following.length ?? 0,
          introduction: widget.introduction,
          track: widget.track,
          image: image,
          spectrum: volume == null
              ? const <Color>[]
              : recordVolumeColors(stories, volume),
        ),
        null,
      ),
    ];
    final caption = t.bodySmall?.copyWith(color: c.textTertiary);
    return Column(
      children: [
        SizedBox(
          height: _AvatarPreview._cardHeight,
          child: PageView(
            // 옆 카드가 화면 여백으로 살짝 보여 넘길 수 있다는 걸 알려 준다.
            clipBehavior: Clip.none,
            onPageChanged: (i) => setState(() => _page = i),
            children: [
              for (final (label, child, backdrop) in pages)
                Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: _AvatarPreview._gap),
                  child: _PreviewCard(
                      label: label, backdrop: backdrop, child: child),
                ),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.m),
        _PageDots(count: pages.length, index: _page),
        SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                widget.avatar == null
                    ? '인생곡 앨범이 프로필 사진이 돼요'
                    : '고른 앨범이 프로필 사진이 돼요',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: caption,
              ),
            ),
            Text('  ·  ', style: caption),
            TextButton(
              onPressed: widget.onPick,
              style: TextButton.styleFrom(
                foregroundColor: c.accentText,
                textStyle: t.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                minimumSize: Size(0, 36.w),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('다른 앨범 고르기'),
            ),
          ],
        ),
      ],
    );
  }
}

/// 검정 카드 한 장: 위에 작은 제목, 그 아래를 앱 스크린샷처럼 채운 예시.
/// 예시는 카드 남는 높이에 고르게 나눠 놓는다. (흰 판 없이 검정 위에 바로)
/// [backdrop]이 있으면 라운지처럼 그 앨범을 흐리게 깔고 어둡게 덮는다.
class _PreviewCard extends StatelessWidget {
  const _PreviewCard(
      {required this.label, required this.backdrop, required this.child});

  final String label;
  final ImageProvider? backdrop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final backdrop = this.backdrop;
    return Semantics(
      label: '$label 예시',
      child: ClipRRect(
        borderRadius: AppRadius.borderXxl,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 검정 바탕 앨범도 경계가 보이도록 아주 조금 비친다.
            ColoredBox(color: c.inverseSurface.withValues(alpha: 0.88)),
            if (backdrop != null) ...[
              Transform.scale(
                scale: 1.4,
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 34.w, sigmaY: 34.w),
                  child: Image(
                    image: backdrop,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
              const ColoredBox(color: Color(0x66000000)),
            ],
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.w, 20.w, 20.w),
              child: Column(
                children: [
                  Text(label,
                      style: t.labelSmall
                          ?.copyWith(color: c.onInverseSurfaceMuted)),
                  SizedBox(height: AppSpacing.s),
                  Expanded(
                    child: ExcludeSemantics(child: IgnorePointer(child: child)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 예시에 쓰는 이야기 한 편
class _SampleStory {
  const _SampleStory({
    required this.title,
    required this.body,
    required this.hashTags,
    required this.resonance,
    required this.cover,
  });

  final String title;
  final String body;
  final List<String> hashTags;
  final int resonance;
  final ImageProvider? cover;
}

/// 예시 블록들을 카드 높이에 고르게 나눠 놓는다. (가로는 카드 폭을 채운다)
class _Spread extends StatelessWidget {
  const _Spread({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
}

/// 이야기 예시 배치: 작성자 줄은 위, 해시태그·울림 줄은 맨 아래에 붙이고
/// 이야기(앨범·글)는 가운데보다 살짝 아래에 둔다.
class _StoryLayout extends StatelessWidget {
  const _StoryLayout(
      {required this.header, required this.story, required this.reactions});

  final Widget header;
  final Widget story;
  final Widget reactions;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const Spacer(flex: 3),
          story,
          const Spacer(flex: 2),
          reactions,
        ],
      );
}

/// 홈 "지금 공감받는 이야기" 카드: 작성자 줄 · 이야기(앨범·제목·본문) · 울림 줄
class _HomeStorySample extends StatelessWidget {
  const _HomeStorySample({required this.header, required this.story});

  final Widget header;
  final _SampleStory story;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return _StoryLayout(
      header: header,
      story: Row(
        children: [
          AlbumArt(image: story.cover, size: 72.w, radius: 14.w),
          SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(story.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall?.copyWith(color: c.onInverseSurface)),
                SizedBox(height: 4.w),
                Text(story.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(
                        color: c.onInverseSurfaceMuted, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
      reactions: ReactionBar(
        hashTags: story.hashTags,
        resonanceCount: story.resonance,
        resonated: false,
        onResonance: () {},
        onImage: true,
      ),
    );
  }
}

/// 라운지 이야기: 흐린 앨범 위 작성자 줄 · 제목 · 본문 · 울림 줄 (흰 글씨)
class _LoungeSample extends StatelessWidget {
  const _LoungeSample({required this.header, required this.story});

  final Widget header;
  final _SampleStory story;

  @override
  Widget build(BuildContext context) {
    final t = context.textStyles;
    return _StoryLayout(
      header: header,
      story: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(story.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.headlineSmall?.copyWith(color: Colors.white)),
          SizedBox(height: AppSpacing.s),
          Text(story.body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85), height: 1.5)),
        ],
      ),
      reactions: ReactionBar(
        hashTags: story.hashTags,
        resonanceCount: story.resonance,
        resonated: false,
        onResonance: () {},
        onImage: true,
      ),
    );
  }
}

/// 첫 장: 큰 앨범 · 곡 이름 · 가수
class _BigAlbum extends StatelessWidget {
  const _BigAlbum({required this.track, required this.image});

  final ProfileTrack? track;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final track = this.track;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AlbumArt(
          image: image,
          size: 132.w,
          radius: 28.w,
          semanticLabel: track == null ? null : '프로필 사진: ${track.name} 앨범',
        ),
        if (track != null) ...[
          SizedBox(height: AppSpacing.m),
          Text(track.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: t.titleSmall?.copyWith(color: c.onInverseSurface)),
          SizedBox(height: AppSpacing.xxs),
          Text(track.artistsName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: t.bodySmall?.copyWith(color: c.onInverseSurfaceMuted)),
        ],
      ],
    );
  }
}

/// 채팅방: 내가 보낸 말풍선 두 개와 친구의 답장. chat_bubble_screen과 같은 배치
class _ChatSample extends StatelessWidget {
  const _ChatSample({required this.name, required this.image});

  final String name;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final time = t.labelSmall?.copyWith(
        fontSize: 10.sp,
        fontWeight: FontWeight.w400,
        color: c.onInverseSurfaceMuted);
    Widget bubble(String text, {bool mine = false, bool first = false}) =>
        Flexible(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.w),
            decoration: BoxDecoration(
              color: mine ? c.accent : c.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(!mine && first ? 6 : AppRadius.l),
                topRight: Radius.circular(mine && first ? 6 : AppRadius.l),
                bottomLeft: Radius.circular(AppRadius.l),
                bottomRight: Radius.circular(AppRadius.l),
              ),
            ),
            child: Text(text,
                style: t.bodyMedium?.copyWith(
                    height: 1.45, color: mine ? Colors.white : c.textPrimary)),
          ),
        );
    return _Spread(children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AlbumArt(image: image, size: 36.w, radius: AppRadius.s),
          SizedBox(width: AppSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: t.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: c.onInverseSurfaceMuted)),
                SizedBox(height: 4.w),
                Row(children: [bubble('이 노래 꼭 들어 봐요', first: true)]),
                SizedBox(height: 4.w),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    bubble('새벽에 들으면 더 좋아요'),
                    SizedBox(width: 6.w),
                    Text('오후 9:41', style: time),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('오후 9:42', style: time),
          SizedBox(width: 6.w),
          bubble('지금 듣는 중!', mine: true, first: true),
        ],
      ),
    ]);
  }
}

/// 레코드: 내 레코드 맨 위 (인생곡 앨범 배경 · 프로필 사진+이름+칭호 · 스펙트럼 한 줄 / D+ · 팔로워 / 소개 카드 / 인생곡 카드).
/// my_page_sections의 RecordCard와 같은 배치를 카드 높이에 맞게 줄였다. 앨범 배경은 남는 높이를 채운다.
class _RecordSample extends StatelessWidget {
  const _RecordSample({
    required this.name,
    required this.title,
    required this.dayCount,
    required this.recordedDays,
    required this.followers,
    required this.following,
    required this.introduction,
    required this.track,
    required this.image,
    required this.spectrum,
  });

  final String name;
  final RecordTitle? title;
  final int dayCount;
  final int recordedDays;
  final int followers;
  final int following;
  final String introduction;
  final ProfileTrack? track;
  final ImageProvider? image;
  final List<Color> spectrum;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final w = c.onInverseSurface;
    final muted = c.onInverseSurfaceMuted;
    final track = this.track;
    final album = networkImageOrNull(track?.imageUrl);
    final bg = c.inverseSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: AppRadius.borderL,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (album != null)
                  Image(
                    image: album,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        bg.withValues(alpha: 0),
                        bg.withValues(alpha: 0.85),
                        bg,
                      ],
                      stops: const [0.2, 0.8, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          AlbumArt(image: image, size: 36.w, radius: 10.w),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: NameWithRecordBadge(
                              name: name,
                              title: title,
                              style: t.titleLarge?.copyWith(color: w),
                              onDark: true,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.w),
                      LifeSpectrum(
                        colors: spectrum,
                        height: 10.w,
                        radius: AppRadius.xs,
                        emptyColor: w.withValues(alpha: 0.12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 8.w),
        Text.rich(
          TextSpan(children: [
            TextSpan(
              text: dayCount == 0 ? 'DAY 1' : formatDayCount(dayCount),
              style: AppTypography.display(
                  size: 12.w, weight: FontWeight.w800, color: w),
            ),
            TextSpan(
                text: ' · 기록한 날 ${formatCount(recordedDays)}일'
                    ' · 팔로워 ${formatCount(followers)}'
                    ' · 팔로잉 ${formatCount(following)}'),
          ]),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              t.labelSmall?.copyWith(color: muted, fontWeight: FontWeight.w400),
        ),
        SizedBox(height: 8.w),
        // 소개 카드 (레코드에서는 3줄 높이, 여기서는 2줄로 줄였다)
        Container(
          constraints: BoxConstraints(minHeight: 13.w * 1.5 * 2 + 16),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.w),
          decoration: BoxDecoration(
            color: w.withValues(alpha: 0.07),
            borderRadius: AppRadius.borderM,
          ),
          child: Text(
            introduction.isEmpty ? '소개를 적어 보세요' : introduction,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.bodySmall?.copyWith(
                fontSize: 13.sp,
                height: 1.5,
                color: introduction.isEmpty ? muted : w.withValues(alpha: 0.9)),
          ),
        ),
        if (track != null) ...[
          SizedBox(height: 8.w),
          // 인생곡 카드
          Container(
            padding: EdgeInsets.all(6.w),
            decoration: BoxDecoration(
              color: w.withValues(alpha: 0.08),
              borderRadius: AppRadius.borderM,
              border: Border.all(color: w.withValues(alpha: 0.12)),
            ),
            child: Row(
              children: [
                AlbumArt(image: album, size: 34.w, radius: 8.w),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: track.name,
                        style: t.labelLarge
                            ?.copyWith(color: w, fontWeight: FontWeight.w800),
                      ),
                      TextSpan(
                        text: '  ${track.artistsName}',
                        style: t.labelSmall?.copyWith(
                            color: muted, fontWeight: FontWeight.w400),
                      ),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  width: 28.w,
                  height: 28.w,
                  decoration: BoxDecoration(color: w, shape: BoxShape.circle),
                  child: Icon(Icons.play_arrow_rounded, size: 18.w, color: bg),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// 몇 번째 카드인지 보여 주는 점 (지금 장은 길게)
class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: EdgeInsets.symmetric(horizontal: 3.w),
            width: i == index ? 16.w : 6.w,
            height: 6.w,
            decoration: BoxDecoration(
              color: i == index ? c.textPrimary : c.border,
              borderRadius: AppRadius.borderFull,
            ),
          ),
      ],
    );
  }
}

/// "프로필 사진으로 쓸 앨범" 시트: 맨 앞은 인생곡 앨범(기본), 그 뒤로 내 이야기의 앨범
///
/// 이야기가 많아져도 찾기 쉽도록 곡 이름·가수로 거른다. (내 이야기 안에서만 찾는다)
/// 앨범을 누르면 고른 표시만 옮기고, 오른쪽 위 체크 버튼을 눌러야 `(앨범,)`을 돌려주며 닫는다.
/// 인생곡은 `(null,)`이다. 처음 골라져 있던 것과 같으면 체크 버튼은 꺼져 있다.
class _AvatarSheet extends StatefulWidget {
  const _AvatarSheet({
    required this.track,
    required this.albums,
    required this.selected,
  });

  final ProfileTrack? track;
  final List<ProfileTrack> albums;
  final ProfileTrack? selected;

  @override
  State<_AvatarSheet> createState() => _AvatarSheetState();
}

class _AvatarSheetState extends State<_AvatarSheet> {
  final _query = TextEditingController();

  /// 시트에서 지금 고른 앨범 (null이면 인생곡)
  late ProfileTrack? _picked = widget.selected;

  bool get _changed => _picked?.id != widget.selected?.id;

  /// 대소문자·띄어쓰기를 무시하고 비교한다.
  static String _normalize(String text) =>
      text.toLowerCase().replaceAll(RegExp(r'\s+'), '');

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _pick(ProfileTrack? album) => setState(() => _picked = album);

  void _confirm() => Navigator.of(context).pop((_picked,));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final track = widget.track;
    final selected = _picked;
    // 인생곡과 같은 곡은 맨 앞 [인생곡]으로 고르면 되므로 뺀다.
    final others = [
      for (final album in widget.albums)
        if (album.id != track?.id) album,
    ];
    final query = _normalize(_query.text);
    final searching = query.isNotEmpty;
    final found = searching
        ? [
            for (final album in others)
              if (_normalize('${album.name} ${album.artistsName}')
                  .contains(query))
                album,
          ]
        : others;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // 글자를 칠 때마다 결과 수에 따라 높이가 바뀌면 어지러우므로, 고를 앨범이 있으면 높이를 고정한다.
    // 키보드가 올라오면 한 번만 위로 늘려 결과가 가리지 않게 한다.
    return LayoutBuilder(
      builder: (context, box) => Container(
        height: others.isEmpty
            ? null
            : keyboard > 0
                ? box.maxHeight
                : (MediaQuery.sizeOf(context).height * 0.75)
                    .clamp(0, box.maxHeight)
                    .toDouble(),
        constraints: BoxConstraints(maxHeight: box.maxHeight),
        padding: EdgeInsets.only(bottom: keyboard),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.w)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 10.w, 20.w, 20.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 5.w,
                    decoration: BoxDecoration(
                        color: c.border, borderRadius: AppRadius.borderFull),
                  ),
                ),
                SizedBox(height: 18.w),
                Row(
                  children: [
                    Expanded(child: Text('프로필 사진으로 쓸 앨범', style: t.titleLarge)),
                    SheetCheckButton(onPressed: _changed ? _confirm : null),
                  ],
                ),
                SizedBox(height: AppSpacing.xs),
                Text('내 이야기에 남긴 곡의 앨범 중에서 고를 수 있어요',
                    style: t.bodySmall?.copyWith(color: c.textSecondary)),
                if (others.isNotEmpty) ...[
                  SizedBox(height: AppSpacing.l),
                  TextField(
                    controller: _query,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    style: t.bodyMedium,
                    decoration: InputDecoration(
                      hintText: '곡 이름이나 가수로 찾기',
                      fillColor: c.background,
                      prefixIcon:
                          Icon(Icons.search_rounded, color: c.textSecondary),
                      suffixIcon: searching
                          ? IconButton(
                              tooltip: '지우기',
                              icon: Icon(Icons.close_rounded,
                                  color: c.textTertiary),
                              onPressed: () => setState(_query.clear),
                            )
                          : null,
                    ),
                  ),
                ],
                SizedBox(height: AppSpacing.l),
                if (searching && found.isEmpty)
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                        child: Text('찾는 곡의 이야기가 없어요',
                            style:
                                t.bodyMedium?.copyWith(color: c.textTertiary)),
                      ),
                    ),
                  )
                else
                  Flexible(
                    // 높이를 고정했을 때는 남은 칸을 다 채워 위쪽에 붙여 둔다.
                    fit: others.isEmpty ? FlexFit.loose : FlexFit.tight,
                    child: GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      mainAxisSpacing: 12.w,
                      crossAxisSpacing: 10.w,
                      // 앨범 + 곡 이름 + 가수 두 줄이 들어가는 비율
                      childAspectRatio: 0.62,
                      children: [
                        // 찾는 중에는 결과만 보여 준다.
                        if (!searching)
                          _AlbumChoice(
                            image: networkImageOrNull(track?.imageUrl),
                            // 다른 앨범과 같은 모양(곡 이름·가수)에 [인생곡] 표시만 얹는다.
                            label: track?.name ?? '인생곡',
                            subtitle: track?.artistsName,
                            tag: '인생곡',
                            semanticLabel: '인생곡 앨범을 프로필 사진으로',
                            selected: selected == null,
                            onTap: () => _pick(null),
                          ),
                        for (final album in found)
                          _AlbumChoice(
                            image: networkImageOrNull(album.imageUrl),
                            label: album.name,
                            subtitle: album.artistsName,
                            semanticLabel: '${album.name} 앨범을 프로필 사진으로',
                            selected: selected?.id == album.id,
                            onTap: () => _pick(album),
                          ),
                      ],
                    ),
                  ),
                if (others.isEmpty) ...[
                  SizedBox(height: AppSpacing.s),
                  Text('이야기를 남기면 그 곡의 앨범도 고를 수 있어요',
                      style: t.bodySmall?.copyWith(color: c.textTertiary)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AlbumChoice extends StatelessWidget {
  const _AlbumChoice({
    required this.image,
    required this.label,
    this.subtitle,
    this.tag,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final ImageProvider? image;
  final String label;

  /// 곡 이름 아래 작은 줄 (가수 이름)
  final String? subtitle;

  /// 앨범 왼쪽 아래에 얹는 작은 표시 (인생곡)
  final String? tag;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(3.w),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(19.w),
                border: Border.all(
                    color: selected ? c.accent : Colors.transparent, width: 2),
              ),
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  children: [
                    LayoutBuilder(
                      builder: (_, box) => AlbumArt(
                          image: image, size: box.maxWidth, radius: 14.w),
                    ),
                    if (tag case final tag?)
                      Positioned(
                        left: 5.w,
                        bottom: 5.w,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 6.w, vertical: 2.w),
                          decoration: BoxDecoration(
                            color: c.inverseSurface.withValues(alpha: 0.82),
                            borderRadius: AppRadius.borderFull,
                          ),
                          child: Text(tag,
                              style: t.labelSmall?.copyWith(
                                  fontSize: 10.sp,
                                  color: c.onInverseSurface,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 6.w),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // 고른 것도 글자는 다른 앨범과 같다. (고른 표시는 테두리로만)
                style: t.labelSmall?.copyWith(color: c.textSecondary)),
            if (subtitle case final subtitle? when subtitle.isNotEmpty)
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelSmall?.copyWith(
                      color: c.textTertiary, fontWeight: FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}

/// 나의 인생곡 카드: 앨범 · 곡 이름 · 가수 · ▶
class _LifeSongCard extends StatelessWidget {
  const _LifeSongCard({required this.track, required this.onPlay});

  final ProfileTrack? track;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final track = this.track;
    return Container(
      padding: EdgeInsets.all(AppSpacing.l),
      decoration:
          BoxDecoration(color: c.surface, borderRadius: AppRadius.borderXl),
      child: Row(
        children: [
          AlbumArt(
            image: networkImageOrNull(track?.imageUrl),
            size: 56.w,
            radius: 12.w,
            semanticLabel: track == null ? null : '나의 인생곡 ${track.name} 앨범',
          ),
          SizedBox(width: AppSpacing.m),
          Expanded(
            child: track == null
                ? Text('아직 인생곡을 정하지 않았어요',
                    style: t.bodyMedium?.copyWith(color: c.textTertiary))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(track.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleMedium),
                      Text(track.artistsName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(color: c.textSecondary)),
                    ],
                  ),
          ),
          if (track != null)
            IconButton(
              tooltip: '${track.name} 듣기',
              onPressed: onPlay,
              color: c.textSecondary,
              icon: Icon(Icons.play_circle_outline_rounded, size: 30.w),
            ),
        ],
      ),
    );
  }
}

/// "수정한 내용을 버릴까요?"
class _DiscardDialog extends StatelessWidget {
  const _DiscardDialog();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Dialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.borderXxl),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 24.w, 20.w, 20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('수정한 내용을 버릴까요?',
                style: t.headlineSmall?.copyWith(fontSize: 20.sp)),
            SizedBox(height: AppSpacing.s),
            Text('[완료]를 눌러야 바꾼 내용이 저장돼요',
                style: t.bodyMedium?.copyWith(color: c.textSecondary)),
            SizedBox(height: AppSpacing.l),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: FilledButton.styleFrom(
                      minimumSize: Size.fromHeight(50.w),
                      backgroundColor: c.background,
                      foregroundColor: c.textPrimary,
                    ),
                    child: const Text('계속 수정'),
                  ),
                ),
                SizedBox(width: AppSpacing.s),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      minimumSize: Size.fromHeight(50.w),
                    ),
                    child: const Text('버리기'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
