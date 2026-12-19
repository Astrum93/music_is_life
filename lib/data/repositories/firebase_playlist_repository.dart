import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:music_is_life/common/stream_logging.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';

class FirebasePlaylistRepository implements PlaylistRepository {
  FirebasePlaylistRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _playlist(String uid) =>
      _firestore.collection('users').doc(uid).collection('playlist');

  @override
  Stream<List<PlaylistEntry>> watch(String uid) =>
      _playlist(uid).snapshots().logErrors('playlist').map((snap) {
        final entries = [
          for (final d in snap.docs) _entryFromFirestore(d.id, d.data()),
        ]..sort((a, b) => b.addedAt.compareTo(a.addedAt));
        return entries;
      });

  @override
  Future<Result<void>> add(String uid, Track track) async {
    try {
      // 예전에는 곡 제목이 문서 ID라 제목이 같은 다른 곡끼리 덮어썼다. 이제 곡 ID를 쓴다.
      await _playlist(uid).doc(track.id).set({
        'trackId': track.id,
        'trackName': track.name,
        'artistsName': track.artistsName,
        'trackImage': track.imageUrl,
        'time': FieldValue.serverTimestamp(),
      });
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('음악 컬렉션에 담지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('음악 컬렉션에 담지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<void>> remove(String uid, String docId) async {
    try {
      await _playlist(uid).doc(docId).delete();
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('음악 컬렉션에서 지우지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('음악 컬렉션에서 지우지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }
}

PlaylistEntry _entryFromFirestore(String docId, Map<String, dynamic> data) {
  String str(String key) => data[key] is String ? data[key] as String : '';
  final time = data['time'];
  return PlaylistEntry(
    docId: docId,
    track: Track(
      id: str('trackId'),
      name: str('trackName'),
      artistsName: str('artistsName'),
      imageUrl: str('trackImage'),
    ),
    // 담은 직후 서버 시간이 확정되기 전에는 null로 온다. 그동안은 지금 시각으로 보여 준다.
    addedAt: time is Timestamp ? time.toDate() : DateTime.now(),
  );
}
