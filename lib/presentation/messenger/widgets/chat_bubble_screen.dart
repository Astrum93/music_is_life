import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:music_is_life/presentation/core/utils/blocked_words.dart';
import 'package:music_is_life/domain/models/report.dart';
import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';
import 'package:music_is_life/presentation/safety/widgets/safety_sheets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/domain/models/chat.dart';
import 'package:music_is_life/presentation/messenger/controllers/messenger_controller.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

/// 2026-11-27 → "2026년 11월 27일 금요일" (intl 한국어 데이터를 초기화하지 않아서 직접 만든다)
String formatChatDate(DateTime d) =>
    '${d.year}년 ${d.month}월 ${d.day}일 ${_weekdays[d.weekday - 1]}요일';

/// 21:05 → "오후 9:05", 00:30 → "오전 12:30"
String formatChatTime(DateTime d) {
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${d.hour < 12 ? '오전' : '오후'} $hour:${d.minute.toString().padLeft(2, '0')}';
}

/// 채팅방: 머리말(방 이름 · 인원) · 날짜별 메시지 · 입력창
class ChatBubbleScreen extends StatefulWidget {
  const ChatBubbleScreen({required this.room, super.key});

  final ChatRoom room;

  @override
  State<ChatBubbleScreen> createState() => _ChatBubbleScreenState();
}

class _ChatBubbleScreenState extends State<ChatBubbleScreen> {
  final _input = TextEditingController();
  var _sending = false;

  MessengerController get _messenger => Get.find<MessengerController>();

  late final Worker _readWorker;

  @override
  void initState() {
    super.initState();
    // 방에 들어오면 읽음으로 표시하고, 보고 있는 동안 새 메시지가 와도(목록의 안 읽은 수가 늘면) 바로 다시 읽음 표시한다.
    _messenger.markRead(widget.room);
    _readWorker =
        ever(_messenger.rooms, (_) => _messenger.markRead(widget.room));
  }

  // 메시지 스트림을 build마다 새로 만들지 않도록 한 번만 만든다.
  late final Stream<List<ChatMessage>> _messages =
      _messenger.watchMessages(widget.room);

  SafetyController get _safety => Get.find<SafetyController>();

