import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; 
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart'; 
import 'package:shared_preferences/shared_preferences.dart'; 
import '../models/weather_model.dart';
import '../services/weather_service.dart';
import '../services/db_helper.dart'; 
import '../widgets/animated_background.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  _WeatherScreenState createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> with TickerProviderStateMixin {
  final WeatherService _service = WeatherService();
  final DBHelper _dbHelper = DBHelper(); 
  final TextEditingController _cityController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  
  Future<Weather>? _weatherFuture;
  late AnimationController _backgroundController;
  late AnimationController _shimmerController; 
  File? _backgroundImage; 
  bool _isGpsLoading = false;
  bool _isCelsius = true; 
  List<String> _recentCities = [];
  List<String> _filteredSuggestions = []; 

  @override
  void initState() {
    super.initState();
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _loadRecentCities();
    _loadLastSearchedCity(); 
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _shimmerController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  // LOGIK POU CHWAZI IKÒN PWÒP AK MODÈN DEPANN DE KÒD REZILTA OPENWEATHER LA
  Widget _getWeatherIcon(String iconCode, {double size = 100, Color color = Colors.white}) {
    IconData iconData;
    switch (iconCode) {
      case '01d':
        iconData = Icons.wb_sunny_rounded; // Solèy lajounen
        break;
      case '01n':
        iconData = Icons.nights_stay_rounded; // Lalin lannwit
        break;
      case '02d':
      case '03d':
        iconData = Icons.wb_cloudy_rounded; // Nwayaj pasyèl lajounen
        break;
      case '02n':
      case '03n':
        iconData = Icons.cloud_queue_rounded; // Nwayaj pasyèl lannwit
        break;
      case '04d':
      case '04n':
        iconData = Icons.cloud_rounded; // Gwo nwayaj kouvri
        break;
      case '09d':
      case '09n':
      case '10d':
      case '10n':
        iconData = Icons.umbrella_rounded; // Lapli
        break;
      case '11d':
      case '11n':
        iconData = Icons.thunderstorm_rounded; // Loraj ak kout zèklè
        break;
      case '13d':
      case '13n':
        iconData = Icons.ac_unit_rounded; // Lanèj / Glas
        break;
      case '50d':
      case '50n':
        iconData = Icons.blur_on_rounded; // Bouya / Brume
        break;
      default:
        iconData = Icons.wb_cloudy_rounded;
    }

    return Icon(
      iconData,
      size: size,
      color: color,
      shadows: [
        Shadow(
          blurRadius: 20.0,
          color: Colors.black.withOpacity(0.3),
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Future<void> _loadRecentCities() async {
    try {
      final List<String> favorites = await _dbHelper.getFavorites("Rocher Jean Romere");
      setState(() {
        _recentCities = favorites.take(5).toList(); 
      });
    } catch (e) {
      debugPrint("Erreur chargement SQLite : $e");
    }
  }

  Future<void> _loadLastSearchedCity() async {
    final prefs = await SharedPreferences.getInstance();
    final lastCity = prefs.getString('last_city');
    if (lastCity != null && lastCity.isNotEmpty) {
      _searchWeather(directCity: lastCity, saveToPrefs: false);
    }
  }

  Future<void> _saveLastSearchedCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_city', city);
  }

  void _resetWeather() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('last_city'); 
    setState(() {
      _weatherFuture = null;
      _cityController.clear();
      _backgroundImage = null; 
      _filteredSuggestions.clear();
    });
    _loadRecentCities();
  }

  void _onSearchTextChanged(String text) {
    if (text.isEmpty) {
      setState(() => _filteredSuggestions.clear());
      return;
    }
    setState(() {
      _filteredSuggestions = _recentCities
          .where((city) => city.toLowerCase().contains(text.toLowerCase()))
          .toList();
    });
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A).withOpacity(0.95),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const CircleAvatar(backgroundColor: Colors.white10, child: Icon(Icons.photo_library_rounded, color: Colors.white)),
              title: const Text("Galerie Photos", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1800, imageQuality: 85);
                if (image != null) setState(() => _backgroundImage = File(image.path));
              },
            ),
            ListTile(
              leading: const CircleAvatar(backgroundColor: Colors.white10, child: Icon(Icons.camera_alt_rounded, color: Colors.white)),
              title: const Text("Prendre une Photo", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1800, imageQuality: 85);
                if (image != null) setState(() => _backgroundImage = File(image.path));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _getLocationWeather() async {
    if (_isGpsLoading) return;
    setState(() => _isGpsLoading = true);

    double targetLatitude = 18.1925;  
    double targetLongitude = -73.7499; 
    bool usedFallback = false;

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showErrorSnackBar("Erreur GPS. Vérifiez votre connexion.");
        usedFallback = true;
      } else {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        
        if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
          _showErrorSnackBar("Erreur GPS. Vérifiez votre connexion.");
          usedFallback = true;
        } else {
          Position? position;
          try {
            position = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.low,
              timeLimit: const Duration(seconds: 4),
            );
          } catch (_) {
            position = await Geolocator.getLastKnownPosition();
          }

          if (position != null) {
            targetLatitude = position.latitude;
            targetLongitude = position.longitude;
          } else {
            usedFallback = true;
          }
        }
      }

      final locationFuture = _service.fetchWeatherByLocation(targetLatitude, targetLongitude);
      
      setState(() {
        _weatherFuture = locationFuture;
        _filteredSuggestions.clear();
      });

      final weather = await locationFuture;
      await _dbHelper.saveFavorite(weather.cityName, "Rocher Jean Romere");
      await _saveLastSearchedCity(weather.cityName);
      if (usedFallback) {
        _showSuccessSnackBar("Météo chaje pa defo (Siyal GPS fèb)");
      }
    } catch (e) {
      setState(() {
        _weatherFuture = _service.fetchWeatherByLocation(18.1925, -73.7499); 
      });
    } finally { 
      setState(() => _isGpsLoading = false);
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent, behavior: SnackBarBehavior.floating),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.blueAccent, behavior: SnackBarBehavior.floating),
    );
  }

  List<Color> _getThemeColors(double? temp) {
    if (temp == null) return [const Color(0xFF141E30), const Color(0xFF243B55)];
    if (temp > 28) return [const Color(0xFFFDBB2D), const Color(0xFFEB5E28)]; 
    if (temp <= 28 && temp > 15) return [const Color(0xFFFF9A8B), const Color(0xFFFF6A88)];
    return [const Color(0xFF141E30), const Color(0xFF243B55)];
  }

  void _searchWeather({String? directCity, bool saveToPrefs = true}) async {
    final city = directCity ?? _cityController.text.trim();
    if (city.isEmpty) return;
    
    FocusScope.of(context).unfocus(); 
    if (directCity == null) _cityController.text = city;
    
    setState(() {
      _weatherFuture = _service.fetchWeatherByCity(city);
      _filteredSuggestions.clear(); 
    });

    try {
      final weather = await _weatherFuture;
      if (weather != null) {
        await _dbHelper.saveFavorite(weather.cityName, "Rocher Jean Romere");
        if (saveToPrefs) await _saveLastSearchedCity(weather.cityName);
      }
    } catch (e) {
      debugPrint("Erè SQLite: $e");
    }
  }

  double _displayTemp(double temp) {
    if (_isCelsius) return temp;
    return (temp * 9 / 5) + 32;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Weather>(
      future: _weatherFuture,
      builder: (context, snapshot) {
        final weather = snapshot.data;
        final themeColors = _getThemeColors(weather?.temperature);

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            title: const Text("METEO ELITE", 
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 5, fontSize: 13, color: Colors.white)),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: _weatherFuture != null 
                ? IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                    onPressed: _resetWeather,
                  )
                : null,
            actions: [
              TextButton(
                onPressed: () => setState(() => _isCelsius = !_isCelsius),
                child: Text(
                  _isCelsius ? "°F" : "°C",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              _isGpsLoading 
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))),
                  )
                : IconButton(
                    icon: const Icon(Icons.my_location_rounded, color: Colors.white),
                    onPressed: _getLocationWeather,
                  ),
              IconButton(
                icon: const Icon(Icons.add_a_photo_rounded, color: Colors.white),
                onPressed: _pickImage,
              ),
            ],
          ),
          body: Stack(
            children: [
              _backgroundImage != null 
                ? Container(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: FileImage(_backgroundImage!),
                        fit: BoxFit.cover,
                        colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.3), BlendMode.darken),
                      ),
                    ),
                  )
                : AnimatedContainer(
                    duration: const Duration(seconds: 1),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: themeColors,
                      ),
                    ),
                  ),
              
              AnimatedBuilder(
                animation: _backgroundController,
                builder: (context, child) {
                  return CustomPaint(
                    size: Size.infinite,
                    painter: WeatherParticlesPainter(
                      animationValue: _backgroundController.value,
                      color: Colors.white.withOpacity(0.2),
                    ),
                  );
                },
              ),

              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      _buildSearchBox(),
                      if (_filteredSuggestions.isNotEmpty) _buildSuggestionsList(),
                      const SizedBox(height: 20),
                      Expanded(child: _buildMainContent(snapshot)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchBox() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: TextField(
            controller: _cityController,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            onChanged: _onSearchTextChanged,
            decoration: const InputDecoration(
              hintText: "Rechercher une ville...",
              hintStyle: TextStyle(color: Colors.white60, fontSize: 14),
              prefixIcon: Icon(Icons.search_rounded, color: Colors.white70),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 15),
            ),
            onSubmitted: (_) => _searchWeather(),
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestionsList() {
    return Container(
      margin: const EdgeInsets.only(top: 5),
      constraints: const BoxConstraints(maxHeight: 150),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white12),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: _filteredSuggestions.length,
        itemBuilder: (context, index) {
          final city = _filteredSuggestions[index];
          return ListTile(
            dense: true,
            leading: const Icon(Icons.history_rounded, color: Colors.white54, size: 18),
            title: Text(city, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
            onTap: () => _searchWeather(directCity: city),
          );
        },
      ),
    );
  }

  Widget _buildMainContent(AsyncSnapshot<Weather> snapshot) {
    if (_weatherFuture == null) return _buildInitialMessage();
    if (snapshot.connectionState == ConnectionState.waiting) return _buildShimmerLoading(); 
    if (snapshot.hasError) return _buildErrorWidget(); 
    
    final weather = snapshot.data!;
    // Ekstrè ti kòd ikon an nan modèl la (pa egzanp: '01d', '02n')
    final String iconCode = weather.iconUrl.split('/').last.split('@').first;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          Text(DateFormat('EEEE, d MMMM').format(DateTime.now()).toUpperCase(), 
            style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text(weather.cityName, style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900)),
          const SizedBox(height: 15),
          // Nou ranplase imaj la ak nouvo sistèm ikon an
          Hero(tag: 'weatherIcon', child: _getWeatherIcon(iconCode, size: 120)),
          const SizedBox(height: 15),
          Text("${_displayTemp(weather.temperature).round()}°", style: const TextStyle(color: Colors.white, fontSize: 90, fontWeight: FontWeight.w100, height: 1)),
          Text(weather.description.toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 13, letterSpacing: 4, fontWeight: FontWeight.w500)),
          const SizedBox(height: 30),
          _buildDetailGrid(weather),
          const SizedBox(height: 30),
          _buildForecastList(weather.forecasts),
        ],
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, child) {
        final gradientPosition = _shimmerController.value;
        return SingleChildScrollView(
          child: Column(
            children: [
              _shimmerBox(width: 150, height: 15, gradientPosition: gradientPosition),
              const SizedBox(height: 15),
              _shimmerBox(width: 220, height: 35, gradientPosition: gradientPosition),
              const SizedBox(height: 20),
              _shimmerBox(width: 120, height: 120, borderRadius: 60, gradientPosition: gradientPosition),
              const SizedBox(height: 20),
              _shimmerBox(width: 100, height: 60, gradientPosition: gradientPosition),
              const SizedBox(height: 40),
              _shimmerBox(width: double.infinity, height: 90, borderRadius: 25, gradientPosition: gradientPosition), 
            ],
          ),
        );
      },
    );
  }

  Widget _shimmerBox({required double width, required double height, double borderRadius = 10, required double gradientPosition}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment(-2.0 + (gradientPosition * 4), -0.5),
          end: Alignment(-1.0 + (gradientPosition * 4), 0.5),
          colors: [
            Colors.white.withOpacity(0.05),
            Colors.white.withOpacity(0.15),
            Colors.white.withOpacity(0.05),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailGrid(Weather weather) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.15),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _infoItem(Icons.water_drop_outlined, "HUMIDITÉ", "${weather.humidity}%"),
          _infoItem(Icons.air_rounded, "VENT", "${weather.windSpeed.round()} km/h"),
          _infoItem(Icons.thermostat_rounded, "RESSENTI", "${_displayTemp(weather.feelsLike).round()}°"),
        ],
      ),
    );
  }

  Widget _infoItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 22),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.bold)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }

  Widget _buildForecastList(List<Forecast> forecasts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("PRÉVISIONS SUR 5 JOURS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 12)),
        const SizedBox(height: 15),
        SizedBox(
          height: 140,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: forecasts.length,
            itemBuilder: (context, index) {
              final f = forecasts[index];
              final String forecastIconCode = f.iconUrl.split('/').last.split('@').first;
              return Container(
                width: 90,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(DateFormat('EEE').format(f.date).toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    // Ti ikon pwofesyonèl pou prévisions yo tou
                    _getWeatherIcon(forecastIconCode, size: 35),
                    const SizedBox(height: 8),
                    Text("${_displayTemp(f.temp).round()}°", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInitialMessage() {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wb_cloudy_rounded, size: 100, color: Colors.white.withOpacity(0.1)),
            const Text("ENTREZ UNE VILLE\nPOUR COMMENCER", textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 5)),
            
            if (_recentCities.isNotEmpty) ...[
              const SizedBox(height: 40),
              Text("VILLES RÉCENTES", style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: _recentCities.map((city) {
                  return GestureDetector(
                    onTap: () => _searchWeather(directCity: city),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.12)),
                      ),
                      child: Text(
                        city,
                        style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.white70, size: 60),
          const SizedBox(height: 15),
          const Text(
            "Erreur GPS.\nVérifiez votre connexion internet.", 
            textAlign: TextAlign.center, 
            style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, height: 1.4)
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _resetWeather, 
            child: const Text("RÉESSAYER", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1))
          )
        ],
      ),
    );
  }
}