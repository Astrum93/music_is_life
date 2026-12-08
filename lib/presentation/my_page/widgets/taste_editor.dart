import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/models/taste.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/my_page/widgets/edit_profile_parts.dart';
import 'package:music_is_life/presentation/my_page/widgets/taste_widgets.dart';

/// 프로필 수정의 "나의 취향" 섹션들: 좋아하는 아티스트 · 좋아하는 장르 · 나의 분위기 · 음악 듣는 시간
///
/// 섹션마다 제목줄(한글 + 영문 + 오른쪽 동작)과 흰 카드로 나눈다. (소개와 같은 모양)
/// 카드나 [바꾸기]를 누르면 그 항목만 고르는 바텀 시트가 뜨고, 체크를 누르면 [onChanged]로 돌려준다.
/// 저장은 프로필 수정 화면의 [완료]에서 한다.
class TasteEditSections extends StatelessWidget {
  const TasteEditSections(
      {super.key, required this.taste, required this.onChanged});

  final ProfileTaste taste;
  final ValueChanged<ProfileTaste> onChanged;

  Future<T?> _sheet<T>(BuildContext context, Widget sheet) {
    FocusScope.of(context).unfocus();
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Theme(data: AppTheme.light, child: sheet),
    );
  }

  Future<void> _pickArtists(BuildContext context) async {
    final picked = await _sheet<List<ProfileArtist>>(
        context, _ArtistSheet(initial: taste.artists));
    if (picked != null) onChanged(taste.copyWith(artists: picked));
  }

  Future<void> _pickGenres(BuildContext context) async {
    final picked =
        await _sheet<List<String>>(context, _GenreSheet(initial: taste.genres));
    if (picked != null) onChanged(taste.copyWith(genres: picked));
  }

  Future<void> _pickMoods(BuildContext context) async {
    final picked =
        await _sheet<List<String>>(context, _MoodSheet(initial: taste.moods));
    if (picked != null) onChanged(taste.copyWith(moods: picked));
  }

  Future<void> _pickTimes(BuildContext context) async {
    final picked = await _sheet<List<String>>(
        context, _ListenTimeSheet(initial: taste.listenTimes));
    if (picked != null) onChanged(taste.copyWith(listenTimes: picked));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    Widget count(String text) => Padding(
          padding: const EdgeInsets.only(right: AppSpacing.s),
          child:
              Text(text, style: t.labelMedium?.copyWith(color: c.textTertiary)),
        );
    Widget action(
            String label, String what, bool empty, VoidCallback onPressed) =>
        ProfileHeaderAction(
          label: empty ? '고르기' : label,
          semanticLabel: '$what ${empty ? '고르기' : label}',
          onPressed: onPressed,
        );

    final artists = taste.artists;
    final genres = taste.genreLabels;
    final times = taste.listenTimeValues;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileSectionHeader(
          title: '좋아하는 아티스트',
          tag: 'ARTISTS',
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (artists.isNotEmpty) count('${artists.length}명'),
            action('편집', '좋아하는 아티스트', artists.isEmpty,
                () => _pickArtists(context)),
          ]),
        ),
        const SizedBox(height: AppSpacing.m),
        _TasteCard(
          onTap: () => _pickArtists(context),
          emptyHint: artists.isEmpty ? '내 이야기에 나온 아티스트부터 골라 보세요' : null,
          // 캐러셀은 카드 오른쪽 끝까지 이어져 다음 사람이 잘려 보이게 한다.
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.l, AppSpacing.l, 0, AppSpacing.m),
          child: ArtistCarousel(
            artists: artists,
            size: 56,
            padding: const EdgeInsets.only(right: AppSpacing.l),
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        ProfileSectionHeader(
          title: '좋아하는 장르',
          tag: 'GENRES',
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (genres.isNotEmpty) count('${genres.length} / $maxGenres'),
            action(
                '바꾸기', '좋아하는 장르', genres.isEmpty, () => _pickGenres(context)),
          ]),
        ),
        const SizedBox(height: AppSpacing.m),
        _TasteCard(
          onTap: () => _pickGenres(context),
          emptyHint: genres.isEmpty ? '$maxGenres개까지 고를 수 있어요' : null,
          child: Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.s,
            children: [for (final g in genres) TasteChip(label: g)],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        ProfileSectionHeader(
          title: '나의 분위기',
          tag: 'MOOD',
          trailing: action(
              '바꾸기', '나의 분위기', taste.moods.isEmpty, () => _pickMoods(context)),
        ),
        const SizedBox(height: AppSpacing.m),
        _TasteCard(
          onTap: () => _pickMoods(context),
          emptyHint: taste.moods.isEmpty ? '나를 닮은 분위기를 골라 보세요' : null,
          child: Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.s,
            children: [for (final m in taste.moods) TasteChip(label: '#$m')],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        ProfileSectionHeader(
          title: '음악 듣는 시간',
          tag: 'WHEN I LISTEN',
          trailing: action(
              '바꾸기', '음악 듣는 시간', times.isEmpty, () => _pickTimes(context)),
        ),
        const SizedBox(height: AppSpacing.m),
        _TasteCard(
          onTap: () => _pickTimes(context),
          emptyHint: times.isEmpty ? '주로 언제 음악을 듣나요?' : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, time) in times.indexed) ...[
                if (i > 0) const SizedBox(height: AppSpacing.m),
                Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                        color: c.inverseSurface,
                        borderRadius: AppRadius.borderL),
                    child:
                        Icon(listenTimeIcon(time), color: c.onInverseSurface),
                  ),
                  const SizedBox(width: AppSpacing.m),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(time.label, style: t.titleSmall),
                      Text(time.hint,
                          style: t.bodySmall?.copyWith(color: c.textTertiary)),
                    ],
                  ),
                ]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 취향 섹션의 흰 카드. 비어 있으면 회색 안내와 + 를 보여 준다. 어디를 눌러도 고르는 시트가 뜬다.
