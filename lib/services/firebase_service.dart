import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  static bool get isLoggedIn => _auth.currentUser != null;
  static User? get currentUser => _auth.currentUser;

  // إنشاء مستخدم
  Future<void> register({
    required String firstName,
    required String lastName,
    required String country,
    required String city,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);

    final uid = cred.user!.uid;
    await _db.collection('users').doc(uid).set({
      'firstName': firstName,
      'secondName': lastName,
      'email': email,
      'location': {'country': country, 'city': city},
      'photoUrl': '',
      'rating': 0.0,
      'ratingsCount': 0,
      'skills': <String>[],
      'items': <Map<String, dynamic>>[],
      'exchanges': <Map<String, dynamic>>[],
      'fcmToken': null,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // تسجيل دخول بالبريد
  Future<void> loginWithEmail(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  // تسجيل Google
  Future<void> loginWithGoogle() async {
    final g = GoogleSignIn();
    final user = await g.signIn();
    if (user == null) return;
    final auth = await user.authentication;
    final cred = GoogleAuthProvider.credential(
      accessToken: auth.accessToken,
      idToken: auth.idToken,
    );
    final res = await _auth.signInWithCredential(cred);

    // إنشاء مستند user لو جديد
    final u = res.user!;
    final doc = _db.collection('users').doc(u.uid);
    final snapshot = await doc.get();
    if (!snapshot.exists) {
      await doc.set({
        'firstName': u.displayName?.split(' ').first ?? '',
        'secondName': u.displayName?.split(' ').skip(1).join(' ') ?? '',
        'email': u.email,
        'location': {'country': 'العراق', 'city': 'بغداد'},
        'photoUrl': u.photoURL ?? '',
        'rating': 0.0,
        'ratingsCount': 0,
        'skills': <String>[],
        'items': <Map<String, dynamic>>[],
        'exchanges': <Map<String, dynamic>>[],
        'fcmToken': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    try { await GoogleSignIn().signOut(); } catch (_) {}
  }

  // حفظ رمز تحقق (محاكاة الإيميل المجاني)
  Future<String> issueEmailCode({required String email, required String purpose, required String uid}) async {
    final code = (100000 + (DateTime.now().millisecondsSinceEpoch % 900000)).toString(); // 6 digits
    await _db.collection('emailCodes').doc(uid).set({
      'email': email,
      'code': code,
      'purpose': purpose, // 'verify' | 'reset'
      'createdAt': FieldValue.serverTimestamp(),
    });
    return code;
  }

  Future<bool> verifyEmailCode({required String uid, required String code, required String purpose}) async {
    final snap = await _db.collection('emailCodes').doc(uid).get();
    if (!snap.exists) return false;
    final data = snap.data()!;
    if (data['purpose'] != purpose) return false;
    if (data['code'] != code) return false;
    // (اختياري) تحقّق من العمر < 10 دقائق
    await _db.collection('emailCodes').doc(uid).delete();
    return true;
  }

  Future<void> updatePassword(String newPassword) async {
    await _auth.currentUser!.updatePassword(newPassword);
  }

  // حفظ FCM token
  Future<void> saveFcmToken(String? token) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).set({'fcmToken': token}, SetOptions(merge: true));
  }

  // إضافة هذه الدوال في نهاية الملف قبل القوس الأخير

  // إنشاء دردشة جديدة
  Future<String> createChat({
    required String postId,
    required String postOwnerId,
    required String requesterId,
    required String postTitle,
  }) async {
    final chatRef = await _db.collection('chats').add({
      'postId': postId,
      'postOwnerId': postOwnerId,
      'requesterId': requesterId,
      'postTitle': postTitle,
      'participants': [postOwnerId, requesterId],
      'lastMessage': '',
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return chatRef.id;
  }

  // إنشاء تبادل جديد
  Future<void> createExchange({
    required String chatId,
    required List<String> participants,
    required String postId,
    required String status,
  }) async {
    await _db.collection('exchanges').doc(chatId).set({
      'chatId': chatId,
      'postId': postId,
      'participants': participants,
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // إرسال رسالة
  Future<void> sendMessage({
    required String chatId,
    required String text,
  }) async {
    final message = {
      'from': currentUser!.uid,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    };
    
    await _db.collection('chats').doc(chatId).collection('messages').add(message);
    
    await _db.collection('chats').doc(chatId).update({
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
