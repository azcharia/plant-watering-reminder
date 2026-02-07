import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:lottie/lottie.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                'Privacy Policy',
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
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          theme.colorScheme.primary,
                          theme.colorScheme.primary.withOpacity(0.8),
                          theme.colorScheme.secondary.withOpacity(0.9),
                        ],
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.15,
                      child: Lottie.asset(
                        'assets/animations/fallen-leaf.json',
                        fit: BoxFit.cover,
                        repeat: true,
                        animate: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            backgroundColor: theme.colorScheme.primary,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSection(
                    context,
                    'Data Collection',
                    'We collect minimal personal data to provide our plant care services. This includes your email address for account creation and plant care data you voluntarily provide. We do not sell or share your personal information with third parties.',
                    Icons.privacy_tip,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Plant Data',
                    'All plant information, care schedules, and photos you add to the app are stored securely and used solely to provide personalized plant care reminders and insights. Your plant data belongs to you and can be exported or deleted at any time.',
                    Icons.local_florist,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Cloud Storage',
                    'Your data is securely stored in encrypted cloud storage to ensure you can access your plant information across multiple devices. We use industry-standard security practices to protect your information.',
                    Icons.cloud,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Third-Party Services',
                    'We use trusted third-party services for authentication (Supabase) and cloud storage. These services have their own privacy policies, and we ensure they meet our privacy standards.',
                    Icons.security,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Your Rights',
                    'You have the right to access, modify, or delete your personal data at any time. You can request data export or account deletion through the app settings or by contacting our support team.',
                    Icons.account_circle,
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    context,
                    'Contact Us',
                    'If you have any questions about our privacy policy or your data, please contact us at naufal.putra50@gmail.com. We typically respond within 24-48 hours.',
                    Icons.email,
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
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: theme.colorScheme.primary,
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
