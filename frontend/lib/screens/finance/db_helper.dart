import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = join(directory.path, 'finance.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE finance (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            studentName TEXT,
            admissionNumber TEXT UNIQUE,
            amount REAL
          )
        ''');
      },
    );
  }

  // Fetch finance details for a specific student
  Future<Map<String, dynamic>?> getStudentFinance(
      String admissionNumber) async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      'finance',
      where: 'admissionNumber = ?',
      whereArgs: [admissionNumber],
    );
    return result.isNotEmpty ? result.first : null;
  }

  Future<void> insertTransaction(Map<String, dynamic> transaction) async {
    final db = await database;
    await db.insert(
      'finance',
      transaction,
      conflictAlgorithm:
          ConflictAlgorithm.ignore, // Use ignore instead of replace if needed
    );
  }
}