class _TasteCard extends StatelessWidget {
  const _TasteCard({
    required this.onTap,
    required this.child,
    this.emptyHint,
    this.padding = const EdgeInsets.all(AppSpacing.l),
  });

  final VoidCallback onTap;
  final Widget child;
  final String? emptyHint;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hint = emptyHint;
    return Material(
      color: c.surface,
      borderRadius: AppRadius.borderXl,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: hint == null ? padding : const EdgeInsets.all(AppSpacing.l),
          child: hint == null
              ? child
              : Row(children: [
                  Expanded(
                    child: Text(hint,
                        style: context.textStyles.bodyMedium
                            ?.copyWith(color: c.textTertiary)),
                  ),
                  Icon(Icons.add_rounded, color: c.textTertiary),
                ]),
        ),
      ),
    );
  }
}

/// 고르기 시트의 공통 틀: 손잡이 · 제목(한글 + 영문) · 설명 · 오른쪽 위 체크 · 내용
///
/// 내용이 길면 [fixedHeight]로 화면의 75% 높이에 고정해 스크롤한다.
class _TasteSheetFrame extends StatelessWidget {
  const _TasteSheetFrame({
    required this.title,
    required this.tag,
    required this.subtitle,
    required this.onConfirm,
    required this.child,
    this.fixedHeight = false,
    this.subtitleColor,
  });

  final String title;
  final String tag;
  final String subtitle;

