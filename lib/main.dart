import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // Import flutter_dotenv
import 'package:supabase_flutter/supabase_flutter.dart'; // Import Supabase
import 'package:plant_watering_reminder/services/smart_notification_service.dart'; // Import SmartNotificationService
import 'package:plant_watering_reminder/services/logger_service.dart'; // Import LoggerService
import 'package:plant_watering_reminder/services/connectivity_service.dart';
import 'package:plant_watering_reminder/services/offline_database_service.dart';
import 'package:plant_watering_reminder/services/sync_service.dart';
import 'screens/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:plant_watering_reminder/services/migration_service.dart';

late final GenerativeModel model; // Declare as late final
final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.system);
final logger = LoggerService();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Ensure Flutter binding is initialized

  // Optimize for mobile performance
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  // Preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Enable frame logging in debug mode
  // debugPrintBeginFrameBanner = true;
  // debugPrintEndFrameBanner = true;.

  await SmartNotificationService()
      .init(); // Initialize SmartNotificationService

  await dotenv.load(fileName: ".env"); // Load .env file

  // Initialize Supabase
  logger.info(
    'Initializing Supabase with URL: ${dotenv.env['SUPABASE_URL']}',
    'Supabase',
  );
  try {
    await Supabase.initialize(
      url: dotenv.env['SUPABASE_URL']!,
      anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
    );
    logger.info('Supabase initialized successfully', 'Supabase');

    // Initialize offline services
    logger.info('Initializing offline services');
    await ConnectivityService().initialize();
    await OfflineDatabaseService().database; // Initialize database
    await SyncService().initialize();
    logger.info('Offline services initialized successfully');

    // Test storage access
    final supabase = Supabase.instance.client;

    // Check authentication
    final user = supabase.auth.currentUser;
    logger.info('Current user: ${user?.id ?? 'Not authenticated'}', 'Auth');

    // Test bucket access
    try {
      final buckets = await supabase.storage.listBuckets();
      logger.info(
        'Available buckets: ${buckets.map((b) => b.id).join(', ')}',
        'Storage',
      );

      if (buckets.any((b) => b.id == 'plants')) {
        logger.info('Plants bucket found, testing access...', 'Storage');
        final files = await supabase.storage.from('plants').list();
        logger.info(
          'Successfully listed files in plants bucket: ${files.length} files',
          'Storage',
        );
      } else {
        logger.warning(
          'Plants bucket not found in available buckets',
          'Storage',
        );
      }
    } catch (e) {
      logger.error('Error accessing storage', 'Storage', e);
    }
  } catch (e) {
    logger.error('Error initializing Supabase', 'Supabase', e);
    rethrow;
  }

  // Run data migration
  await MigrationService().migrateNotesToSupabase();

  model = GenerativeModel(
    model: 'gemini-2.5-flash',
    apiKey: dotenv.env['GEMINI_API_KEY']!, // Use the correct key for Gemini
  );

  final prefs = await SharedPreferences.getInstance();
  final themeString = prefs.getString('theme_mode');
  if (themeString != null) {
    switch (themeString) {
      case 'light':
        themeNotifier.value = ThemeMode.light;
        break;
      case 'dark':
        themeNotifier.value = ThemeMode.dark;
        break;
      default:
        themeNotifier.value = ThemeMode.system;
    }
  }

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale? _locale;

  void setLocale(Locale locale) {
    setState(() {
      _locale = locale;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'Plant Watering Reminder',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(primarySwatch: Colors.green, useMaterial3: true),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            primarySwatch: Colors.green,
            useMaterial3: true,
          ),
          locale: _locale,
          supportedLocales: [const Locale('en'), const Locale('id')],
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: mode,
          home: SplashScreen(setLocale: setLocale),
        );
      },
    );
  }
}
