import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flox/core/database/notebook_dao.dart';
import 'package:flox/core/database/sketch_dao.dart';
import 'package:flox/core/database/tables.dart';
import 'package:path_provider/path_provider.dart';

export 'package:drift/drift.dart' show Value;

part 'database.g.dart';

/// The main Drift database for the Flox application.
///
/// Includes the [Notebooks] and [Sketches] tables with foreign-key cascade
/// delete configured at the SQLite level via [Sketches.notebookId].
///
/// For testing, pass a [NativeDatabase.memory()] executor to the constructor.
@DriftDatabase(tables: [Notebooks, Sketches], daos: [NotebookDao, SketchDao])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e])
      : super(
          e ??
              driftDatabase(
                name: 'flox_db',
                native: const DriftNativeOptions(
                  databaseDirectory: getApplicationDocumentsDirectory,
                ),
              ),
        );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        beforeOpen: (details) async {
          // Enable foreign key constraints at runtime — required for CASCADE.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
