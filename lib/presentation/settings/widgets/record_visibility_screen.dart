import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/core/widgets/screen_top_bar.dart';

/// 설정 > 레코드 공개 범위: 전체 공개 · 팔로워만 · 나만 보기. 고르면 바로 저장한다.
class RecordVisibilityScreen extends StatefulWidget {
  const RecordVisibilityScreen({super.key});

  static const hidden = ['인생 스펙트럼', '디스코그래피 (N집)', '타임라인 달력'];
  static const shown = [
    '이름 · 프로필 앨범 · 인생곡 · 소개',
    '피드와 라운지에 올린 이야기 하나하나',
  ];

  @override
  State<RecordVisibilityScreen> createState() => _RecordVisibilityScreenState();
}

class _RecordVisibilityScreenState extends State<RecordVisibilityScreen> {
  late final String _uid = Get.find<SessionController>().requireUser.uid;
  ProfileRepository get _profiles => Get.find<ProfileRepository>();
  late final Stream<UserProfile?> _profile = _profiles.watchProfile(_uid);

  /// 저장하는 동안 먼저 보여 주는 선택 (저장에 실패하면 되돌린다)
  RecordVisibility? _pending;

  Future<void> _choose(RecordVisibility v, RecordVisibility current) async {
    if (v == current || _pending != null) return;
    setState(() => _pending = v);
    final result = await _profiles.updateRecordVisibility(_uid, v);
    if (!mounted) return;
    setState(() => _pending = null);
    if (result case Failed(:final failure)) {
      showErrorSnackBar(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(builder: (context) {
          final c = context.colors;
          final t = context.textStyles;
          return Scaffold(
            body: SafeArea(
              child: StreamBuilder<UserProfile?>(
                stream: _profile,
                builder: (context, snapshot) {
                  final current = snapshot.data?.recordVisibility;
                  final selected = _pending ?? current;
                  return ListView(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                    children: [
                      const ScreenTopBar(title: '레코드 공개 범위'),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('내 레코드를\n누구에게 보여 줄까요?',
                                style: t.headlineMedium
                                    ?.copyWith(fontSize: 26, height: 1.32)),
                            const SizedBox(height: AppSpacing.s),
                            Text('스펙트럼 · 디스코그래피 · 타임라인을 볼 수 있는 사람이에요.',
                                style: t.bodyMedium
                                    ?.copyWith(color: c.textSecondary)),
                            const SizedBox(height: AppSpacing.xl),
                            for (final v in RecordVisibility.values)
                              _Option(
                                visibility: v,
                                selected: v == selected,
                                onTap: current == null
                                    ? null
                                    : () => _choose(v, current),
                              ),
                            const SizedBox(height: AppSpacing.l),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                  color: c.surface,
                                  borderRadius: AppRadius.borderL),
                              child: const Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _Bullets(
                                      title: '가려지는 것',
                                      lines: RecordVisibilityScreen.hidden),
                                  SizedBox(height: 12),
                                  _Bullets(
                                      title: '계속 보이는 것',
                                      lines: RecordVisibilityScreen.shown),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.visibility,
    required this.selected,
    required this.onTap,
  });

  final RecordVisibility visibility;
  final bool selected;
  final VoidCallback? onTap;

  IconData get _icon => switch (visibility) {
        RecordVisibility.everyone => Icons.public_rounded,
        RecordVisibility.followers => Icons.group_outlined,
        RecordVisibility.friends => Icons.handshake_outlined,
        RecordVisibility.onlyMe => Icons.lock_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.borderL,
            side: BorderSide(
                color: selected ? c.textPrimary : Colors.transparent,
                width: 1.5),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.borderL,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
              child: Row(
                children: [
                  Icon(_icon, size: 22, color: c.textPrimary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(visibility.label,
                            style: t.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text(visibility.description,
                            style: t.bodySmall?.copyWith(
                                color: c.textSecondary, height: 1.4)),
                      ],
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected ? c.textPrimary : c.textTertiary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bullets extends StatelessWidget {
  const _Bullets({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: t.labelLarge?.copyWith(
                color: c.textSecondary, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text('·  $line',
                style: t.bodyMedium?.copyWith(fontSize: 14, height: 1.45)),
          ),
      ],
    );
  }
}
