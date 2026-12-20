import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store.dart';

/// The one group this phone belongs to (shared stock with family or shop).
final GroupService group = GroupService();

/// Groups live in Firestore (see firestore.rules):
///   groups/{gid}  → { name, code, members: [uid] }
///   invites/{code} → { groupId }
class GroupService extends ChangeNotifier {
  static const _prefKey = 'group_id_v1';
  // No 0, O, 1 or I, so the code is easy to read out loud.
  static const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  String? groupId;
  String? groupName;
  String? inviteCode;
  bool busy = false;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Restores the saved group. Offline or on error, the saved id is kept.
  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      groupId = p.getString(_prefKey);
      store.useGroup(groupId);
      if (groupId != null) await _fetch();
    } catch (_) {
      // Offline. We still know the group id, so details come back later.
    }
    notifyListeners();
  }

  /// Creates a group with this user as its only member. Returns an error message or null.
  Future<String?> create(String name) {
    final uid = _uid;
    if (uid == null) return Future.value('Pehle login ho jaye, phir group banayein.');
    return _run(() async {
      final gid = _db.collection('groups').doc().id;
      final code = _newCode();
      // Group first: the invite rule checks that the group exists.
      await _db.collection('groups').doc(gid).set({
        'name': name,
        'code': code,
        'members': [uid],
      });
      await _db.collection('invites').doc(code).set({'groupId': gid});
      groupId = gid;
      groupName = name;
      inviteCode = code;
      await _save();
      store.useGroup(gid);
    });
  }

  /// Joins the group that owns this invite code. Returns an error message or null.
  Future<String?> join(String rawCode) {
    final uid = _uid;
    if (uid == null) return Future.value('Pehle login ho jaye, phir join karein.');
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return Future.value('Code likhein.');
    return _run(() async {
      final invite = await _db.collection('invites').doc(code).get();
      final gid = invite.data()?['groupId'] as String?;
      if (gid == null) throw 'Ye code galat hai.';
      await _db.collection('groups').doc(gid).update({
        'members': FieldValue.arrayUnion([uid]),
      });
      groupId = gid;
      await _fetch();
      await _save();
      store.useGroup(gid);
    });
  }

  /// Removes this user from the group and forgets it on this phone.
  Future<String?> leave() {
    final uid = _uid;
    final gid = groupId;
    if (uid == null || gid == null) return Future.value(null);
    return _run(() async {
      await _db.collection('groups').doc(gid).update({
        'members': FieldValue.arrayRemove([uid]),
      });
      await _forget();
    });
  }

  Future<void> _fetch() async {
    final snap = await _db.collection('groups').doc(groupId).get();
    final data = snap.data();
    if (data == null) {
      await _forget();
      return;
    }
    groupName = data['name'] as String?;
    inviteCode = data['code'] as String?;
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    if (groupId != null) await p.setString(_prefKey, groupId!);
  }

  Future<void> _forget() async {
    store.useGroup(null);
    groupId = null;
    groupName = null;
    inviteCode = null;
    final p = await SharedPreferences.getInstance();
    await p.remove(_prefKey);
  }

  /// Runs one action with the busy flag set. Returns a message to show, or null on success.
  Future<String?> _run(Future<void> Function() action) async {
    busy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } on FirebaseException catch (e) {
      return 'Firebase error: ${e.code}';
    } catch (e) {
      return e is String ? e : 'Kuch galat hua. Internet check karein.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  String _newCode() {
    final r = Random.secure();
    return List.generate(6, (_) => _codeChars[r.nextInt(_codeChars.length)]).join();
  }
}
