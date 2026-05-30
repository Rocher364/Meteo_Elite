import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherApiService {
  // SI W AP SÈVI AK EMILATÈ ANDROID: Sèvi ak 10.0.2.2
  // SI W SOU YON TELEFÒN FIZIK: Sèvi ak IP lokal machin ou (eg: 192.168.1.x)
  // SI W SOU WEB: Sèvi ak 127.0.0.1
  static const String baseUrl = "http://10.0.2.2:8000/api";

  /// Fonksyon pou sove yon vil nan baz de done Laravel la
  Future<bool> saveFavoriteCity(String cityName, String userId) async {
    final url = Uri.parse('$baseUrl/favorites');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'city_name': cityName,
          'user_identifier': userId,
        }),
      );

      if (response.statusCode == 201) {
        print("Siksè: Ville la sove");
        return true;
      } else {
        print("Erreur Serveur");
        return false;
      }
    } catch (e) {
      print("Erreur connexion: $e");
      return false;
    }
  }

  /// Fonksyon pou rekipere tout vil prefere yo
  Future<List<dynamic>> getFavoriteCities(String userId) async {
    final url = Uri.parse('$baseUrl/favorites/$userId');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'];
      } else {
        print("Erreur lors de la récupération des données");
        return [];
      }
    } catch (e) {
      print("Erreur: $e");
      return [];
    }
  }
}