  /// 바꾼 것이 없으면 null (체크가 꺼진다)
  final VoidCallback? onConfirm;
  final Widget child;
  final bool fixedHeight;
  final Color? subtitleColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return LayoutBuilder(
      builder: (context, box) => Container(
        height: fixedHeight
            ? (keyboard > 0
                ? box.maxHeight
                : (MediaQuery.sizeOf(context).height * 0.75)
                    .clamp(0, box.maxHeight)
                    .toDouble())
            : null,
        constraints: BoxConstraints(maxHeight: box.maxHeight),
        padding: EdgeInsets.only(bottom: keyboard),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                        color: c.border, borderRadius: AppRadius.borderFull),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Flexible(
                                child: Semantics(
                                    header: true,
                                    child: Text(title, style: t.titleLarge)),
                              ),
                              const SizedBox(width: 6),
                              ExcludeSemantics(
                                child: Text(tag,
                                    style: AppTypography.display(
                                        size: 11,
                                        weight: FontWeight.w700,
                                        color: c.textTertiary)),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(subtitle,
                              style: t.bodySmall?.copyWith(
                                  color: subtitleColor ?? c.textSecondary)),
                        ],
                      ),
                    ),
                    SheetCheckButton(onPressed: onConfirm, tooltip: '이대로 하기'),
                  ],
                ),
                const SizedBox(height: AppSpacing.l),
                Flexible(
                  fit: fixedHeight ? FlexFit.tight : FlexFit.loose,
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 여러 개 고르는 시트의 공통 상태: 고른 순서를 지키고, [max]개가 차면 더 고르지 않는다.
mixin _MultiPick<W extends StatefulWidget> on State<W> {
  List<String> get picked;
  set picked(List<String> value);
  List<String> get initial;
  int get max;

  /// 꽉 찬 채로 더 고르려 했을 때 잠깐 설명을 빨갛게 보여 준다.
  var full = false;
  Timer? _fullTimer;

  bool get changed =>
      picked.length != initial.length ||
      [for (var i = 0; i < picked.length; i++) picked[i] != initial[i]]
          .any((d) => d);

  void toggle(String value) {
    setState(() {
      if (picked.contains(value)) {
        picked = [...picked]..remove(value);
      } else if (picked.length < max) {
        picked = [...picked, value];
      } else {
        HapticFeedback.lightImpact();
        full = true;
        _fullTimer?.cancel();
        _fullTimer = Timer(const Duration(milliseconds: 1400), () {
          if (mounted) setState(() => full = false);
        });
      }
    });
  }

  @override
  void dispose() {
    _fullTimer?.cancel();
    super.dispose();
  }
}

/// 좋아하는 장르 시트 (최대 [maxGenres]개)
class _GenreSheet extends StatefulWidget {
  const _GenreSheet({required this.initial});

  final List<String> initial;

  @override
  State<_GenreSheet> createState() => _GenreSheetState();
}

class _GenreSheetState extends State<_GenreSheet> with _MultiPick {
  @override
  late List<String> picked = [...widget.initial];
  @override
  List<String> get initial => widget.initial;
  @override
  int get max => maxGenres;

  @override
  Widget build(BuildContext context) {
    return _TasteSheetFrame(
      title: '좋아하는 장르',
      tag: 'GENRES',
      subtitle: '$max개까지 고를 수 있어요 · ${picked.length} / $max',
      subtitleColor: full ? context.colors.danger : null,
      onConfirm: changed ? () => Navigator.of(context).pop(picked) : null,
      child: SingleChildScrollView(
        child: Wrap(
          spacing: AppSpacing.s,
          runSpacing: 10,
          children: [
            for (final genre in Genre.values)
              TasteChip(
                label: genre.label,
                selected: picked.contains(genre.code),
                onTap: () => toggle(genre.code),
              ),
          ],
        ),
      ),
    );
  }
}

/// 나의 분위기 시트 (최대 [maxMoods]개). 이야기 태그와 같은 말을 묶음으로 보여 주고, 직접 쓸 수도 있다.
class _MoodSheet extends StatefulWidget {
  const _MoodSheet({required this.initial});

  final List<String> initial;

  @override
  State<_MoodSheet> createState() => _MoodSheetState();
}

class _MoodSheetState extends State<_MoodSheet> with _MultiPick {
  @override
  late List<String> picked = [...widget.initial];
  @override
  List<String> get initial => widget.initial;
  @override
  int get max => maxMoods;

  final _custom = TextEditingController();
  var _writing = false;

  static final _presets = {for (final (_, l) in moodGroups) ...l};

  /// 직접 쓴 분위기 (처음부터 있던 것 + 이번에 쓴 것)
  late final List<String> _customs = [
    for (final m in widget.initial)
      if (!_presets.contains(m)) m,
  ];

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  void _addCustom() {
    final text = _custom.text.replaceAll('#', '').trim();
    if (text.isEmpty) {
      setState(() => _writing = false);
      return;
    }
    setState(() {
      if (!_presets.contains(text) && !_customs.contains(text)) {
        _customs.add(text);
      }
      _custom.clear();
      _writing = false;
    });
    if (!picked.contains(text)) toggle(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    Widget group(String label, List<String> moods) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.l, bottom: 10),
              child: Text(label,
                  style: t.labelMedium?.copyWith(color: c.textTertiary)),
            ),
            Wrap(
              spacing: AppSpacing.s,
              runSpacing: 10,
              children: [
                for (final m in moods)
                  TasteChip(
                    label: '#$m',
                    selected: picked.contains(m),
                    onTap: () => toggle(m),
                  ),
              ],
            ),
          ],
        );
    return _TasteSheetFrame(
      title: '나의 분위기',
      tag: 'MOOD',
      subtitle: '이야기 태그와 같은 말이에요 · ${picked.length} / $max',
      subtitleColor: full ? c.danger : null,
      onConfirm: changed ? () => Navigator.of(context).pop(picked) : null,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (label, moods) in moodGroups) group(label, moods),
            if (_customs.isNotEmpty) group('직접 쓴 분위기', _customs),
            const SizedBox(height: AppSpacing.l),
            if (_writing)
              TextField(
                controller: _custom,
                autofocus: true,
                maxLength: maxMoodLength,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addCustom(),
                style: t.bodyMedium,
                decoration: InputDecoration(
                  hintText: '나만의 분위기 (예: 퇴근길 노을)',
                  fillColor: c.background,
                  prefixText: '# ',
                  counterText: '',
                  suffixIcon: TextButton(
                    onPressed: _addCustom,
                    child: const Text('추가'),
                  ),
                ),
              )
            else
              TasteChip(
                label: '직접 쓰기',
                icon: Icons.add_rounded,
                onTap: () => setState(() => _writing = true),
              ),
          ],
        ),
      ),
    );
  }
}

