import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:music_is_life/common/word_filter.dart';

/// 앱에 들어 있는 금칙어 목록. 앱을 시작할 때 [loadBlockedWords]로 한 번 읽는다.
WordFilter? blockedWords;

Future<void> loadBlockedWords() async {
  final json =
      await rootBundle.loadString('assets/moderation/blocked_words.json');
  blockedWords = WordFilter.fromJson(jsonDecode(json) as Map<String, dynamic>);
}

/// [text]에 금칙어가 있으면 보여 줄 안내, 없으면 null.
///
/// 어디를 고쳐야 하는지 알 수 있게 칸 이름([where], 조사까지)과 걸린 표현을 함께 알려 준다.
String? blockedMessage(String where, String text) {
  final found = blockedWords?.find(text);
  if (found == null) return null;
  return '$where 쓸 수 없는 표현이 있어요\n고칠 표현: ${found.word}';
}

/// 쓸 수 없는 닉네임인지 (금칙어, 운영자 사칭)
bool isBlockedName(String name) => blockedWords?.findInNickname(name) != null;
