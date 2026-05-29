import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';
import 'package:softwarefornature/views/views.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: ChangeNotifierProvider(
        create: (_) => TimelineController(),
        child: const Scaffold(
          body: TimelineView(),
        ),
      ),
    );
  }
}
