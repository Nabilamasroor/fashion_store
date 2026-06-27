import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  // Overriding initState to run our timer logic
  @override
  void initState() {
    super.initState();
    _navigateToNext();
  }

  void _navigateToNext() async {
    // Wait for 3 seconds on the gorgeous logo screen
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    // Check if a user is already logged in securely
    final authProvider = context.read<AuthProvider>();

    if (authProvider.user != null) {
      // User is logged in, skip directly to catalog
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else {
      // No user active, route them to log in
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF111111), // Sleek luxurious dark background
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'L U X E',
              style: TextStyle(
                color: Colors.white,
                fontSize: 42,
                fontWeight: FontWeight.w300,
                letterSpacing: 8.0,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'PREMIUM COUTURE',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 12,
                letterSpacing: 4.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