  /// ⋯ → 대화 신고. 1:1 대화면 상대 차단도 고를 수 있고, 차단하면 방을 나간다.
  Future<void> _openSafetyMenu(BuildContext context) async {
    final room = _messenger.liveRoom(widget.room);
    final others = [
      for (final u in room.memberUids)
        if (u != _messenger.uid) u
    ];
    final other = others.length == 1 ? others.single : null;
    final outcome = await showSafetyMenu(
      context,
      SafetyTarget(
        kind: ReportTarget.chat,
        id: room.id,
        ownerUid: other,
        ownerName: other == null ? null : room.memberNames[other] ?? '상대',
      ),
    );
    if (outcome == SafetyOutcome.blocked && context.mounted) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _send() async {
    final text = _input.text;
    if (text.trim().isEmpty || _sending) return;
    // 검사는 기기 안에서만 한다. 메시지 내용을 따로 보내거나 남기지 않는다.
    final blocked = blockedMessage('메시지에', text);
    if (blocked != null) {
      showErrorSnackBar(context, blocked);
      return;
    }
    setState(() => _sending = true);
    final result = await _messenger.send(widget.room, text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (result case Failed(:final failure)) {
      showErrorSnackBar(context, failure.message);
      return;
    }
    _input.clear();
  }

  @override
  void dispose() {
    _readWorker.dispose();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(
          builder: (context) => Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  _Header(
                      room: widget.room,
                      onMore: () => _openSafetyMenu(context)),
                  Expanded(
                    child: StreamBuilder<List<ChatMessage>>(
                      stream: _messages,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const _Notice(
                            icon: Icons.error_outline_rounded,
                            title: '메시지를 불러오지 못했어요',
                            body: '잠시 뒤 다시 열어 주세요',
                          );
                        }
                        final messages = snapshot.data;
                        if (messages == null) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (messages.isEmpty) {
                          return const _Notice(
                            icon: Icons.waving_hand_outlined,
                            title: '아직 나눈 대화가 없어요',
                            body: '첫 메시지를 보내 대화를 시작해 보세요',
                          );
                        }
                        // 단체 대화에서도 내가 차단한 사람의 메시지는 보이지 않는다.
                        return Obx(() => _MessageList(
                              messages: _safety.hideBlocked(
                                  messages, (m) => m.senderUid),
                              isMine: _messenger.isMine,
                            ));
                      },
                    ),
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _input,
                    builder: (context, value, _) => _Composer(
                      controller: _input,
                      canSend: value.text.trim().isNotEmpty && !_sending,
                      onSend: _send,
                    ),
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

class _Header extends StatelessWidget {
  const _Header({required this.room, required this.onMore});

  final ChatRoom room;

  /// ⋯ (신고·차단)
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Container(
      padding: EdgeInsets.fromLTRB(4.w, 4.w, 4.w, 8.w),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: '뒤로 가기',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.arrow_back_ios_new_rounded,
                size: 20.w, color: c.textPrimary),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.name.isEmpty ? '이름 없는 채팅방' : room.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleMedium?.copyWith(fontSize: 16.sp),
                ),
                Text(
                  '${room.memberUids.length}명 · ${room.memberDisplayNames.join(', ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelMedium?.copyWith(color: c.textTertiary),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: '더 보기',
            onPressed: onMore,
            icon: Icon(Icons.more_horiz_rounded, color: c.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// 최신 메시지가 아래에 오도록 뒤집어서 그린다. ([messages]는 최신순)
///
/// 같은 사람이 같은 날 이어서 보낸 메시지는 한 묶음으로 보고,
/// 이름과 앨범은 묶음의 첫 메시지에, 시각은 같은 분의 마지막 메시지에만 붙인다.
class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.isMine,
  });

  final List<ChatMessage> messages;
  final bool Function(ChatMessage) isMine;

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool _sameMinute(DateTime a, DateTime b) =>
      _sameDay(a, b) && a.hour == b.hour && a.minute == b.minute;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      reverse: true,
      padding: EdgeInsets.fromLTRB(16.w, 12.w, 16.w, 8.w),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        final older = index + 1 < messages.length ? messages[index + 1] : null;
        final newer = index > 0 ? messages[index - 1] : null;

        final newDay = older == null || !_sameDay(older.sentAt, message.sentAt);
        final startsGroup = newDay || older.senderUid != message.senderUid;
        final showTime = newer == null ||
            newer.senderUid != message.senderUid ||
            !_sameMinute(newer.sentAt, message.sentAt);

        return Column(
          key: ValueKey(message.id),
          children: [
            if (newDay) _DateDivider(message.sentAt),
            Padding(
              padding:
                  EdgeInsets.only(top: startsGroup && !newDay ? 14.w : 4.w),
              child: _MessageRow(
                message: message,
                mine: isMine(message),
                startsGroup: startsGroup,
                showTime: showTime,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DateDivider extends StatelessWidget {
  const _DateDivider(this.date);

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.m),
      child: Center(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.w),
          decoration: BoxDecoration(
              color: c.surfaceMuted, borderRadius: AppRadius.borderFull),
          child: Text(
            formatChatDate(date),
            style: context.textStyles.labelMedium
                ?.copyWith(color: c.textSecondary),
          ),
        ),
      ),
    );
  }
}

/// 메시지 한 줄. 상대 메시지는 왼쪽에 그 사람의 인생곡 앨범을 둔다. (개인 사진은 쓰지 않는다)
class _MessageRow extends StatelessWidget {
  const _MessageRow({
    required this.message,
    required this.mine,
    required this.startsGroup,
    required this.showTime,
  });

  static double get _avatar => 36.0.w;

  final ChatMessage message;
  final bool mine;
  final bool startsGroup;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final time = Text(
      formatChatTime(message.sentAt),
      style: t.labelSmall?.copyWith(
          fontSize: 10.sp, fontWeight: FontWeight.w400, color: c.textTertiary),
    );
    final bubble = Flexible(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.w),
        decoration: BoxDecoration(
          color: mine ? c.accent : c.surface,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(!mine && startsGroup ? 6 : AppRadius.l),
            topRight: Radius.circular(mine && startsGroup ? 6 : AppRadius.l),
            bottomLeft: Radius.circular(AppRadius.l),
            bottomRight: Radius.circular(AppRadius.l),
          ),
        ),
        child: SelectableText(
          message.text,
          style: t.bodyMedium?.copyWith(
            height: 1.45,
            color: mine ? Colors.white : c.textPrimary,
          ),
        ),
      ),
    );
    // 말풍선 폭은 줄 폭의 78%까지(아이폰 390 화면에서 화면 폭의 72%). 남는 쪽에 시각을 둔다.
    // 화면 폭이 아니라 실제 줄 폭으로 재야 옆 카메라 여백이 있는 기기(접은 아이폰 Duo 등)에서도 넘치지 않는다.
    return LayoutBuilder(builder: (context, box) {
      final maxBubble = box.maxWidth * 0.784;

      if (mine) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (showTime) ...[time, SizedBox(width: 6.w)],
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxBubble),
              child: Row(mainAxisSize: MainAxisSize.min, children: [bubble]),
            ),
          ],
        );
      }

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _avatar,
            child: startsGroup
                ? _SenderAlbum(
                    key: ValueKey(message.senderUid),
                    uid: message.senderUid,
                    size: _avatar)
                : null,
          ),
          SizedBox(width: AppSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (startsGroup)
                  Padding(
                    padding: EdgeInsets.only(bottom: 4.w),
                    child: _SenderName(
                      key: ValueKey(message.senderUid),
                      uid: message.senderUid,
                      name: message.senderName,
                      style: t.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600, color: c.textSecondary),
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxBubble - 44.w),
                      child: Row(
                          mainAxisSize: MainAxisSize.min, children: [bubble]),
                    ),
                    if (showTime) ...[SizedBox(width: 6.w), time],
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

