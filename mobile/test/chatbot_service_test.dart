import 'package:flutter_test/flutter_test.dart';
import 'package:smriti_ner/services/chatbot_service.dart';

void main() {
  final bot = ChatbotService();

  test('Chatbot answers app navigation and medicine questions', () {
    expect(bot.reply('How do I play a game?'), contains('Play Games'));
    expect(bot.reply('How do I add a medicine reminder?'), contains('Add Medicine'));
    expect(bot.reply('Where are my family photos?'), contains('My Family'));
    expect(bot.reply('How can I change the text size?'), contains('Settings'));
  });

  test('Chatbot refuses medical diagnosis or prescription queries safely', () {
    final reply = bot.reply('Can you diagnose dementia from my score?');
    expect(reply.toLowerCase(), contains('cannot provide medical advice'));
  });
}
