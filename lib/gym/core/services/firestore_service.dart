import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/core/model/user_model.dart';

class FirestoreService {
  final _users = FirebaseFirestore.instance.collection('users');

  Future<List<UserModel>> getUsers() async {
    final snapshot = await _users.get();
    return snapshot.docs.map((doc) => UserModel.fromMap(doc.data())).toList();
  }

  Future<void> saveUser(UserModel user) async {
    await _users.doc(user.id).set(user.toMap());
  }
  
  Future<Map<String, int>> getPrices() async {
    final snapshot = await FirebaseFirestore.instance.collection('plans').get();
    return {
      for (final doc in snapshot.docs) doc.id: doc.data()['price'] as int,
    };
  }

  Future<void> savePrice(String title, int price) async {
    await FirebaseFirestore.instance
        .collection('plans')
        .doc(title)
        .set({'price': price});
  }
  Future<Map<String, dynamic>?> getOccupancy() async {
    final doc = await FirebaseFirestore.instance
        .collection('settings')
        .doc('occupancy')
        .get();
    return doc.data();
  }

  Future<void> saveOccupancy(Map<String, dynamic> data) async {
    await FirebaseFirestore.instance
        .collection('settings')
        .doc('occupancy')
        .set(data);
  }
  Future<void> updateUserFields(String id, Map<String, dynamic> data) async {
  await FirebaseFirestore.instance
      .collection('users')
      .doc(id)
    
      .update(data);
}
Future<void> createTermination({
  required String clientId,
  required String clientName,
  required double refund,
}) async {
  await FirebaseFirestore.instance.collection('terminations').add({
    'clientId': clientId,
    'clientName': clientName,
    'refund': refund,
    'status': 'pending',
    'createdAt': DateTime.now().toIso8601String(),
  });
}
}