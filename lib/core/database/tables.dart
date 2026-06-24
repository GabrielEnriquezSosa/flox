import 'package:drift/drift.dart';

/// Drift table definition for notebooks.
///
/// Stores notebook metadata. The physical cover image, if any, is referenced
/// only by path — not stored as a BLOB.
@DataClassName('Notebook')
class Notebooks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 255)();
  TextColumn get coverImagePath => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}

/// Drift table definition for sketch pages.
///
/// Each sketch belongs to exactly one notebook (foreign key with CASCADE delete).
/// The [orderIndex] determines display order within the notebook.
@DataClassName('SketchRecord')
class Sketches extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get notebookId => integer().references(
        Notebooks,
        #id,
        onDelete: KeyAction.cascade,
      )();
  TextColumn get imagePath => text()();
  IntColumn get orderIndex => integer()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
