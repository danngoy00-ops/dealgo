// lib/components/app_loading.dart
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'dart:io' show Platform;

class AppLoading extends StatelessWidget {
  final double size;
  final Color? color;

  const AppLoading({
    super.key, 
    this.size = 24.0, 
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = color ?? Theme.of(context).primaryColor;

    // Design pour iOS
    if (Platform.isIOS) {
      return Center(
        child: CupertinoActivityIndicator(
          radius: size / 2,
          color: primaryColor,
        ),
      );
    }

    // Design pour Android et autres plateformes
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(
          strokeWidth: 3,
          valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
          // Ajout d'un style "rounded" pour les extrémités (Android 12+)
          strokeCap: StrokeCap.round,
        ),
      ),
    );
  }
}