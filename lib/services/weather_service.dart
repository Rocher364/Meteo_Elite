import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';

class WeatherService {
  static const String _apiKey = "ed7c1e2e38ce3661144cb63b194d757b";
  static const String _baseUrl = "https://api.openweathermap.org/data/2.5";

  final http.Client _httpClient = http.Client();
  static const Duration _timeoutLimit = Duration(seconds: 10);

  Future<Weather> fetchWeatherByCity(String city) async {
    final weatherUri = Uri.parse("$_baseUrl/weather?q=$city&appid=$_apiKey&units=metric&lang=fr");
    final forecastUri = Uri.parse("$_baseUrl/forecast?q=$city&appid=$_apiKey&units=metric&lang=fr");

    try {
      final List<http.Response> results = await Future.wait([
        _httpClient.get(weatherUri).timeout(_timeoutLimit),
        _httpClient.get(forecastUri).timeout(_timeoutLimit),
      ]);

      return _parseWeatherData(results[0], results[1], city);
    } on TimeoutException {
      throw Exception("Délai dépassé. Votre connexion est trop lente ou le serveur ne répond pas.");
    } on SocketException {
      throw Exception("Hors connexion. Vérifiez votre réseau.");
    } on HttpException {
      throw Exception("Impossible de trouver la ressource sur le serveur.");
    } on FormatException {
      throw Exception("Format de données invalide (JSON incorrect)");
    } catch (e) {
      throw Exception("Erreur inattendue: $e");
    }
  }

  Future<Weather> fetchWeatherByLocation(double lat, double lon) async {
    final weatherUri = Uri.parse("$_baseUrl/weather?lat=$lat&lon=$lon&appid=$_apiKey&units=metric&lang=fr");
    final forecastUri = Uri.parse("$_baseUrl/forecast?lat=$lat&lon=$lon&appid=$_apiKey&units=metric&lang=fr");

    try {
      final results = await Future.wait([
        _httpClient.get(weatherUri).timeout(_timeoutLimit),
        _httpClient.get(forecastUri).timeout(_timeoutLimit),
      ]);

      return _parseWeatherData(results[0], results[1], "votre position");
    } catch (e) {
      throw Exception("Erreur GPS: $e");
    }
  }

  Weather _parseWeatherData(http.Response weatherRes, http.Response forecastRes, String target) {
    if (weatherRes.statusCode != 200) {
      _handleError(weatherRes.statusCode, target);
    }
    if (forecastRes.statusCode != 200) {
      _handleError(forecastRes.statusCode, target);
    }

    try {
      final Map<String, dynamic> weatherJson = jsonDecode(weatherRes.body);
      final Map<String, dynamic> forecastJson = jsonDecode(forecastRes.body);

      final List<Forecast> forecasts = (forecastJson['list'] as List)
          .where((item) => item['dt_txt'].contains("12:00:00")) 
          .map((data) => Forecast.fromJson(data))
          .toList();

      return Weather.fromJson(weatherJson, forecasts: forecasts);
    } catch (e) {
      throw Exception("Erreur lors de l'analyse des données.: $e");
    }
  }

  void _handleError(int statusCode, String target) {
    switch (statusCode) {
      case 400: throw Exception("Requête invalide.");
      case 401: throw Exception("Clé API incorrecte. Veuillez vérifier les paramètres.");
      case 404: throw Exception('Ville "$target" Aucune correspondance trouvée dans la base de données.');
      case 429: throw Exception("Trop de requêtes ! Limite de l'API dépassée.");
      case 500:
      case 503: throw Exception("Le serveur OpenWeather a rencontré un problème technique.");
    }
  }

  void dispose() {
    _httpClient.close();
  }
}