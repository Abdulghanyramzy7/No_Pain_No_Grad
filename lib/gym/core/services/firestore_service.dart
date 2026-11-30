import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/core/model/user_model.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/gym_bar/model/items_model.dart';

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
// ========== Products ==========
  Stream<List<ProductModel>> productsStream() {
    return FirebaseFirestore.instance
        .collection('products')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ProductModel.fromMap(d.data()))
            .toList());
  }

  Future<void> saveProduct(ProductModel p) {
    return FirebaseFirestore.instance
        .collection('products')
        .doc(p.id)
        .set(p.toMap());
  }

  Future<void> seedProducts(List<ProductModel> list) async {
    final batch = FirebaseFirestore.instance.batch();
    for (final p in list) {
      final ref =
          FirebaseFirestore.instance.collection('products').doc(p.id);
      batch.set(ref, p.toMap());
    }
    await batch.commit();
  }
  Future<void> updateProductPrice({
    required String productId,
    required String productTitle,
    required double oldPrice,
    required double newPrice,
    required String editedBy,
    required String editorRole,
  }) async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    batch.update(db.collection('products').doc(productId), {
      'oldPrice': oldPrice,
      'price': newPrice,
      'updatedBy': editedBy,
    });

    batch.set(db.collection('price_history').doc(), {
      'productId': productId,
      'productTitle': productTitle,
      'oldPrice': oldPrice,
      'newPrice': newPrice,
      'editedBy': editedBy,
      'editorRole': editorRole,
      'editedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> priceHistoryStream() {
    return FirebaseFirestore.instance
        .collection('price_history')
        .orderBy('editedAt', descending: true)
        .snapshots();
  }
  Future<bool?> getBarService() async {
    final doc = await FirebaseFirestore.instance
        .collection('settings')
        .doc('bar')
        .get();
    if (!doc.exists) return null;
    return doc.data()?['isActive'] as bool?;
  }

  Future<void> setBarService(bool value) {
    return FirebaseFirestore.instance
        .collection('settings')
        .doc('bar')
        .set({'isActive': value}, SetOptions(merge: true));
  }
}