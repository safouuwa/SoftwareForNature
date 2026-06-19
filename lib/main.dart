import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:softwarefornature/controllers/controllers.dart';

import 'views/views.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => MainController()),
        ChangeNotifierProvider(create: (_) => ReportController())],
        child: const Scaffold(
          body: MainView(),)));
  }
}
