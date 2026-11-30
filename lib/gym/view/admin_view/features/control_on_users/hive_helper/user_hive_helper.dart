import 'package:no_pain_no_grad/gym/core/services/firestore_service.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/core/model/user_model.dart';

class UserHiveHelper {
  static final _service = FirestoreService();
  static List<UserModel> myUsers = [];

  static Future<void> init() async {}

  static Future<void> getUsers() async {
    myUsers = await _service.getUsers();
  }

  static Future<void> saveUsers() async {
    for (final user in myUsers) {
      await _service.saveUser(user);
    }
  }

  static Future<void> addUser(UserModel user) async {
    myUsers.add(user);
    await _service.saveUser(user);
  }

  static Future<void> updateUser(UserModel user) async {
    int index = myUsers.indexWhere((item) => item.id == user.id);
    if (index != -1) {
      myUsers[index] = user;
      await _service.saveUser(user);
    }
  }

  static Future<void> terminateUser(String userId) async {
    int index = myUsers.indexWhere((item) => item.id == userId);
    if (index != -1) {
      final map = myUsers[index].toMap();
      map['status'] = AccountStatus.terminated.name;
      final updated = UserModel.fromMap(map);
      myUsers[index] = updated;
      await _service.saveUser(updated);
    }
  }
}