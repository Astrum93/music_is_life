import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:music_is_life/presentation/auth/widgets/logout_dialog.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/settings/legal/legal_documents.dart';
import 'package:music_is_life/presentation/settings/widgets/blocked_users_screen.dart';
import 'package:music_is_life/presentation/settings/widgets/change_name_screen.dart';
import 'package:music_is_life/presentation/settings/widgets/change_password_screen.dart';
import 'package:music_is_life/presentation/settings/widgets/record_visibility_screen.dart';
import 'package:music_is_life/presentation/settings/widgets/contact_sheet.dart';
import 'package:music_is_life/presentation/settings/widgets/delete_account_screen.dart';
import 'package:music_is_life/presentation/settings/widgets/legal_document_screen.dart';

/// 설정: 계정 · 개인정보 · 지원 · 정보 (알림은 기능을 만들 때까지 숨김)
///
/// 홈 오른쪽 위와 내 레코드 제목 줄의 설정(⚙) 버튼으로 연다.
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
                    _Section(children: [
                      _SettingsTile(
                        icon: Icons.badge_outlined,
                        label: '닉네임 변경',
                        onTap: () => _open(context, const ChangeNameScreen()),
                      ),
                      _SettingsTile(
                        icon: Icons.lock_outline_rounded,
                        label: '비밀번호 변경',
                        onTap: () =>
                            _open(context, const ChangePasswordScreen()),
                      ),
                    ]),
                    // 푸시 알림 설정은 기능을 만들 때까지 숨긴다. (스토어 출시 전 "준비 중" 자리 정리)
                    // const _SectionLabel('알림'),
                    // const _Section(children: [
                    //   _SettingsTile.soon(
                    //       icon: Icons.notifications_none_rounded,
                    //       label: '푸시 알림'),
                    // ]),
                    const _SectionLabel('개인정보'),
                    _Section(children: [
                      _SettingsTile(
                        icon: Icons.visibility_outlined,
                        label: '레코드 공개 범위',
                        onTap: () =>
                            _open(context, const RecordVisibilityScreen()),
                      ),
                      _SettingsTile(
                        icon: Icons.block_rounded,
                        label: '차단한 사용자',
                        onTap: () => _open(context, const BlockedUsersScreen()),
                      ),
                      // 마케팅 정보 수신 동의는 마케팅 메일·푸시를 보내게 되면 그때 넣는다.
                    ]),
                    const _SectionLabel('지원'),
                    _Section(children: [
                      _SettingsTile(
                        icon: Icons.mail_outline_rounded,
                        label: '문의하기',
                        onTap: () => showContactSheet(context),
                      ),
                      // 캐시 비우기는 기기에 따로 쌓는 캐시(이미지·곡 저장)가 없어 두지 않는다.
                    ]),
                    const _SectionLabel('정보'),
                    _Section(children: [
                      _SettingsTile(
                        icon: Icons.description_outlined,
                        label: '이용약관',
                        onTap: () => _open(
                            context,
                            const LegalDocumentScreen(
                                document: termsOfService)),
                      ),
                      _SettingsTile(
                        icon: Icons.privacy_tip_outlined,
                        label: '개인정보처리방침',
                        onTap: () => _open(context,
                            const LegalDocumentScreen(document: privacyPolicy)),
                      ),
                      _SettingsTile(
                        icon: Icons.code_rounded,
                        label: '오픈소스 라이선스',
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: 'Music is Life',
                        ),
                      ),
                      const _AppVersionTile(),
                    ]),
                    // 되돌리기 어려운 동작은 맨 아래에 따로 둔다.
                    SizedBox(height: AppSpacing.xl),
                    _Section(children: [
                      _SettingsTile(
                        icon: Icons.logout_rounded,
                        label: '로그아웃',
                        onTap: () => confirmLogout(context),
                      ),
                      _SettingsTile(
                        icon: Icons.person_remove_outlined,
                        label: '회원 탈퇴',
                        color: c.danger,
                        onTap: () =>
                            _open(context, const DeleteAccountScreen()),
                      ),
                    ]),
                    SizedBox(height: AppSpacing.xxl),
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

void _open(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20.w, 12.w, 20.w, 8.w),
        child: Text(
          text,
          style: context.textStyles.labelLarge?.copyWith(
            fontSize: 13.sp,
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
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Material(
        color: c.surface,
        borderRadius: AppRadius.borderL,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1.w, color: c.background),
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
    this.trailing,
    this.color,
  }) : comingSoon = false;

  /// 아직 기능이 없는 자리: 누르면 "준비 중" 안내만 띄운다.
  /// 지금은 쓰는 곳이 없다. (푸시 알림 자리를 숨김, 다시 열 때 쓴다)
  // ignore: unused_element
  const _SettingsTile.soon({required this.icon, required this.label})
      : onTap = null,
        trailing = null,
        color = null,
        comingSoon = true;

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool comingSoon;

  /// 오른쪽 끝에 보일 글자 (예: 앱 버전)
  final String? trailing;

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
      trailing: comingSoon || trailing != null
          ? Text(trailing ?? '준비 중',
              style: context.textStyles.labelMedium
                  ?.copyWith(color: c.textTertiary))
          : null,
      onTap: comingSoon ? () => showDoneSnackBar(context, '준비 중이에요') : onTap,
    );
  }
}

/// 앱 버전: pubspec의 버전과 빌드 번호를 오른쪽에 보여 준다. (예: 2.2.0 (5))
class _AppVersionTile extends StatelessWidget {
  const _AppVersionTile();

  @override
  Widget build(BuildContext context) => FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snap) {
          final info = snap.data;
          return _SettingsTile(
            icon: Icons.info_outline_rounded,
            label: '앱 버전',
            trailing:
                info == null ? '' : '${info.version} (${info.buildNumber})',
            onTap: null,
          );
        },
      );
}
