import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/report.dart';
import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';

/// 신고·차단할 대상
class SafetyTarget {
  const SafetyTarget({
    required this.kind,
    required this.id,
    this.ownerUid,
    this.ownerName,
  });

  /// 이야기 · 사용자 · 대화
  final ReportTarget kind;

  /// 이야기 ID, 사용자 uid, 채팅방 ID
  final String id;

  /// 차단할 수 있는 한 사람 (단체 대화처럼 없으면 차단 메뉴를 빼고 신고만 보여 준다)
  final String? ownerUid;
  final String? ownerName;

  bool get canBlock => ownerUid != null && ownerName != null;
}

/// 신고·차단 결과
enum SafetyOutcome { reported, blocked }

SafetyController get _safety => Get.find<SafetyController>();

/// ⋯ 메뉴: [대상 신고하기] · [○○님 차단하기]
///
/// 차단까지 했으면 [SafetyOutcome.blocked]를 돌려준다. 부르는 쪽은 차단한 사람의 화면을 닫는다.
Future<SafetyOutcome?> showSafetyMenu(
    BuildContext context, SafetyTarget target) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => Theme(
      data: AppTheme.light,
      child: Builder(builder: (context) {
        return _SheetFrame(children: [
          _MenuAction(
            icon: Icons.flag_outlined,
            label: '${target.kind.label} 신고하기',
            caption:
                '운영 원칙에 어긋나는 ${target.kind.label}${_eulReul(target.kind.label)} 알려 주세요',
            onTap: () => Navigator.of(context).pop('report'),
          ),
          if (target.canBlock)
            _MenuAction(
              icon: Icons.block_rounded,
              label: '${target.ownerName}님 차단하기',
              caption: '이 사람의 이야기와 채팅이 내게 보이지 않아요',
              danger: true,
              onTap: () => Navigator.of(context).pop('block'),
            ),
        ]);
      }),
    ),
  );
  if (!context.mounted) return null;
  switch (choice) {
    case 'report':
      return showReportSheet(context, target);
    case 'block':
      final blocked = await confirmBlock(context,
          uid: target.ownerUid!, name: target.ownerName!);
      return blocked ? SafetyOutcome.blocked : null;
  }
  return null;
}

String _eulReul(String word) {
  final last = word.codeUnitAt(word.length - 1);
  final hasFinal =
      last >= 0xAC00 && last <= 0xD7A3 && (last - 0xAC00) % 28 != 0;
  return hasFinal ? '을' : '를';
}

/// 신고 사유를 고르는 시트. 신고하면서 함께 차단했으면 [SafetyOutcome.blocked].
Future<SafetyOutcome?> showReportSheet(
        BuildContext context, SafetyTarget target) =>
    showModalBottomSheet<SafetyOutcome>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Theme(
        data: AppTheme.light,
        child: ReportSheet(target: target),
      ),
    );

/// 차단할지 묻고, [차단하기]를 누르면 차단한다. 차단했으면 true.
Future<bool> confirmBlock(BuildContext context,
    {required String uid, required String name}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => Theme(data: AppTheme.light, child: BlockDialog(name: name)),
  );
  if (ok != true || !context.mounted) return false;
  final result = await _safety.block(uid);
  if (!context.mounted) return result is Success;
  switch (result) {
    case Success():
      showDoneSnackBar(context, '$name님을 차단했어요');
      return true;
    case Failed(:final failure):
      showErrorSnackBar(context, failure.message);
      return false;
  }
}

