/// Deterministic offline-capable Help / App Assistant chatbot (strictly non-medical).
class ChatbotFaqEntry {
  final List<String> keywords;
  final String questionExample;
  final String answer;

  const ChatbotFaqEntry({
    required this.keywords,
    required this.questionExample,
    required this.answer,
  });
}

class ChatbotService {
  static const List<ChatbotFaqEntry> knowledgeBase = [
    ChatbotFaqEntry(
      keywords: ['play', 'game', 'games', 'puzzle', 'match', 'recall'],
      questionExample: 'How do I play a game?',
      answer: 'Tap "Play Games" on the Home screen. Then choose one of the four games: Word Puzzle, Guess My Family Member, Memory Matching, or Object & Auditory Recall.',
    ),
    ChatbotFaqEntry(
      keywords: ['medicine', 'pill', 'tablet', 'dose', 'reminder'],
      questionExample: 'How do I add a medicine reminder?',
      answer: 'Open Medicine from the Home screen, tap "Add Medicine", and enter the medicine name, time, and instructions provided by your doctor or family.',
    ),
    ChatbotFaqEntry(
      keywords: ['task', 'tasks', 'walk', 'water', 'routine', 'chore'],
      questionExample: 'How do I check my daily tasks?',
      answer: 'Tap "My Tasks" on the Home screen to see daily activities like Morning Walk or Drink Water, and tap the checkbox when finished.',
    ),
    ChatbotFaqEntry(
      keywords: ['family', 'photo', 'photos', 'daughter', 'son', 'relative'],
      questionExample: 'Where are my family photos?',
      answer: 'Open "My Family" from the Home screen to view verified photos, names, relationships, and voice notes of your loved ones.',
    ),
    ChatbotFaqEntry(
      keywords: ['text', 'size', 'font', 'contrast', 'motion', 'language', 'setting', 'settings'],
      questionExample: 'How can I change the text size?',
      answer: 'Open Settings from the Home screen. You can adjust Text Size, turn High Contrast ON/OFF, turn Reduce Motion ON/OFF, or change Language.',
    ),
    ChatbotFaqEntry(
      keywords: ['caretaker', 'caregiver', 'link', 'code', 'connect'],
      questionExample: 'How do I connect with my caretaker?',
      answer: 'Share your Patient Link Code shown in Settings with your caretaker or community health worker so they can link your account safely.',
    ),
    ChatbotFaqEntry(
      keywords: ['offline', 'internet', 'sync', 'wifi', 'network'],
      questionExample: 'Does this app work without internet?',
      answer: 'Yes! Games, reminders, family photos, and this Help assistant work offline. Your progress is saved locally and syncs automatically when internet returns.',
    ),
  ];

  static const List<String> _medicalKeywords = [
    'diagnose',
    'dementia',
    'alzheimer',
    'cure',
    'symptom',
    'prescribe',
    'prescription',
    'dosage recommend',
    'sick',
    'pain',
  ];

  String reply(String userInput) {
    final normalized = userInput.toLowerCase().trim();
    if (normalized.isEmpty) {
      return 'Please tap one of the quick questions below or type what you need help with in the app.';
    }

    for (final medWord in _medicalKeywords) {
      if (normalized.contains(medWord)) {
        return 'I am an app guide only and cannot provide medical advice or diagnoses. Please speak with a qualified doctor or healthcare professional, or ask your caretaker for help.';
      }
    }

    int bestScore = 0;
    ChatbotFaqEntry? bestEntry;
    for (final entry in knowledgeBase) {
      var score = 0;
      for (final kw in entry.keywords) {
        if (normalized.contains(kw)) score++;
      }
      if (score > bestScore) {
        bestScore = score;
        bestEntry = entry;
      }
    }

    if (bestEntry != null) return bestEntry.answer;

    return 'I can help you navigate SmritiNER: playing games, adding medicine reminders, checking daily tasks, viewing My Family photos, or changing Settings.';
  }
}
