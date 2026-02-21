import 'package:aluminum/features/studio/studio_page.dart';
import 'package:flutter/material.dart';

class AluminumStudioApp extends StatelessWidget {
  const AluminumStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aluminum AI Studio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF005D7D)),
        scaffoldBackgroundColor: const Color(0xFFF2F5F8),
        useMaterial3: true,
      ),
      home: const StudioPage(),
    );
  }
}
