import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:music_is_life/presentation/auth/widgets/logout_dialog.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';

/// 설정: 계정 · 음악 · 알림 · 개인정보 · 지원 · 정보
///
/// 홈 오른쪽 위와 내 레코드 제목 줄의 설정(⚙) 버튼으로 연다.
/// 지금은 로그아웃만 동작하고, 나머지는 자리만 잡아 두었다. (누르면 "준비 중" 안내)
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(
          builder: (context) {
            final c = context.colors;
            return Scaffold(
              body: SafeArea(
                child: ListView(
                  children: [
                    const ScreenTopBar(title: '설정'),
                    const _SectionLabel('계정'),
                    const _Section(children: [
                      _SettingsTile.soon(
                          icon: Icons.badge_outlined, label: '닉네임 변경'),
                      _SettingsTile.soon(
                          icon: Icons.lock_outline_rounded, label: '비밀번호 변경'),
                    ]),
                    const _SectionLabel('음악'),
                    const _Section(children: [
                      _SettingsTile.soon(
                          icon: Icons.link_rounded, label: 'Spotify 연결 관리'),
                    ]),
                    const _SectionLabel('알림'),
                    const _Section(children: [
                      _SettingsTile.soon(
                          icon: Icons.notifications_none_rounded,
                          label: '푸시 알림'),
                    ]),
                    const _SectionLabel('개인정보'),
                    const _Section(children: [
                      _SettingsTile.soon(
                          icon: Icons.visibility_outlined, label: '레코드 공개 범위'),
                      _SettingsTile.soon(
                          icon: Icons.block_rounded, label: '차단한 사용자'),
                      _SettingsTile.soon(
                          icon: Icons.campaign_outlined, label: '마케팅 정보 수신 동의'),
                    ]),
                    const _SectionLabel('지원'),
                    const _Section(children: [
                      _SettingsTile.soon(
                          icon: Icons.mail_outline_rounded, label: '문의하기'),
                      _SettingsTile.soon(
                          icon: Icons.cleaning_services_outlined,
                          label: '캐시 비우기'),
                    ]),
                    const _SectionLabel('정보'),
                    const _Section(children: [
                      _SettingsTile.soon(
                          icon: Icons.description_outlined, label: '이용약관'),
                      _SettingsTile.soon(
                          icon: Icons.privacy_tip_outlined, label: '개인정보처리방침'),
                      _SettingsTile.soon(
                          icon: Icons.code_rounded, label: '오픈소스 라이선스'),
                      _SettingsTile.soon(
                          icon: Icons.info_outline_rounded, label: '앱 버전'),
                    ]),
                    // 되돌리기 어려운 동작은 맨 아래에 따로 둔다.
                    const SizedBox(height: AppSpacing.xl),
                    _Section(children: [
                      _SettingsTile(
                        icon: Icons.logout_rounded,
                        label: '로그아웃',
                        onTap: () => confirmLogout(context),
                      ),
                      _SettingsTile.soon(
                        icon: Icons.person_remove_outlined,
                        label: '회원 탈퇴',
                        color: c.danger,
                      ),
                    ]),
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Text(
          text,
          style: context.textStyles.labelLarge?.copyWith(
            fontSize: 13,
            color: context.colors.textSecondary,
          ),
        ),
      );
}

/// 흰 카드 하나에 설정 항목들을 묶는다.
class _Section extends StatelessWidget {
  const _Section({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // ListTile의 누름 효과가 카드 위에 보이도록 Container 대신 Material로 칠한다.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: c.surface,
        borderRadius: AppRadius.borderL,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, color: c.background),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
  })  : comingSoon = false,
        color = null;

  /// 아직 기능이 없는 자리: 누르면 "준비 중" 안내만 띄운다.
  const _SettingsTile.soon(
      {required this.icon, required this.label, this.color})
      : onTap = null,
        comingSoon = true;

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool comingSoon;

  /// 글자·아이콘 색. 없으면 기본 글자색 (로그아웃처럼 주의가 필요한 항목은 빨강)
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = color ?? c.textPrimary;
    return ListTile(
      leading: Icon(icon, color: fg),
      title: Text(label,
          style: context.textStyles.titleMedium?.copyWith(color: fg)),
      trailing: comingSoon
          ? Text('준비 중',
              style: context.textStyles.labelMedium
                  ?.copyWith(color: c.textTertiary))
          : null,
      onTap: onTap ?? () => showDoneSnackBar(context, '준비 중이에요.'),
    );
  }
}
