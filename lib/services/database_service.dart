import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  // Singleton instance
  static final DatabaseService instance = DatabaseService._internal();

  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initializeDatabase();
    return _database!;
  }

  Future<Database> _initializeDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'robot_telemetry.db');

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // Create the robot session table
    await db.execute('''
    CREATE TABLE RobotSession (
      session_id INTEGER PRIMARY KEY AUTOINCREMENT,
      start_time TEXT NOT NULL,
      end_time TEXT,
      CHECK (end_time IS NULL OR end_time >= start_time)
    )
  ''');

    // Create the ultrasonic sensor reading table
    await db.execute('''
    CREATE TABLE SensorReading (
      reading_id INTEGER PRIMARY KEY AUTOINCREMENT,
      session_id INTEGER NOT NULL,
      raw_distance REAL NOT NULL CHECK (raw_distance >= 0),
      filtered_distance REAL NOT NULL CHECK (filtered_distance >= 0),
      timestamp TEXT NOT NULL,
      FOREIGN KEY (session_id)
        REFERENCES RobotSession(session_id)
    )
  ''');

    // Create the movement command table
    await db.execute('''
    CREATE TABLE MovementCommand (
      command_id INTEGER PRIMARY KEY AUTOINCREMENT,
      session_id INTEGER NOT NULL,
      command TEXT NOT NULL
        CHECK (command IN ('F', 'B', 'L', 'R', 'S')),
      input_type TEXT NOT NULL
        CHECK (input_type IN ('touchscreen', 'voice')),
      timestamp TEXT NOT NULL,
      FOREIGN KEY (session_id)
        REFERENCES RobotSession(session_id)
    )
  ''');

    // Create indexes for efficient sensor reading retrieval
    await db.execute('''
    CREATE INDEX idx_sensor_session
    ON SensorReading(session_id, timestamp)
  ''');

    // Create indexes for efficient movement command retrieval
    await db.execute('''
    CREATE INDEX idx_command_session
    ON MovementCommand(session_id, timestamp)
  ''');
  }

  // Creates a new robot session
  Future<int> createSession() async {
    final db = await database;

    return await db.insert('RobotSession', {
      'start_time': DateTime.now().toUtc().toIso8601String(),
    });
  }

  // Stores raw and filtered ultrasonic sensor measurements
  Future<int> insertSensorReading({
    required int sessionId,
    required double rawDistance,
    required double filteredDistance,
  }) async {
    // Validate sensor measurements
    if (!rawDistance.isFinite ||
        !filteredDistance.isFinite ||
        rawDistance < 0 ||
        filteredDistance < 0) {
      throw ArgumentError('Invalid sensor measurement');
    }

    final db = await database;

    return await db.insert('SensorReading', {
      'session_id': sessionId,
      'raw_distance': rawDistance,
      'filtered_distance': filteredDistance,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
  }

  // Stores movement commands and their input source
  Future<int> insertMovementCommand({
    required int sessionId,
    required String command,
    required String inputType,
  }) async {
    // Validate the movement command
    if (!['F', 'B', 'L', 'R', 'S'].contains(command)) {
      throw ArgumentError('Invalid movement command');
    }

    // Validate the input source
    if (!['touchscreen', 'voice'].contains(inputType)) {
      throw ArgumentError('Invalid input type');
    }

    final db = await database;

    return await db.insert('MovementCommand', {
      'session_id': sessionId,
      'command': command,
      'input_type': inputType,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
  }

  // Retrieves all recorded robot sessions
  Future<List<Map<String, dynamic>>> getSessions() async {
    final db = await database;

    return await db.query('RobotSession', orderBy: 'start_time DESC');
  }

  // Retrieves sensor readings for a specific robot session
  Future<List<Map<String, dynamic>>> getSensorReadings(int sessionId) async {
    final db = await database;

    return await db.query(
      'SensorReading',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );
  }

  // Retrieves movement commands for a specific robot session
  Future<List<Map<String, dynamic>>> getMovementCommands(int sessionId) async {
    final db = await database;

    return await db.query(
      'MovementCommand',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );
  }
}
