import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> createUserDoc(
      {required String uid,
      required String email,
      String? displayName,
      String? username}) async {
    final doc = _db.collection('users').doc(uid);
    await doc.set({
      'email': email,
      'displayName': displayName ?? '',
      'username': username ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<QuerySnapshot> getUserByUsername(String username) async {
    return _db
        .collection('users')
        .where('username', isEqualTo: username)
        .limit(1)
        .get();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> streamUserDoc(String uid) {
    return _db.collection('users').doc(uid).snapshots();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getUserDoc(String uid) async {
    return _db.collection('users').doc(uid).get();
  }

  Future<void> updateUserProfile(
      {required String uid,
      String? displayName,
      String? username,
      String? photoUrl}) async {
    final updates = <String, dynamic>{
      if (displayName != null) 'displayName': displayName,
      if (username != null) 'username': username,
      if (photoUrl != null) 'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _db.collection('users').doc(uid).update(updates);
  }

  Future<bool> isUsernameTaken(String username, {String? excludeUid}) async {
    final snap = await _db
        .collection('users')
        .where('username', isEqualTo: username)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return false;
    if (excludeUid == null) return true;
    return snap.docs.first.id != excludeUid;
  }

  // Consumption helpers
  String _todayId(String uid) {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '${uid}_$y-$m-$d';
  }

  Future<int> getTodayGlasses(String uid) async {
    final id = _todayId(uid);
    final doc = await _db.collection('consumption').doc(id).get();
    if (!doc.exists) return 0;
    final data = doc.data();
    if (data == null) return 0;
    final glasses = data['glasses'];
    if (glasses is int) return glasses;
    if (glasses is double) return glasses.toInt();
    return 0;
  }

  Future<int> getTodayMl(String uid) async {
    final id = _todayId(uid);
    final doc = await _db.collection('consumption').doc(id).get();
    if (!doc.exists) return 0;
    final data = doc.data();
    if (data == null) return 0;
    final ml = data['ml'];
    if (ml is int) return ml;
    if (ml is double) return ml.toInt();
    return 0;
  }

  Future<void> incrementGlasses(String uid, int delta,
      {int maxGlasses = 8, int glassMl = 250, int targetMl = 2000}) async {
    final id = _todayId(uid);
    final docRef = _db.collection('consumption').doc(id);
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        // Compute next values clamping ml to targetMl (2L) even if glass size doesn't divide it evenly
        int currentGlasses = 0;
        int currentMl = 0;
        if (snap.exists) {
          final data = snap.data();
          final g = data?['glasses'];
          final ml = data?['ml'];
          currentGlasses = (g is int) ? g : 0;
          // If 'ml' isn't present, derive from glasses
          currentMl = (ml is int) ? ml : (currentGlasses * glassMl);
        }

        // Add one glass worth of ml, but clamp to targetMl
        final desiredMl = currentMl + glassMl;
        final newMl = math.min(desiredMl, targetMl);
        // Compute glasses as ceil(newMl / glassMl)
        final newGlasses = ((newMl + glassMl - 1) / glassMl).floor();

        if (!snap.exists) {
          tx.set(docRef, {
            'uid': uid,
            'date': DateTime.now().toIso8601String(),
            'glasses': newGlasses,
            'ml': newMl,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          tx.update(docRef, {
            'glasses': newGlasses,
            'ml': newMl,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });
    } catch (e) {
      // Rethrow with more context to help debugging caller code
      throw Exception('Failed to increment glasses for $uid: $e');
    }
  }

  Future<void> resetToday(String uid) async {
    final id = _todayId(uid);
    final docRef = _db.collection('consumption').doc(id);
    try {
      await docRef.set({
        'uid': uid,
        'date': DateTime.now().toIso8601String(),
        'glasses': 0,
        'ml': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to reset consumption for $uid: $e');
    }
  }

  // Friendships and requests
  // friend_requests: { fromUid, toUid, status: pending|accepted|declined, createdAt, updatedAt }
  // users/{uid}/friends/{friendUid}: { sinceAt }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamIncomingFriendRequests(
      String uid) {
    // Sin orderBy para evitar requerir índice compuesto; se ordena en cliente.
    return _db
        .collection('friend_requests')
        .where('toUid', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Future<void> sendFriendRequest({
    required String fromUid,
    required String toUsername,
  }) async {
    // Find target by username
    final targetQ = await _db
        .collection('users')
        .where('username', isEqualTo: toUsername)
        .limit(1)
        .get();
    if (targetQ.docs.isEmpty) {
      throw Exception('No existe un usuario con ese username.');
    }
    final toUid = targetQ.docs.first.id;
    if (toUid == fromUid) {
      throw Exception('No puedes invitarte a ti mismo.');
    }

    // Evitar duplicados: si ya hay una solicitud pendiente de from->to, no crear otra
    final pendingQ = await _db
        .collection('friend_requests')
        .where('fromUid', isEqualTo: fromUid)
        .where('toUid', isEqualTo: toUid)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .get();
    if (pendingQ.docs.isNotEmpty) {
      throw Exception('Ya enviaste una invitación a este usuario.');
    }

    // Crear con ID automático para no chocar con una solicitud previa aceptada/declinada
    await _db.collection('friend_requests').add({
      'fromUid': fromUid,
      'toUid': toUid,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> acceptFriendRequest(String requestId) async {
    final reqRef = _db.collection('friend_requests').doc(requestId);
    await _db.runTransaction((tx) async {
      final reqSnap = await tx.get(reqRef);
      if (!reqSnap.exists) throw Exception('Solicitud no encontrada');
      final data = reqSnap.data() as Map<String, dynamic>;
      if (data['status'] != 'pending') {
        throw Exception('La solicitud ya no está pendiente');
      }
      final fromUid = data['fromUid'] as String;
      final toUid = data['toUid'] as String;
      final now = FieldValue.serverTimestamp();
      tx.update(reqRef, {'status': 'accepted', 'updatedAt': now});
      // Add to both friends lists
      final f1 =
          _db.collection('users').doc(fromUid).collection('friends').doc(toUid);
      final f2 =
          _db.collection('users').doc(toUid).collection('friends').doc(fromUid);
      tx.set(f1, {'sinceAt': now});
      tx.set(f2, {'sinceAt': now});
    });
  }

  Future<void> declineFriendRequest(String requestId) async {
    final reqRef = _db.collection('friend_requests').doc(requestId);
    await reqRef.update(
        {'status': 'declined', 'updatedAt': FieldValue.serverTimestamp()});
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamFriends(String uid) {
    return _db.collection('users').doc(uid).collection('friends').snapshots();
  }
}
