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

  // 1 = Nature (volcanoes, earthquakes, wildfires)
  // 2 = Wildlife (habitat loss, coral bleaching, glacier retreat)
  // 3 = Climate (hurricanes, floods, droughts, cyclones)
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
      {'id': 2, 'name': 'monitoring'},
      {'id': 3, 'name': 'high-risk'},
      {'id': 4, 'name': 'geological'},
      {'id': 5, 'name': 'climate'},
      {'id': 6, 'name': 'active'},
    ]) {
      await db.insert('tags', t);
    }
  }

  static Future<void> _seedEvents(Database db) async {
    final b = DateTime.now();
    String d(int daysOffset, int hour) =>
        DateTime(b.year, b.month, b.day + daysOffset, hour).toIso8601String();

    // Events at Iceland share the same coordinates → multi-event pin
    // Events at Japan share the same coordinates → multi-event pin
    for (final e in [
      // ── GROUP 1 – Active Monitoring (purple) ───────────────────────────────
      {
        'id': 1, 'title': 'Etna Lava Flow',
        'description': 'Active lava effusion on the south-eastern flank of Mount Etna, Sicily.',
        'category_id': 1, 'startdate': d(-2, 6), 'enddate': d(3, 23),
        'mediapath': '', 'created_by_id': 1, 'group_id': 1,
        'lat': '37.73', 'lng': '15.00',
      },
      {
        'id': 2, 'title': 'Hurricane Maria Remnants',
        'description': 'Post-tropical system tracked across the Atlantic basin after landfall.',
        'category_id': 3, 'startdate': d(-1, 8), 'enddate': d(1, 20),
        'mediapath': '', 'created_by_id': 2, 'group_id': 1,
        'lat': '18.47', 'lng': '-66.12',
      },
      {
        'id': 3, 'title': 'Yellowstone Caldera Unrest',
        'description': 'Elevated seismic swarm and ground uplift detected beneath the Yellowstone supervolcano.',
        'category_id': 1, 'startdate': d(0, 0), 'enddate': d(7, 0),
        'mediapath': '', 'created_by_id': 1, 'group_id': 1,
        'lat': '44.43', 'lng': '-110.59',
      },
      {
        'id': 4, 'title': 'Hawaiian Kilauea Eruption',
        'description': 'Ongoing lava lake activity at the Halemaʻumaʻu crater summit.',
        'category_id': 1, 'startdate': d(-5, 10), 'enddate': d(10, 10),
        'mediapath': '', 'created_by_id': 3, 'group_id': 1,
        'lat': '19.41', 'lng': '-155.28',
      },
      {
        'id': 5, 'title': 'Bengal Bay Cyclone',
        'description': 'Category 4 cyclone making landfall across the Bengal coast.',
        'category_id': 3, 'startdate': d(0, 6), 'enddate': d(2, 6),
        'mediapath': '', 'created_by_id': 4, 'group_id': 1,
        'lat': '21.45', 'lng': '89.50',
      },
      {
        'id': 6, 'title': 'Siberian Peat Fire',
        'description': 'Massive peat fire releasing carbon stores locked since the last glacial period.',
        'category_id': 1, 'startdate': d(-10, 0), 'enddate': d(5, 0),
        'mediapath': '', 'created_by_id': 1, 'group_id': 1,
        'lat': '60.00', 'lng': '105.00',
      },
      {
        'id': 7, 'title': 'Krakatoa Ash Plume',
        'description': 'Anak Krakatau ejecting ash columns up to 2 km above the crater rim.',
        'category_id': 1, 'startdate': d(-3, 14), 'enddate': d(0, 14),
        'mediapath': '', 'created_by_id': 2, 'group_id': 1,
        'lat': '-6.10', 'lng': '105.42',
      },
      {
        'id': 8, 'title': 'New South Wales Bushfire',
        'description': 'Out-of-control bushfire driven by record temperatures and low humidity.',
        'category_id': 1, 'startdate': d(-7, 11), 'enddate': d(2, 18),
        'mediapath': '', 'created_by_id': 3, 'group_id': 1,
        'lat': '-33.86', 'lng': '151.21',
      },
      // Iceland – 2 events at the same pin
      {
        'id': 9, 'title': 'Fagradalsfjall Eruption Watch',
        'description': 'Continuous fissure eruption on the Reykjanes Peninsula monitored around the clock.',
        'category_id': 1, 'startdate': d(-1, 0), 'enddate': d(14, 0),
        'mediapath': '', 'created_by_id': 1, 'group_id': 1,
        'lat': '64.86', 'lng': '-23.56',
      },
      // Japan – 3 events at the same pin
      {
        'id': 10, 'title': 'Tohoku Fault Seismic Survey',
        'description': 'High-resolution seismic survey along the Japan Trench subduction zone.',
        'category_id': 1, 'startdate': d(-4, 8), 'enddate': d(-1, 18),
        'mediapath': '', 'created_by_id': 4, 'group_id': 1,
        'lat': '38.30', 'lng': '142.37',
      },

      // ── GROUP 2 – Historical Records (cyan) ────────────────────────────────
      {
        'id': 11, 'title': 'Sumatra Megathrust Record',
        'description': 'Archival study of the 2004 Indian Ocean megathrust and resulting tsunami run-up data.',
        'category_id': 1, 'startdate': d(-30, 8), 'enddate': d(-28, 17),
        'mediapath': '', 'created_by_id': 3, 'group_id': 2,
        'lat': '3.30', 'lng': '95.85',
      },
      {
        'id': 12, 'title': 'Amazon Basin Flooding',
        'description': 'Record-breaking river levels inundating riverside communities across Amazonas state.',
        'category_id': 3, 'startdate': d(-20, 0), 'enddate': d(-5, 0),
        'mediapath': '', 'created_by_id': 4, 'group_id': 2,
        'lat': '-3.10', 'lng': '-60.02',
      },
      {
        'id': 13, 'title': 'Maldives Coral Bleaching',
        'description': 'Mass bleaching event affecting 80 % of surveyed reefs due to elevated sea surface temperatures.',
        'category_id': 2, 'startdate': d(-60, 0), 'enddate': d(-40, 0),
        'mediapath': '', 'created_by_id': 2, 'group_id': 2,
        'lat': '4.17', 'lng': '73.51',
      },
      {
        'id': 14, 'title': 'Oklahoma Tornado Outbreak',
        'description': 'Simultaneous EF3+ tornadoes across the southern plains during a historic outbreak.',
        'category_id': 3, 'startdate': d(-15, 16), 'enddate': d(-15, 22),
        'mediapath': '', 'created_by_id': 3, 'group_id': 2,
        'lat': '35.46', 'lng': '-97.51',
      },
      {
        'id': 15, 'title': 'Greenland Ice Sheet Retreat',
        'description': 'Satellite-measured record surface melt extent across the Greenland ice sheet.',
        'category_id': 2, 'startdate': d(-90, 0), 'enddate': d(-60, 0),
        'mediapath': '', 'created_by_id': 1, 'group_id': 2,
        'lat': '69.22', 'lng': '-49.90',
      },
      {
        'id': 16, 'title': 'Tonga Submarine Eruption',
        'description': 'Hunga Tonga–Hunga Haʻapai underwater eruption generating a global pressure wave.',
        'category_id': 1, 'startdate': d(-365, 10), 'enddate': d(-363, 10),
        'mediapath': '', 'created_by_id': 4, 'group_id': 2,
        'lat': '-20.55', 'lng': '-175.38',
      },
      {
        'id': 17, 'title': 'Philippine Typhoon Landfall',
        'description': 'Super Typhoon making landfall on Samar Island with sustained winds of 315 km/h.',
        'category_id': 3, 'startdate': d(-45, 4), 'enddate': d(-44, 12),
        'mediapath': '', 'created_by_id': 2, 'group_id': 2,
        'lat': '14.60', 'lng': '121.00',
      },
      // Iceland second event – same pin as id 9
      {
        'id': 18, 'title': 'Reykjanes Magma Intrusion',
        'description': 'Dike intrusion detected by GPS and InSAR — possible precursor to a new fissure opening.',
        'category_id': 1, 'startdate': d(-8, 0), 'enddate': d(1, 0),
        'mediapath': '', 'created_by_id': 3, 'group_id': 2,
        'lat': '64.86', 'lng': '-23.56',
      },
      // Japan second and third events – same pin as id 10
      {
        'id': 19, 'title': 'Kuroshio Subduction Monitor',
        'description': 'Long-term GPS buoy network tracking plate convergence along the Japan Trench.',
        'category_id': 1, 'startdate': d(-180, 0), 'enddate': d(0, 0),
        'mediapath': '', 'created_by_id': 2, 'group_id': 2,
        'lat': '38.30', 'lng': '142.37',
      },
      {
        'id': 20, 'title': 'Pacific Plate Stress Reading',
        'description': 'Focal mechanism analysis of aftershock sequences following the 2011 Tohoku event.',
        'category_id': 1, 'startdate': d(-365, 0), 'enddate': d(-360, 0),
        'mediapath': '', 'created_by_id': 1, 'group_id': 1,
        'lat': '38.30', 'lng': '142.37',
      },
    ]) {
      await db.insert('events', e);
    }
  }

  static Future<void> _seedEventTags(Database db) async {
    for (final l in [
      {'event_id': 1,  'tag_id': 6}, // Etna              → active
      {'event_id': 1,  'tag_id': 4}, // Etna              → geological
      {'event_id': 2,  'tag_id': 1}, // Hurricane         → urgent
      {'event_id': 2,  'tag_id': 5}, // Hurricane         → climate
      {'event_id': 3,  'tag_id': 3}, // Yellowstone       → high-risk
      {'event_id': 3,  'tag_id': 4}, // Yellowstone       → geological
      {'event_id': 4,  'tag_id': 6}, // Kilauea           → active
      {'event_id': 5,  'tag_id': 1}, // Bengal Cyclone    → urgent
      {'event_id': 5,  'tag_id': 5}, // Bengal Cyclone    → climate
      {'event_id': 6,  'tag_id': 1}, // Siberian Fire     → urgent
      {'event_id': 6,  'tag_id': 5}, // Siberian Fire     → climate
      {'event_id': 7,  'tag_id': 6}, // Krakatoa          → active
      {'event_id': 7,  'tag_id': 3}, // Krakatoa          → high-risk
      {'event_id': 8,  'tag_id': 1}, // NSW Bushfire      → urgent
      {'event_id': 9,  'tag_id': 2}, // Fagradalsfjall    → monitoring
      {'event_id': 9,  'tag_id': 6}, // Fagradalsfjall    → active
      {'event_id': 10, 'tag_id': 2}, // Tohoku Survey     → monitoring
      {'event_id': 10, 'tag_id': 4}, // Tohoku Survey     → geological
      {'event_id': 13, 'tag_id': 5}, // Maldives          → climate
      {'event_id': 15, 'tag_id': 5}, // Greenland         → climate
      {'event_id': 16, 'tag_id': 3}, // Tonga             → high-risk
      {'event_id': 18, 'tag_id': 3}, // Reykjanes         → high-risk
      {'event_id': 18, 'tag_id': 2}, // Reykjanes         → monitoring
    ]) {
      await db.insert('event_tags', l);
    }
  }

  static Future<void> _seedComments(Database db) async {
    final now = DateTime.now();
    String ago(Duration d) => now.subtract(d).toIso8601String();

    for (final c in [
      {
        'id': 1, 'text': 'Lava front advanced 400 m overnight — road closure extended.',
        'author_id': 2, 'timestamp': ago(const Duration(hours: 4)), 'event_id': 1,
      },
      {
        'id': 2, 'text': 'Wind shear increasing — storm expected to weaken before next landfall.',
        'author_id': 1, 'timestamp': ago(const Duration(hours: 6)), 'event_id': 2,
      },
      {
        'id': 3, 'text': 'GPS uplift rate now 3 cm/year — highest since 2004.',
        'author_id': 4, 'timestamp': ago(const Duration(hours: 2)), 'event_id': 3,
      },
      {
        'id': 4, 'text': 'New fissure opened on the lower East Rift Zone.',
        'author_id': 3, 'timestamp': ago(const Duration(hours: 1)), 'event_id': 4,
      },
      {
        'id': 5, 'text': 'Storm surge warnings issued for all low-lying coastal areas.',
        'author_id': 1, 'timestamp': ago(const Duration(minutes: 90)), 'event_id': 5,
      },
      {
        'id': 6, 'text': 'Satellite imagery confirms fire perimeter has grown to 120,000 ha.',
        'author_id': 2, 'timestamp': ago(const Duration(hours: 3)), 'event_id': 6,
      },
      {
        'id': 7, 'text': 'Tremor amplitude up 40 % in the past 6 hours — aviation alert raised.',
        'author_id': 4, 'timestamp': ago(const Duration(minutes: 30)), 'event_id': 7,
      },
      {
        'id': 8, 'text': 'Containment at 15 % — aerial water bombing resumed at dawn.',
        'author_id': 3, 'timestamp': ago(const Duration(hours: 5)), 'event_id': 8,
      },
    ]) {
      await db.insert('comments', c);
    }
  }
}
