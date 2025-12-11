import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/home/splash_screen.dart';

class SplitwiseApp extends StatelessWidget {
  const SplitwiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: MaterialApp(
        title: 'SplitWise Flutter',
        theme: ThemeData(primarySwatch: Colors.blue),
        home: const SplashScreen(), // 👈 start here
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
