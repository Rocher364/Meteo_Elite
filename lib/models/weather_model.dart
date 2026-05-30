class Weather {
  // Atribi Prive (Encapsulation - Egzijans POO)
  String _cityName;
  String _country;
  double _temperature;
  double _feelsLike;
  int _humidity;
  String _description;
  String _iconCode;
  double _windSpeed;
  List<Forecast> _forecasts;

  // Constructeur Principal
  Weather({
    required String cityName,
    required String country,
    required double temperature,
    required double feelsLike,
    required int humidity,
    required String description,
    required String iconCode,
    required double windSpeed,
    List<Forecast> forecasts = const [],
  })  : _cityName = cityName,
        _country = country,
        _temperature = temperature,
        _feelsLike = feelsLike,
        _humidity = humidity,
        _description = description,
        _iconCode = iconCode,
        _windSpeed = windSpeed,
        _forecasts = forecasts;

  // Named Constructor (Egzijans: NomClasse.fromJson)
  factory Weather.fromJson(Map<String, dynamic> json, {List<Forecast> forecasts = const []}) {
    return Weather(
      cityName:    json["name"] ?? "Inconnu",
      country:     json["sys"]?["country"] ?? "",
      temperature: (json["main"]?["temp"] as num? ?? 0.0).toDouble(),
      feelsLike:   (json["main"]?["feels_like"] as num? ?? 0.0).toDouble(),
      humidity:    (json["main"]?["humidity"] as num? ?? 0).toInt(),
      description: json["weather"]?[0]?["description"] ?? "Pas de description",
      iconCode:    json["weather"]?[0]?["icon"] ?? "01d",
      windSpeed:   (json["wind"]?["speed"] as num? ?? 0.0).toDouble(),
      forecasts:   forecasts,
    );
  }

  // --- GETTERS ---
  String get cityName => _cityName;
  String get country => _country;
  double get temperature => _temperature;
  double get feelsLike => _feelsLike;
  int get humidity => _humidity;
  String get description => _description;
  String get iconCode => _iconCode;
  double get windSpeed => _windSpeed;
  List<Forecast> get forecasts => _forecasts;

  String get iconUrl => "https://openweathermap.org/img/wn/$_iconCode@4x.png";
  String get tempCelsius => "${_temperature.toStringAsFixed(0)}°C";

  // --- SETTERS AK VALIDASYON (Egzijans POO) ---
  set cityName(String value) {
    if (value.isNotEmpty) {
      _cityName = value;
    } else {
      throw Exception("Non vil la pa ka vid");
    }
  }

  set forecasts(List<Forecast> list) {
    _forecasts = list;
  }
}

// Klas pou chak jounen nan previzyon an
class Forecast {
  final DateTime _date;
  final double _temp;
  final String _description;
  final String _iconCode;

  Forecast({
    required DateTime date,
    required double temp,
    required String description,
    required String iconCode,
  })  : _date = date,
        _temp = temp,
        _description = description,
        _iconCode = iconCode;

  factory Forecast.fromJson(Map<String, dynamic> json) {
    return Forecast(
      date: DateTime.fromMillisecondsSinceEpoch((json['dt'] as int) * 1000),
      temp: (json['main']['temp'] as num).toDouble(),
      description: json['weather'][0]['description'] ?? "",
      iconCode: json['weather'][0]['icon'] ?? "01d",
    );
  }

  // Getters
  DateTime get date => _date;
  double get temp => _temp;
  String get description => _description;
  String get iconUrl => "https://openweathermap.org/img/wn/$_iconCode@2x.png";
}