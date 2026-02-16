import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/feed_source.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'feederss.db');
    return await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE sources(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        url TEXT,
        isEnabled INTEGER,
        language TEXT,
        category TEXT,
        isFavorite INTEGER DEFAULT 0
      )
    ''');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE sources ADD COLUMN language TEXT');
      await db.execute('ALTER TABLE sources ADD COLUMN category TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE sources ADD COLUMN isFavorite INTEGER DEFAULT 0');
    }
  }

  Future<int> insertSource(FeedSource source) async {
    Database db = await database;
    return await db.insert('sources', source.toMap());
  }

  Future<List<FeedSource>> getSources() async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query('sources');
    return List.generate(maps.length, (i) {
      return FeedSource.fromMap(maps[i]);
    });
  }

  Future<int> updateSource(FeedSource source) async {
    Database db = await database;
    return await db.update(
      'sources',
      source.toMap(),
      where: 'id = ?',
      whereArgs: [source.id],
    );
  }

  Future<int> deleteSource(int id) async {
    Database db = await database;
    return await db.delete(
      'sources',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
