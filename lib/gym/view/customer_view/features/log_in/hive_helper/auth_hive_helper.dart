import 'package:hive/hive.dart';

class AuthHiveHelper {
  static const authBox = "Auth_Box";
  static const sessionKey = "Session_Key";
  static const roleKey = "Role_Key";
  static const nameKey = "Name_Key";
  static bool isLoggedIn = false;
  static String memberId = "";
  static String userRole = "user";
  static String userName = "";

  static Future<void> getSession() async {
    var box = Hive.box(authBox);
    var data = box.get(sessionKey);
    if (data == null) {
      isLoggedIn = false;
      memberId = "";
      userRole = "user";
      userName = "";
    } else {
      isLoggedIn = true;
      memberId = data as String;
      userRole = box.get(roleKey, defaultValue: "user") as String;
      userName = box.get(nameKey, defaultValue: "") as String;
    }
  }

  static Future<void> saveSession(
    String id, {
    String role = "user",
    String name = "",
  }) async {
    isLoggedIn = true;
    memberId = id;
    userRole = role;
    userName = name;
    await Hive.box(authBox).put(sessionKey, id);
    await Hive.box(authBox).put(roleKey, role);
    await Hive.box(authBox).put(nameKey, name);
  }

  static Future<void> clearSession() async {
    isLoggedIn = false;
    memberId = "";
    userRole = "user";
    userName = "";
    await Hive.box(authBox).delete(sessionKey);
    await Hive.box(authBox).delete(roleKey);
    await Hive.box(authBox).delete(nameKey);
  }

  static String get initials {
    final n = userName.trim();
    if (n.isEmpty) return "?";
    final parts = n.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}