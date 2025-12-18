import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/quote.dart';

class QuoteService {
  // FUNCIÓN ÚNICA (elimina la segunda declaración)
  static Future<List<String>> getAvailableSeries() async {
    try {
      final jsonString = await rootBundle.loadString('assets/data/quotes.json');
      final jsonData = json.decode(jsonString);

      final List<dynamic> seriesJson = jsonData['series'];
      return seriesJson.map((s) => s['name'] as String).toList();
    } catch (e) {
      print('Error loading series: $e');
      return ["The Office", "Friends"];
    }
  }

  static Future<List<Quote>> loadQuotes() async {
    try {
      final jsonString = await rootBundle.loadString('assets/data/quotes.json');
      final jsonData = json.decode(jsonString);

      final List<dynamic> quotesJson = jsonData['quotes'];

      return quotesJson.map((json) {
        return Quote(
          id: json['id'],
          text: json['text'],
          correctSeries: json['correctSeries'],
          options: List<String>.from(json['options']),
          season: json['season'],
          episode: json['episode'],
          character: json['character'],
        );
      }).toList();
    } catch (e) {
      print('Error loading quotes: $e');
      return getDefaultQuotes();
    }
  }

  static List<Quote> getDefaultQuotes() {
    return [
      Quote(
        id: 1,
        text: "I'm not superstitious, but I am a little stitious.",
        correctSeries: "The Office",
        options: [
          "The Office",
          "Parks and Recreation",
          "Brooklyn 99",
          "Friends"
        ],
        season: 7,
        episode: 9,
        character: "Michael Scott",
      ),
      Quote(
        id: 2,
        text: "How you doin'?",
        correctSeries: "Friends",
        options: ["Friends", "How I Met Your Mother", "The Office", "Seinfeld"],
        season: 4,
        episode: 1,
        character: "Joey Tribbiani",
      ),
    ];
  }

  static List<Quote> filterQuotesBySeries(
      List<Quote> allQuotes, List<String> selectedSeries) {
    return allQuotes
        .where((quote) => selectedSeries.contains(quote.correctSeries))
        .toList();
  }

  static List<Quote> getQuotesForGame(
      List<Quote> allQuotes, int count, List<String> selectedSeries) {
    final filteredQuotes = filterQuotesBySeries(allQuotes, selectedSeries);

    if (filteredQuotes.isEmpty) return allQuotes;

    filteredQuotes.shuffle();
    return filteredQuotes.take(count).toList();
  }
}
