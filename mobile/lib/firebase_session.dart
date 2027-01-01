import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'api.dart';
import 'firebase_options.dart';

/// Firebase SDK owns persistence and refresh. The API receives ID tokens,
/// never the user's password, Firebase API key or an Admin service key.
class FirebaseSession implements FirebaseSessionProvider {
  FirebaseAuth? _auth;
  String? initializationFailure;
  @override
  bool get isReady => _auth != null;

  Future<void> initialize() async {
    try {
      const emulator = bool.fromEnvironment('SKINSIGHT_FIREBASE_EMULATOR');
      if (emulator) {
        // Only the dedicated, non-production local demo project.
        final app = await Firebase.initializeApp(
          demoProjectId: 'demo-skinsight',
        ).timeout(const Duration(seconds: 15));
        final auth = FirebaseAuth.instanceFor(app: app);
        await auth
            .useAuthEmulator('127.0.0.1', 9099)
            .timeout(const Duration(seconds: 10));
        await auth.authStateChanges().first.timeout(
          const Duration(seconds: 10),
        );
        _auth = auth;
      } else {
        final app = await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        ).timeout(const Duration(seconds: 15));
        final auth = FirebaseAuth.instanceFor(app: app);
        await auth.authStateChanges().first.timeout(
          const Duration(seconds: 10),
        );
        _auth = auth;
      }
    } catch (e) {
      initializationFailure = e is FirebaseException
          ? e.code
          : e.runtimeType.toString();
      // Never treat unconfigured Firebase as an authenticated identity.
      // The app can still provide guest quality checks.
      _auth = null;
    }
  }

  @override
  AccountSession? get account {
    final user = _auth?.currentUser;
    final email = user?.email;
    if (user == null || email == null) return null;
    final display = user.displayName?.trim();
    return AccountSession(
      name: display == null || display.isEmpty
          ? email.split('@').first
          : display,
      email: email,
    );
  }

  FirebaseAuth get _ready =>
      _auth ??
      (throw const ApiException(
        'Firebase is not configured. Complete the Firebase project setup.',
      ));

  @override
  Future<AccountSession> authenticate({
    required String email,
    required String password,
    String? name,
  }) async {
    try {
      final auth = _ready;
      if (name == null) {
        await auth.signInWithEmailAndPassword(email: email, password: password);
      } else {
        final credential = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        // Account was created even if updating the optional display name fails.
        try {
          await credential.user?.updateDisplayName(name);
        } on FirebaseAuthException {
          /* fall back to email until profile updated */
        }
      }
      return account ??
          (throw const ApiException('Firebase did not return an account.'));
    } on FirebaseAuthException catch (e) {
      throw ApiException(switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Email or password is incorrect.',
        'email-already-in-use' =>
          'An account could not be created. Try logging in.',
        'weak-password' => 'Choose a stronger password.',
        'invalid-email' => 'Enter a valid email address.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        'operation-not-allowed' =>
          'Enable Email/Password sign-in in the Firebase console.',
        'network-request-failed' => 'Check your internet connection.',
        _ => 'Firebase Authentication could not complete this request.',
      });
    }
  }

  @override
  Future<String> idToken() async {
    try {
      final token = await _ready.currentUser?.getIdToken();
      if (token == null || token.isEmpty) {
        throw const ApiException(
          'Sign in with Firebase before research analysis.',
        );
      }
      return token;
    } on FirebaseAuthException {
      throw const ApiException(
        'Firebase session expired. Sign out and sign in again.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    await _auth?.signOut();
  }

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _ready.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      // Avoid displaying whether an address has an account.
      if (e.code == 'user-not-found') return;
      throw const ApiException(
        'Firebase could not send the reset email. Try again later.',
      );
    }
  }
}
