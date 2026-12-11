import 'package:cloud_firestore/cloud_firestore.dart';

/// Live bar availability for coaching screens only.
/// A missing setting keeps the bar available, matching the admin default.
Stream<bool> coachBarAvailabilityStream() => FirebaseFirestore.instance
        .collection('settings')
        .doc('bar')
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) return true;
      return snapshot.data()?['isActive'] as bool? ?? true;
    });
