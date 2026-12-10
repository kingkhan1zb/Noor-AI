import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/env.dart';
import 'data/sources/auth_service.dart';
import 'data/sources/firestore_study_data_source.dart';
import 'data/sources/in_memory_study_data_source.dart';
import 'data/sources/study_remote_data_source.dart';

class AppBootstrap {
  const AppBootstrap({
    required this.auth,
    required this.dataSource,
    required this.firebaseReady,
    this.supabaseReady = false,
    this.message = '',
  });

  final AuthService auth;
  final StudyRemoteDataSource dataSource;
  final bool firebaseReady;

  /// True when Supabase initialised and an anonymous storage identity exists.
  final bool supabaseReady;
  final String message;
}

Future<AppBootstrap> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final options = EnvConfig.firebaseOptions;
  final supabaseReady = await _initSupabase();

  if (EnvConfig.forceDemoMode || options == null) {
    return AppBootstrap(
      auth: AuthService(null),
      dataSource: InMemoryStudyDataSource(),
      firebaseReady: false,
      supabaseReady: supabaseReady,
      message: options == null
          ? 'Firebase config not found — running in offline demo mode.'
          : 'Demo mode requested by configuration.',
    );
  }

  try {
    await Firebase.initializeApp(options: options);
    final firestore = FirebaseFirestore.instance;
    await FirestoreStudyDataSource.configurePersistence(firestore);
    return AppBootstrap(
      auth: AuthService(FirebaseAuth.instance),
      dataSource: FirestoreStudyDataSource(firestore),
      firebaseReady: true,
      supabaseReady: supabaseReady,
    );
  } on Object catch (error) {
    return AppBootstrap(
      auth: AuthService(null),
      dataSource: InMemoryStudyDataSource(),
      firebaseReady: false,
      supabaseReady: supabaseReady,
      message: 'Firebase unavailable ($error) — running in offline demo mode.',
    );
  }
}

/// Supabase is initialised independently of Firebase so storage features work
/// even in offline demo mode. Anonymous auth gives a stable `auth.uid()` that
/// the storage RLS policies use to scope files to their owner.
Future<bool> _initSupabase() async {
  if (!EnvConfig.supabaseConfigured) return false;
  try {
    if (!_supabaseInitialized()) {
      await Supabase.initialize(
        url: EnvConfig.supabaseUrl,
        publishableKey: EnvConfig.supabaseKey,
      );
    }
    final auth = Supabase.instance.client.auth;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
    return auth.currentUser != null;
  } on Object catch (_) {
    return false;
  }
}

bool _supabaseInitialized() {
  try {
    return Supabase.instance.isInitialized;
  } on Object {
    return false;
  }
}
