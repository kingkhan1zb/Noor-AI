import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'bootstrap.dart';
import 'core/config/env.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/ai_repository_impl.dart';
import 'data/repositories/quran_asset_repository.dart';
import 'data/repositories/study_repository_impl.dart';
import 'data/sources/llm_client.dart';
import 'data/sources/supabase_media_source.dart';
import 'state/ai_controller.dart';
import 'state/audio_controller.dart';
import 'state/auth_controller.dart';
import 'state/media_controller.dart';
import 'state/settings_controller.dart';
import 'state/study_controller.dart';
import 'presentation/screens/auth_screen.dart';
import 'presentation/shell.dart';

class NoorApp extends StatefulWidget {
  const NoorApp({super.key, required this.bootstrap});

  final AppBootstrap bootstrap;

  @override
  State<NoorApp> createState() => _NoorAppState();
}

class _NoorAppState extends State<NoorApp> {
  late final QuranAssetRepository _quran;
  late final StudyRepositoryImpl _repository;
  late final AiRepositoryImpl _aiRepository;
  late final StudyController _study;
  late final SettingsController _settings;
  late final AudioController _audio;
  late final AiController _ai;
  late final AuthController _auth;
  late final MediaController _media;

  @override
  void initState() {
    super.initState();
    _quran = QuranAssetRepository();
    _repository = StudyRepositoryImpl(widget.bootstrap.dataSource);
    _aiRepository = AiRepositoryImpl(
      client: LlmClient(EnvConfig.llm),
      study: _repository,
      quran: _quran,
    );
    _study = StudyController(quran: _quran, repository: _repository);
    _settings = SettingsController(_repository);
    _audio = AudioController();
    _ai = AiController(repository: _aiRepository, study: _repository, quran: _quran);
    _auth = AuthController(
      widget.bootstrap.auth,
      onUserChanged: (uid) async {
        await _study.hydrate(uid);
        _settings.sync();
        await _ai.load();
      },
    );
    _media = MediaController(
      SupabaseMediaSource(enabled: widget.bootstrap.supabaseReady),
    );
    _auth.start();
    _study.loadQuran();
    _media.load();
  }

  @override
  void dispose() {
    _media.dispose();
    _auth.dispose();
    _ai.dispose();
    _audio.dispose();
    _settings.dispose();
    _study.dispose();
    super.dispose();
  }

  ThemeMode _themeMode(String value) => switch (value) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider.value(value: _study),
        ChangeNotifierProvider.value(value: _settings),
        ChangeNotifierProvider.value(value: _audio),
        ChangeNotifierProvider.value(value: _ai),
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProvider.value(value: _media),
      ],
      child: Consumer2<SettingsController, AuthController>(
        builder: (context, settings, auth, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Noor AI',
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            themeMode: _themeMode(settings.themeMode),
            home: auth.user == null ? const AuthScreen() : const MainShell(),
          );
        },
      ),
    );
  }
}
