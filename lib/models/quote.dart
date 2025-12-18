class Quote {
  final int id;
  final String text;
  final String correctSeries;
  final List<String> options;
  final int? season;
  final int? episode;
  final String? character;

  Quote({
    required this.id,
    required this.text,
    required this.correctSeries,
    required this.options,
    this.season,
    this.episode,
    this.character,
  });

  // Método para crear un Quote desde JSON
  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      id: json['id'],
      text: json['text'],
      correctSeries: json['correctSeries'],
      options: List<String>.from(json['options']),
      season: json['season'],
      episode: json['episode'],
      character: json['character'],
    );
  }

  // Método para convertir a JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'correctSeries': correctSeries,
      'options': options,
      'season': season,
      'episode': episode,
      'character': character,
    };
  }
}
