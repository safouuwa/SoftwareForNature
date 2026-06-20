import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';

import 'data/repositories/category_repository_impl.dart';
import 'data/repositories/comment_repository_impl.dart';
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
    // Provider sits above MaterialApp so dialog routes on the root navigator
    // can still resolve MainController.
    return ChangeNotifierProvider(
      create: (_) => MainController(
        EventRepositoryImpl(),
        CategoryRepositoryImpl(),
        TagRepositoryImpl(),
        GroupRepositoryImpl(),
        UserRepositoryImpl(),
        CommentRepositoryImpl(),
      ),
      child: const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: MainView()),
      ),
    );
  }
}
