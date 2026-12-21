import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/name_repository.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/auth/widgets/auth_page.dart';
import 'package:music_is_life/presentation/auth/widgets/name_field.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/core/widgets/screen_top_bar.dart';
import 'package:music_is_life/presentation/messenger/controllers/messenger_controller.dart';

/// 설정 > 닉네임 변경: 새 이름을 입력하면 바로 중복을 확인하고, 30일에 한 번 바꿀 수 있다.
class ChangeNameScreen extends StatefulWidget {
  const ChangeNameScreen({super.key, DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  static const guide = [
    '한글·영문·숫자 2~15자로 정할 수 있어요',
    '바꾸면 내 이야기와 채팅에 보이는 닉네임도 함께 바뀌어요',
    '닉네임은 30일에 한 번 바꿀 수 있어요',
    '바꾼 뒤 예전 닉네임은 다른 사람이 쓸 수 있어요',
  ];

  @override
  State<ChangeNameScreen> createState() => _ChangeNameScreenState();
}

class _ChangeNameScreenState extends State<ChangeNameScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameKey = GlobalKey<NameFieldState>();
  var _autovalidate = AutovalidateMode.disabled;
  var _loading = false;
  String _newName = '';

  late final String _uid = Get.find<SessionController>().requireUser.uid;
  NameRepository get _names => Get.find<NameRepository>();
  late final Stream<UserProfile?> _profile =
      Get.find<ProfileRepository>().watchProfile(_uid);

  /// 다음에 바꿀 수 있는 날. 지금 바꿀 수 있으면 null.
  DateTime? _nextChange(UserProfile? me) {
    final changedAt = me?.nameChangedAt;
    if (changedAt == null) return null;
    final next = changedAt.add(NameRepository.changeInterval);
    return widget._now().isBefore(next) ? next : null;
  }

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    _formKey.currentState!.save();
    final name = _newName;

    setState(() => _loading = true);
    final result = await _names.changeName(uid: _uid, newName: name);
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Success():
        // 앞으로 쓰는 이야기·메시지에 새 이름이 들어가게 한다.
        if (Get.isRegistered<ContentsController>()) {
          Get.find<ContentsController>().userName = name;
        }
        if (Get.isRegistered<MessengerController>()) {
          Get.find<MessengerController>().userName = name;
        }
        showDoneSnackBar(context, '닉네임을 바꿨어요');
        Navigator.of(context).pop();
      case Failed(failure: AuthFailure(code: 'name-already-in-use')):
        _nameKey.currentState?.markTaken(name);
      case Failed(:final failure):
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
                  final me = snapshot.data;
                  final next = _nextChange(me);
                  final locked = next != null;
                  return ListView(
                    padding: EdgeInsets.only(bottom: AppSpacing.xxl),
                    children: [
                      const ScreenTopBar(title: '닉네임 변경'),
                      Padding(
                        padding: EdgeInsets.fromLTRB(20.w, 12.w, 20.w, 0),
                        child: Form(
                          key: _formKey,
                          autovalidateMode: _autovalidate,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('새 닉네임을\n정해 주세요',
                                  style: t.headlineMedium?.copyWith(
                                      fontSize: 26.sp, height: 1.32)),
                              SizedBox(height: AppSpacing.s),
                              Text('지금 닉네임: ${me?.userName ?? ''}',
                                  style: t.bodyMedium
                                      ?.copyWith(color: c.textSecondary)),
                              SizedBox(height: AppSpacing.xl),
                              const AuthFieldLabel('새 닉네임'),
                              NameField(
                                key: _nameKey,
                                enabled: !_loading && !locked,
                                check: _names.isAvailable,
                                validator: validateNameFormat,
                                currentName: me?.userName,
                                onSaved: (v) => _newName = v!.trim(),
                                onFieldSubmitted: (_) => _submit(),
                                textInputAction: TextInputAction.done,
                                helperText: locked
                                    ? '${next.month}월 ${next.day}일부터 다시 바꿀 수 있어요'
                                    : null,
                              ),
                              SizedBox(height: AppSpacing.l),
                              const _Guide(lines: ChangeNameScreen.guide),
                              SizedBox(height: AppSpacing.xl),
                              AuthSubmitButton(
                                label: '닉네임 바꾸기',
                                loading: _loading,
                                onPressed: () {
                                  if (!locked && me != null) _submit();
                                },
                              ),
                            ],
                          ),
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

class _Guide extends StatelessWidget {
  const _Guide({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration:
          BoxDecoration(color: c.surface, borderRadius: AppRadius.borderL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 3.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('·  ',
                      style: t.bodyMedium?.copyWith(color: c.textSecondary)),
                  Expanded(
                    child: Text(line,
                        style: t.bodyMedium
                            ?.copyWith(fontSize: 14.sp, height: 1.45)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
