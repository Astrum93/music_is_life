import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/settings/legal/legal_documents.dart';
import 'package:url_launcher/url_launcher.dart';

/// 카카오톡 채널 "Music is Life"(검색용 ID musicislife)의 1:1 대화 주소
const kakaoChannelChatUrl = 'https://pf.kakao.com/_yHmxmX/chat';

/// 링크를 여는 함수. 테스트에서 바꿔 끼운다.
typedef UrlOpener = Future<bool> Function(Uri uri);

Future<bool> _openExternally(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}

/// 설정 > 문의하기: 카카오톡 채널 · 메일 · 앱 정보
Future<void> showContactSheet(BuildContext context, {UrlOpener? open}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Theme(
        data: AppTheme.light,
        child: ContactSheet(open: open ?? _openExternally),
      ),
    );

/// 문의할 때 함께 받을 앱 정보: "Music is Life 2.2.0 (5) · iOS 18.2"
///
/// 계정 정보(닉네임·uid)는 넣지 않는다. 필요하면 사용자가 직접 밝힌다.
String appInfoLine(PackageInfo info, {required String os}) =>
    'Music is Life ${info.version} (${info.buildNumber}) · $os';

/// 운영체제 이름과 버전: "iOS 18.2", "Android 15"
Future<String> osName() async {
  final name = switch (Platform.operatingSystem) {
    'ios' => 'iOS',
    'android' => 'Android',
    'macos' => 'macOS',
    final other => other,
  };
  final version =
      Platform.isAndroid ? await _androidRelease() : _versionNumber();
  return version == null ? name : '$name $version';
}

// iOS는 "Version 18.2 (Build 22C152)"처럼 오므로 숫자만 꺼낸다.
String? _versionNumber() =>
    RegExp(r'\d+(\.\d+)*').firstMatch(Platform.operatingSystemVersion)?[0];

/// 안드로이드는 Platform.operatingSystemVersion이 OS 버전이 아니라
/// 커널·빌드 번호를 돌려줘서, 시스템 속성에서 "15" 같은 버전을 읽는다.
Future<String?> _androidRelease() async {
  try {
    final result = await Process.run('getprop', ['ro.build.version.release']);
    final version = (result.stdout as String).trim();
    return version.isEmpty ? null : version;
  } catch (_) {
    return null;
  }
}

class ContactSheet extends StatefulWidget {
  const ContactSheet({super.key, required this.open, this.os});

  final UrlOpener open;

  /// 운영체제 이름 (테스트용, 없으면 기기에서 읽는다)
  final String? os;

  @override
  State<ContactSheet> createState() => _ContactSheetState();
}

class _ContactSheetState extends State<ContactSheet> {
  final _info = PackageInfo.fromPlatform();

  Future<String> get _appInfo async =>
      appInfoLine(await _info, os: widget.os ?? await osName());

  Future<void> _copyAppInfo() async {
    await Clipboard.setData(ClipboardData(text: await _appInfo));
    if (mounted) showDoneSnackBar(context, '앱 정보를 복사했어요');
  }

  /// 앱 정보를 복사해 두고 카카오톡 채널 대화를 연다. (대화창에는 글을 미리 넣을 수 없다)
  Future<void> _openKakao() async {
    await Clipboard.setData(ClipboardData(text: await _appInfo));
    final opened = await widget.open(Uri.parse(kakaoChannelChatUrl));
    if (!mounted) return;
    if (opened) {
      showDoneSnackBar(context, '앱 정보를 복사했어요\n카카오톡 대화창에 붙여 넣어 주세요');
      Navigator.of(context).pop();
    } else {
      showErrorSnackBar(context, '카카오톡을 열지 못했어요\n메일로 문의해 주세요');
    }
  }

  /// 제목과 앱 정보를 채운 메일을 연다. 메일 앱이 없으면 주소를 복사한다.
  Future<void> _openMail() async {
    final info = await _appInfo;
    final uri = Uri(
      scheme: 'mailto',
      path: legalContactEmail,
      // mailto는 + 대신 %20으로 띄어 써야 메일 앱에서 그대로 보인다.
      query: _encodeQuery({
        'subject': '[Music is Life 문의] ',
        'body': '\n\n\n---\n$info',
      }),
    );
    final opened = await widget.open(uri);
    if (!mounted) return;
    if (opened) {
      Navigator.of(context).pop();
      return;
    }
    await Clipboard.setData(const ClipboardData(text: legalContactEmail));
    if (mounted) {
      showDoneSnackBar(context, '메일 앱이 없어 주소를 복사했어요\n$legalContactEmail');
    }
  }

  static String _encodeQuery(Map<String, String> params) => params.entries
      .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
      .join('&');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Container(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.w)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 10.w, 20.w, 16.w),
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
              SizedBox(height: 16.w),
              Text('무엇이든 편하게 물어보세요',
                  style: t.headlineSmall?.copyWith(fontSize: 20.sp)),
              SizedBox(height: 4.w),
              Text('오류, 기능 제안, 계정 문제 모두 괜찮아요',
                  style: t.bodySmall?.copyWith(color: c.textSecondary)),
              SizedBox(height: 16.w),
              _ContactOption(
                badgeColor: const Color(0xFFFEE500),
                icon: Icons.chat_bubble_rounded,
                iconColor: const Color(0xFF191919),
                title: '카카오톡으로 문의하기',
                caption: 'Music is Life 채널과 1:1 대화',
                onTap: _openKakao,
              ),
              SizedBox(height: 10.w),
              _ContactOption(
                badgeColor: c.textPrimary,
                icon: Icons.mail_outline_rounded,
                iconColor: c.surface,
                title: '메일로 문의하기',
                caption: legalContactEmail,
                onTap: _openMail,
              ),
              SizedBox(height: 16.w),
              Container(
                padding: EdgeInsets.fromLTRB(14.w, 12.w, 6.w, 12.w),
                decoration: BoxDecoration(
                  border: Border.all(color: c.border),
                  borderRadius: AppRadius.borderL,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('앱 정보',
                              style: t.labelLarge?.copyWith(
                                  fontSize: 13.sp, color: c.textSecondary)),
                          SizedBox(height: 2.w),
                          FutureBuilder<String>(
                            future: _appInfo,
                            builder: (context, snap) => Text(snap.data ?? '',
                                style: t.bodyMedium?.copyWith(fontSize: 14.sp)),
                          ),
                          SizedBox(height: 2.w),
                          Text('문의할 때 함께 보내 주시면 더 빨리 도와드릴 수 있어요',
                              style: t.bodySmall?.copyWith(
                                  color: c.textTertiary, fontSize: 12.sp)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: '앱 정보 복사',
                      onPressed: _copyAppInfo,
                      icon: Icon(Icons.copy_rounded,
                          size: 20.w, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactOption extends StatelessWidget {
  const _ContactOption({
    required this.badgeColor,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.caption,
    required this.onTap,
  });

  final Color badgeColor;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Material(
      color: c.surface,
      borderRadius: AppRadius.borderL,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.borderL,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14.w, 14.w, 12.w, 14.w),
          child: Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                    color: badgeColor, borderRadius: AppRadius.borderM),
                child: Icon(icon, color: iconColor, size: 24.w),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: t.titleMedium?.copyWith(fontSize: 16.sp)),
                    SizedBox(height: 2.w),
                    Text(caption,
                        style: t.bodySmall?.copyWith(color: c.textSecondary)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}