/// 아래에서 올라오는 시트의 틀: 손잡이 · [children]
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.w)),
      ),
      child: SafeArea(
        top: false,
        // 화면이 아주 짧으면(Z Flip 바깥 화면 등) 내용을 스크롤해서 본다.
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 10.w, 20.w,
                16.w + MediaQuery.viewInsetsOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36.w,
                    height: 4.w,
                    decoration: BoxDecoration(
                        color: c.surfaceMuted,
                        borderRadius: AppRadius.borderFull),
                  ),
                ),
                SizedBox(height: 14.w),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuAction extends StatelessWidget {
  const _MenuAction({
    required this.icon,
    required this.label,
    required this.caption,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String caption;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final color = danger ? c.danger : c.textPrimary;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.borderL,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12.w, horizontal: 4.w),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22.w),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: t.titleMedium
                          ?.copyWith(fontSize: 16.sp, color: color)),
                  SizedBox(height: 2.w),
                  Text(caption,
                      style: t.bodySmall?.copyWith(color: c.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 신고 사유 · (기타면 내용) · [○○님도 함께 차단하기] · [신고하기]
class ReportSheet extends StatefulWidget {
  const ReportSheet({super.key, required this.target});

  final SafetyTarget target;

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  final _detail = TextEditingController();
  ReportReason? _reason;
  // 신고와 차단은 따로 고르게, 처음에는 꺼 둔다.
  var _alsoBlock = false;
  var _sending = false;

  bool get _canSubmit =>
      _reason != null &&
      (_reason != ReportReason.other || _detail.text.trim().isNotEmpty) &&
      !_sending;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    final target = widget.target;
    final result = await _safety.report(Report(
      target: target.kind,
      targetId: target.id,
      targetUid: target.ownerUid,
      reason: _reason!,
      detail: _reason == ReportReason.other ? _detail.text : '',
    ));
    if (!mounted) return;
    if (result case Failed(:final failure)) {
      setState(() => _sending = false);
      showErrorSnackBar(context, failure.message);
      return;
    }
    var outcome = SafetyOutcome.reported;
    if (_alsoBlock && target.canBlock) {
      final blocked = await _safety.block(target.ownerUid!);
      if (blocked is Success) outcome = SafetyOutcome.blocked;
    }
    if (!mounted) return;
    showDoneSnackBar(
        context,
        outcome == SafetyOutcome.blocked
            ? '신고하고 ${target.ownerName}님을 차단했어요'
            : '신고했어요\n운영자가 확인할게요');
    Navigator.of(context).pop(outcome);
  }

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final target = widget.target;
    return _SheetFrame(children: [
      Text('왜 신고하시나요?', style: t.headlineSmall?.copyWith(fontSize: 20.sp)),
      SizedBox(height: 4.w),
      Text('운영자가 확인하고, 누가 신고했는지는 상대에게 알리지 않아요',
          style: t.bodySmall?.copyWith(color: c.textSecondary, height: 1.5)),
      SizedBox(height: 8.w),
      for (final reason in ReportReason.values)
        InkWell(
          onTap: _sending ? null : () => setState(() => _reason = reason),
          borderRadius: AppRadius.borderS,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 10.w, horizontal: 4.w),
            child: Row(children: [
              Icon(
                _reason == reason
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22.w,
                color: _reason == reason ? c.textPrimary : c.textTertiary,
              ),
              SizedBox(width: 12.w),
              Text(reason.label, style: t.bodyLarge?.copyWith(fontSize: 15.sp)),
            ]),
          ),
        ),
      if (_reason == ReportReason.other) ...[
        SizedBox(height: 4.w),
        TextField(
          controller: _detail,
          enabled: !_sending,
          maxLines: 3,
          minLines: 2,
          maxLength: Report.maxDetailLength,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: '어떤 점이 문제인지 짧게 적어 주세요'),
        ),
      ],
      if (target.canBlock)
        InkWell(
          onTap:
              _sending ? null : () => setState(() => _alsoBlock = !_alsoBlock),
          borderRadius: AppRadius.borderS,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 6.w),
            child: Row(children: [
              Checkbox(
                value: _alsoBlock,
                onChanged: _sending
                    ? null
                    : (v) => setState(() => _alsoBlock = v ?? false),
                activeColor: c.textPrimary,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
              SizedBox(width: 4.w),
              Text('${target.ownerName}님도 함께 차단하기', style: t.bodyMedium),
            ]),
          ),
        ),
      SizedBox(height: 12.w),
      FilledButton(
        onPressed: _canSubmit ? _submit : null,
        style: FilledButton.styleFrom(minimumSize: Size.fromHeight(54.w)),
        child: _sending
            ? SizedBox.square(
                dimension: 20.w,
                child: CircularProgressIndicator(
                    strokeWidth: 2.2.w, color: c.surface),
              )
            : const Text('신고하기'),
      ),
    ]);
  }
}

/// 차단 확인: 무엇이 바뀌는지 보여 주고 [취소] · [차단하기]
class BlockDialog extends StatelessWidget {
  const BlockDialog({super.key, required this.name});

  final String name;

  static const lines = [
    '이 사람의 이야기·레코드·채팅이 내게 보이지 않아요',
    '팔로우하고 있었다면 팔로우가 끊어져요',
    '상대에게 차단했다고 알리지 않아요',
    '설정 > 차단한 사용자에서 언제든 풀 수 있어요',
  ];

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
        padding: EdgeInsets.fromLTRB(22.w, 24.w, 22.w, 20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('$name님을 차단할까요?',
                style: t.headlineSmall?.copyWith(fontSize: 20.sp)),
            SizedBox(height: 12.w),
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
            SizedBox(height: 18.w),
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
                    child: const Text('취소'),
                  ),
                ),
                SizedBox(width: AppSpacing.s),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      minimumSize: Size.fromHeight(50.w),
                      backgroundColor: c.danger,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('차단하기'),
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
