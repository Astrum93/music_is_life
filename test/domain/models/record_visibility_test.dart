import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

void main() {
  UserProfile owner(RecordVisibility v) =>
      UserProfile(uid: 'owner', userName: '새벽산책', recordVisibility: v);

  bool sees(RecordVisibility v, String viewer,
          {bool following = false, bool followedBack = false}) =>
      owner(v).recordVisibleTo(viewer,
          following: following, followedBack: followedBack);

  test('전체 공개는 누구나, 팔로워만은 팔로워만, 나만 보기는 본인만 본다', () {
    expect(sees(RecordVisibility.everyone, 'x'), isTrue);
    expect(sees(RecordVisibility.followers, 'x'), isFalse);
    expect(sees(RecordVisibility.followers, 'x', following: true), isTrue);
    expect(
        sees(RecordVisibility.onlyMe, 'x', following: true, followedBack: true),
        isFalse);
    expect(sees(RecordVisibility.onlyMe, 'owner'), isTrue);
  });

  test('친구만은 서로 팔로우해야 본다', () {
    expect(sees(RecordVisibility.friends, 'x', following: true), isFalse);
    expect(sees(RecordVisibility.friends, 'x', followedBack: true), isFalse);
    expect(
        sees(RecordVisibility.friends, 'x',
            following: true, followedBack: true),
        isTrue);
    expect(sees(RecordVisibility.friends, 'owner'), isTrue);
  });

  test('저장된 값이 없거나 모르는 값이면 전체 공개', () {
    expect(RecordVisibility.fromCode(null), RecordVisibility.everyone);
    expect(RecordVisibility.fromCode('unknown'), RecordVisibility.everyone);
    expect(RecordVisibility.fromCode('friends'), RecordVisibility.friends);
    expect(RecordVisibility.fromCode('onlyMe'), RecordVisibility.onlyMe);
    expect(const UserProfile(uid: 'a', userName: 'b').recordVisibility,
        RecordVisibility.everyone);
  });
}