/// 음악 듣는 시간 시트 (최대 [maxListenTimes]개)
///
/// 아직 고른 적이 없으면 내가 이야기를 주로 남긴 시각으로 하나를 먼저 골라 두고 이유를 보여 준다.
class _ListenTimeSheet extends StatefulWidget {
  const _ListenTimeSheet({required this.initial});

  final List<String> initial;

  @override
  State<_ListenTimeSheet> createState() => _ListenTimeSheetState();
}

class _ListenTimeSheetState extends State<_ListenTimeSheet> with _MultiPick {
  @override
  List<String> get initial => widget.initial;
  @override
  int get max => maxListenTimes;

  /// 이야기를 가장 많이 남긴 시(0~23). 이야기가 3개보다 적으면 짐작하지 않는다.
  late final int? _usualHour = _guessHour();

  @override
  late List<String> picked = widget.initial.isEmpty && _usualHour != null
      ? [ListenTime.ofHour(_usualHour!).code]
      : [...widget.initial];

  int? _guessHour() {
    if (!Get.isRegistered<ContentsController>()) return null;
    final stories = Get.find<ContentsController>().myContents;
    if (stories.length < 3) return null;
    final counts = <int, int>{};
    for (final story in stories) {
      final hour = story.createdAt.toLocal().hour;
      counts[hour] = (counts[hour] ?? 0) + 1;
    }
    return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  static String _hourText(int hour) => switch (hour) {
        0 => '밤 12시',
        < 6 => '새벽 $hour시',
        < 12 => '오전 $hour시',
        12 => '낮 12시',
        < 18 => '오후 ${hour - 12}시',
        _ => '밤 ${hour - 12}시',
      };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final hour = _usualHour;
    final suggested = widget.initial.isEmpty && hour != null;
    return _TasteSheetFrame(
      title: '음악 듣는 시간',
      tag: 'WHEN I LISTEN',
      subtitle: '$max개까지 고를 수 있어요 · ${picked.length} / $max',
      subtitleColor: full ? c.danger : null,
      onConfirm: changed ? () => Navigator.of(context).pop(picked) : null,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (suggested) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: c.accentMuted, borderRadius: AppRadius.borderL),
                child: Row(children: [
                  Icon(Icons.auto_awesome_rounded,
                      size: 18, color: c.accentText),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Text(
                      '이야기를 주로 ${_hourText(hour)}쯤 남겼어요.\n'
                      '그래서 "${ListenTime.ofHour(hour).label}"을 먼저 골라 뒀어요.',
                      style: t.bodySmall
                          ?.copyWith(color: c.accentText, height: 1.5),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: AppSpacing.l),
            ],
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                for (final time in ListenTime.values)
                  _TimeTile(
                    time: time,
                    selected: picked.contains(time.code),
                    onTap: () => toggle(time.code),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile(
      {required this.time, required this.selected, required this.onTap});

  final ListenTime time;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final fg = selected ? c.onInverseSurface : c.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      label: '${time.label}, ${time.hint}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: selected ? c.inverseSurface : c.surface,
            border: Border.all(color: selected ? c.inverseSurface : c.border),
            borderRadius: AppRadius.borderL,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(listenTimeIcon(time),
                  size: 28,
                  color: selected ? c.onInverseSurface : c.textSecondary),
              const SizedBox(height: AppSpacing.s),
              Text(time.label,
                  style: t.labelLarge
                      ?.copyWith(color: fg, fontWeight: FontWeight.w700)),
              Text(time.hint,
                  style: t.labelSmall?.copyWith(
                      color:
                          selected ? c.onInverseSurfaceMuted : c.textTertiary)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 좋아하는 아티스트 시트: 몇 명이든 고른다. (보이지 않는 상한 [maxArtists])
///
/// 위: 고른 아티스트 가로 목록 (길게 눌러 끌면 순서 바꾸기, ⓧ로 빼기)
/// 가운데: Spotify 아티스트 검색
/// 아래: 검색하지 않을 때는 [내 이야기]·[내 플레이리스트]에 자주 나온 아티스트를 바로 고르게 보여 준다.
class _ArtistSheet extends StatefulWidget {
  const _ArtistSheet({required this.initial});

  final List<ProfileArtist> initial;

  @override
  State<_ArtistSheet> createState() => _ArtistSheetState();
}

enum _Source { stories, playlist }

class _ArtistSheetState extends State<_ArtistSheet> {
  late List<ProfileArtist> _picked = [...widget.initial];
  final _query = TextEditingController();
  Timer? _debounce;

  var _source = _Source.stories;
  var _searching = false;
  List<ProfileArtist> _results = const [];
  String? _error;
  var _notConnected = false;

  /// 추천 이름을 눌러 Spotify에서 찾는 중인 이름
  String? _resolving;

  /// 추천 이름 → Spotify에서 찾은 아티스트 (사진을 보여 주고, 누르면 바로 넣는다). 못 찾았으면 null.
  final _resolved = <String, ProfileArtist?>{};
  final _resolvingNames = <String>{};

  /// 추천 줄이 처음 보일 때 Spotify에서 같은 이름의 아티스트를 찾아 둔다.
  void _resolveInBackground(String name) {
    final key = _normalize(name);
    final music = _music;
    if (music == null ||
        _notConnected ||
        _resolved.containsKey(key) ||
        !_resolvingNames.add(key)) {
      return;
    }
    music.searchArtists(name).then((result) {
      if (!mounted) return;
      setState(() {
        _resolvingNames.remove(key);
        switch (result) {
          case Success(:final value):
            _resolved[key] = _bestMatch(name, value);
          case Failed(failure: AuthFailure(code: 'spotify-not-connected')):
            _notConnected = true;
          case Failed():
            _resolved[key] = null;
        }
      });
    });
  }

  ProfileArtist? _bestMatch(String name, List<ProfileArtist> found) {
    if (found.isEmpty) return null;
    return found.firstWhere((a) => _normalize(a.name) == _normalize(name),
        orElse: () => found.first);
  }

  MusicController? get _music =>
      Get.isRegistered<MusicController>() ? Get.find<MusicController>() : null;

  bool get _changed =>
      _picked.length != widget.initial.length ||
      [
        for (var i = 0; i < _picked.length; i++)
          _picked[i].id != widget.initial[i].id
      ].any((d) => d);

  bool get _full => _picked.length >= maxArtists;

  static String _normalize(String text) =>
      text.toLowerCase().replaceAll(RegExp(r'\s+'), '');

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  /// 이야기·플레이리스트의 가수 이름을 많이 나온 순으로 센다. (여러 명이면 나눠서)
  List<(String, int)> _suggestions() {
    final names = <String>[];
    if (_source == _Source.stories) {
      final stories = Get.isRegistered<ContentsController>()
          ? Get.find<ContentsController>().myContents
          : const <Content>[];
      for (final story in stories) {
        names.addAll(_split(story.track?.artistsName));
      }
    } else {
      for (final entry in _music?.playlist ?? const []) {
        names.addAll(_split(entry.track.artistsName));
      }
    }
    final counts = <String, int>{};
    final display = <String, String>{};
    for (final name in names) {
      final key = _normalize(name);
      counts[key] = (counts[key] ?? 0) + 1;
      display.putIfAbsent(key, () => name);
    }
    final list = [for (final e in counts.entries) (display[e.key]!, e.value)];
    list.sort((a, b) => b.$2.compareTo(a.$2));
    return list.take(20).toList();
  }

  static List<String> _split(String? artists) => [
        for (final name in (artists ?? '').split(','))
          if (name.trim().isNotEmpty) name.trim(),
      ];

  bool _isPicked(ProfileArtist artist) => _picked.any((p) => p.id == artist.id);

  bool _isPickedName(String name) =>
      _picked.any((p) => _normalize(p.name) == _normalize(name));

  void _toggle(ProfileArtist artist) {
    setState(() {
      if (_isPicked(artist)) {
        _picked = [..._picked]..removeWhere((p) => p.id == artist.id);
      } else if (!_full) {
        _picked = [..._picked, artist];
      } else {
        HapticFeedback.lightImpact();
      }
    });
  }

  void _onQueryChanged(String _) {
    _debounce?.cancel();
    setState(() {});
    if (_query.text.trim().isEmpty) {
      setState(() {
        _results = const [];
        _error = null;
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), _search);
  }

  Future<void> _search() async {
    final music = _music;
    final query = _query.text.trim();
    if (music == null || query.isEmpty) return;
    setState(() => _searching = true);
    final result = await music.searchArtists(query);
    if (!mounted || query != _query.text.trim()) return;
    setState(() {
      _searching = false;
      switch (result) {
        case Success(:final value):
          _results = value;
          _error = null;
          _notConnected = false;
        case Failed(failure: AuthFailure(code: 'spotify-not-connected')):
          _results = const [];
          _notConnected = true;
        case Failed(:final failure):
          _results = const [];
          _error = failure.message;
      }
    });
  }

  /// 추천 이름을 누르면 Spotify에서 같은 이름의 아티스트를 찾아 넣는다. (없으면 첫 번째 결과)
  Future<void> _pickByName(String name) async {
    if (_isPickedName(name)) {
      setState(() => _picked = [..._picked]
        ..removeWhere((p) => _normalize(p.name) == _normalize(name)));
      return;
    }
    if (_full) return;
    final known = _resolved[_normalize(name)];
    if (known != null) {
      if (!_isPicked(known)) setState(() => _picked = [..._picked, known]);
      return;
    }
    final music = _music;
    if (music == null) return;
    setState(() => _resolving = name);
    final result = await music.searchArtists(name);
    if (!mounted) return;
    setState(() {
      _resolving = null;
      switch (result) {
        case Success(:final value) when value.isNotEmpty:
          final artist = _bestMatch(name, value)!;
          _resolved[_normalize(name)] = artist;
          _error = null;
          if (!_isPicked(artist)) _picked = [..._picked, artist];
        case Success():
          _error = '"$name"을(를) Spotify에서 찾지 못했어요';
        case Failed(failure: AuthFailure(code: 'spotify-not-connected')):
          _notConnected = true;
        case Failed(:final failure):
          _error = failure.message;
      }
    });
  }

  Future<void> _connect() async {
    final music = _music;
    if (music == null) return;
    final result = await music.connectSpotify();
    if (!mounted) return;
    if (result is Success) {
      setState(() => _notConnected = false);
      if (_query.text.trim().isNotEmpty) _search();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final searching = _query.text.trim().isNotEmpty;
    return _TasteSheetFrame(
      title: '좋아하는 아티스트',
      tag: 'ARTISTS',
      subtitle: _picked.isEmpty
          ? '몇 명이든 고를 수 있어요'
          : '${_picked.length}명 골랐어요 · 길게 눌러 순서를 바꿔요',
      onConfirm: _changed ? () => Navigator.of(context).pop(_picked) : null,
      fixedHeight: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_picked.isNotEmpty) ...[
            SizedBox(
              height: 84,
              child: ReorderableListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(top: 4),
                itemCount: _picked.length,
                proxyDecorator: (child, _, __) =>
                    Material(color: Colors.transparent, child: child),
                onReorderItem: (from, to) => setState(() {
                  final list = [..._picked];
                  list.insert(to, list.removeAt(from));
                  _picked = list;
                }),
                itemBuilder: (context, i) {
                  final artist = _picked[i];
                  return Padding(
                    key: ValueKey(artist.id),
                    padding: const EdgeInsets.only(right: AppSpacing.m),
                    child: SizedBox(
                      width: 60,
                      child: Column(children: [
                        Stack(clipBehavior: Clip.none, children: [
                          ArtistAvatar(
                              name: artist.name,
                              imageUrl: artist.imageUrl,
                              size: 52),
                          Positioned(
                            right: -6,
                            top: -4,
                            child: Semantics(
                              button: true,
                              label: '${artist.name} 빼기',
                              excludeSemantics: true,
                              child: GestureDetector(
                                onTap: () => _toggle(artist),
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: c.textSecondary,
                                    border:
                                        Border.all(color: c.surface, width: 2),
                                  ),
                                  child: const Icon(Icons.close_rounded,
                                      size: 12, color: Colors.white),
                                ),
                              ),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Text(artist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.labelSmall),
                      ]),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.m),
          ],
          TextField(
            controller: _query,
            onChanged: _onQueryChanged,
            textInputAction: TextInputAction.search,
            style: t.bodyMedium,
            decoration: InputDecoration(
              hintText: '아티스트 이름으로 찾기',
              fillColor: c.background,
              prefixIcon: Icon(Icons.search_rounded, color: c.textSecondary),
              suffixIcon: searching
                  ? IconButton(
                      tooltip: '지우기',
                      icon: Icon(Icons.close_rounded, color: c.textTertiary),
                      onPressed: () {
                        _query.clear();
                        _onQueryChanged('');
                      },
                    )
                  : null,
            ),
          ),
          if (_full) ...[
            const SizedBox(height: AppSpacing.s),
            Text('$maxArtists명까지 고를 수 있어요',
                style: t.bodySmall?.copyWith(color: c.textTertiary)),
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.s),
            Text(_error!, style: t.bodySmall?.copyWith(color: c.danger)),
          ],
          const SizedBox(height: AppSpacing.m),
          if (_notConnected)
            _ConnectHint(onConnect: _connect)
          else if (searching)
            Expanded(child: _searchResults(context))
          else ...[
            Row(children: [
              TasteChip(
                label: '내 이야기',
                small: true,
                selected: _source == _Source.stories,
                onTap: () => setState(() => _source = _Source.stories),
              ),
              const SizedBox(width: 6),
              TasteChip(
                label: '내 플레이리스트',
                small: true,
                selected: _source == _Source.playlist,
                onTap: () => setState(() => _source = _Source.playlist),
              ),
            ]),
            const SizedBox(height: AppSpacing.xs),
            Expanded(child: _suggestionList(context)),
          ],
        ],
      ),
    );
  }

  Widget _searchResults(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    if (_searching && _results.isEmpty) {
      return const Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: SizedBox.square(
              dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
    }
    if (_results.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text('찾는 아티스트가 없어요',
              style: t.bodyMedium?.copyWith(color: c.textTertiary)),
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.zero,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: _results.length,
      itemBuilder: (context, i) {
        final artist = _results[i];
        return _ArtistRow(
          name: artist.name,
          imageUrl: artist.imageUrl,
          picked: _isPicked(artist),
          onTap: () => _toggle(artist),
        );
      },
    );
  }

  Widget _suggestionList(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final list = _suggestions();
    if (list.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            _source == _Source.stories
                ? '이야기를 남기면 그 곡의 아티스트가 여기 보여요'
                : '플레이리스트에 곡을 담으면 그 아티스트가 여기 보여요',
            textAlign: TextAlign.center,
            style: t.bodyMedium?.copyWith(color: c.textTertiary),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: list.length,
      itemBuilder: (context, i) {
        final (name, count) = list[i];
        _resolveInBackground(name);
        final picked =
            _picked.where((p) => _normalize(p.name) == _normalize(name));
        final found = _resolved[_normalize(name)];
        return _ArtistRow(
          name: found?.name ?? name,
          imageUrl: found?.imageUrl ?? picked.firstOrNull?.imageUrl ?? '',
          subtitle: _source == _Source.stories ? '이야기 $count개' : '담은 곡 $count개',
          picked: picked.isNotEmpty,
          loading: _resolving == name,
          onTap: () => _pickByName(name),
        );
      },
    );
  }
}

class _ArtistRow extends StatelessWidget {
  const _ArtistRow({
    required this.name,
    required this.imageUrl,
    required this.picked,
    required this.onTap,
    this.subtitle,
    this.loading = false,
  });

  final String name;
  final String imageUrl;
  final String? subtitle;
  final bool picked;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Semantics(
      button: true,
      selected: picked,
      label: picked ? '$name 빼기' : '$name 고르기',
      excludeSemantics: true,
      child: InkWell(
        onTap: loading ? null : onTap,
        borderRadius: AppRadius.borderL,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            ArtistAvatar(name: name, imageUrl: imageUrl, size: 44),
            const SizedBox(width: AppSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall),
                  if (subtitle != null)
                    Text(subtitle!,
                        style: t.bodySmall?.copyWith(color: c.textTertiary)),
                ],
              ),
            ),
            if (loading)
              const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2))
            else
              Icon(
                picked
                    ? Icons.check_circle_rounded
                    : Icons.add_circle_outline_rounded,
                color: picked ? c.accent : c.textTertiary,
                size: 26,
              ),
          ]),
        ),
      ),
    );
  }
}

/// Spotify 계정이 연결되지 않았을 때: 아티스트를 찾으려면 연결해야 한다.
class _ConnectHint extends StatelessWidget {
  const _ConnectHint({required this.onConnect});

  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.l),
      child: Column(children: [
        Text('Spotify 계정을 연결하면 아티스트를 찾을 수 있어요',
            textAlign: TextAlign.center,
            style: t.bodyMedium?.copyWith(color: c.textSecondary)),
        const SizedBox(height: AppSpacing.m),
        FilledButton(onPressed: onConnect, child: const Text('Spotify 연결')),
      ]),
    );
  }
}
