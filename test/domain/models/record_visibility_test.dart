import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

void main() {
  UserProfile owner(RecordVisibility v) =>
      UserProfile(uid: 'owner', userName: '새벽산책', recordVisibility: v);

  test('전체 공개는 누구나, 팔로워만은 팔로워만, 나만 보기는 본인만 본다', () {
    expect(
        owner(RecordVisibility.everyone).recordVisibleTo('x', following: false),
        isTrue);
    expect(
        owner(RecordVisibility.followers)
            .recordVisibleTo('x', following: false),
        isFalse);
    expect(
        owner(RecordVisibility.followers).recordVisibleTo('x', following: true),
        isTrue);
    expect(owner(RecordVisibility.onlyMe).recordVisibleTo('x', following: true),
        isFalse);
    expect(
        owner(RecordVisibility.onlyMe)
            .recordVisibleTo('owner', following: false),
        isTrue);
  });

  test('저장된 값이 없거나 모르는 값이면 전체 공개', () {
    expect(RecordVisibility.fromCode(null), RecordVisibility.everyone);
    expect(RecordVisibility.fromCode('friends'), RecordVisibility.everyone);
    expect(RecordVisibility.fromCode('onlyMe'), RecordVisibility.onlyMe);
    expect(const UserProfile(uid: 'a', userName: 'b').recordVisibility,
        RecordVisibility.everyone);
  });
}
