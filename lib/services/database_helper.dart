import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/medication.dart';
import '../models/personal_note.dart';
import '../models/prescription.dart';
import '../models/progress_photo.dart';
import '../models/symptom_entry.dart';
import '../models/trigger_entry.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  static const String _dbName = 'psoriasis_care.db';
  static const int _dbVersion = 2;

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE symptoms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        itch INTEGER NOT NULL,
        redness INTEGER NOT NULL,
        scaling INTEGER NOT NULL,
        pain INTEGER NOT NULL,
        sleep_quality INTEGER NOT NULL,
        stress_level INTEGER NOT NULL,
        affected_areas TEXT NOT NULL,
        notes TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_symptoms_date ON symptoms(date)');

    await db.execute('''
      CREATE TABLE photos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        image_path TEXT NOT NULL,
        body_area TEXT NOT NULL,
        severity_score INTEGER NOT NULL,
        note TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_photos_date ON photos(date)');

    await db.execute('''
      CREATE TABLE triggers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        category TEXT NOT NULL,
        trigger_name TEXT NOT NULL,
        flare_intensity INTEGER NOT NULL,
        duration_hours INTEGER NOT NULL,
        notes TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_triggers_date ON triggers(date)');

    await db.execute('''
      CREATE TABLE medications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        dosage TEXT NOT NULL,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        days_of_week TEXT NOT NULL,
        is_active INTEGER NOT NULL,
        notes TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE prescriptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        doctor_name TEXT NOT NULL,
        hospital_name TEXT NOT NULL,
        visit_date TEXT NOT NULL,
        next_visit_date TEXT,
        image_path TEXT NOT NULL,
        notes TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_prescriptions_visit ON prescriptions(visit_date)');
    await _createPersonalNotesTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createPersonalNotesTable(db);
    }
  }

  Future<void> _createPersonalNotesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS personal_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        category TEXT NOT NULL,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_personal_notes_updated ON personal_notes(is_pinned DESC, updated_at DESC)',
    );
  }

  // ---------- Symptoms ----------
  Future<int> insertSymptom(SymptomEntry entry) async {
    final db = await database;
    return db.insert('symptoms', entry.toMap());
  }

  Future<int> updateSymptom(SymptomEntry entry) async {
    final db = await database;
    return db.update(
      'symptoms',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<int> deleteSymptom(int id) async {
    final db = await database;
    return db.delete('symptoms', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SymptomEntry>> getSymptoms({String? fromDate, String? toDate}) async {
    final db = await database;
    final whereClauses = <String>[];
    final args = <Object>[];
    if (fromDate != null) {
      whereClauses.add('date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      whereClauses.add('date <= ?');
      args.add(toDate);
    }
    final rows = await db.query(
      'symptoms',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(SymptomEntry.fromMap).toList();
  }

  Future<SymptomEntry?> getSymptomByDate(String isoDate) async {
    final db = await database;
    final rows = await db.query(
      'symptoms',
      where: 'date = ?',
      whereArgs: [isoDate],
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return SymptomEntry.fromMap(rows.first);
  }

  // ---------- Progress Photos ----------
  Future<int> insertPhoto(ProgressPhoto photo) async {
    final db = await database;
    return db.insert('photos', photo.toMap());
  }

  Future<int> updatePhoto(ProgressPhoto photo) async {
    final db = await database;
    return db.update(
      'photos',
      photo.toMap(),
      where: 'id = ?',
      whereArgs: [photo.id],
    );
  }

  Future<int> deletePhoto(int id) async {
    final db = await database;
    return db.delete('photos', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<ProgressPhoto>> getPhotos({
    String? bodyArea,
    String? fromDate,
    String? toDate,
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final args = <Object>[];
    if (bodyArea != null && bodyArea.isNotEmpty) {
      whereClauses.add('body_area = ?');
      args.add(bodyArea);
    }
    if (fromDate != null) {
      whereClauses.add('date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      whereClauses.add('date <= ?');
      args.add(toDate);
    }
    final rows = await db.query(
      'photos',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(ProgressPhoto.fromMap).toList();
  }

  // ---------- Triggers ----------
  Future<int> insertTrigger(TriggerEntry entry) async {
    final db = await database;
    return db.insert('triggers', entry.toMap());
  }

  Future<int> updateTrigger(TriggerEntry entry) async {
    final db = await database;
    return db.update(
      'triggers',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<int> deleteTrigger(int id) async {
    final db = await database;
    return db.delete('triggers', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TriggerEntry>> getTriggers({
    String? category,
    String? fromDate,
    String? toDate,
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final args = <Object>[];
    if (category != null && category.isNotEmpty) {
      whereClauses.add('category = ?');
      args.add(category);
    }
    if (fromDate != null) {
      whereClauses.add('date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      whereClauses.add('date <= ?');
      args.add(toDate);
    }
    final rows = await db.query(
      'triggers',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(TriggerEntry.fromMap).toList();
  }

  // ---------- Medications ----------
  Future<int> insertMedication(Medication med) async {
    final db = await database;
    return db.insert('medications', med.toMap());
  }

  Future<int> updateMedication(Medication med) async {
    final db = await database;
    return db.update(
      'medications',
      med.toMap(),
      where: 'id = ?',
      whereArgs: [med.id],
    );
  }

  Future<int> deleteMedication(int id) async {
    final db = await database;
    return db.delete('medications', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Medication>> getMedications({bool activeOnly = false}) async {
    final db = await database;
    final rows = await db.query(
      'medications',
      where: activeOnly ? 'is_active = 1' : null,
      orderBy: 'is_active DESC, hour ASC, minute ASC, id DESC',
    );
    return rows.map(Medication.fromMap).toList();
  }

  // ---------- Prescriptions ----------
  Future<int> insertPrescription(Prescription rx) async {
    final db = await database;
    return db.insert('prescriptions', rx.toMap());
  }

  Future<int> updatePrescription(Prescription rx) async {
    final db = await database;
    return db.update(
      'prescriptions',
      rx.toMap(),
      where: 'id = ?',
      whereArgs: [rx.id],
    );
  }

  Future<int> deletePrescription(int id) async {
    final db = await database;
    return db.delete('prescriptions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Prescription>> getPrescriptions({
    String? fromDate,
    String? toDate,
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final args = <Object>[];
    if (fromDate != null) {
      whereClauses.add('visit_date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      whereClauses.add('visit_date <= ?');
      args.add(toDate);
    }
    final rows = await db.query(
      'prescriptions',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'visit_date DESC, id DESC',
    );
    return rows.map(Prescription.fromMap).toList();
  }

  // ---------- Personal Notes ----------
  Future<int> insertPersonalNote(PersonalNote note) async {
    final db = await database;
    return db.insert('personal_notes', note.toMap());
  }

  Future<int> updatePersonalNote(PersonalNote note) async {
    final db = await database;
    return db.update(
      'personal_notes',
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  Future<int> deletePersonalNote(int id) async {
    final db = await database;
    return db.delete('personal_notes', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<PersonalNote>> getPersonalNotes({String? category}) async {
    final db = await database;
    final hasCategory = category != null && category.isNotEmpty;
    final rows = await db.query(
      'personal_notes',
      where: hasCategory ? 'category = ?' : null,
      whereArgs: hasCategory ? [category] : null,
      orderBy: 'is_pinned DESC, updated_at DESC, id DESC',
    );
    return rows.map(PersonalNote.fromMap).toList();
  }

  Future<Map<String, int>> getRecordCounts() async {
    final db = await database;
    Future<int> countTable(String table) async {
      final res = await db.rawQuery('SELECT COUNT(*) AS cnt FROM $table');
      return Sqflite.firstIntValue(res) ?? 0;
    }

    return {
      'symptoms': await countTable('symptoms'),
      'photos': await countTable('photos'),
      'triggers': await countTable('triggers'),
      'medications': await countTable('medications'),
      'prescriptions': await countTable('prescriptions'),
      'personal_notes': await countTable('personal_notes'),
    };
  }

  Future<void> replaceAllFromBackup({
    required List<SymptomEntry> symptoms,
    required List<ProgressPhoto> photos,
    required List<TriggerEntry> triggers,
    required List<Medication> medications,
    required List<Prescription> prescriptions,
    List<PersonalNote> personalNotes = const [],
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('symptoms');
      await txn.delete('photos');
      await txn.delete('triggers');
      await txn.delete('medications');
      await txn.delete('prescriptions');
      await txn.delete('personal_notes');

      for (final entry in symptoms) {
        final map = entry.toMap()..remove('id');
        await txn.insert('symptoms', map);
      }
      for (final photo in photos) {
        final map = photo.toMap()..remove('id');
        await txn.insert('photos', map);
      }
      for (final trigger in triggers) {
        final map = trigger.toMap()..remove('id');
        await txn.insert('triggers', map);
      }
      for (final med in medications) {
        final map = med.toMap()..remove('id');
        await txn.insert('medications', map);
      }
      for (final rx in prescriptions) {
        final map = rx.toMap()..remove('id');
        await txn.insert('prescriptions', map);
      }
      for (final note in personalNotes) {
        final map = note.toMap()..remove('id');
        await txn.insert('personal_notes', map);
      }
    });
  }
}
