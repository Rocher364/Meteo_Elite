import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'meteo_elite.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        return db.execute(
          "CREATE TABLE favorites(id INTEGER PRIMARY KEY AUTOINCREMENT, cityName TEXT, userTag TEXT)",
        );
      },
    );
  }

  // Fonksyon pou sove vil la
  Future<void> saveFavorite(String cityName, String userTag) async {
    final db = await database;
    await db.insert(
      'favorites',
      {'cityName': cityName, 'userTag': userTag},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // KÒREJI: Koulye a li pran paramèt la epi li retounen yon bèl lis String pou ekran an ka li l fasil
  Future<List<String>> getFavorites(String userTag) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'favorites',
      where: 'userTag = ?',
      whereArgs: [userTag],
      orderBy: 'id DESC', // Pou montre dènye vil yo chèche yo an premye
    );

    return List.generate(maps.length, (i) {
      return maps[i]['cityName'] as String;
    });
  }
}