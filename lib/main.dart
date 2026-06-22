import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'data/database_helper.dart';
import 'data/repositories/category_repository_impl.dart';
import 'data/repositories/comment_repository_impl.dart';
import 'data/repositories/event_repository_impl.dart';
import 'data/repositories/group_repository_impl.dart';
import 'data/repositories/tag_repository_impl.dart';
import 'data/repositories/user_repository_impl.dart';
import 'views/views.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  // Open (and seed on first launch) the database before the app renders so
  // that MainController._load() never races with SQLite initialization.
  await DatabaseHelper.instance.database;
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => MainController(
            EventRepositoryImpl(),
            CategoryRepositoryImpl(),
            TagRepositoryImpl(),
            GroupRepositoryImpl(),
            UserRepositoryImpl(),
            CommentRepositoryImpl(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ReportController(
            CategoryRepositoryImpl(),
            GroupRepositoryImpl(),
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: const Scaffold(body: MainView()),
      ),
    );
  }
}
