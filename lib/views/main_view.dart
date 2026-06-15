import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../controllers/controllers.dart';
import 'views.dart';

class MainView extends StatelessWidget {
  const MainView({super.key});

  @override
  Widget build(BuildContext context) {
    final mainController = context.watch<MainController>();
    return Column(
      children: [
        TopBarView(mainController: mainController),
        Expanded(child: MapView(mainController: mainController)),
        SizedBox(height: 8),
        Expanded(child: TimelineView(mainController: mainController)),
      ],
    );
  }
}