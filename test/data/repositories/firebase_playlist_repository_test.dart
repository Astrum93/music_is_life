import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/data/repositories/firebase_playlist_repository.dart';
import 'package:music_is_life/domain/models/track.dart';

void main() {
  group('FirebasePlaylistRepository', () {
    late FakeFirebaseFirestore firestore;
    late FirebasePlaylistRepository repository;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      repository = FirebasePlaylistRepository(firestore);
    });

    const track =
        Track(id: 'track-1', name: '같은 제목', artistsName: 'A', imageUrl: 'img');

    test('곡 ID를 문서 ID로 저장해서, 제목이 같은 다른 곡끼리 덮어쓰지 않는다', () async {
      await repository.add('me', track);
      await repository.add(
          'me', track.copyWith(id: 'track-2', artistsName: 'B'));

      final entries = await repository.watch('me').first;
      expect(entries.map((e) => e.docId).toSet(), {'track-1', 'track-2'});
    });

    test('예전 문서(제목이 문서 ID)도 읽고, 문서 ID로 지운다', () async {
      await firestore
          .collection('users')
          .doc('me')
          .collection('playlist')
          .doc('Love wins all')
          .set({
        'trackName': 'Love wins all',
        'trackImage': 'img',
        'artistsName': 'IU',
        'trackId': 'artist-id',
        'time': Timestamp.fromDate(DateTime(2024)),
      });

      final entries = await repository.watch('me').first;
      expect(entries.single.docId, 'Love wins all');
      expect(entries.single.track.name, 'Love wins all');

      await repository.remove('me', 'Love wins all');
      expect(await repository.watch('me').first, isEmpty);
    });

    test('최근에 담은 순으로 내보낸다', () async {
      // 담은 시간은 서버 시간으로 저장된다.
      await repository.add('me', track);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await repository.add('me', track.copyWith(id: 'newer'));

      final entries = await repository.watch('me').first;
      expect(entries.map((e) => e.docId), ['newer', 'track-1']);
    });
  });
}
