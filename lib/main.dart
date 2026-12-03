import 'dart:async';

import 'package:flutter/material.dart';

import 'main_menu_screen.dart';
import 'ui_click_sound.dart';

void main() => runApp(const OldTestamentApp());

class OldTestamentApp extends StatefulWidget {
  const OldTestamentApp({super.key});

  @override
  State<OldTestamentApp> createState() => _OldTestamentAppState();
}

class _OldTestamentAppState extends State<OldTestamentApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(UiClickSound.stop());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(UiClickSound.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Old Testament',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD8B675),
          brightness: Brightness.dark,
          surface: const Color(0xFF101B32),
        ),
        scaffoldBackgroundColor: const Color(0xFF101B32),
      ),
      home: const MainMenuScreen(),
    );
  }
}
