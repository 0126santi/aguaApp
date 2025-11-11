import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firestore_service.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? user;

  AuthService() {
    _auth.authStateChanges().listen((u) {
      user = u;
      notifyListeners();
    });
  }

  Future<UserCredential> signIn(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      user = cred.user;
      notifyListeners();
      return cred;
    } on FirebaseAuthException catch (e) {
      // Re-throw to allow UI-friendly mapping without leaking raw messages
      throw e;
    }
  }

  Future<UserCredential> register(String email, String password) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      user = cred.user;
      notifyListeners();
      return cred;
    } on FirebaseAuthException catch (e) {
      throw e;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    user = null;
    notifyListeners();
  }

  // Google Sign-In (Android/iOS) y fallback Web (popup)
  Future<UserCredential?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        final cred = await _auth.signInWithPopup(provider);
        user = cred.user;
        // Ensure Firestore user doc exists for web sign-in
        await _ensureUserDoc();
        notifyListeners();
        return cred;
      }

      final GoogleSignInAccount? gUser = await GoogleSignIn().signIn();
      if (gUser == null) return null; // usuario canceló
      final GoogleSignInAuthentication gAuth = await gUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: gAuth.accessToken,
        idToken: gAuth.idToken,
      );
      final cred = await _auth.signInWithCredential(credential);
      user = cred.user;
      // Ensure Firestore user doc exists for mobile sign-in
      await _ensureUserDoc();
      notifyListeners();
      return cred;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _ensureUserDoc() async {
    final u = _auth.currentUser;
    if (u == null) return;
    final fs = FirestoreService();
    final snap = await fs.getUserDoc(u.uid);
    if (snap.exists) return;
    // Generate a username proposal from email/displayName
    String base = '';
    final email = u.email ?? '';
    if (email.isNotEmpty) {
      base = email.split('@').first;
    } else if ((u.displayName ?? '').isNotEmpty) {
      base = u.displayName!.replaceAll(RegExp(r'\s+'), '_');
    } else {
      base = 'user';
    }
    base = base.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    if (base.length < 3) base = 'user_${u.uid.substring(0, 5)}';

    String candidate = base;
    int i = 0;
    while (await fs.isUsernameTaken(candidate)) {
      i++;
      if (i > 999) break;
      candidate = '${base}_$i';
    }

    await fs.createUserDoc(
      uid: u.uid,
      email: email,
      displayName: u.displayName ?? '',
      username: candidate,
    );
  }
}
