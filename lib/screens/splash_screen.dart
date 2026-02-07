import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plant_watering_reminder/screens/auth_screen.dart';
import 'package:plant_watering_reminder/screens/home_screen.dart';
import 'package:app_links/app_links.dart';
import 'dart:async';

class SplashScreen extends StatefulWidget {
  final void Function(Locale) setLocale;
  const SplashScreen({super.key, required this.setLocale});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _appLinks = AppLinks();
    // Removed deep link listeners for password reset
    _redirect();
  }

  Future<void> _initInitialLink() async {
    // No-op: removed deep link handling
  }

  void _handleDeepLink(Uri? uri) {
    // No-op: removed deep link handling
  }

  String? _extractParam(String fragment, String key) {
    final params = fragment.split('&');
    for (final param in params) {
      if (param.startsWith('$key=')) {
        return param.split('=')[1];
      }
    }
    return null;
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  Future<void> _redirect() async {
    // await a short delay to show the splash screen
    await Future.delayed(Duration.zero);

    final session = Supabase.instance.client.auth.currentSession;
    if (!mounted) return;

    if (session != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => HomeScreen(setLocale: widget.setLocale),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => AuthScreen(setLocale: widget.setLocale),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
