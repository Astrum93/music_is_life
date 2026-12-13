import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/data/models/user_profile_mapper.dart';
import 'package:music_is_life/data/repositories/firebase_profile_repository.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

void main() {
  const uid = 'u1';

  group('userProfileFromFirestore', () {
    test('대표곡 필드가 없는 문서도 에러 없이 track=null로 읽는다', () {
      final profile = userProfileFromFirestore(uid, {
        'userName': 'test',
        'userProfileImage': 'https://img/p.png',
        'userProfileBgImage': 'https://img/bg.png',
        'userProfileInfo': '',
      });

      expect(profile.userName, 'test');
      expect(profile.track, isNull);
    });

    test('대표곡 필드가 있으면 ProfileTrack으로 읽는다', () {
      final profile = userProfileFromFirestore(uid, {
        'userName': 'NA',
        'userProfileTrackId': 't1',
        'userProfileTrackName': 'Love wins all',
        'userProfileTrackArtistsName': 'IU',
        'userProfileTrackImage': 'https://img/t.png',
      });

      expect(
        profile.track,
        const ProfileTrack(
          id: 't1',
          name: 'Love wins all',
          artistsName: 'IU',
          imageUrl: 'https://img/t.png',
        ),
      );
    });
  });

  group('profileTasteFromFirestore', () {
    test('취향 필드가 없으면 빈 취향, 모르는 코드나 잘못된 항목은 건너뛴다', () {
      expect(
          userProfileFromFirestore('u', const {}).taste, const ProfileTaste());

      final taste = profileTasteFromFirestore({
        'tasteGenres': ['indie', 'unknown', 3, ''],
        'tasteListenTimes': ['night', 'noon'],
        'tasteMoods': ' 새벽 ',
        'tasteArtists': [
          {'id': 'a', 'name': '가수'},
          {'name': 'id 없음'},
          'x',
        ],
      });
      expect(taste.genres, ['indie']);
      expect(taste.listenTimes, ['night']);
      expect(taste.moods, isEmpty);
      expect(taste.artists.map((a) => a.name), ['가수']);
    });
  });

  group('FirebaseProfileRepository', () {
    late FakeFirebaseFirestore firestore;
    late FirebaseProfileRepository repository;

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      repository = FirebaseProfileRepository(firestore);
      await firestore.collection('users').doc(uid).set({
        'uid': uid,
        'userName': 'test',
        'userProfileImage': 'old.png',
        'userProfileBgImage': 'old-bg.png',
        'userProfileInfo': '안녕하세요',
      });
    });

    test('watchProfile은 문서를 UserProfile로 내보낸다', () async {
      final profile = await repository.watchProfile(uid).first;

      expect(profile?.userName, 'test');
      expect(profile?.introduction, '안녕하세요');
    });

    test('watchProfile은 문서가 없으면 null을 내보낸다', () async {
      expect(await repository.watchProfile('nobody').first, isNull);
    });

    test('updateIntroduction은 소개를 바꾸고 앞뒤 공백을 지운다', () async {
      final result = await repository.updateIntroduction(uid, '  새 소개  ');

      expect(result.isSuccess, isTrue);
      final doc = await firestore.collection('users').doc(uid).get();
      expect(doc.data()!['userProfileInfo'], '새 소개');
    });

    test('updateRecordVisibility는 공개 범위를 저장하고 다시 읽는다', () async {
      await repository.updateRecordVisibility(uid, RecordVisibility.onlyMe);

      final doc = await firestore.collection('users').doc(uid).get();
      expect(doc.data()!['recordVisibility'], 'onlyMe');
      final profile = await repository.watchProfile(uid).first;
      expect(profile?.recordVisibility, RecordVisibility.onlyMe);
    });

    test('updateTrack은 대표곡 필드 4개를 저장한다', () async {
      await repository.updateTrack(
        uid,
        const ProfileTrack(
            id: 't1', name: '곡', artistsName: '가수', imageUrl: 'img'),
      );

      final profile = await repository.watchProfile(uid).first;
      expect(profile?.track?.name, '곡');
    });

    test('updateAvatar는 프로필 사진 앨범을 저장하고, null이면 지워 인생곡을 따라간다', () async {
      await repository.updateAvatar(
          uid,
          const ProfileTrack(
              id: 'a1', name: '앨범곡', artistsName: '가수', imageUrl: 'a.png'));
      var profile = await repository.watchProfile(uid).first;
      expect(profile?.avatar?.imageUrl, 'a.png');
      expect(profile?.avatarTrack?.name, '앨범곡');

      await repository.updateAvatar(uid, null);
      profile = await repository.watchProfile(uid).first;
      expect(profile?.avatar, isNull);
      final doc = await firestore.collection('users').doc(uid).get();
      expect(doc.data()!.containsKey('avatarTrackImage'), isFalse);
    });

    test('updateTaste는 나의 취향을 저장하고 고른 순서대로 다시 읽는다', () async {
      await repository.updateTaste(
          uid,
          const ProfileTaste(
            genres: ['indie', 'ballad'],
            moods: ['새벽', '퇴근길 노을'],
            listenTimes: ['night'],
            artists: [
              ProfileArtist(id: 'ar2', name: '노을 상점', imageUrl: 'b.png'),
              ProfileArtist(id: 'ar1', name: '바다의 오후'),
            ],
          ));

      final taste = (await repository.watchProfile(uid).first)!.taste;
      expect(taste.genres, ['indie', 'ballad']);
      expect(taste.moods, ['새벽', '퇴근길 노을']);
      expect(taste.listenTimes, ['night']);
      expect(taste.artists.map((a) => a.id), ['ar2', 'ar1']);
      expect(taste.artists.first.imageUrl, 'b.png');
      expect(taste.artists.last.imageUrl, '');
    });

    test('문서가 없으면 실패를 돌려준다 (예외를 던지지 않음)', () async {
      final result = await repository.updateIntroduction('nobody', '소개');

      expect(result.isFailed, isTrue);
    });
  });
}
