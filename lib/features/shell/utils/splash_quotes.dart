import 'dart:math';

class SplashQuote {
  const SplashQuote({required this.text, required this.source});
  final String text;
  final String source;
}

const List<SplashQuote> _baseSplashQuotes = <SplashQuote>[
  SplashQuote(text: 'Aquecendo os pneus...', source: 'RacingTalk'),
  SplashQuote(text: 'Conferindo a pressão dos pneus...', source: 'RacingTalk'),
  SplashQuote(text: 'Abrindo o box...', source: 'RacingTalk'),
  SplashQuote(text: 'Rádio ligado. Pode falar.', source: 'RacingTalk'),
  SplashQuote(text: 'Alinhando no grid...', source: 'RacingTalk'),
];

List<SplashQuote> buildSplashQuotes() =>
    List<SplashQuote>.from(_baseSplashQuotes);

SplashQuote pickRandomSplashQuote() {
  final List<SplashQuote> quotes = buildSplashQuotes();
  final int quoteIndex = Random().nextInt(quotes.length);
  return quotes[quoteIndex];
}
