import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/care_event_service.dart';
import '../services/localization_utils.dart';
import '../services/plant_service.dart';
import '../services/profile_service.dart';
import '../models/profile.dart';
import 'splash_screen.dart';
import 'settings_screen.dart';
import 'help_support_screen.dart';

class ProfileScreen extends StatefulWidget {
  final void Function(Locale locale)? setLocale;
  const ProfileScreen({super.key, this.setLocale});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final CareEventService _careEventService = CareEventService();
  final PlantService _plantService = PlantService();
  final ProfileService _profileService = ProfileService();
  Profile? _profile;
  Map<String, int> _careStats = {
    'Watered': 0,
    'Pruned': 0,
    'Fertilized': 0,
    'Repotted': 0,
  };
  bool _loading = true;
  int _plantCount = 0;

  final Map<String, IconData> _careIcons = {
    'Watered': Icons.water_drop,
    'Pruned': Icons.content_cut,
    'Fertilized': Icons.local_florist,
    'Repotted': Icons.grass,
  };
  final Map<String, Color> _careColors = {
    'Watered': Color(0xFFB2DFDB), // Soft teal
    'Pruned': Color(0xFFD1C4E9), // Soft purple
    'Fertilized': Color(0xFFFFE0B2), // Soft orange
    'Repotted': Color(0xFFD7CCC8), // Soft brown
  };

  final ImagePicker _picker = ImagePicker();
  Uint8List? _profileImage;
  String? _profileImageUrl;

