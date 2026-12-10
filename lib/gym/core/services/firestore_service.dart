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
  /// بيجيب بيانات اليوزر من Firestore بالـ Member ID (هو نفسه الـ document ID)
  Future<Map<String, dynamic>?> getUserById(String memberId) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(memberId)
        .get();
    if (!doc.exists) return null;
    return doc.data();
  }
  /// بتحسب تاريخ التجديد والأيام المتبقية من joinedDate + مدة الـ plan
  /// بترجع null لو الداتا ناقصة
  ({DateTime renewal, int daysLeft, int totalDays})? subscriptionInfo(
      Map<String, dynamic> user) {
    const months = {
      'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
      'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
    };
    final joined = (user['joinedDate'] ?? '').toString().split(' ');
    if (joined.length != 3) return null;
    final day = int.tryParse(joined[0]);
    final month = months[joined[1].toLowerCase().substring(0, 3)];
    final year = int.tryParse(joined[2]);
    if (day == null || month == null || year == null) return null;

    final plan = (user['subscriptionPlan'] ?? '').toString().toLowerCase();
    int planMonths;
    if (plan.contains('quarter')) {
      planMonths = 3;
    } else if (plan.contains('semi') || plan.contains('half')) {
      planMonths = 6;
    } else if (plan.contains('year') || plan.contains('annual')) {
      planMonths = 12;
    } else if (plan.contains('month')) {
      planMonths = 1;
    } else {
      return null;
    }

    final start = DateTime(year, month, day);
    final renewal = DateTime(year, month + planMonths, day);
    final today = DateTime.now();
    final used = (user['daysUsed'] ?? 0) as num;
    final daysLeft = renewal
            .difference(DateTime(today.year, today.month, today.day))
            .inDays -
        used.toInt();
    return (
      renewal: renewal,
      daysLeft: daysLeft < 0 ? 0 : daysLeft,
      totalDays: renewal.difference(start).inDays,
    );
  }
  /// بيعمل أوردر جديد في Firestore وبيرجع الـ id بتاعه
  Future<String> createOrder({
    required String userId,
    required String userName,
    required List<Map<String, dynamic>> items,
    required double total,
  }) async {
    final ref = await FirebaseFirestore.instance.collection('orders').add({
      'userId': userId,
      'userName': userName,
      'items': items,
      'total': total,
      'status': 'placed', // placed, preparing, ready, pickedUp, cancelled
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateOrderStatus(String orderId, String status) {
    return FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .update({'status': status});
  }

  /// بيتابع أوردر واحد لحظة بلحظة
  Stream<Map<String, dynamic>?> orderStream(String orderId) {
    return FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .snapshots()
        .map((doc) => doc.data());
  }
  /// بتعد أوردرات عضو معين
  Future<int> getOrdersCount(String userId) async {
    final snap = await FirebaseFirestore.instance
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .count()
        .get();
    return snap.count ?? 0;
  }
  Future<void> checkIn(String memberId) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(memberId);
    await ref.update({
      'isCheckedIn': true,
      'lastCheckIn': FieldValue.serverTimestamp(),
      'daysUsed': FieldValue.increment(1),
    });
    await ref.collection('visits').add({
      'checkIn': FieldValue.serverTimestamp(),
      'checkOut': null,
    });
  }

  Future<void> checkOut(String memberId) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(memberId);
    await ref.update({'isCheckedIn': false});
    final open = await ref
        .collection('visits')
        .where('checkOut', isNull: true)
        .get();
    for (final d in open.docs) {
      await d.reference.update({'checkOut': FieldValue.serverTimestamp()});
    }
  }
  Stream<int> insideCountStream() {
    return FirebaseFirestore.instance
        .collection('users')
        .where('isCheckedIn', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs.length);
  }
    /// بيتابع الأوردرات النشطة للـ Bar worker لحظة بلحظة
  Stream<List<Map<String, dynamic>>> activeOrdersStream() {
    return FirebaseFirestore.instance
        .collection('orders')
        .where('status', whereIn: ['placed', 'preparing', 'ready'])
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
      // الترتيب هنا بدل orderBy عشان منحتاجش composite index
      list.sort((a, b) {
        final ta = (a['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        final tb = (b['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        return tb.compareTo(ta);
              });
      return list;
    });
  }

  // ========== Bar worker: Orders (الدالتين الجداد) ==========

  String? _itemProductId(Map<String, dynamic> item) =>
      (item['productId'] ?? item['id'])?.toString();

  int _itemQty(Map<String, dynamic> item) =>
      ((item['quantity'] ?? item['qty'] ?? 1) as num).toInt();

  /// Stock check لشاشة Review: لكل صنف في الأوردر بيرجّع
  /// {title, needed, available, enough}.
  Future<List<Map<String, dynamic>>> stockCheckForOrder(String orderId) async {
    final db = FirebaseFirestore.instance;
    final order = await db.collection('orders').doc(orderId).get();
    final items =
        List<Map<String, dynamic>>.from(order.data()?['items'] ?? const []);
    final result = <Map<String, dynamic>>[];
    for (final item in items) {
      final pid = _itemProductId(item);
      if (pid == null) continue;
      final p = await db.collection('products').doc(pid).get();
      final available = ((p.data()?['stockQuantity'] ?? 0) as num).toInt();
      final needed = _itemQty(item);
      result.add({
        'title': p.data()?['productTitle'] ?? pid,
        'needed': needed,
        'available': available,
        'enough': available >= needed,
      });
    }
    return result;
  }

  /// Accept: بيخصم الكميات من products.stockQuantity وبيغيّر الحالة
  /// لـ preparing في Transaction واحدة (يا كله يتنفذ يا ولا حاجة).
  /// لو المخزون مش كفاية بيرمي Exception عشان الـ UI يعرض رسالة.
Future<void> acceptOrderAndDeductStock(String orderId, {int? prepMinutes}) async {    final db = FirebaseFirestore.instance;
    final orderRef = db.collection('orders').doc(orderId);

    await db.runTransaction((tx) async {
      final orderSnap = await tx.get(orderRef);
      final data = orderSnap.data();
      if (data == null) throw Exception('Order not found');
      if (data['status'] != 'placed') return; // اتعامل معاه قبل كده

      final items =
          List<Map<String, dynamic>>.from(data['items'] ?? const []);

      // كل القراءات الأول (شرط الـ Transaction)، وبعدين الكتابة.
      final needed = <String, int>{};
      for (final item in items) {
        final pid = _itemProductId(item);
        if (pid == null) continue;
        needed[pid] = (needed[pid] ?? 0) + _itemQty(item);
      }

      final snaps = <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final pid in needed.keys) {
        snaps[pid] = await tx.get(db.collection('products').doc(pid));
      }

      for (final e in needed.entries) {
        final stock = ((snaps[e.key]!.data()?['stockQuantity'] ?? 0) as num).toInt();
        if (stock < e.value) {
          throw Exception('Not enough stock for product ${e.key}');
        }
      }

      for (final e in needed.entries) {
        final stock = ((snaps[e.key]!.data()?['stockQuantity'] ?? 0) as num).toInt();
        tx.update(db.collection('products').doc(e.key),
            {'stockQuantity': stock - e.value});
      }
      tx.update(orderRef, {
        'status': 'preparing',
        if (prepMinutes != null) 'prepMinutes': prepMinutes,
      });    });
  }

  /// Reject: الأوردر بيبقى cancelled ومعاه السبب.
  Future<void> rejectOrderWithReason(String orderId, String reason) {
    return FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .update({'status': 'cancelled', 'cancelReason': reason});
  }

  /// Confirm handover: تأكيد الـ Bar worker، والأوردر بيتقفل pickedUp.
  Future<void> confirmHandoverByStaff(String orderId) {
    return FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .update({'status': 'pickedUp', 'staffConfirmed': true});
  }

  /// عدد الزيارات الشغالة في كل ساعة النهارده (من users/{id}/visits).
  /// بترجّع Map: الساعة (0-23) -> العدد.
  Future<Map<int, int>> todayHourlyOccupancy() async {
    final db = FirebaseFirestore.instance;
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final users = await db
        .collection('users')
        .where('lastCheckIn',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .get();
    final result = <int, int>{for (var h = 0; h < 24; h++) h: 0};
    for (final u in users.docs) {
      final visits = await u.reference
          .collection('visits')
          .where('checkIn',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .get();
      for (final v in visits.docs) {
        final inT = (v.data()['checkIn'] as Timestamp?)?.toDate();
        if (inT == null) continue;
        final outT = (v.data()['checkOut'] as Timestamp?)?.toDate() ?? now;
        for (var h = 0; h < 24; h++) {
          final hs = startOfDay.add(Duration(hours: h));
          final he = hs.add(const Duration(hours: 1));
          if (inT.isBefore(he) && outT.isAfter(hs)) {
            result[h] = result[h]! + 1;
          }
        }
      }
    }
    return result;
  }


}
    
