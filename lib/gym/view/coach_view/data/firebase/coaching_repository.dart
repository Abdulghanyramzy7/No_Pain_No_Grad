import 'package:no_pain_no_grad/gym/core/services/firestore_service.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/log_in/auth_hive_helper.dart';

class CoachingRepository {
  CoachingRepository(this.memberId, [this._snapshot]);

  final String memberId;
  Map<String, Object?>? _snapshot;

  static Future<CoachingRepository> load(String memberId) async {
    if (memberId.isEmpty) return CoachingRepository(memberId);

    try {
      final snapshot = await FirestoreService().getCoachingSnapshot(memberId);
      return CoachingRepository(memberId, snapshot);
    } catch (_) {
      return CoachingRepository(memberId);
    }
  }

  Map<String, Object?>? loadSnapshot() => _snapshot;

  Future<void> saveSnapshot(Map<String, Object?> snapshot) async {
    _snapshot = snapshot;
    final activeMemberId = AuthHiveHelper.memberId.isEmpty
        ? memberId
        : AuthHiveHelper.memberId;
    if (activeMemberId.isEmpty) return;
    await FirestoreService().saveCoachingSnapshot(
      activeMemberId,
      Map<String, dynamic>.from(snapshot),
    );
  }
}
