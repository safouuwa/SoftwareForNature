import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/controllers.dart';
import 'data/repositories/category_repository_impl.dart';
import 'data/repositories/event_repository_impl.dart';
import 'data/repositories/group_repository_impl.dart';
import 'data/repositories/tag_repository_impl.dart';
import 'data/repositories/user_repository_impl.dart';
import 'views/views.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<GroupController>(
          create: (_) =>
              GroupController(GroupRepositoryImpl(), UserRepositoryImpl()),
        ),
        ChangeNotifierProvider<EventController>(
          create: (_) => EventController(
            EventRepositoryImpl(),
            CategoryRepositoryImpl(),
            TagRepositoryImpl(),
          ),
        ),
        ChangeNotifierProxyProvider2<GroupController, EventController,
            MapController>(
          create: (ctx) => MapController(
            ctx.read<GroupController>(),
            ctx.read<EventController>(),
          ),
          update: (_, __, ___, map) => map!,
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.light,
          scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF8B5CF6),
            brightness: Brightness.light,
          ),
        ),
        home: const MapView(),
      ),
    );
  }
}
