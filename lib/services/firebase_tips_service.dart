import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/public_tip.dart';
import 'firebase_bootstrap.dart';
import 'public_tips_service.dart';
import 'settings_service.dart';

class FirebaseTipsException implements Exception {
  final String message;
  const FirebaseTipsException(this.message);

  @override
  String toString() => message;
}

/// Manages Firebase Auth admin verification and Cloud Firestore CRUD for
/// `public_tips`, with automatic offline Hive cache fallback.
///
/// Security enforcement is ALWAYS handled server-side by `firestore.rules`.
/// Client-side `isAdmin` only controls admin UI visibility.
class FirebaseTipsService {
  static final FirebaseTipsService instance = FirebaseTipsService._internal();
  FirebaseTipsService._internal();

  static const String tipsCollection = 'public_tips';
  static const String adminsCollection = 'admins';
  static const Duration _timeout = Duration(seconds: 10);

  final ValueNotifier<bool> isAdminNotifier = ValueNotifier<bool>(false);
  StreamSubscription<User?>? _authSub;
  String _lastAdminCheckError = '';

  bool get isAvailable => FirebaseBootstrap.isInitialized;

  bool get initFailed => FirebaseBootstrap.initStatus == 'init_failed';

  List<String> get missingConfigKeys => FirebaseBootstrap.missingRequiredKeys;

  bool get hasStorageBucket => FirebaseBootstrap.hasStorageBucket;

  String get initErrorDetail => FirebaseBootstrap.initErrorDetail;

