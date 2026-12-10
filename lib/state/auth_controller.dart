import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/sources/auth_service.dart';
import '../domain/entities/app_user.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._service, {required this.onUserChanged});

  final AuthService _service;
  final Future<void> Function(String uid) onUserChanged;

  StreamSubscription<NoorUser?>? _subscription;
  NoorUser? _user;
  bool _busy = false;
  String? _error;

  NoorUser? get user => _user;
  bool get busy => _busy;
  String? get error => _error;
  bool get isDemo => _user?.isDemo ?? _service.isDemo;

  Future<void> start() async {
    await _subscription?.cancel();
    _subscription = _service.authStateChanges().listen((user) {
      _user = user;
      notifyListeners();
      if (user != null) {
        unawaited(onUserChanged(user.uid).catchError((Object error) {
          _error = error.toString();
          notifyListeners();
        }));
      }
    });
  }

  Future<void> signInAnonymously() => _run(() => _service.signInAnonymously());

  Future<void> signIn(String email, String password) =>
      _run(() => _service.signInWithEmail(email, password));

  Future<void> register(String email, String password) =>
      _run(() => _service.registerWithEmail(email, password));

  Future<void> signOut() async {
    _busy = true;
    notifyListeners();
    try {
      await _service.signOut();
      _user = null;
    } on Object catch (error) {
      _error = error.toString();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> _run(Future<NoorUser> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await action();
    } on Object catch (error) {
      _error = error.toString();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
