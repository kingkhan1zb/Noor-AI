import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_ai/core/config/env.dart';
import 'package:noor_ai/data/repositories/ai_repository_impl.dart';
import 'package:noor_ai/data/repositories/quran_asset_repository.dart';
import 'package:noor_ai/data/repositories/study_repository_impl.dart';
import 'package:noor_ai/data/sources/in_memory_study_data_source.dart';
import 'package:noor_ai/data/sources/llm_client.dart';
import 'package:noor_ai/presentation/screens/reading/reader_screen.dart';
import 'package:noor_ai/state/ai_controller.dart';
import 'package:noor_ai/state/audio_controller.dart';
import 'package:noor_ai/state/settings_controller.dart';
import 'package:noor_ai/state/study_controller.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reading flow shows verified RTL text and toggles bookmarks', (tester) async {
    final dataSource = InMemoryStudyDataSource(now: DateTime(2026, 1, 15));
    final repository = StudyRepositoryImpl(dataSource);
    final quran = QuranAssetRepository();
    await quran.load();
    await repository.hydrate('demo-user');

    final study = StudyController(quran: quran, repository: repository);
    await study.loadQuran();
    final settings = SettingsController(repository)..sync();
    final aiRepository = AiRepositoryImpl(
      client: LlmClient(LlmConfig(
        baseUrl: EnvConfig.llmBaseUrl,
        model: EnvConfig.llmModel,
        apiKey: '',
        maxTokens: 700,
        maxTokensField: 'max_tokens',
        temperature: 0.2,
        timeoutSeconds: 1,
        maxRetries: 0,
      )),
      study: repository,
      quran: quran,
    );
    final ai = AiController(repository: aiRepository, study: repository, quran: quran);
    final audio = AudioController(enableAudio: false);

    await tester.pumpWidget(
      MultiProvider(
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<StudyController>.value(value: study),
          ChangeNotifierProvider<SettingsController>.value(value: settings),
          ChangeNotifierProvider<AudioController>.value(value: audio),
          ChangeNotifierProvider<AiController>.value(value: ai),
        ],
        child: const MaterialApp(home: ReaderScreen(surahNumber: 112)),
      ),
    );
    await tester.pump();

    final arabic = find.byKey(const Key('arabic_6222'));
    expect(arabic, findsOneWidget);
    expect(find.ancestor(
      of: arabic,
      matching: find.byWidgetPredicate(
        (widget) => widget is Directionality && widget.textDirection == TextDirection.rtl,
      ),
    ), findsWidgets);

    final text = tester.widget<Text>(arabic);
    expect(text.style?.fontSize, settings.fontSize);

    expect(study.isBookmarked(6222), isTrue);
    await tester.tap(find.byKey(const Key('bookmark_6222')));
    await tester.pump();
    expect(study.isBookmarked(6222), isFalse);

    await tester.tap(find.byKey(const Key('bookmark_6222')));
    await tester.pump();
    expect(study.isBookmarked(6222), isTrue);

    final targetVerse = find.byKey(const Key('verse_6223'));
    await tester.ensureVisible(targetVerse);
    await tester.pump();
    await tester.tap(targetVerse);
    await tester.pump();
    expect(study.lastRead?.globalNumber, 6223);
  });
}
