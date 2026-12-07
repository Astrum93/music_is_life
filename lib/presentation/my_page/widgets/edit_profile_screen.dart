import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/music/widgets/life_song_search_screen.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';

/// 프로필 수정 화면: 나의 인생곡(프로필 사진 자리의 앨범) · 소개
///
/// 개인 사진은 받지 않고 인생곡 앨범이 나를 대표한다.
/// 인생곡과 소개 모두 [완료]를 눌러야 저장된다. 바꾼 채로 뒤로 가면 버릴지 묻는다.
/// 항목이 늘어날 것을 생각해 다이얼로그 대신 전체 화면으로 연다.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  /// 소개 최대 줄 수. 내 레코드 카드에서 늘 전부 보이는 만큼이다.
  static const maxLines = 3;

  /// 내 레코드 카드에서 소개를 그리는 글자 모양
  static TextStyle? cardStyle(BuildContext context) => Theme.of(context)
      .textTheme
      .bodyMedium
      ?.copyWith(fontSize: 14, height: 1.55);

  /// 내 레코드 카드에서 소개가 차지하는 폭 (화면 여백 16×2, 카드 안쪽 여백 18×2)
  static double cardTextWidth(BuildContext context) =>
      MediaQuery.sizeOf(context).width - 32 - 36;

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

  late final _intro = TextEditingController(text: _initial?.introduction ?? '');

  /// 화면에서 고른 인생곡 (완료 전까지는 저장하지 않는다)
  late ProfileTrack? _track = _initial?.track;

  /// 카드에 그렸을 때 3줄을 넘는지 (입력할 때마다 다시 잰다)
  var _tooLong = false;

  bool get _trackChanged => _track?.id != _initial?.track?.id;
  bool get _introChanged =>
      _intro.text.trim() != (_initial?.introduction ?? '').trim();
  bool get _dirty => _trackChanged || _introChanged;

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

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final result = await _controller.saveProfile(
      introduction: _introChanged ? _intro.text.trim() : null,
      track: _trackChanged ? _track : null,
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
                                dimension: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: c.textPrimary),
                              )
                            : const Text('완료'),
                      );
                    }),
                  ),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                    children: [
                      _LifeSongSection(track: _track, onChange: _pickTrack),
                      const SizedBox(height: AppSpacing.xxl),
                      Text('소개',
                          style:
                              t.labelLarge?.copyWith(color: c.textSecondary)),
                      const SizedBox(height: AppSpacing.s),
                      TextField(
                        controller: _intro,
                        minLines: EditProfileScreen.maxLines,
                        maxLines: EditProfileScreen.maxLines,
                        keyboardType: TextInputType.multiline,
                        style: t.bodyMedium,
                        decoration: InputDecoration(
                          hintText: '어떤 노래로 위로받는 사람인지 적어 보세요.',
                          fillColor: c.surface,
                          errorText: _tooLong ? '내 소개 입력 가능 글자 수를 초과했어요' : null,
                        ),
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

/// 가운데 큰 앨범 · 곡 이름 · [인생곡 바꾸기]. 앨범을 눌러도 바꾼다.
class _LifeSongSection extends StatelessWidget {
  const _LifeSongSection({required this.track, required this.onChange});

  final ProfileTrack? track;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final track = this.track;
    return Column(
      children: [
        Semantics(
          button: true,
          label: track == null ? '인생곡 정하기' : '인생곡 바꾸기',
          child: GestureDetector(
            onTap: onChange,
            child: AlbumArt(
              image: networkImageOrNull(track?.imageUrl),
              size: 132,
              radius: 28,
              semanticLabel: track == null ? null : '나의 인생곡 ${track.name} 앨범',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.m),
        if (track == null)
          Text('아직 인생곡을 정하지 않았어요',
              style: t.bodyMedium?.copyWith(color: c.textTertiary))
        else ...[
          Text(track.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: t.titleMedium),
          Text(track.artistsName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(color: c.textSecondary)),
        ],
        const SizedBox(height: AppSpacing.m),
        FilledButton(
          onPressed: onChange,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            backgroundColor: c.surface,
            foregroundColor: c.textPrimary,
          ),
          child: Text(track == null ? '인생곡 정하기' : '인생곡 바꾸기'),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('인생곡 앨범이 프로필 사진이 돼요',
            style: t.bodySmall?.copyWith(color: c.textTertiary)),
      ],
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
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderXxl),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('수정한 내용을 버릴까요?',
                style: t.headlineSmall?.copyWith(fontSize: 20)),
            const SizedBox(height: AppSpacing.s),
            Text('완료를 누르지 않으면 바꾼 인생곡과 소개가 저장되지 않아요.',
                style: t.bodyMedium?.copyWith(color: c.textSecondary)),
            const SizedBox(height: AppSpacing.l),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      backgroundColor: c.background,
                      foregroundColor: c.textPrimary,
                    ),
                    child: const Text('계속 수정'),
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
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
