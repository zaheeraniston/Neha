import 'dart:async';
import 'package:flutter/material.dart';
import '../services/viewer_client_service.dart';
import 'connect_screen.dart';
import 'viewer_home_screen.dart';

class ViewerSplashScreen extends StatefulWidget {
  const ViewerSplashScreen({super.key});

  @override
  State<ViewerSplashScreen> createState() => _ViewerSplashScreenState();
}

class _ViewerSplashScreenState extends State<ViewerSplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), () async {
      final restored = await ViewerClientService.instance
          .restoreSession()
          .timeout(const Duration(milliseconds: 400), onTimeout: () => false);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              restored ? const ViewerHomeScreen() : const ConnectScreen(),
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A0826), Color(0xFF6D1B54), Color(0xFFBE185D)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/icon/neha_viewer_logo.png',
                  width: 96,
                  height: 96,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Neha Viewer',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Companion Activity & Report Viewer',
                style: TextStyle(color: Colors.pink.shade100, fontSize: 13.5),
              ),
              const Spacer(flex: 3),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/icon/neurox_logo.png',
                      height: 40,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Developed by Zaheer',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Founder of Neurox Technology',
                      style: TextStyle(
                        color: Colors.pink.shade200,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
