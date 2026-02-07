import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static final List<Map<String, String>> _faq = [
    {
      'q': 'How do I add a plant?',
      'a': 'To add a new plant, tap the "+" button on the main Plants screen. Fill in the plant name, select a plant type, set the watering frequency, and optionally add a photo. You can also set custom care reminders for watering, fertilizing, pruning, and repotting.',
    },
    {
      'q': 'How do I set up notifications?',
      'a': 'Go to Settings > Enable Reminders to turn on notifications. Make sure to grant notification permissions when prompted. You can customize notification timing for each plant individually when adding or editing a plant.',
    },
    {
      'q': 'How do I edit or delete a plant?',
      'a': 'Tap on any plant card to open its details. Look for the edit icon (pencil) in the top right corner to edit plant information, or the delete icon (trash can) to remove the plant permanently. Deleted plants cannot be recovered.',
    },
    {
      'q': 'How do I change my profile picture?',
      'a': 'Go to your Profile tab, tap on the camera icon overlaying your current profile picture. Choose between taking a new photo or selecting from your gallery. The image will be automatically uploaded and updated.',
    },
    {
      'q': 'How do I track plant care activities?',
      'a': 'When viewing a plant\'s details, you\'ll see care activity buttons (Water, Fertilize, Prune, Repot). Tap the relevant button to log that activity. Your care history is tracked and displayed in your profile statistics.',
    },
    {
      'q': 'Is my data backed up?',
      'a': 'Yes! All your plant data, care activities, and profile information are automatically synced to the cloud when you\'re connected to the internet. You can access your data from any device by logging into your account.',
    },
    {
      'q': 'How do I change the app language?',
      'a': 'Go to your Profile tab and look for the Language section at the bottom. Tap the dropdown menu to switch between English and Bahasa Indonesia. The change takes effect immediately.',
    },
    {
      'q': 'I\'m not receiving notifications, what should I do?',
      'a': 'First, check Settings > Enable Reminders is turned on. Then go to your device\'s Settings > Apps > Plant Watering Reminder > Notifications and ensure notifications are allowed. Also check that your device\'s Do Not Disturb mode is off.',
    },
    {
      'q': 'How do I contact support?',
      'a': 'You can contact our support team directly through the Email Support button below. We typically respond within 24-48 hours on business days.',
    },
  ];

  Future<void> _launchEmail() async {
    final packageInfo = await _getPackageInfo();
    final deviceInfo = await _getDeviceInfo();
    
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'naufal.putra50@gmail.com',
      query: 'subject=Plant Watering Reminder Support&body=Hi Support Team,%0D%0A%0D%0AI need help with:%0D%0A%0D%0A[Please describe your issue here]%0D%0A%0D%0A---%0D%0AApp Version: ${packageInfo['version']}%0D%0ADevice: ${deviceInfo['device']}%0D%0AOS: ${deviceInfo['os']}%0D%0A---',
    );
    if (await canLaunchUrl(emailLaunchUri)) {
      await launchUrl(emailLaunchUri);
    }
  }

  static Future<Map<String, String>> _getPackageInfo() async {
    return {
      'version': '1.0.0',
    };
  }

  static Future<Map<String, String>> _getDeviceInfo() async {
    return {
      'device': 'Flutter Device',
      'os': 'Android/iOS',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            AppLocalizations.of(context)!.helpSupport,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ..._faq.map(
            (item) => ExpansionTile(
              title: Text(
                item['q']!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16, right: 8, bottom: 8),
                  child: Text(
                    item['a']!,
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: Icon(
              Icons.email,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(
              'Email Support',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
            subtitle: Text(
              'naufal.putra50@gmail.com',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            onTap: _launchEmail,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            tileColor: Theme.of(context).colorScheme.surface.withOpacity(0.15),
          ),
          const SizedBox(height: 32),
          Center(
            child: Text(
              'App version: 1.0.0',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
