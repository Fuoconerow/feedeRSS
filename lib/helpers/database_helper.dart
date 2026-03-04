import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/feed_source.dart';
import '../models/feed_item.dart';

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
      version: 5,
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
        isFavorite INTEGER DEFAULT 0,
        iconUrl TEXT
      )
    ''');
    await _createBookmarksTable(db);
  }

  Future _createBookmarksTable(Database db) async {
    await db.execute('''
      CREATE TABLE bookmarks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        link TEXT UNIQUE,
        description TEXT,
        fullContent TEXT,
        imageUrl TEXT,
        videoUrl TEXT,
        pubDate TEXT,
        sourceName TEXT,
        sourceIconUrl TEXT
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
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE sources ADD COLUMN iconUrl TEXT');
    }
    if (oldVersion < 5) {
      await _createBookmarksTable(db);
    }
  }

  // --- SOURCES METHODS ---
  // ... (esistenti)

  Future<int> insertSource(FeedSource source) async {
    Database db = await database;
    return await db.insert('sources', source.toMap());
  }

  Future<void> insertSourcesBatch(List<FeedSource> sources) async {
    Database db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (var source in sources) {
        batch.insert('sources', source.toMap());
      }
      await batch.commit(noResult: true);
    });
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

  Future<void> deleteSourcesBatch(List<int> ids) async {
    Database db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (var id in ids) {
        batch.delete(
          'sources',
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> updateSourcesBatch(List<FeedSource> sources) async {
    Database db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (var source in sources) {
        batch.update(
          'sources',
          source.toMap(),
          where: 'id = ?',
          whereArgs: [source.id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  // --- BOOKMARKS METHODS ---

  Future<int> insertBookmark(FeedItem item) async {
    Database db = await database;
    final map = {
      'title': item.title,
      'link': item.link,
      'description': item.description,
      'fullContent': item.fullContent,
      'imageUrl': item.imageUrl,
      'videoUrl': item.videoUrl,
      'pubDate': item.pubDate.toIso8601String(),
      'sourceName': item.sourceName,
      'sourceIconUrl': item.sourceIconUrl,
    };
    return await db.insert('bookmarks', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> deleteBookmark(String link) async {
    Database db = await database;
    return await db.delete('bookmarks', where: 'link = ?', whereArgs: [link]);
  }

  Future<List<FeedItem>> getBookmarks() async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query('bookmarks', orderBy: 'id DESC');
    return List.generate(maps.length, (i) {
      return FeedItem(
        title: maps[i]['title'],
        link: maps[i]['link'],
        description: maps[i]['description'],
        fullContent: maps[i]['fullContent'],
        imageUrl: maps[i]['imageUrl'],
        videoUrl: maps[i]['videoUrl'],
        pubDate: DateTime.parse(maps[i]['pubDate']),
        sourceName: maps[i]['sourceName'],
        sourceIconUrl: maps[i]['sourceIconUrl'],
      );
    });
  }
}
