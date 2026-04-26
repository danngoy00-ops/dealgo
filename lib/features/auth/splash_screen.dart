import 'package:flutter/material.dart';
import 'dart:async';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();
    _startTimer();
  }

  // --- LA LOGIQUE DE NAVIGATION ---
  void _startTimer() {
    Timer(const Duration(seconds: 2), () {
      if (mounted) {
        // On force la direction vers '/home' sans vérifier Firebase
        Navigator.pushReplacementNamed(context, '/home');
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/app_icon.png',
                    width: 140,
                    errorBuilder: (context, error, stackTrace) => 
                      Icon(Icons.shopping_bag, size: 80, color: theme.colorScheme.primary),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: 40,
                    child: LinearProgressIndicator(
                      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                      color: theme.colorScheme.primary,
                      minHeight: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 60),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Text(
                  "DEALGO",
                  style: theme.textTheme.labelLarge?.copyWith(
                    letterSpacing: 8,
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}