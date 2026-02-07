import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../main.dart'; // For themeNotifier
import '../services/notification_service.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_service_screen.dart';
import 'notification_settings_screen.dart';
import 'backup_restore_screen.dart';
import 'export_import_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
    final themeString = prefs.getString('theme_mode');
    if (themeString != null) {
      switch (themeString) {
        case 'light':
          _themeMode = ThemeMode.light;
          break;
        case 'dark':
          _themeMode = ThemeMode.dark;
          break;
        default:
          _themeMode = ThemeMode.system;
      }
    }
    setState(() {});
  }

  Future<void> _setNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', enabled);
    setState(() => _notificationsEnabled = enabled);
    if (enabled) {
      await NotificationService().init();
    }
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    String themeString = 'system';
    if (mode == ThemeMode.light) themeString = 'light';
    if (mode == ThemeMode.dark) themeString = 'dark';
    await prefs.setString('theme_mode', themeString);
    setState(() => _themeMode = mode);
    themeNotifier.value = mode;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.settings)),
      body: ListView(
        children: [
          SwitchListTile(
            title: Text(AppLocalizations.of(context)!.enableReminders),
            value: _notificationsEnabled,
            onChanged: _setNotificationsEnabled,
            secondary: const Icon(Icons.notifications_active),
          ),
          ListTile(
            leading: const Icon(Icons.tune),
            title: const Text('Notification Settings'),
            subtitle: const Text(
              'Customize when and how you receive notifications',
            ),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationSettingsScreen(),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.brightness_6),
            title: Text(AppLocalizations.of(context)!.theme),
            subtitle: Text(
              _themeMode == ThemeMode.system
                  ? AppLocalizations.of(context)!.systemDefault
                  : _themeMode == ThemeMode.light
                  ? AppLocalizations.of(context)!.light
                  : AppLocalizations.of(context)!.dark,
            ),
            onTap: () async {
              final mode = await showDialog<ThemeMode>(
                context: context,
                builder:
                    (context) => SimpleDialog(
                      title: Text(AppLocalizations.of(context)!.chooseTheme),
                      children: [
                        SimpleDialogOption(
                          onPressed:
                              () => Navigator.pop(context, ThemeMode.system),
                          child: Text(
                            AppLocalizations.of(context)!.systemDefault,
                          ),
                        ),
                        SimpleDialogOption(
                          onPressed:
                              () => Navigator.pop(context, ThemeMode.light),
                          child: Text(AppLocalizations.of(context)!.light),
                        ),
                        SimpleDialogOption(
                          onPressed:
                              () => Navigator.pop(context, ThemeMode.dark),
                          child: Text(AppLocalizations.of(context)!.dark),
                        ),
                      ],
                    ),
              );
              if (mode != null) _setThemeMode(mode);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.backup),
            title: const Text('Backup & Restore'),
            subtitle: const Text('Export and import your plant data'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BackupRestoreScreen(),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.import_export),
            title: const Text('Export & Import'),
            subtitle: const Text(
              'Export data to files or import from other sources',
            ),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ExportImportScreen(),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('View Licenses'),
            onTap: () {
              showLicensePage(
                context: context,
                applicationName: 'Plant Watering Reminder',
                applicationVersion: '1.0.0',
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.assignment_outlined),
            title: const Text('Terms of Service'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TermsOfServiceScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            subtitle: const Text('Plant Watering Reminder v1.0.0'),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'Plant Watering Reminder',
                applicationVersion: '1.0.0',
                applicationLegalese: '© 2024 Azcharia',
                applicationIcon: Image.asset(
                  'assets/plantwateringreminder.png',
                  width: 64,
                  height: 64,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
