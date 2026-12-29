import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/activity.dart';
import '../models/checklist_item.dart';
import '../models/expense.dart';
import '../models/participant.dart';
import '../models/trip.dart';

class TripOverview {
  final Trip trip;
  final int participantCount;
  final int totalExpense;
  final int activityCount;
  final int checklistDone;
  final int checklistTotal;

  const TripOverview({
    required this.trip,
    required this.participantCount,
    required this.totalExpense,
    required this.activityCount,
    required this.checklistDone,
    required this.checklistTotal,
  });
}

class DatabaseHelper {
  static const String _defaultDbName = 'perencana_perjalanan_wisata.db';
  static const int _dbVersion = 1;

  static final DatabaseHelper instance = DatabaseHelper._internal();

  final DatabaseFactory? _databaseFactoryOverride;
  final String? _databasePathOverride;
  Database? _database;

  DatabaseHelper._internal()
      : _databaseFactoryOverride = null,
        _databasePathOverride = null;

  DatabaseHelper.custom({
    required DatabaseFactory databaseFactory,
    required String databasePath,
  })  : _databaseFactoryOverride = databaseFactory,
        _databasePathOverride = databasePath;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final options = OpenDatabaseOptions(
      version: _dbVersion,
      singleInstance: _databaseFactoryOverride == null,
      onConfigure: (db) async {
        // SQLite tidak mengaktifkan foreign key secara default tanpa PRAGMA ini.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );

    if (_databaseFactoryOverride != null) {
      final path = _databasePathOverride ?? inMemoryDatabasePath;
      return _databaseFactoryOverride.openDatabase(path, options: options);
    }

    final dbPath = _databasePathOverride ??
        p.join(await getDatabasesPath(), _defaultDbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: options.onConfigure,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE trips (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        destination TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        budget INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE participants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trip_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        FOREIGN KEY (trip_id) REFERENCES trips (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE activities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trip_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        date TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        location TEXT,
        latitude REAL,
        longitude REAL,
        FOREIGN KEY (trip_id) REFERENCES trips (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trip_id INTEGER NOT NULL,
        category TEXT NOT NULL,
        note TEXT,
        amount INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (trip_id) REFERENCES trips (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE checklist_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trip_id INTEGER NOT NULL,
        item_name TEXT NOT NULL,
        is_checked INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (trip_id) REFERENCES trips (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = null;
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<TripOverview>> getTripOverviews() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        t.*,
        (SELECT COUNT(*) FROM participants p WHERE p.trip_id = t.id) AS participant_count,
        (SELECT COALESCE(SUM(e.amount), 0) FROM expenses e WHERE e.trip_id = t.id) AS total_expense,
        (SELECT COUNT(*) FROM activities a WHERE a.trip_id = t.id) AS activity_count,
        (SELECT COUNT(*) FROM checklist_items c WHERE c.trip_id = t.id AND c.is_checked = 1) AS checklist_done,
        (SELECT COUNT(*) FROM checklist_items c WHERE c.trip_id = t.id) AS checklist_total
      FROM trips t
      ORDER BY t.start_date ASC, t.id DESC
    ''');

    return rows.map((row) {
      return TripOverview(
        trip: Trip.fromMap(row),
        participantCount: (row['participant_count'] as num? ?? 0).toInt(),
        totalExpense: (row['total_expense'] as num? ?? 0).toInt(),
        activityCount: (row['activity_count'] as num? ?? 0).toInt(),
        checklistDone: (row['checklist_done'] as num? ?? 0).toInt(),
        checklistTotal: (row['checklist_total'] as num? ?? 0).toInt(),
      );
    }).toList();
  }

  Future<Trip?> getTripById(int tripId) async {
    final db = await database;
    final rows = await db.query(
      'trips',
      where: 'id = ?',
      whereArgs: [tripId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Trip.fromMap(rows.first);
  }

  Future<int> insertTripWithParticipants(
    Trip trip,
    List<String> participantNames,
  ) async {
    final db = await database;
    return db.transaction((txn) async {
      final tripId = await txn.insert('trips', trip.toMap());
      for (final name in participantNames) {
        await txn.insert(
          'participants',
          Participant(tripId: tripId, name: name.trim()).toMap(),
        );
      }
      return tripId;
    });
  }

  Future<void> updateTripWithParticipants(
    Trip trip,
    List<String> participantNames,
  ) async {
    final db = await database;
    if (trip.id == null) {
      throw ArgumentError('Trip id wajib ada untuk pembaruan.');
    }
    await db.transaction((txn) async {
      await txn.update(
        'trips',
        trip.toMap(),
        where: 'id = ?',
        whereArgs: [trip.id],
      );
      await txn.delete(
        'participants',
        where: 'trip_id = ?',
        whereArgs: [trip.id],
      );
      for (final name in participantNames) {
        await txn.insert(
          'participants',
          Participant(tripId: trip.id!, name: name.trim()).toMap(),
        );
      }
    });
  }

  Future<void> deleteTrip(int tripId) async {
    final db = await database;
    await db.delete('trips', where: 'id = ?', whereArgs: [tripId]);
  }

  Future<List<Participant>> getParticipantsByTrip(int tripId) async {
    final db = await database;
    final rows = await db.query(
      'participants',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'id ASC',
    );
    return rows.map(Participant.fromMap).toList();
  }

  Future<List<Activity>> getActivitiesByTrip(int tripId) async {
    final db = await database;
    final rows = await db.query(
      'activities',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'date ASC, start_time ASC, id ASC',
    );
    return rows.map(Activity.fromMap).toList();
  }

  Future<int> insertActivity(Activity activity) async {
    final db = await database;
    return db.insert('activities', activity.toMap());
  }

  Future<void> updateActivity(Activity activity) async {
    final db = await database;
    await db.update(
      'activities',
      activity.toMap(),
      where: 'id = ?',
      whereArgs: [activity.id],
    );
  }

  Future<void> deleteActivity(int activityId) async {
    final db = await database;
    await db.delete('activities', where: 'id = ?', whereArgs: [activityId]);
  }

  Future<List<Expense>> getExpensesByTrip(int tripId) async {
    final db = await database;
    final rows = await db.query(
      'expenses',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> insertExpense(Expense expense) async {
    final db = await database;
    return db.insert('expenses', expense.toMap());
  }

  Future<void> updateExpense(Expense expense) async {
    final db = await database;
    await db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<void> deleteExpense(int expenseId) async {
    final db = await database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [expenseId]);
  }

  Future<List<ChecklistItem>> getChecklistByTrip(int tripId) async {
    final db = await database;
    final rows = await db.query(
      'checklist_items',
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'is_checked ASC, id ASC',
    );
    return rows.map(ChecklistItem.fromMap).toList();
  }

  Future<int> insertChecklistItem(ChecklistItem item) async {
    final db = await database;
    return db.insert('checklist_items', item.toMap());
  }

  Future<void> updateChecklistItem(ChecklistItem item) async {
    final db = await database;
    await db.update(
      'checklist_items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<void> deleteChecklistItem(int itemId) async {
    final db = await database;
    await db.delete('checklist_items', where: 'id = ?', whereArgs: [itemId]);
  }
}