/// 보낸 사람의 인생곡 앨범. 프로필 스트림은 위젯마다 한 번만 만든다.
class _SenderAlbum extends StatefulWidget {
  const _SenderAlbum({super.key, required this.uid, required this.size});

  final String uid;
  final double size;

  @override
  State<_SenderAlbum> createState() => _SenderAlbumState();
}

class _SenderAlbumState extends State<_SenderAlbum> {
  late final Stream<UserProfile?> _profile =
      Get.find<MessengerController>().watchSender(widget.uid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserProfile?>(
      stream: _profile,
      builder: (context, snapshot) => AlbumArt(
        image: networkImageOrNull(snapshot.data?.avatarTrack?.imageUrl),
        size: widget.size,
        radius: AppRadius.s,
      ),
    );
  }
}

/// 보낸 사람 이름 + 오른쪽 레코드 칭호 배지. 프로필 스트림은 위젯마다 한 번만 만든다.
class _SenderName extends StatefulWidget {
  const _SenderName({
    super.key,
    required this.uid,
    required this.name,
    required this.style,
  });

  final String uid;

  /// 메시지에 저장된 이름 (프로필을 불러오기 전에도 바로 보인다)
  final String name;
  final TextStyle? style;

  @override
  State<_SenderName> createState() => _SenderNameState();
}

class _SenderNameState extends State<_SenderName> {
  late final Stream<UserProfile?> _profile =
      Get.find<MessengerController>().watchSender(widget.uid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserProfile?>(
      stream: _profile,
      builder: (context, snapshot) => NameWithRecordBadge(
        // 이름을 바꿨을 수 있으니 프로필 이름을 먼저 쓴다.
        name: (snapshot.data?.userName ?? '').isNotEmpty
            ? snapshot.data!.userName
            : widget.name,
        title: snapshot.data.recordTitle(DateTime.now()),
        style: widget.style,
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.canSend,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool canSend;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(12.w, 8.w, 12.w, 10.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) {
                if (canSend) onSend();
              },
              style: context.textStyles.bodyMedium?.copyWith(height: 1.4),
              decoration: InputDecoration(
                hintText: '메시지 보내기',
                hintStyle: context.textStyles.bodyMedium
                    ?.copyWith(color: c.textTertiary),
                filled: true,
                fillColor: c.surface,
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 18.w, vertical: 12.w),
                border: OutlineInputBorder(
                    borderRadius: AppRadius.borderXxl,
                    borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.borderXxl,
                    borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.borderXxl,
                    borderSide: BorderSide(color: c.accent, width: 1.5)),
              ),
            ),
          ),
          SizedBox(width: AppSpacing.s),
          IconButton.filled(
            tooltip: '보내기',
            onPressed: canSend ? onSend : null,
            style: IconButton.styleFrom(
              backgroundColor: c.accent,
              foregroundColor: Colors.white,
              disabledBackgroundColor: c.surfaceMuted,
              disabledForegroundColor: c.textTertiary,
              fixedSize: Size(46.w, 46.w),
            ),
            icon: const Icon(Icons.arrow_upward_rounded),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 34.w, color: context.colors.textTertiary),
            SizedBox(height: AppSpacing.s),
            Text(title, style: context.textStyles.titleMedium),
            SizedBox(height: 2.w),
            Text(body,
                textAlign: TextAlign.center,
                style: context.textStyles.bodySmall),
          ],
        ),
      ),
    );
  }
}
