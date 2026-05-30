import 'package:flutter/material.dart'; 
import 'screens/weather_screen.dart'; 
 
void main() => runApp(const MeteoApp()); 
 
class MeteoApp extends StatelessWidget { 
  const MeteoApp({super.key}); 
 
  @override 
  Widget build(BuildContext context) { 
    return MaterialApp( 
      title: "Météo Flutter", 
      debugShowCheckedModeBanner: false, 
      theme: ThemeData( 
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF027DFD)), 
        useMaterial3: true, 
      ), 
      home: const WeatherScreen(), 
    ); 
  } 
} 