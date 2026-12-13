import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/screen_top_bar.dart';
import 'package:music_is_life/presentation/settings/legal/legal_documents.dart';

/// 이용약관 · 개인정보처리방침을 읽는 화면
class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({super.key, required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(builder: (context) {
          final c = context.colors;
          final t = context.textStyles;
          final body = t.bodyMedium
              ?.copyWith(fontSize: 14, height: 1.6, color: c.textPrimary);
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  ScreenTopBar(title: document.title),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                      children: [
                        Text('시행일 $legalEffectiveDate',
                            style:
                                t.labelMedium?.copyWith(color: c.textTertiary)),
                        for (final section in document.sections) ...[
                          const SizedBox(height: AppSpacing.l),
                          if (section.heading.isNotEmpty) ...[
                            Text(section.heading,
                                style: t.titleMedium?.copyWith(fontSize: 15)),
                            const SizedBox(height: AppSpacing.s),
                          ],
                          for (final p in section.paragraphs)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(p, style: body),
                            ),
                          for (final b in section.bullets)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('·  ', style: body),
                                  Expanded(child: Text(b, style: body)),
                                ],
                              ),
                            ),
                        ],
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
