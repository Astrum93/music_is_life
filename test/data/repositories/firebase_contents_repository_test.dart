import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/data/models/content_mapper.dart';
import 'package:music_is_life/data/repositories/firebase_contents_repository.dart';
import 'package:music_is_life/domain/models/content.dart';

void main() {
  group('contentFromFirestore', () {
    test('예전 게시물 필드(name, contents, time 등)를 Content로 읽는다', () {
      final content = contentFromFirestore('c1', {
        'authorUid': 'u1',
        'name': 'NA',
        'title': '딸기 빙수',
        'contents': '본문',
        'contentsImage': 'https://img/c.png',
        'time': Timestamp.fromDate(DateTime(2024, 6, 1)),
        'hashTags': ['여름', '', ''],
        'likedMember': ['u2'],
        'trackName': '곡',
        'trackImage': 'https://img/t.png',
        'artistsName': '가수',
        'id': 'u1', // 예전에 함께 저장하던 필드 (무시)
      });

      expect(content.title, '딸기 빙수');
      expect(content.body, '본문');
      expect(content.createdAt, DateTime(2024, 6, 1));
      expect(content.likeCount, 1);
      expect(content.isLikedBy('u2'), isTrue);
      expect(content.track?.artistsName, '가수');
    });

    test('필드가 빠진 문서도 에러 없이 기본값으로 읽는다', () {
      final content = contentFromFirestore('c2', {'title': '제목만'});

      expect(content.authorUid, '');
      expect(content.hashTags, isEmpty);
      expect(content.likedBy, isEmpty);
      expect(content.track, isNull);
    });
  });

  group('FirebaseContentsRepository', () {
    late FakeFirebaseFirestore firestore;
    late FirebaseContentsRepository repository;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      repository = FirebaseContentsRepository(
        firestore,
        now: () => DateTime(2026, 11, 17, 12),
      );
    });

    Future<void> seed(String id, String author, DateTime time, {List<String> liked = const []}) =>
        firestore.collection('UserContents').doc(id).set({
          'authorUid': author,
          'name': author,
          'title': id,
          'contentsImage': 'img',
          'time': Timestamp.fromDate(time),
          'likedMember': liked,
          'likeCount': liked.length,
        });

    test('watchRecent는 최신순으로 limit개만 내보낸다', () async {
      await seed('old', 'u1', DateTime(2024));
      await seed('mid', 'u2', DateTime(2024, 6));
      await seed('new', 'u2', DateTime(2025));

      final contents = await repository.watchRecent(limit: 2).first;

      expect(contents.map((c) => c.id), ['new', 'mid']);
    });

    test('watchHot은 공감 많은 순으로 limit개만 내보낸다', () async {
      await seed('few', 'u1', DateTime(2025), liked: ['a']);
      await seed('many', 'u1', DateTime(2024), liked: ['a', 'b', 'c']);
      await seed('none', 'u1', DateTime(2026));

      final contents = await repository.watchHot(limit: 2).first;

      expect(contents.map((c) => c.id), ['many', 'few']);
    });

    test('fetchAll은 모든 게시물을 최신순으로 한 번 읽는다', () async {
      await seed('old', 'u1', DateTime(2024));
      await seed('new', 'u2', DateTime(2025));

      final result = await repository.fetchAll();

      expect(result.valueOrNull!.map((c) => c.id), ['new', 'old']);
    });

    test('watchByAuthor는 해당 작성자의 게시물만 최신순으로 내보낸다', () async {
      await seed('a1', 'u1', DateTime(2024));
      await seed('b1', 'u2', DateTime(2024, 5));
      await seed('a2', 'u1', DateTime(2025));

      final contents = await repository.watchByAuthor('u1').first;

      expect(contents.map((c) => c.id), ['a2', 'a1']);
      final recent = await repository.watchByAuthor('u1', limit: 1).first;
      expect(recent.map((c) => c.id), ['a2']);
    });

    test('create는 작성자의 몇 번째 이야기인지 정하고 작성자 기록을 늘린다', () async {
      await firestore.collection('UserInfo').doc('u1').set({'uid': 'u1', 'userName': 'NA'});
      const input = NewContent(
        title: '제목',
        body: '',
        track: ContentTrack(name: '곡', artistsName: '', imageUrl: ''),
      );

      final first = await repository.create(authorUid: 'u1', authorName: 'NA', content: input);
      final second = await repository.create(authorUid: 'u1', authorName: 'NA', content: input);

      expect(first.valueOrNull!.storyNumber, 1);
      expect(second.valueOrNull!.storyNumber, 2);
      final saved = await firestore.collection('UserContents').doc(second.valueOrNull!.id).get();
      expect(saved.data()!['storyNumber'], 2);
      expect(saved.data()!['likeCount'], 0);
      final author = (await firestore.collection('UserInfo').doc('u1').get()).data()!;
      expect(author['storyCount'], 2);
      expect(author['firstStoryAt'], isA<Timestamp>());
    });

    test('create는 자동 ID로 저장하고, 사진을 올리지 않아 사진 주소는 빈 문자열이다', () async {
      await firestore.collection('UserInfo').doc('u1').set({'uid': 'u1', 'userName': 'NA'});
      final result = await repository.create(
        authorUid: 'u1',
        authorName: 'NA',
        content: const NewContent(
          title: '  같은 제목  ',
          body: '본문',
          hashTags: [' 태그 ', '', ''],
          track: ContentTrack(id: 't1', name: '곡', artistsName: '가수', imageUrl: 'ti'),
        ),
      );

      final created = result.valueOrNull!;
      expect(created.title, '같은 제목');
      expect(created.hashTags.first, '태그');
      expect(created.imageUrl, '');

      final doc = await firestore.collection('UserContents').doc(created.id).get();
      expect(doc.data()!['contentsImage'], '');
      expect(doc.data()!['trackImage'], 'ti');
      expect(doc.data()!['authorUid'], 'u1');
      expect(doc.data()!['name'], 'NA');
      expect(doc.data()!['likedMember'], isEmpty);
      expect(doc.data()!['trackName'], '곡');
      expect(doc.data()!['trackId'], 't1');
      // 작성 시간은 주입한 시계가 아니라 서버 시간으로 저장한다.
      final savedAt = (doc.data()!['time'] as Timestamp).toDate();
      expect(DateTime.now().difference(savedAt).inMinutes, lessThan(1));
    });

    test('같은 제목으로 두 번 써도 서로 덮어쓰지 않는다', () async {
      await firestore.collection('UserInfo').doc('u1').set({'uid': 'u1', 'userName': 'NA'});
      const input = NewContent(
        title: '같은 제목',
        body: '',
        track: ContentTrack(name: '곡', artistsName: '', imageUrl: ''),
      );

      await repository.create(authorUid: 'u1', authorName: 'NA', content: input);
      await repository.create(authorUid: 'u1', authorName: 'NA', content: input);

      final all = await firestore.collection('UserContents').get();
      expect(all.docs, hasLength(2));
    });

    test('setLiked는 내 uid를 넣고 빼고, 다른 사람 좋아요는 유지한다 (공감 수도 함께)', () async {
      await seed('c1', 'u1', DateTime(2024), liked: ['u3']);

      await repository.setLiked(contentId: 'c1', uid: 'u2', liked: true);
      var doc = await firestore.collection('UserContents').doc('c1').get();
      expect(doc.data()!['likedMember'], ['u3', 'u2']);
      expect(doc.data()!['likeCount'], 2);

      await repository.setLiked(contentId: 'c1', uid: 'u2', liked: false);
      doc = await firestore.collection('UserContents').doc('c1').get();
      expect(doc.data()!['likedMember'], ['u3']);
      expect(doc.data()!['likeCount'], 1);
    });

    test('이미 누른 공감을 또 눌러도 공감 수가 두 번 늘지 않는다', () async {
      await seed('c1', 'u1', DateTime(2024), liked: ['u2']);

      await repository.setLiked(contentId: 'c1', uid: 'u2', liked: true);

      final doc = await firestore.collection('UserContents').doc('c1').get();
      expect(doc.data()!['likeCount'], 1);
    });

    test('없는 게시물에 좋아요를 누르면 실패를 돌려준다', () async {
      final result = await repository.setLiked(contentId: 'nope', uid: 'u2', liked: true);

      expect(result.isFailed, isTrue);
    });
  });
}
