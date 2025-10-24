import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Quote {
  final String text;
  final String author;

  Quote({required this.text, required this.author});

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      text: json['q'] ?? 'No quote found',
      author: json['a'] ?? 'Unknown',
    );
  }

  Map<String, dynamic> toJson() => {'q': text, 'a': author};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Quote &&
          runtimeType == other.runtimeType &&
          text == other.text &&
          author == other.author;

  @override
  int get hashCode => text.hashCode ^ author.hashCode;
}

class QuoteService {
  static const _apiUrl = 'https://api.viewbits.com/v1/zenquotes?mode=batch';
  static const _cacheKey = 'cached_quotes';
  static const _lastFetchKey = 'last_fetch_time';
  static const _favouritesKey = 'favourite_quotes';
  static const _cacheDuration = Duration(hours: 1);

  static List<Quote> _cachedQuotes = [];
  static final List<Quote> _favourites = [];
  static final ValueNotifier<List<Quote>> favouritesNotifier =
      ValueNotifier<List<Quote>>(_favourites);

  static Future<void> _fetchAndCacheQuotes() async {
    try {
      final response = await http.get(Uri.parse(_apiUrl));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        _cachedQuotes = data.map((item) => Quote.fromJson(item)).toList();

        final prefs = await SharedPreferences.getInstance();
        prefs.setString(_cacheKey, json.encode(data));
        prefs.setString(_lastFetchKey, DateTime.now().toIso8601String());
      } else {
        throw Exception('Failed to fetch quotes');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching quotes: $e');
      }
    }
  }

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString(_cacheKey);
    final lastFetch = prefs.getString(_lastFetchKey);

    final favData = prefs.getString(_favouritesKey);
    if (favData != null) {
      final List<dynamic> favList = json.decode(favData);
      _favourites.clear();
      _favourites.addAll(favList.map((item) => Quote.fromJson(item)).toList());
      favouritesNotifier.value = List.from(_favourites);
    }

    bool shouldRefresh = true;
    if (lastFetch != null) {
      final lastFetchTime = DateTime.tryParse(lastFetch);
      if (lastFetchTime != null &&
          DateTime.now().difference(lastFetchTime) < _cacheDuration) {
        shouldRefresh = false;
      }
    }

    if (cachedData != null && cachedData.isNotEmpty) {
      final List<dynamic> data = json.decode(cachedData);
      _cachedQuotes = data.map((item) => Quote.fromJson(item)).toList();
    }

    if (_cachedQuotes.isEmpty || shouldRefresh) {
      await _fetchAndCacheQuotes();
    }
  }

  static Quote getRandomQuote() {
    if (_cachedQuotes.isEmpty) {
      return Quote(text: 'No quotes available', author: 'Unknown');
    }
    final random = Random();
    return _cachedQuotes[random.nextInt(_cachedQuotes.length)];
  }

  static Future<bool> addToFavourites(Quote quote) async {
    if (!_favourites.contains(quote)) {
      _favourites.add(quote);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _favouritesKey,
        json.encode(_favourites.map((q) => q.toJson()).toList()),
      );
      favouritesNotifier.value = List.from(_favourites);
      return true;
    }
    return false;
  }

  static Future<void> removeFromFavourites(Quote quote) async {
    _favourites.removeWhere(
      (q) => q.text == quote.text && q.author == quote.author,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _favouritesKey,
      json.encode(_favourites.map((q) => q.toJson()).toList()),
    );
    favouritesNotifier.value = List.from(_favourites);
  }

  static List<Quote> getFavourites() => _favourites;
}
