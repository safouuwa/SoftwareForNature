import 'package:sqflite/sqflite.dart';

class MockSeed {
  static Future<void> seed(Database db) async {
    await _seedUsers(db);
    await _seedGroups(db);
    await _seedUserGroups(db);
    await _seedCategories(db);
    await _seedTags(db);
    await _seedEvents(db);
    await _seedEventTags(db);
    await _seedComments(db);
  }

  static Future<void> _seedUsers(Database db) async {
    for (final u in [
      {'id': 1, 'name': 'Alice Johnson'},
      {'id': 2, 'name': 'Bob Smith'},
      {'id': 3, 'name': 'Carol Williams'},
      {'id': 4, 'name': 'David Brown'},
    ]) {
      await db.insert('users', u);
    }
  }

  static Future<void> _seedGroups(Database db) async {
    for (final g in [
      {'id': 1, 'name': 'GROUP 1', 'color': 0xFF8B5CF6},
      {'id': 2, 'name': 'GROUP 2', 'color': 0xFF06B6D4},
    ]) {
      await db.insert('groups', g);
    }
  }

  // Alice & Bob → Group 1; Carol & David → Group 2
  static Future<void> _seedUserGroups(Database db) async {
    for (final m in [
      {'user_id': 1, 'group_id': 1},
      {'user_id': 2, 'group_id': 1},
      {'user_id': 3, 'group_id': 2},
      {'user_id': 4, 'group_id': 2},
    ]) {
      await db.insert('user_groups', m);
    }
  }

  static Future<void> _seedCategories(Database db) async {
    for (final c in [
      {'id': 1, 'name': 'Nature',   'icon_path': 'assets/icons/nature.png'},
      {'id': 2, 'name': 'Wildlife', 'icon_path': 'assets/icons/wildlife.png'},
      {'id': 3, 'name': 'Climate',  'icon_path': 'assets/icons/climate.png'},
    ]) {
      await db.insert('categories', c);
    }
  }

  static Future<void> _seedTags(Database db) async {
    for (final t in [
      {'id': 1, 'name': 'urgent'},
      {'id': 2, 'name': 'outdoor'},
      {'id': 3, 'name': 'research'},
      {'id': 4, 'name': 'monitoring'},
      {'id': 5, 'name': 'conservation'},
    ]) {
      await db.insert('tags', t);
    }
  }

  static Future<void> _seedEvents(Database db) async {
    final b = DateTime.now();
    String ts(int h) => DateTime(b.year, b.month, b.day, h).toIso8601String();

    for (final e in [
      {
        'id': 1, 'title': 'Forest Survey',
        'description': 'Annual tree count in the Black Forest.',
        'category_id': 1, 'startdate': ts(8), 'enddate': ts(12),
        'mediapath': '', 'created_by_id': 1, 'group_id': 1,
        'lat': '52.5', 'lng': '13.4',
      },
      {
        'id': 2, 'title': 'Bear Tracking',
        'description': 'GPS collar monitoring session in Siberia.',
        'category_id': 2, 'startdate': ts(9), 'enddate': ts(17),
        'mediapath': '', 'created_by_id': 2, 'group_id': 1,
        'lat': '55.7', 'lng': '37.6',
      },
      {
        'id': 3, 'title': 'Air Quality Check',
        'description': 'PM2.5 monitoring across Ankara city centre.',
        'category_id': 3, 'startdate': ts(6), 'enddate': ts(18),
        'mediapath': '', 'created_by_id': 3, 'group_id': 2,
        'lat': '39.9', 'lng': '32.9',
      },
      {
        'id': 4, 'title': 'Steppe Restoration',
        'description': 'Native grass replanting on the Kazakh steppe.',
        'category_id': 1, 'startdate': ts(7), 'enddate': ts(15),
        'mediapath': '', 'created_by_id': 4, 'group_id': 2,
        'lat': '51.2', 'lng': '71.5',
      },
      {
        'id': 5, 'title': 'Snow Leopard Count',
        'description': 'Camera trap survey across the Tian Shan range.',
        'category_id': 2, 'startdate': ts(5), 'enddate': ts(20),
        'mediapath': '', 'created_by_id': 1, 'group_id': 1,
        'lat': '43.2', 'lng': '76.9',
      },
      {
        'id': 6, 'title': 'River Pollution Audit',
        'description': 'Water sample collection along the Ob River.',
        'category_id': 3, 'startdate': ts(8), 'enddate': ts(16),
        'mediapath': '', 'created_by_id': 3, 'group_id': 1,
        'lat': '55.0', 'lng': '82.9',
      },
    ]) {
      await db.insert('events', e);
    }
  }

  static Future<void> _seedEventTags(Database db) async {
    for (final l in [
      {'event_id': 1, 'tag_id': 2}, // Forest Survey    → outdoor
      {'event_id': 1, 'tag_id': 3}, // Forest Survey    → research
      {'event_id': 2, 'tag_id': 2}, // Bear Tracking    → outdoor
      {'event_id': 2, 'tag_id': 4}, // Bear Tracking    → monitoring
      {'event_id': 3, 'tag_id': 1}, // Air Quality      → urgent
      {'event_id': 3, 'tag_id': 4}, // Air Quality      → monitoring
      {'event_id': 4, 'tag_id': 3}, // Steppe           → research
      {'event_id': 4, 'tag_id': 5}, // Steppe           → conservation
      {'event_id': 5, 'tag_id': 1}, // Snow Leopard     → urgent
      {'event_id': 5, 'tag_id': 5}, // Snow Leopard     → conservation
      {'event_id': 6, 'tag_id': 1}, // River Pollution  → urgent
      {'event_id': 6, 'tag_id': 4}, // River Pollution  → monitoring
    ]) {
      await db.insert('event_tags', l);
    }
  }

  static Future<void> _seedComments(Database db) async {
    final now = DateTime.now();
    String ago(Duration d) => now.subtract(d).toIso8601String();

    for (final c in [
      {
        'id': 1, 'text': 'Found 3 new saplings in sector B.',
        'author_id': 2, 'timestamp': ago(const Duration(hours: 3)), 'event_id': 1,
      },
      {
        'id': 2, 'text': 'Camera trap caught clear footage near the eastern ridge.',
        'author_id': 1, 'timestamp': ago(const Duration(hours: 5)), 'event_id': 2,
      },
      {
        'id': 3, 'text': 'PM2.5 levels peaked at noon — full dataset uploaded.',
        'author_id': 4, 'timestamp': ago(const Duration(hours: 2)), 'event_id': 3,
      },
      {
        'id': 4, 'text': 'Northern section needs more seeds before next week.',
        'author_id': 3, 'timestamp': ago(const Duration(hours: 6)), 'event_id': 4,
      },
      {
        'id': 5, 'text': 'Confirmed two adults and one cub on camera.',
        'author_id': 2, 'timestamp': ago(const Duration(hours: 1)), 'event_id': 5,
      },
      {
        'id': 6, 'text': 'Heavy metal contamination detected — escalating to authorities.',
        'author_id': 4, 'timestamp': ago(const Duration(minutes: 45)), 'event_id': 6,
      },
    ]) {
      await db.insert('comments', c);
    }
  }
}
