import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/core/model/user_model.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/core/cubit/user_controller.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/coach/models/chat_message_model.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/hive_helper/auth_hive_helper.dart';

class CoachHiveHelper {
  static const coachBox = "Coach_Box";
  static const chatKeyPrefix = "Chat_"; // لكل مدرب Key خاص بيه: Chat_<coachId>

  static List<UserModel> coaches = [];
  static List<ChatMessageModel> messages = []; // رسائل الشات المفتوح حالياً

  static Future<void> _ensureBoxOpen() async {
    if (!Hive.isBoxOpen(coachBox)) {
      await Hive.openBox(coachBox);
    }
  }

  // جلب المدربين من UsersController الموحد (UserModel)
  static Future<void> getCoaches() async {
    final UsersController usersController = Get.isRegistered<UsersController>()
        ? Get.find<UsersController>()
        : Get.put(UsersController());

    coaches = usersController.coachesList;
  }

  // جلب رسائل شات مدرب معين من Hive
  static String _chatId(String coachId) =>
      '${AuthHiveHelper.memberId}_$coachId';

  static CollectionReference<Map<String, dynamic>> _chatRef(String coachId) =>
      FirebaseFirestore.instance
          .collection('chats')
          .doc(_chatId(coachId))
          .collection('messages');

  // جلب رسائل شات مدرب معين من Firestore
  static Future<void> getMessages(String coachId) async {
    final snap = await _chatRef(coachId).orderBy('time').get();
    messages = snap.docs.map((d) {
      final m = d.data();
      return ChatMessageModel(
        text: (m['text'] ?? '').toString(),
        isMe: m['senderId'] == AuthHiveHelper.memberId,
        time: DateTime.tryParse((m['time'] ?? '').toString()) ??
            DateTime.now(),
      );
    }).toList();
  }

  // حفظ الرسائل في Hive
  static Future<void> _saveMessages(String coachId) async {
    await _ensureBoxOpen();
    await Hive.box(coachBox).put(
      '$chatKeyPrefix$coachId',
      messages.map((e) => e.toMap()).toList(),
    );
  }

  // إرسال رسالة جديدة وحفظها
 // إرسال رسالة جديدة وحفظها في Firestore
  static Future<void> sendMessage(String coachId, String text) async {
    final now = DateTime.now();
    messages.add(ChatMessageModel(text: text, isMe: true, time: now));
    await _chatRef(coachId).add({
      'text': text,
      'senderId': AuthHiveHelper.memberId,
      'time': now.toIso8601String(),
    });
  }
}