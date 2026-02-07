import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_screen.dart';
import 'services/theme_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeNotifier.instance.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeNotifier.instance,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Karnataka Syllabus App',
          theme: ThemeData.light().copyWith(primaryColor: Colors.blue),
          darkTheme: ThemeData.dark().copyWith(primaryColor: Colors.blueGrey),
          themeMode: ThemeNotifier.instance.mode,
          home: const HomeScreen(),
        );
      },
    );
  }
}
