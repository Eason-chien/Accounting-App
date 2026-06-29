import 'package:flutter/material.dart';
import 'pages/splash_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '理財大富翁',
      theme: ThemeData(
        useMaterial3: true,
      ),
      home: const SplashPage(), // ✅ 從載入動畫開始
    );
  }
}
