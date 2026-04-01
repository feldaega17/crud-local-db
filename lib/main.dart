import 'package:crud/models/note_database.dart';
import 'package:crud/pages/notes_page.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NoteDatabase.initialize();
  } catch (e, st) {
    debugPrint('Failed to initialize database: $e\n$st');
    runApp(const StartupErrorApp());
    return;
  }

  runApp(
    ChangeNotifierProvider(
      create: (context) => NoteDatabase(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: NotesPage(),
    );
  }
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Aplikasi gagal diinisialisasi. Cek log console untuk detail error.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
