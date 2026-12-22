import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/chat.dart';
import 'package:music_is_life/domain/repositories/messenger_repository.dart';
import 'package:music_is_life/presentation/core/utils/blocked_words.dart';

/// 새 채팅방 만들기 화면 상태 (예전 ChatData)
class CreateChatController extends GetxController {
  CreateChatController(
    this._messengerRepository, {
    required this.uid,
    required this.userName,
  });

  final MessengerRepository _messengerRepository;

  /// 방을 만드는 나 (항상 멤버에 포함되고 뺄 수 없다)
  final String uid;
  final String userName;

  final name = ''.obs;

  /// 멤버 uid -> 이름
  final members = <String, String>{}.obs;

  final isCreating = false.obs;

  @override
  void onInit() {
    super.onInit();
    members[uid] = userName;
  }

  bool isMember(String memberUid) => members.containsKey(memberUid);

  void toggleMember(String memberUid, String memberName) {
    if (memberUid == uid) return;
    if (members.containsKey(memberUid)) {
      members.remove(memberUid);
    } else {
      members[memberUid] = memberName;
    }
  }

  Future<Result<ChatRoom>> create() async {
    if (name.value.trim().isEmpty) {
      return const Failed(
          InvalidRequestFailure('채팅방 이름을 입력해 주세요', code: 'no-name'));
    }
    final blocked = blockedMessage('채팅방 이름에', name.value);
    if (blocked != null) {
      return Failed(InvalidRequestFailure(blocked, code: 'blocked-word'));
    }
    if (members.length < 2) {
      return const Failed(
          InvalidRequestFailure('함께할 친구를 한 명 이상 골라 주세요', code: 'no-member'));
    }
    if (isCreating.value) {
      return const Failed(InvalidRequestFailure('채팅방을 만드는 중이에요', code: 'busy'));
    }
    isCreating.value = true;
    try {
      return await _messengerRepository.createRoom(
        name: name.value,
        members: Map.of(members),
        managerUid: uid,
      );
    } finally {
      isCreating.value = false;
    }
  }
}