  User? get currentUser {
    if (!isAvailable) return null;
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  bool get isSignedIn => currentUser != null;

  bool get isAdmin => isAdminNotifier.value;

  String get adminEmail => currentUser?.email?.trim() ?? '';

  void startAuthListener() {
    if (!isAvailable || _authSub != null) return;
    try {
      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user == null) {
          isAdminNotifier.value = false;
        } else {
          unawaited(refreshAdminStatus(user: user));
        }
      });
      unawaited(refreshAdminStatus());
    } catch (_) {
      isAdminNotifier.value = false;
    }
  }

  Future<bool> refreshAdminStatus({User? user, bool forceRefresh = false}) async {
    _lastAdminCheckError = '';
    if (!isAvailable) {
      isAdminNotifier.value = false;
      return false;
    }
    final activeUser = user ?? currentUser;
    if (activeUser == null) {
      isAdminNotifier.value = false;
      return false;
    }

    try {
      final tokenResult = await activeUser.getIdTokenResult(forceRefresh);
      if (tokenResult.claims?['admin'] == true) {
        isAdminNotifier.value = true;
        return true;
      }

      final adminDoc = await FirebaseFirestore.instance
          .collection(adminsCollection)
          .doc(activeUser.uid)
          .get()
          .timeout(_timeout);
      final data = adminDoc.data();
      final allowed = adminDoc.exists && (data?['active'] == true);
      if (!allowed) {
        _lastAdminCheckError = adminDoc.exists
            ? 'admins/${activeUser.uid} ডকুমেন্টে active: true নেই।'
            : 'admins/${activeUser.uid} ডকুমেন্টটি পাওয়া যায়নি এবং admin custom claim নেই।';
      }
      isAdminNotifier.value = allowed;
      return allowed;
    } on FirebaseException catch (e) {
      final msg = (e.message ?? '').trim();
      _lastAdminCheckError = msg.isNotEmpty
          ? 'Firestore যাচাই ত্রুটি (${e.code}): $msg'
          : 'Firestore যাচাই ত্রুটি (${e.code})।';
      debugPrint(
        '[FirebaseAdminAuth] refreshAdminStatus FirebaseException code=${e.code} message=$msg',
      );
      isAdminNotifier.value = false;
      return false;
    } catch (e) {
      _lastAdminCheckError = 'অ্যাডমিন যাচাই ত্রুটি (${e.runtimeType}): $e';
      debugPrint('[FirebaseAdminAuth] refreshAdminStatus error: $e');
      // Fail closed for admin write UI if offline or denied.
      isAdminNotifier.value = false;
      return false;
    }
  }

  Future<bool> signInAdmin({
    required String email,
    required String password,
  }) async {
    if (!isAvailable) {
      final missing = missingConfigKeys;
      if (missing.isNotEmpty) {
        throw FirebaseTipsException(
          'এই বিল্ডে Firebase কনফিগার করা নেই। ফাঁকা কী: ${missing.join(', ')}।',
        );
      }
      final detail = initErrorDetail.trim();
      throw FirebaseTipsException(
        detail.isNotEmpty
            ? 'এই বিল্ডে Firebase চালু করা যায়নি।\n$detail'
            : 'এই বিল্ডে Firebase চালু করা যায়নি। README নির্দেশনা অনুযায়ী FIREBASE_* যাচাই করুন।',
      );
    }

    try {
      final cred = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: email.trim(),
            password: password,
          )
          .timeout(_timeout);
      final adminAllowed = await refreshAdminStatus(
        user: cred.user,
        forceRefresh: true,
      );
      if (!adminAllowed) {
        await FirebaseAuth.instance.signOut();
        isAdminNotifier.value = false;
        final detail = _lastAdminCheckError.trim();
        throw FirebaseTipsException(
          detail.isNotEmpty
              ? 'এই অ্যাকাউন্টে অ্যাডমিন প্রকাশের অনুমতি নেই।\n$detail'
              : 'এই অ্যাকাউন্টে অ্যাডমিন প্রকাশের অনুমতি নেই (Firestore rules / admins অনুমতি যাচাই করুন)।',
        );
      }
      return true;
    } on FirebaseTipsException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      final msg = (e.message ?? '').trim();
      debugPrint(
        '[FirebaseAdminAuth] signInWithEmailAndPassword code=${e.code} message=$msg',
      );
      throw FirebaseTipsException(formatAuthError(e.code, message: msg));
    } on FirebaseException catch (e) {
      final msg = (e.message ?? '').trim();
      debugPrint(
        '[FirebaseAdminAuth] signInWithEmailAndPassword FirebaseException plugin=${e.plugin} code=${e.code} message=$msg',
      );
      throw FirebaseTipsException(formatAuthError(e.code, message: msg));
    } on TimeoutException {
      debugPrint('[FirebaseAdminAuth] signInWithEmailAndPassword timed out');
      throw const FirebaseTipsException(
        'অ্যাডমিন লগইন রিকোয়েস্টের সময় শেষ হয়েছে (timeout)। ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।',
      );
    } catch (e) {
      debugPrint(
        '[FirebaseAdminAuth] signInWithEmailAndPassword unexpected ${e.runtimeType}: $e',
      );
      throw FirebaseTipsException(
        'অ্যাডমিন লগইন করা যায়নি।\n${e.runtimeType}: $e',
      );
    }
  }

  Future<void> signOutAdmin() async {
    if (!isAvailable) {
      isAdminNotifier.value = false;
      return;
    }
    try {
      await FirebaseAuth.instance.signOut();
    } finally {
      isAdminNotifier.value = false;
    }
  }

  /// Fetches public tips from Cloud Firestore (with offline cache fallback).
  /// Falls back cleanly to GitHub raw JSON + Hive cache if Firebase is not
  /// initialized in this build.
  Future<PublicTipsResult> fetchPublicTips() async {
    if (!isAvailable) {
      return PublicTipsService.instance.fetchTips();
    }

    final cached = PublicTipsService.instance.loadCachedTips();
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection(tipsCollection)
          .orderBy('date', descending: true)
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(_timeout);

      final tips = snapshot.docs
          .map((doc) => PublicTip.fromFirestore(doc.id, doc.data()))
          .where((t) => t.title.isNotEmpty || t.content.isNotEmpty)
          .toList();

      if (tips.isEmpty && snapshot.metadata.isFromCache && cached.tips.isNotEmpty) {
        return PublicTipsResult(
          tips: cached.tips,
          fetchedAt: cached.fetchedAt,
          fromCache: true,
          errorMessage: 'ইন্টারনেট সংযোগ নেই — অফলাইনে সংরক্ষিত টিপস দেখানো হচ্ছে।',
        );
      }

      if (tips.isEmpty) {
        // When Firestore collection is still empty, keep existing public feed usable.
        final fallback = await PublicTipsService.instance.fetchTips();
        if (fallback.tips.isNotEmpty) return fallback;
      }

      final now = DateTime.now();
      final encoded = jsonEncode({
        'version': 2,
        'tips': tips.map((t) => t.toJson()).toList(),
      });
      await SettingsService.instance.setCachedPublicTips(
        jsonBody: encoded,
        fetchedAt: now,
      );

      return PublicTipsResult(
        tips: tips,
        fetchedAt: now,
        fromCache: snapshot.metadata.isFromCache,
      );
    } on FirebaseException catch (e) {
      final cacheFallback = await _tryFirestoreCacheFallback(cached);
      if (cacheFallback != null) return cacheFallback;
      return PublicTipsResult(
        tips: cached.tips,
        fetchedAt: cached.fetchedAt,
        fromCache: true,
        errorMessage: cached.tips.isNotEmpty
            ? '${_firestoreErrorBn(e.code)} — সংরক্ষিত টিপস দেখানো হচ্ছে।'
            : _firestoreErrorBn(e.code),
      );
    } catch (_) {
      final cacheFallback = await _tryFirestoreCacheFallback(cached);
      if (cacheFallback != null) return cacheFallback;
      return PublicTipsResult(
        tips: cached.tips,
        fetchedAt: cached.fetchedAt,
        fromCache: true,
        errorMessage: cached.tips.isNotEmpty
            ? 'ইন্টারনেট সংযোগ নেই — অফলাইনে সংরক্ষিত টিপস দেখানো হচ্ছে।'
            : 'টিপস লোড করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।',
      );
    }
  }

  Future<PublicTipsResult?> _tryFirestoreCacheFallback(
    PublicTipsResult hiveCached,
  ) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection(tipsCollection)
          .orderBy('date', descending: true)
          .get(const GetOptions(source: Source.cache));
      final tips = snap.docs
          .map((doc) => PublicTip.fromFirestore(doc.id, doc.data()))
          .where((t) => t.title.isNotEmpty || t.content.isNotEmpty)
          .toList();
      if (tips.isNotEmpty) {
        return PublicTipsResult(
          tips: tips,
          fetchedAt: hiveCached.fetchedAt,
          fromCache: true,
          errorMessage: 'ইন্টারনেট সংযোগ নেই — অফলাইনে সংরক্ষিত টিপস দেখানো হচ্ছে।',
        );
      }
    } catch (_) {
      // Fall through to Hive cache fallback.
    }
    return null;
  }

  Future<void> publishTip({
    required String title,
    required String content,
    String titleEn = '',
    String bodyEn = '',
    required String category,
    required String author,
    required String dateIso,
  }) async {
    final user = _requireAdminUser();
    final tip = PublicTip(
      id: '',
      title: title,
      content: content,
      titleBn: title,
      bodyBn: content,
      titleEn: titleEn,
      bodyEn: bodyEn,
      category: category,
      author: author,
      date: dateIso,
      source: 'manual',
      createdByUid: user.uid,
    );
    try {
      await FirebaseFirestore.instance
          .collection(tipsCollection)
          .add(tip.toFirestoreMap(uid: user.uid, isNew: true))
          .timeout(_timeout);
    } on FirebaseException catch (e) {
      throw FirebaseTipsException(_firestoreErrorBn(e.code));
    } catch (_) {
      throw const FirebaseTipsException(
        'টিপস প্রকাশ করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।',
      );
    }
  }

  Future<void> updateTip(PublicTip tip) async {
    final user = _requireAdminUser();
    if (tip.id.trim().isEmpty) {
      throw const FirebaseTipsException('অবৈধ টিপস আইডি।');
    }
    try {
      await FirebaseFirestore.instance
          .collection(tipsCollection)
          .doc(tip.id)
          .update(tip.toFirestoreMap(uid: user.uid, isNew: false))
          .timeout(_timeout);
    } on FirebaseException catch (e) {
      throw FirebaseTipsException(_firestoreErrorBn(e.code));
    } catch (_) {
      throw const FirebaseTipsException(
        'টিপস আপডেট করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।',
      );
    }
  }

  Future<void> deleteTip(String tipId) async {
    _requireAdminUser();
    if (tipId.trim().isEmpty) {
      throw const FirebaseTipsException('অবৈধ টিপস আইডি।');
    }
    try {
      await FirebaseFirestore.instance
          .collection(tipsCollection)
          .doc(tipId)
          .delete()
          .timeout(_timeout);
    } on FirebaseException catch (e) {
      throw FirebaseTipsException(_firestoreErrorBn(e.code));
    } catch (_) {
      throw const FirebaseTipsException(
        'টিপস মুছে ফেলা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।',
      );
    }
  }

  User _requireAdminUser() {
    if (!isAvailable) {
      final missing = missingConfigKeys;
      if (missing.isNotEmpty) {
        throw FirebaseTipsException(
          'এই বিল্ডে Firebase কনফিগার করা নেই। ফাঁকা কী: ${missing.join(', ')}।',
        );
      }
      throw const FirebaseTipsException(
        'এই বিল্ডে Firebase চালু করা যায়নি।',
      );
    }
    final user = currentUser;
    if (user == null || !isAdmin) {
      throw const FirebaseTipsException(
        'শুধুমাত্র অনুমোদিত অ্যাডমিন টিপস প্রকাশ, সম্পাদনা বা মুছতে পারবেন।',
      );
    }
    return user;
  }

  /// Formats a Firebase Auth error into Bengali while preserving the exact
  /// `code` and non-empty `message` for troubleshooting (for example `unknown`).
  static String formatAuthError(String code, {String? message}) {
    final safeCode = code.trim().isEmpty ? 'unknown' : code.trim();
    final safeMsg = (message ?? '').trim();
    final detail =
        safeMsg.isNotEmpty ? 'code: $safeCode\nmessage: $safeMsg' : 'code: $safeCode';

    switch (safeCode) {
      case 'invalid-email':
        return 'ইমেইল ঠিকানাটি সঠিক নয়।\n$detail';
      case 'user-disabled':
        return 'এই অ্যাডমিন অ্যাকাউন্টটি নিষ্ক্রিয় করা হয়েছে।\n$detail';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'ইমেইল বা পাসওয়ার্ড সঠিক নয়।\n$detail';
      case 'too-many-requests':
        return 'অনেকবার চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।\n$detail';
      case 'network-request-failed':
        return 'ইন্টারনেট সংযোগ নেই। অনলাইনে এসে আবার চেষ্টা করুন।\n$detail';
      case 'operation-not-allowed':
        return 'Firebase Console-এ Email/Password লগইন চালু করা নেই।\n$detail';
      default:
        return 'অ্যাডমিন লগইন ব্যর্থ হয়েছে।\n$detail';
    }
  }

  String _firestoreErrorBn(String code) {
    switch (code) {
      case 'permission-denied':
        return 'এই কাজের জন্য আপনার অ্যাডমিন অনুমতি নেই।';
      case 'unauthenticated':
        return 'অনুগ্রহ করে অ্যাডমিন অ্যাকাউন্টে লগইন করুন।';
      case 'unavailable':
        return 'ইন্টারনেট সংযোগ নেই বা সার্ভার সাময়িকভাবে পাওয়া যাচ্ছে না।';
      case 'not-found':
        return 'টিপসটি আর খুঁজে পাওয়া যায়নি।';
      default:
        return 'টিপস সংযোগে সমস্যা হয়েছে ($code)।';
    }
  }
}
