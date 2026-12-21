import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/auth/widgets/auth_page.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/core/widgets/screen_top_bar.dart';
import 'package:music_is_life/routing/app_routes.dart';

/// 회원 탈퇴: 지워지는 것과 남는 것을 보여 주고, 확인 체크와 비밀번호를 받은 뒤 탈퇴한다.
///
/// 설정 맨 아래 [회원 탈퇴]에서 연다. 탈퇴가 끝나면 웰컴 화면으로 보낸다.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  /// 탈퇴하면 지워지는 것
  static const deleted = [
    '내가 쓴 이야기와 레코드 (칭호 · 스펙트럼 · 디스코그래피)',
    '인생곡 · 소개 · 나의 취향 · 프로필 사진',
    '음악 컬렉션에 담아 둔 곡',
    '메일 · 전화번호 · 닉네임',
    '팔로우 관계와 내가 남긴 울림',
    '차단 목록과 내가 남긴 신고',
  ];

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _password = TextEditingController();
  var _confirmed = false;
  var _obscure = true;
  var _loading = false;

  bool get _canSubmit => _confirmed && _password.text.isNotEmpty && !_loading;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final result = await Get.find<SessionController>()
        .deleteAccount(password: _password.text);
    if (!mounted) return;
    switch (result) {
      case Success():
        // 스낵바는 앱 전체에 하나라서, 화면을 모두 닫은 뒤에도 웰컴 위에 보인다.
        showDoneSnackBar(context, '탈퇴가 끝났어요\n그동안 함께해 주셔서 고마워요');
        Get.offAllNamed(Routes.welcome);
      case Failed(:final failure):
        setState(() => _loading = false);
        showErrorSnackBar(context, failure.message);
    }
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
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
              child: ListView(
                padding: EdgeInsets.only(bottom: AppSpacing.xxl),
                children: [
                  const ScreenTopBar(title: '회원 탈퇴'),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 12.w, 20.w, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('정말 떠나시나요?',
                            style: t.headlineMedium?.copyWith(fontSize: 26.sp)),
                        SizedBox(height: AppSpacing.s),
                        Text(
                          '탈퇴하면 아래 기록이 바로 지워지고 되돌릴 수 없어요\n'
                          '같은 메일로 다시 가입하면 새 계정으로 시작해요',
                          style: t.bodyMedium
                              ?.copyWith(color: c.textSecondary, height: 1.5),
                        ),
                        SizedBox(height: AppSpacing.xl),
                        _InfoCard(
                          title: '지워지는 것',
                          icon: Icons.delete_outline_rounded,
                          color: c.danger,
                          lines: DeleteAccountScreen.deleted,
                        ),
                        SizedBox(height: AppSpacing.m),
                        _InfoCard(
                          title: '남는 것',
                          icon: Icons.chat_bubble_outline_rounded,
                          color: c.textSecondary,
                          lines: const [
                            '채팅방에 보낸 메시지는 대화 상대의 기록이라 남아요',
                          ],
                        ),
                        SizedBox(height: AppSpacing.l),
                        // CheckboxListTile은 체크박스와 글자 사이가 넓어서, 붙여서 직접 그린다.
                        // 글자를 눌러도 체크된다.
                        InkWell(
                          onTap: _loading
                              ? null
                              : () => setState(() => _confirmed = !_confirmed),
                          borderRadius: AppRadius.borderL,
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 6.w),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: _confirmed,
                                  onChanged: _loading
                                      ? null
                                      : (v) => setState(
                                          () => _confirmed = v ?? false),
                                  activeColor: c.danger,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  visualDensity: VisualDensity.compact,
                                ),
                                SizedBox(width: 4.w),
                                Text('위 내용을 확인했어요',
                                    style: t.titleMedium
                                        ?.copyWith(fontSize: 15.sp)),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: AppSpacing.m),
                        const AuthFieldLabel('비밀번호 확인'),
                        TextField(
                          controller: _password,
                          enabled: !_loading,
                          obscureText: _obscure,
                          autofillHints: const [AutofillHints.password],
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            hintText: '본인 확인을 위해 비밀번호를 입력해 주세요',
                            suffixIcon: PasswordVisibilityButton(
                              obscured: _obscure,
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                          ),
                        ),
                        SizedBox(height: AppSpacing.xl),
                        FilledButton(
                          onPressed: _canSubmit ? _submit : null,
                          style: FilledButton.styleFrom(
                            minimumSize: Size.fromHeight(54.w),
                            backgroundColor: c.danger,
                            foregroundColor: Colors.white,
                          ),
                          child: _loading
                              ? SizedBox.square(
                                  dimension: 20.w,
                                  child: const CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('탈퇴하기'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// 제목과 점 목록이 있는 흰 카드
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.lines,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 14.w, 16.w, 14.w),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.borderL,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 18.w, color: color),
            SizedBox(width: 6.w),
            Text(title,
                style: t.labelLarge?.copyWith(color: color, fontSize: 14.sp)),
          ]),
          SizedBox(height: AppSpacing.s),
          for (final line in lines)
            Padding(
              padding: EdgeInsets.only(top: 4.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('·  ',
                      style: t.bodyMedium?.copyWith(color: c.textSecondary)),
                  Expanded(
                    child: Text(line,
                        style: t.bodyMedium?.copyWith(
                            fontSize: 14.sp,
                            color: c.textPrimary,
                            height: 1.45)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
