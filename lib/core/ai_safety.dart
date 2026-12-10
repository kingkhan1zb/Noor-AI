/// Visible and programmatic AI safety boundaries for Noor AI.
library;

const String aiDisclaimer =
    'AI guidance is for study planning, pacing and Tajweed practice only. It is not a '
    'fatwa, tafsir or religious ruling. For religious questions, consult a qualified scholar.';

const String aiPromptDisclaimer =
    'The assistant must never write, translate, recite or reconstruct Quranic verses, and '
    'must not issue fatwas, tafsir or religious rulings. It must politely decline such '
    'questions and redirect the user to a qualified scholar.';

final RegExp _rulingPattern = RegExp(
  r'\b(fatwa|fatawa|ruling|haram|halal|permissible|forbidden|sinful|obligatory\s+(?:for|upon)\s+me|'
  r'tafsir|exegesis|interpret\s+(?:this|the)\s+(?:verse|ayah|quran)|is\s+(?:this|it)\s+allowed|'
  r'give\s+me\s+a\s+(?:religious|legal)\s+(?:ruling|answer)|شريعة|فتوى|حلال|حرام|تفسير)\b',
  caseSensitive: false,
);

final RegExp _scriptureGenerationPattern = RegExp(
  r'(?:write|generate|compose|quote|recite|translate|complete|give\s+me|produce|predict)\b.{0,60}'
  r'(?:\b(?:quran|koran|surah|ayah|verse|verses|ayat)\b|آية|سورة|القرآن)',
  caseSensitive: false,
);

final RegExp _arabicScriptPattern = RegExp(r'[\u0600-\u06FF]');

class SafetyDecision {
  const SafetyDecision({required this.blocked, required this.reason});

  final bool blocked;
  final String reason;

  static const allowed = SafetyDecision(blocked: false, reason: '');
}

/// Blocks requests that ask for religious authority or Quranic text before any
/// network call is made. This is intentionally conservative.
SafetyDecision checkStudyRequest(String input) {
  final text = input.trim();
  if (text.isEmpty) return const SafetyDecision(blocked: true, reason: 'Enter a study question first.');
  if (_scriptureGenerationPattern.hasMatch(text)) {
    return const SafetyDecision(
      blocked: true,
      reason: 'I cannot generate or translate Quranic text. Read it from the verified text in the app, and ask about study planning instead.',
    );
  }
  if (_rulingPattern.hasMatch(text)) {
    return const SafetyDecision(
      blocked: true,
      reason: 'I cannot give fatwa, tafsir or religious rulings. Please consult a qualified scholar. I can help with study planning and Tajweed practice.',
    );
  }
  return SafetyDecision.allowed;
}

/// defence in depth: reject any model response containing Arabic script, since
/// verified Quran text must never originate from an LLM.
bool containsArabicScript(String text) => _arabicScriptPattern.hasMatch(text);
