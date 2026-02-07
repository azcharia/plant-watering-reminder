import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:lottie/lottie.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                'Terms of Service',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          theme.colorScheme.secondary,
                          theme.colorScheme.primary.withOpacity(0.9),
                        ],
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.25,
                      child: Lottie.asset(
                        'assets/animations/woman-reading-book-under-the-tree.json',
                        fit: BoxFit.cover,
                        repeat: true,
                        animate: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            backgroundColor: theme.colorScheme.secondary,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _buildSection(
                    context,
                    'Acceptance of Terms',
                    'By using Plant Watering Reminder, you agree to these terms of service. If you do not agree, please do not use the app. We may update these terms from time to time, and continued use constitutes acceptance of any changes.',
                    Icons.check_circle,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Use of Service',
                    'You may use our plant care services for personal, non-commercial purposes. You are responsible for maintaining the confidentiality of your account and for all activities that occur under your account.',
                    Icons.person,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'User Content',
                    'You retain ownership of all plant photos, care notes, and other content you upload. By uploading content, you grant us a license to store and display it for the purpose of providing our services.',
                    Icons.photo_library,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Prohibited Activities',
                    'You agree not to use the app for any unlawful purpose, to upload harmful content, or to interfere with the app\'s functionality. Respect other users and their plant care data.',
                    Icons.block,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Intellectual Property',
                    'The app, including its design, features, and plant care algorithms, is owned by Plant Watering Reminder. You may not copy, modify, or distribute any part of the app without permission.',
                    Icons.copyright,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Limitation of Liability',
                    'We provide the app "as is" without warranties. We are not liable for any damages arising from the use of the app, including plant care advice or data loss. Always use your judgment when caring for plants.',
                    Icons.warning,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Termination',
                    'We may terminate or suspend your account if you violate these terms. Upon termination, your right to use the app will immediately cease, but your plant data will be retained for 30 days for recovery purposes.',
                    Icons.exit_to_app,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Contact Information',
                    'For questions about these terms, contact us at naufal.putra50@gmail.com. We\'re here to help and ensure you have the best plant care experience possible.',
                    Icons.contact_mail,
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, String content, IconData icon) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: theme.colorScheme.secondary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            content,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.8),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
