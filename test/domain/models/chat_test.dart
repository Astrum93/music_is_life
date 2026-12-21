import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/domain/models/chat.dart';

ChatRoom _room(List<String> names) => ChatRoom(
      id: 'r',
      name: '방',
      memberUids: [for (var i = 0; i < names.length; i++) 'u$i'],
      memberNames: {for (var i = 0; i < names.length; i++) 'u$i': names[i]},
    );

void main() {
  group('채팅방 멤버 이름 요약', () {
    test('두 명까지는 이름을 모두 쓴다', () {
      expect(_room(['여름바다']).memberSummary, '여름바다');
      expect(_room(['여름바다', '모래알']).memberSummary, '여름바다, 모래알');
    });

    test('세 명부터는 앞의 두 명과 "외 N명"으로 줄인다', () {
      expect(_room(['여름바다', '모래알', '밤네온']).memberSummary, '여름바다, 모래알 외 1명');
      expect(_room(['a', 'b', 'c', 'd', 'e']).memberSummary, 'a, b 외 3명');
    });
  });

  test('peerOf: 1:1 대화면 상대, 여럿이면 null', () {
    const pair = ChatRoom(id: 'r1', name: '', memberUids: ['me', 'bob']);
    const group =
        ChatRoom(id: 'r2', name: '', memberUids: ['me', 'bob', 'eve']);
    expect(pair.peerOf('me'), 'bob');
    expect(group.peerOf('me'), isNull);
  });
}
