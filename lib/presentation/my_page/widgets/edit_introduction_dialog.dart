import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';

/// 소개 수정 창
///
/// 예전에는 입력창이 비어 있는 채로 열려서, 그냥 Save를 누르면 소개가 지워졌다.
/// 지금은 현재 소개를 채운 채로 연다.
class EditIntroductionDialog extends StatefulWidget {
  const EditIntroductionDialog({super.key});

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

  static Future<void> show(BuildContext context) => showDialog(
        context: context,
        builder: (_) => Theme(
          data: AppTheme.light,
          child: const EditIntroductionDialog(),
        ),
      );

  @override
  State<EditIntroductionDialog> createState() => _EditIntroductionDialogState();
}

class _EditIntroductionDialogState extends State<EditIntroductionDialog> {
  ProfileController get _controller => Get.find<ProfileController>();

  late final _textController = TextEditingController(
    text: _controller.profile.value?.introduction ?? '',
  );

  /// 카드에 그렸을 때 3줄을 넘는지 (입력할 때마다 다시 잰다)
  var _tooLong = false;

  void _measure() {
    final tooLong =
        EditIntroductionDialog.cardLineCount(context, _textController.text) >
            EditIntroductionDialog.maxLines;
    if (tooLong != _tooLong) setState(() => _tooLong = tooLong);
  }

  @override
  void initState() {
    super.initState();
    _textController.addListener(_measure);
    // 예전에 길게 저장된 소개면 열자마자 안내한다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measure();
    });
  }

  @override
  void dispose() {
    _textController.removeListener(_measure);
    _textController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final result =
        await _controller.updateIntroduction(_textController.text.trim());
    if (!mounted) return;
    switch (result) {
      case Success():
        Navigator.of(context).pop();
      case Failed(:final failure):
        showErrorSnackBar(context, failure.message);
    }
  }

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
            Text('소개 수정', style: t.headlineSmall?.copyWith(fontSize: 20)),
            const SizedBox(height: AppSpacing.l),
            TextField(
              controller: _textController,
              autofocus: true,
              minLines: EditIntroductionDialog.maxLines,
              maxLines: EditIntroductionDialog.maxLines,
              keyboardType: TextInputType.multiline,
              style: t.bodyMedium,
              decoration: InputDecoration(
                hintText: '어떤 노래로 위로받는 사람인지 적어 보세요.',
                fillColor: c.background,
                errorText: _tooLong ? '내 소개 입력 가능 글자 수를 초과했어요' : null,
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            Obx(() {
              final saving = _controller.isSaving.value;
              return Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed:
                          saving ? null : () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        backgroundColor: c.background,
                        foregroundColor: c.textPrimary,
                      ),
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: FilledButton(
                      onPressed: saving || _tooLong ? null : _save,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        // 저장 중에는 그대로, 3줄을 넘어 저장할 수 없을 때는 흐리게
                        disabledBackgroundColor: saving
                            ? c.textPrimary
                            : c.textPrimary.withValues(alpha: 0.25),
                        disabledForegroundColor: c.surface,
                      ),
                      child: saving
                          ? SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: c.surface),
                            )
                          : const Text('저장'),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}
