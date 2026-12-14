import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'services/database_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = DatabaseService.instance;

  try {
    debugPrint('===== DATABASE TEST STARTED =====');

    // Test 1: Create a robot session
    final sessionId = await db.createSession();

    debugPrint('Session created successfully.');
    debugPrint('Session ID: $sessionId');

    // Test 2: Insert sensor measurements
    final readingId = await db.insertSensorReading(
      sessionId: sessionId,
      rawDistance: 10.80,
      filteredDistance: 10.14,
    );

    debugPrint('Sensor reading inserted successfully.');
    debugPrint('Reading ID: $readingId');

    // Test 3: Insert a movement command
    final commandId = await db.insertMovementCommand(
      sessionId: sessionId,
      command: 'F',
      inputType: 'touchscreen',
    );

    debugPrint('Movement command inserted successfully.');
    debugPrint('Command ID: $commandId');

    // Test 4: Retrieve robot sessions
    final sessions = await db.getSessions();

    debugPrint('\n===== ROBOT SESSIONS =====');
    for (final session in sessions) {
      debugPrint(session.toString());
    }

    // Test 5: Retrieve sensor readings
    final readings = await db.getSensorReadings(sessionId);

    debugPrint('\n===== SENSOR READINGS =====');
    for (final reading in readings) {
      debugPrint(reading.toString());
    }

    // Test 6: Retrieve movement commands
    final commands = await db.getMovementCommands(sessionId);

    debugPrint('\n===== MOVEMENT COMMANDS =====');
    for (final command in commands) {
      debugPrint(command.toString());
    }

    // Verify retrieved records
    if (!sessions.any((row) => row['session_id'] == sessionId) ||
        !readings.any(
          (row) =>
              row['reading_id'] == readingId &&
              row['raw_distance'] == 10.80 &&
              row['filtered_distance'] == 10.14,
        ) ||
        !commands.any(
          (row) =>
              row['command_id'] == commandId &&
              row['command'] == 'F' &&
              row['input_type'] == 'touchscreen',
        )) {
      throw StateError('Record retrieval verification failed.');
    }

    // Test 7: Invalid sensor measurement
    debugPrint('\n===== VALIDATION TEST =====');

    try {
      await db.insertSensorReading(
        sessionId: sessionId,
        rawDistance: -10.0,
        filteredDistance: 10.14,
      );

      throw StateError('Invalid measurement was accepted.');
    } on ArgumentError catch (e) {
      debugPrint('Invalid measurement rejected: $e');
    }

    // Test 8: Foreign key constraint
    debugPrint('\n===== FOREIGN KEY TEST =====');

    try {
      await db.insertSensorReading(
        sessionId: -1,
        rawDistance: 25.57,
        filteredDistance: 25.55,
      );

      throw StateError('Invalid foreign key was accepted.');
    } on DatabaseException catch (e) {
      if (!e.toString().toLowerCase().contains('foreign key')) {
        rethrow;
      }
      debugPrint('Invalid session rejected: $e');
    }

    debugPrint('\n===== ALL DATABASE TESTS PASSED =====');

    runApp(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('Database tests passed'))),
      ),
    );
  } catch (e) {
    debugPrint('DATABASE TEST FAILED: $e');

    runApp(
      MaterialApp(
        home: Scaffold(body: Center(child: Text('Database test failed: $e'))),
      ),
    );
  }
}
