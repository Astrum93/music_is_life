import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:music_is_life/domain/models/content.dart';

/// stories 문서 필드 이름 (기존 데이터와 호환되도록 예전 이름을 유지)
abstract final class ContentFields {
  static const authorUid = 'authorUid';
  static const authorName = 'name';
  static const title = 'title';
  static const body = 'contents';
  static const imageUrl = 'contentsImage';
  static const createdAt = 'time';
  static const hashTags = 'hashTags';
  static const likedBy = 'likedMember';
  // 공감 수. likedMember 길이와 같게 유지한다. (공감 많은 순 정렬용)
  static const likeCount = 'likeCount';
  static const storyNumber = 'storyNumber';
  static const trackId = 'trackId';
  static const trackName = 'trackName';
  static const trackArtistsName = 'artistsName';
  static const trackImage = 'trackImage';
}

/// Firestore 문서를 [Content]로 바꾼다. 없는 필드는 기본값으로 채운다.
Content contentFromFirestore(String id, Map<String, dynamic> data) {
  String str(String key) => data[key] is String ? data[key] as String : '';
  List<String> strList(String key) => data[key] is List
      ? (data[key] as List).whereType<String>().toList()
      : const <String>[];

  // 서버 시간(serverTimestamp)이 아직 확정되지 않은 내 게시물은 null로 온다.
  // 그동안은 지금 시각으로 보여 줘야 목록 맨 아래로 갔다가 튀지 않는다.
  final createdAt = data[ContentFields.createdAt];
  final trackName = str(ContentFields.trackName);

  return Content(
    id: id,
    authorUid: str(ContentFields.authorUid),
    authorName: str(ContentFields.authorName),
    title: str(ContentFields.title),
    body: str(ContentFields.body),
    imageUrl: str(ContentFields.imageUrl),
    createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
    hashTags: strList(ContentFields.hashTags),
    likedBy: strList(ContentFields.likedBy),
    storyNumber: data[ContentFields.storyNumber] is int
        ? data[ContentFields.storyNumber] as int
        : 0,
    track: trackName.isEmpty
        ? null
        : ContentTrack(
            id: str(ContentFields.trackId),
            name: trackName,
            artistsName: str(ContentFields.trackArtistsName),
            imageUrl: str(ContentFields.trackImage),
          ),
  );
}

Map<String, dynamic> contentToFirestore(Content content) => {
      ContentFields.authorUid: content.authorUid,
      ContentFields.authorName: content.authorName,
      ContentFields.title: content.title,
      ContentFields.body: content.body,
      ContentFields.imageUrl: content.imageUrl,
      ContentFields.createdAt: Timestamp.fromDate(content.createdAt),
      ContentFields.hashTags: content.hashTags,
      ContentFields.likedBy: content.likedBy,
      ContentFields.likeCount: content.likedBy.length,
      ContentFields.storyNumber: content.storyNumber,
      if (content.track != null) ...{
        if (content.track!.id.isNotEmpty)
          ContentFields.trackId: content.track!.id,
        ContentFields.trackName: content.track!.name,
        ContentFields.trackArtistsName: content.track!.artistsName,
        ContentFields.trackImage: content.track!.imageUrl,
      },
    };
