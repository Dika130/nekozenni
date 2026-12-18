import 'package:material_ui/material_ui.dart';

import 'ui/core/theme/cyber_neko_theme.dart';
import 'ui/features/shell/main_shell.dart';
import 'ui/state/nekozeni_controller.dart';

class NekoZeniApp extends StatelessWidget {
  const NekoZeniApp({super.key, required this.controller});

  final NekoZeniController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NekoZeni',
      debugShowCheckedModeBanner: false,
      theme: CyberNekoTheme.build(),
      home: MainShell(controller: controller),
    );
  }
}
