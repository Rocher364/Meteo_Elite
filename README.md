# Météo Élite 🌦️ - Projet Flutter Avancé

**Développeur :** Rocher Jean Romere  
**Institution :** Université ITAC  
**Cours :** Programmation Mobile (Flutter)

---

## 🚀 Présentation du Projet
**Météo Élite** est une application météorologique moderne qui combine une esthétique raffinée (Glassmorphism) avec des fonctionnalités techniques robustes. Elle permet de consulter le temps qu'il fait partout dans le monde tout en offrant une personnalisation complète de l'interface.

## 🛠️ Fonctionnalités implémentées
Conformément au cahier des charges, l'application intègre les modules suivants :

- **API REST & Asynchronisme :** Consommation de l'API OpenWeather avec gestion des états (Loading, Error, Success) via `FutureBuilder`.
- **Géolocalisation (GPS) :** Récupération automatique de la météo locale grâce au package `geolocator`.
- **Persistance des données (SQLite) :** Sauvegarde locale des villes recherchées dans une base de données `meteo_elite.db` pour une consultation hors-ligne.
- **Manipulation de Médias (Image Picker) :** Personnalisation du fond d'écran via la galerie ou la caméra, incluant une compression d'image pour optimiser la RAM.

## 🏗️ Architecture du Code
Le projet est structuré de manière modulaire pour faciliter la maintenance :

* **`lib/models/`** : Contient `weather_model.dart` pour le mapping JSON (fromJson/toJson).
* **`lib/services/`** : Regroupe `weather_service.dart` (Appels API) et `db_helper.dart` (Gestion SQLite).
* **`lib/screens/`** : Contient l'interface principale `weather_screen.dart`.
* **`lib/widgets/`** : Composants réutilisables pour le design et les animations.

## ⚙️ Installation et Lancement

1. **Cloner le dépôt :**
   ```bash
   git clone [https://github.com/votre-username/meteo_elite.git](https://github.com/votre-username/meteo_elite.git)