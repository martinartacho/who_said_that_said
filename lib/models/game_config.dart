class GameConfig {
  List<String> selectedSeries;
  String gameMode; // 'individual' o 'group'
  List<String> players;
  String difficulty;
  String timer; // 'sin tiempo', '15s', '30s', '45s'
  int questionCount; // 5, 10, 15, 20, 0 (sin límite)

  GameConfig({
    required this.selectedSeries,
    this.gameMode = 'individual',
    this.players = const [],
    this.difficulty = 'normal',
    this.timer = 'sin tiempo',
    this.questionCount = 5,
  });
}