  Future<void> _pickProfileImage() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(AppLocalizations.of(context)!.changeProfilePicture),
            content: Text(AppLocalizations.of(context)!.chooseImageSource),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, ImageSource.camera),
                child: Text(AppLocalizations.of(context)!.camera),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, ImageSource.gallery),
                child: Text(AppLocalizations.of(context)!.gallery),
              ),
            ],
          ),
    );
    if (source != null) {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        await _uploadProfileImage(bytes);
      }
    }
  }

  Future<void> _uploadProfileImage(Uint8List imageBytes) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final fileName = 'profile_${user.id}.jpg';
      final filePath = 'profiles/$fileName';

      await Supabase.instance.client.storage
          .from('profiles')
          .uploadBinary(filePath, imageBytes);

      final imageUrl = Supabase.instance.client.storage
          .from('profiles')
          .getPublicUrl(filePath);

      await _profileService.updateProfileImage(user.id, imageUrl);

      setState(() {
        _profileImageUrl = imageUrl;
        _profileImage = imageBytes;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to upload image: $e')));
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadCareStats();
    _loadPlantCount();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final profile = await _profileService.getProfile();
    if (mounted) {
      setState(() {
        _profile = profile;
        _profileImageUrl = profile?.profileImageUrl;
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadCareStats();
  }

  Future<void> _loadCareStats() async {
    final events = await _careEventService.getAllCareEvents();
    final stats = {'Watered': 0, 'Pruned': 0, 'Fertilized': 0, 'Repotted': 0};
    for (final event in events) {
      final type = event.type.toLowerCase();
      if (type == 'watered') stats['Watered'] = stats['Watered']! + 1;
      if (type == 'pruned') stats['Pruned'] = stats['Pruned']! + 1;
      if (type == 'fertilized') stats['Fertilized'] = stats['Fertilized']! + 1;
      if (type == 'repotted') stats['Repotted'] = stats['Repotted']! + 1;
    }
    setState(() {
      _careStats = stats;
      _loading = false;
    });
  }

  Future<void> _loadPlantCount() async {
    final plants = await _plantService.getPlants();
    setState(() {
      _plantCount = plants.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header with gradient background
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.colorScheme.primary.withOpacity(0.1),
                    theme.colorScheme.primary.withOpacity(0.05),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
                child: Column(
                  children: [
                    // Profile picture with camera overlay
                    Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.shadow.withOpacity(
                                  0.1,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 60,
                            backgroundColor: theme.cardColor,
                            backgroundImage:
                                _profileImage != null
                                    ? MemoryImage(_profileImage!)
                                    : _profileImageUrl != null
                                    ? NetworkImage(_profileImageUrl!)
                                    : null,
                            child:
                                _profileImage == null &&
                                        _profileImageUrl == null
                                    ? Icon(
                                      Icons.account_circle,
                                      size: 100,
                                      color: theme.colorScheme.primary,
                                    )
                                    : null,
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _pickProfileImage,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.colorScheme.shadow.withOpacity(
                                      0.2,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.camera_alt,
                                color: theme.colorScheme.onPrimary,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Username with verified badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _profile?.username ?? 'Loading...',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_profile != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check,
                              size: 16,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Member since and plant count
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _profile != null
                                ? 'Member since ${_profile!.createdAt.year}'
                                : 'Loading...',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.7,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            AppLocalizations.of(
                              context,
                            )!.plantsCount(_plantCount),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Care Stats Section
                  Text(
                    AppLocalizations.of(context)!.careStats,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : Container(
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
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            for (final type in [
                              'Watered',
                              'Pruned',
                              'Fertilized',
                              'Repotted',
                            ])
                              _CareStatItem(
                                label: localizedCareType(context, type),
                                value: _careStats[type].toString(),
                                icon: _careIcons[type]!,
                                color: _careColors[type]!,
                              ),
                          ],
                        ),
                      ),
                  const SizedBox(height: 32),
                  // Account Section
                  Text(
                    AppLocalizations.of(context)!.account,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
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
                    child: Column(
                      children: [
                        _AccountTile(
                          icon: Icons.settings_outlined,
                          label: AppLocalizations.of(context)!.settings,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SettingsScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1, indent: 72),
                        _AccountTile(
                          icon: Icons.help_outline,
                          label: AppLocalizations.of(context)!.helpSupport,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const HelpSupportScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1, indent: 72),
                        _AccountTile(
                          icon: Icons.logout,
                          label: AppLocalizations.of(context)!.logout,
                          isLogout: true,
                          onTap: () async {
                            await Supabase.instance.client.auth.signOut();
                            if (mounted) {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder:
                                      (context) => SplashScreen(
                                        setLocale:
                                            widget.setLocale ?? (Locale _) {},
                                      ),
                                ),
                                (route) => false,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Language Section
                  Container(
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
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.language,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context)!.language,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Choose your preferred language',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                        DropdownButton<Locale>(
                          value: Localizations.localeOf(context),
                          underline: const SizedBox(),
                          icon: Icon(
                            Icons.arrow_drop_down,
                            color: theme.colorScheme.primary,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: Locale('en'),
                              child: Text('English'),
                            ),
                            DropdownMenuItem(
                              value: Locale('id'),
                              child: Text('Bahasa Indonesia'),
                            ),
                          ],
                          onChanged: (locale) {
                            if (locale != null && widget.setLocale != null) {
                              widget.setLocale!(locale);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CareStatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _CareStatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      ],
    );
  }
}

class StatCardIconOnly extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;
  final String label;
  const StatCardIconOnly({
    super.key,
    required this.icon,
    required this.value,
    required this.color,
    required this.label,
  });
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          showDialog(
            context: context,
            builder:
                (context) => AlertDialog(
                  title: Text(label, textAlign: TextAlign.center),
                  content: Text(
                    value,
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(AppLocalizations.of(context)!.ok),
                    ),
                  ],
                ),
          );
        },
        child: Tooltip(
          message: label,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            constraints: const BoxConstraints(minHeight: 110),
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.18),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.25)),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 38),
                const SizedBox(height: 12),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 28,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isLogout;

  const _AccountTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isLogout = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(
        icon,
        color: isLogout ? Colors.red : theme.colorScheme.onSurface,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: isLogout ? Colors.red : theme.colorScheme.onSurface,
          fontWeight: isLogout ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: isLogout ? Colors.red : theme.colorScheme.onSurface.withOpacity(0.5),
      ),
      onTap: onTap,
    );
  }
}
