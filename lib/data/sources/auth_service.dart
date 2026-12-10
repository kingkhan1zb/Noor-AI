import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/app_user.dart';

class AuthService {
  AuthService(this._auth);

  final FirebaseAuth? _auth;

  bool get isDemo => _auth == null;

  Stream<NoorUser?> authStateChanges() {
    final auth = _auth;
    if (auth == null) {
      return Stream<NoorUser?>.value(const NoorUser(
        uid: 'demo-user',
        email: '',
        isDemo: true,
        isAnonymous: true,
      ));
    }
    return auth.authStateChanges().map(_mapUser);
  }

  NoorUser? _mapUser(User? user) {
    if (user == null) return null;
    return NoorUser(
      uid: user.uid,
      email: user.email ?? '',
      isDemo: false,
      isAnonymous: user.isAnonymous,
    );
  }

  Future<NoorUser> signInAnonymously() async {
    final auth = _auth;
    if (auth == null) return _demoUser;
    final credential = await auth.signInAnonymously();
    return _mapUser(credential.user)!;
  }

  Future<NoorUser> signInWithEmail(String email, String password) async {
    final auth = _auth;
    if (auth == null) return _demoUser;
    final credential = await auth.signInWithEmailAndPassword(email: email, password: password);
    return _mapUser(credential.user)!;
  }

  Future<NoorUser> registerWithEmail(String email, String password) async {
    final auth = _auth;
    if (auth == null) return _demoUser;
    final credential = await auth.createUserWithEmailAndPassword(email: email, password: password);
    return _mapUser(credential.user)!;
  }

  Future<void> signOut() => _auth?.signOut() ?? Future<void>.value();

  static const NoorUser _demoUser = NoorUser(
    uid: 'demo-user',
    email: '',
    isDemo: true,
    isAnonymous: true,
  );
}
