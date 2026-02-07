import 'package:flutter/material.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/screens/add_plant_screen.dart';

import 'package:google_generative_ai/google_generative_ai.dart';
import '../main.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:plant_watering_reminder/widgets/plant_grid_item.dart';
import 'package:plant_watering_reminder/models/care_event.dart';

import 'package:intl/intl.dart';
import 'profile_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../services/localization_utils.dart';
import 'package:plant_watering_reminder/services/profile_service.dart';
import 'package:plant_watering_reminder/services/ai_plant_care_service.dart';
import 'package:plant_watering_reminder/widgets/plant_health_overview.dart';
import 'package:plant_watering_reminder/utils/animation_utils.dart';
import 'package:plant_watering_reminder/screens/analytics_dashboard_screen.dart';
import 'package:plant_watering_reminder/services/offline_plant_service.dart';
import 'package:plant_watering_reminder/services/offline_care_event_service.dart';
import 'package:plant_watering_reminder/widgets/sync_status_widget.dart';

class HomeScreen extends StatefulWidget {
  final void Function(Locale locale)? setLocale;
  const HomeScreen({super.key, this.setLocale});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final OfflinePlantService _plantService = OfflinePlantService();
  final OfflineCareEventService _careEventService = OfflineCareEventService();
  final ProfileService _profileService = ProfileService();
  final AIPlantCareService _aiCareService = AIPlantCareService();
  String? _username;
  List<Plant> _plants = [];
  List<CareEvent> _allCareEvents = [];
  Map<String, PlantHealthScore> _plantHealthScores = {};
  bool _isLoadingCareEvents = false;
  int _selectedIndex = 0;
  List<CareEvent> _filteredCareEvents = [];
  String? _selectedPlantId;
  String _searchType = '';
  bool _sortDescending = true;
  int _streak = 0;
  List<Plant> _plantsNeedingWaterToday = [];
  List<Plant> _plantsUpcomingWater = [];
  Map<DateTime, List<CareEvent>> _eventsByDay = {};
  String? _dailyTip;
  bool _loadingTip = false;

  Future<void> _loadStreak() async {
    final events = await _careEventService.getAllCareEvents();
    setState(() {
      _allCareEvents = events;
      _streak = _calculateStreak(events);
    });
  }

  @override
  void initState() {
    super.initState();
    _loadPlants();
    _loadStreak();
    _computeCareNeeds();
    _groupEventsByDay();
    _loadUsername();
  }

  Future<void> _loadUsername() async {
    final profile = await _profileService.getProfile();
    if (mounted && profile != null) {
      setState(() {
        _username = profile.username;
      });
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    if (index == 1) {
      _loadPlants();
    }
    if (index == 2) {
      _loadAllCareEvents();
    }
  }

  void _filterCareEvents() {
    setState(() {
      List<CareEvent> events = _allCareEvents;
      if (_selectedPlantId != null) {
        events = events.where((e) => e.plantId == _selectedPlantId).toList();
      }
      if (_searchType.isNotEmpty) {
        events =
            events
                .where(
                  (e) =>
                      e.type.toLowerCase().contains(_searchType.toLowerCase()),
                )
                .toList();
      }
      events.sort(
        (a, b) =>
            _sortDescending
                ? b.timestamp.compareTo(a.timestamp)
                : a.timestamp.compareTo(b.timestamp),
      );
      _filteredCareEvents = events;
    });
  }

  Future<void> _loadAllCareEvents() async {
    setState(() => _isLoadingCareEvents = true);
    try {
      final events = await _careEventService.getAllCareEvents();
      if (mounted) {
        setState(() {
          _allCareEvents = events;
          _streak = _calculateStreak(events);
          _filterCareEvents();
        });
        _groupEventsByDay();
      }
    } finally {
      if (mounted) setState(() => _isLoadingCareEvents = false);
    }
  }

  Future<void> _addCareEventDialog() async {
    String? type;
    String? note;
    String? plantId = _plants.isNotEmpty ? _plants.first.id : null;
    final formKey = GlobalKey<FormState>();
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Care Event'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: plantId,
                  decoration: const InputDecoration(labelText: 'Plant'),
                  items:
                      _plants
                          .map(
                            (plant) => DropdownMenuItem(
                              value: plant.id,
                              child: Text(plant.name),
                            ),
                          )
                          .toList(),
                  onChanged: (val) => plantId = val,
                  validator: (val) => val == null ? 'Select a plant' : null,
                ),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'Watered', child: Text('Watered')),
                    DropdownMenuItem(
                      value: 'Fertilized',
                      child: Text('Fertilized'),
                    ),
                    DropdownMenuItem(value: 'Pruned', child: Text('Pruned')),
                    DropdownMenuItem(
                      value: 'Repotted',
                      child: Text('Repotted'),
                    ),
                  ],
                  onChanged: (val) => type = val,
                  validator: (val) => val == null ? 'Select a type' : null,
                ),
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                  ),
                  onChanged: (val) => note = val,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final event = CareEvent(
                    id: null,
                    plantId: plantId!,
                    type: type!,
                    timestamp: DateTime.now(),
                    note: note,
                  );
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);

                  await _careEventService.addCareEvent(event);
                  await _loadAllCareEvents();

                  navigator.pop();
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Care event added!')),
                  );
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showDailyTip(Plant plant) async {
    try {
      final locale = Localizations.localeOf(context).languageCode;
      final prompt =
          locale == 'id'
              ? 'Berikan tips merawat tanaman ${plant.name} (${plant.type}) dalam 1 kalimat singkat.'
              : 'Give a care tip for the plant ${plant.name} (${plant.type}) in one short sentence.';
      final response = await model.generateContent([Content.text(prompt)]);
      final tip = response.text;

      if (mounted) {
        showDialog(
          context: context,
          builder:
              (context) => AlertDialog(
                title: Text('Daily Tip for ${plant.name}'),
                content: Text(tip ?? 'No tip available today.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder:
              (context) => AlertDialog(
                title: const Text('Error'),
                content: const Text(
                  'Failed to generate tip. Please try again.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
      }
    }
  }

  Future<void> _loadPlants() async {
    final plants = await _plantService.getPlants();
    setState(() {
      _plants = plants;
    });
    _computeCareNeeds();
    _loadPlantHealthScores();
  }

  Future<void> _loadPlantHealthScores() async {
    // Load health scores for all plants in background
    for (final plant in _plants) {
      try {
        final careHistory = await _careEventService.getCareEventsForPlant(
          plant.id,
        );
        final healthScore = await _aiCareService.calculatePlantHealthScore(
          plant,
          careHistory.take(20).toList(),
        );

        if (mounted) {
          setState(() {
            _plantHealthScores[plant.id] = healthScore;
          });
        }
      } catch (e) {
        // Silently handle errors - health scores are not critical
        continue;
      }
    }
  }

  Future<void> _deletePlant(String plantId) async {
    try {
      final plantToDelete = _plants.firstWhere((p) => p.id == plantId);
      await _plantService.deletePlant(plantToDelete);
      setState(() {
        _plants.removeWhere((plant) => plant.id == plantId);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Plant deleted successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error deleting plant: $e')));
      }
    }
  }

  void _confirmDeleteAllPlants() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete All Plants'),
          content: const Text(
            'Are you sure you want to delete ALL plants? This action cannot be undone.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Dismiss dialog
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                // Capture ScaffoldMessengerState from the dialog's context before it's popped
                final ScaffoldMessengerState scaffoldMessenger =
                    ScaffoldMessenger.of(context);
                Navigator.of(context).pop(); // Dismiss confirmation dialog

                await _plantService.deleteAllPlants();
                _loadPlants(); // Reload plants to update the UI

                // Show the snackbar using the captured ScaffoldMessenger
                scaffoldMessenger.showSnackBar(
                  const SnackBar(content: Text('All plants deleted!')),
                );
              },
              child: const Text('Delete All'),
            ),
          ],
        );
      },
    );
  }

  int _calculateStreak(List<CareEvent> events) {
    if (events.isEmpty) return 0;
    // Extract unique days with care events
    final uniqueDays =
        events
            .map(
              (e) => DateTime(
                e.timestamp.year,
                e.timestamp.month,
                e.timestamp.day,
              ),
            )
            .toSet()
            .toList();
    uniqueDays.sort((a, b) => b.compareTo(a)); // Descending
    int streak = 0;
    DateTime today = DateTime.now();
    for (int i = 0; i < uniqueDays.length; i++) {
      DateTime date = uniqueDays[i];
      DateTime expected = today.subtract(Duration(days: streak));
      if (date == expected) {
        streak++;
      } else if (date.isBefore(expected)) {
        break;
      }
    }
    return streak;
  }

  void _computeCareNeeds() {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    List<Plant> dueToday = [];
    List<Plant> upcoming = [];
    for (final plant in _plants) {
      if (plant.wateringInterval != null) {
        final nextWater = plant.lastWatered.add(
          Duration(days: plant.wateringInterval!),
        );
        final nextWaterDate = DateTime(
          nextWater.year,
          nextWater.month,
          nextWater.day,
        );
        if (nextWaterDate.isAtSameMomentAs(todayDate)) {
          dueToday.add(plant);
        } else if (nextWaterDate.isAfter(todayDate) &&
            nextWaterDate.difference(todayDate).inDays <= 7) {
          upcoming.add(plant);
        }
      }
    }
    setState(() {
      _plantsNeedingWaterToday = dueToday;
      _plantsUpcomingWater = upcoming;
    });
  }

  void _groupEventsByDay() {
    final Map<DateTime, List<CareEvent>> map = {};
    for (final event in _allCareEvents) {
      final day = DateTime(
        event.timestamp.year,
        event.timestamp.month,
        event.timestamp.day,
      );
      map.putIfAbsent(day, () => []).add(event);
    }
    setState(() {
      _eventsByDay = map;
    });
  }

  Future<void> _generateDailyTip() async {
    setState(() {
      _loadingTip = true;
    });
    try {
      final locale = Localizations.localeOf(context).languageCode;
      final prompt =
          locale == 'id'
              ? 'Berikan tips merawat tanaman hias secara umum dalam 1 kalimat singkat.'
              : 'Give a general houseplant care tip in one short sentence.';
      final response = await model.generateContent([Content.text(prompt)]);
      setState(() {
        _dailyTip = response.text ?? 'No tip available today.';
      });
    } catch (e) {
      setState(() {
        _dailyTip = 'Failed to generate tip.';
      });
    } finally {
      setState(() {
        _loadingTip = false;
      });
    }
  }

  // Method to build the My Plants view
  Widget _buildMyPlantsView() {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child:
          _plants.isEmpty
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.eco_outlined,
                      size: 64,
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withOpacity(0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No plants yet',
                      style: Theme.of(
                        context,
                      ).textTheme.headlineSmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add your first plant to start your garden',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.5),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AddPlantScreen(),
                          ),
                        );
                        _loadPlants();
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Add Plant'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              )
              : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(16.0),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12.0,
                            mainAxisSpacing: 12.0,
                            childAspectRatio: 0.75,
                          ),
                      itemCount: _plants.length,
                      itemBuilder: (context, index) {
                        final plant = _plants[index];
                        return TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: Duration(milliseconds: 300 + (index * 100)),
                          curve: Curves.easeOut,
                          builder: (context, value, child) {
                            return Transform.scale(
                              scale: 0.95 + (value * 0.05),
                              child: Opacity(opacity: value, child: child),
                            );
                          },
                          child: Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outline.withOpacity(0.1),
                              ),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Theme.of(context).cardColor,
                                    Theme.of(
                                      context,
                                    ).cardColor.withOpacity(0.95),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.shadow.withOpacity(0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: PlantGridItem(
                                plant: plant,
                                healthScore: _plantHealthScores[plant.id],
                                onDelete: () async {
                                  await _deletePlant(plant.id);
                                },
                                onShowTip: () => _showDailyTip(plant),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  // Analytics section
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          AnimationUtils.slideRoute(
                            const AnalyticsDashboardScreen(),
                          ),
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.blue.withOpacity(0.1),
                              Colors.blue.withOpacity(0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.blue.withOpacity(0.2),
                          ),
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.analytics_outlined,
                                color: Colors.blue,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Analytics',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'View your plant care insights and achievements',
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface.withOpacity(0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withOpacity(0.5),
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Discover section
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () async {
                        try {
                          final Uri url = Uri.parse(
                            'https://www.thespruce.com/most-popular-houseplants-4766580',
                          );
                          if (await canLaunchUrl(url)) {
                            await launchUrl(
                              url,
                              mode: LaunchMode.externalApplication,
                            );
                          } else {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Could not open the website'),
                                ),
                              );
                            }
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: ${e.toString()}')),
                            );
                          }
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Theme.of(
                                context,
                              ).colorScheme.primary.withOpacity(0.1),
                              Theme.of(
                                context,
                              ).colorScheme.primary.withOpacity(0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.primary.withOpacity(0.2),
                          ),
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.explore_outlined,
                                color: Theme.of(context).colorScheme.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Discover',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Theme.of(
                                            context,
                                          ).colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Explore new plants and get inspired!',
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface.withOpacity(0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withOpacity(0.5),
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
    );
  }

  // Method to build the Home view
  Widget _buildHomeView() {
    final theme = Theme.of(context);
    return SafeArea(
      child: Container(
        color: theme.scaffoldBackgroundColor,
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              _loadPlants(),
              _loadStreak(),
              _generateDailyTip(),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sync Status Widget
                  const SyncStatusWidget(),

                  // Header with greeting and streak
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _username != null ? 'Hi, $_username!' : 'Hi there!',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Let\'s take care of your plants',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder:
                                (context) => AlertDialog(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  title: const Row(
                                    children: [
                                      Icon(
                                        Icons.local_fire_department,
                                        color: Colors.deepOrange,
                                      ),
                                      SizedBox(width: 8),
                                      Text('Streak Info'),
                                    ],
                                  ),
                                  content: Text(
                                    _streak > 0
                                        ? AppLocalizations.of(
                                          context,
                                        )!.streakMessage(_streak.toString())
                                        : 'No streak yet. Take care of your plants today to start a streak!',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Got it'),
                                    ),
                                  ],
                                ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.orange[100]!, Colors.orange[50]!],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.orange.withOpacity(0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.local_fire_department,
                                color: Colors.deepOrange,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$_streak',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepOrange,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Plant Health Overview
                  PlantHealthOverview(
                    plants: _plants,
                    healthScores: _plantHealthScores,
                  ),

                  // Daily Tip Card with enhanced design
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          theme.colorScheme.primary.withOpacity(0.1),
                          theme.colorScheme.primary.withOpacity(0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: theme.colorScheme.primary.withOpacity(0.2),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.tips_and_updates,
                                  color: Colors.amber,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Daily Tip',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                icon:
                                    _loadingTip
                                        ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                        : const Icon(Icons.refresh),
                                tooltip: 'Refresh Tip',
                                onPressed:
                                    _loadingTip ? null : _generateDailyTip,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _dailyTip ?? 'Tap refresh to get a tip!',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Today's To-Do List with enhanced design
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.today,
                          color: theme.colorScheme.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Today\'s Tasks',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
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
                    child:
                        _plantsNeedingWaterToday.isEmpty
                            ? Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    size: 48,
                                    color: theme.colorScheme.primary
                                        .withOpacity(0.5),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'All caught up!',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.7),
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No plants need watering today',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withOpacity(0.5),
                                    ),
                                  ),
                                ],
                              ),
                            )
                            : Column(
                              children: [
                                ..._plantsNeedingWaterToday.map(
                                  (plant) => Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.red.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.water_drop,
                                            color: Colors.red,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                plant.name,
                                                style:
                                                    theme.textTheme.titleMedium,
                                              ),
                                              Text(
                                                'Needs watering today',
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: theme
                                                          .colorScheme
                                                          .onSurface
                                                          .withOpacity(0.6),
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          style: IconButton.styleFrom(
                                            backgroundColor: Colors.green
                                                .withOpacity(0.1),
                                          ),
                                          icon: const Icon(
                                            Icons.check_circle_outline,
                                            color: Colors.green,
                                          ),
                                          tooltip: 'Mark as watered',
                                          onPressed: () async {
                                            final updated = Plant(
                                              id: plant.id,
                                              name: plant.name,
                                              type: plant.type,
                                              lastWatered: DateTime.now(),
                                              localImagePath:
                                                  plant.localImagePath,
                                              notes: plant.notes,
                                              wateringInterval:
                                                  plant.wateringInterval,
                                            );
                                            await _plantService.updatePlant(
                                              updated,
                                              null,
                                            );
                                            await _loadPlants();
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                  ),
                  const SizedBox(height: 24),

                  // Upcoming Plants List with enhanced design
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.calendar_today,
                          color: Colors.orange,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Upcoming Care',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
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
                    child:
                        _plantsUpcomingWater.isEmpty
                            ? Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.calendar_today_outlined,
                                    size: 48,
                                    color: theme.colorScheme.primary
                                        .withOpacity(0.5),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No upcoming care',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.7),
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'All plants are on schedule',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withOpacity(0.5),
                                    ),
                                  ),
                                ],
                              ),
                            )
                            : Column(
                              children: [
                                ..._plantsUpcomingWater.map((plant) {
                                  final nextWater = plant.lastWatered.add(
                                    Duration(days: plant.wateringInterval!),
                                  );
                                  final days =
                                      nextWater
                                          .difference(DateTime.now())
                                          .inDays;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withOpacity(
                                              0.1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.schedule,
                                            color: Colors.orange,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                plant.name,
                                                style:
                                                    theme.textTheme.titleMedium,
                                              ),
                                              Text(
                                                'Water in $days day${days == 1 ? '' : 's'}',
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: theme
                                                          .colorScheme
                                                          .onSurface
                                                          .withOpacity(0.6),
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                  ),
                  const SizedBox(height: 24),

                  // Calendar with enhanced design
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.purple.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.calendar_month,
                          color: Colors.purple,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Care Calendar',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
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
                    padding: const EdgeInsets.all(12),
                    child: TableCalendar(
                      firstDay: DateTime.utc(2023, 1, 1),
                      lastDay: DateTime.utc(2030, 12, 31),
                      focusedDay: DateTime.now(),
                      calendarFormat: CalendarFormat.month,
                      headerStyle: HeaderStyle(
                        formatButtonVisible: false,
                        titleCentered: true,
                        titleTextStyle: (theme.textTheme.titleMedium ??
                                const TextStyle())
                            .copyWith(fontWeight: FontWeight.bold),
                        leftChevronIcon: Icon(
                          Icons.chevron_left,
                          color: theme.colorScheme.primary,
                        ),
                        rightChevronIcon: Icon(
                          Icons.chevron_right,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      calendarStyle: CalendarStyle(
                        todayDecoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.3),
                          shape: BoxShape.circle,
                        ),
                        selectedDecoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        weekendTextStyle: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                        outsideDaysVisible: false,
                      ),
                      eventLoader: (day) {
                        final d = DateTime(day.year, day.month, day.day);
                        return _eventsByDay[d] ?? [];
                      },
                      calendarBuilders: CalendarBuilders(
                        markerBuilder: (context, date, events) {
                          if (events.isNotEmpty) {
                            return Positioned(
                              bottom: 1,
                              child: Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            );
                          }
                          return null;
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCareHistoryView() {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: _loadAllCareEvents,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Care History',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.refresh),
                            onPressed: _loadAllCareEvents,
                            tooltip: 'Refresh',
                          ),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: _addCareEventDialog,
                            tooltip: 'Add Event',
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Stats Cards
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.shadow.withOpacity(
                                  0.05,
                                ),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                _allCareEvents.length.toString(),
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              Text(
                                'Total Events',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.shadow.withOpacity(
                                  0.05,
                                ),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                '$_streak',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                              Text(
                                'Day Streak',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Filters Section
                  Container(
                    padding: const EdgeInsets.all(16),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Filters',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          decoration: InputDecoration(
                            labelText: 'Search by type',
                            prefixIcon: const Icon(Icons.search),
                            filled: true,
                            fillColor: theme.scaffoldBackgroundColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onChanged: (val) {
                            _searchType = val;
                            _filterCareEvents();
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String?>(
                                value: _selectedPlantId,
                                hint: const Text('All Plants'),
                                decoration: InputDecoration(
                                  labelText: 'Filter by plant',
                                  filled: true,
                                  fillColor: theme.scaffoldBackgroundColor,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: [
                                  const DropdownMenuItem(
                                    value: null,
                                    child: Text('All Plants'),
                                  ),
                                  ..._plants.map(
                                    (plant) => DropdownMenuItem(
                                      value: plant.id,
                                      child: Text(plant.name),
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  setState(() {
                                    _selectedPlantId = val;
                                    _filterCareEvents();
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              icon: Icon(
                                _sortDescending
                                    ? Icons.arrow_downward
                                    : Icons.arrow_upward,
                                color: theme.colorScheme.primary,
                              ),
                              tooltip:
                                  _sortDescending
                                      ? 'Newest first'
                                      : 'Oldest first',
                              onPressed: () {
                                setState(() {
                                  _sortDescending = !_sortDescending;
                                  _filterCareEvents();
                                });
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.delete),
                                label: const Text('Delete by Plant'),
                                onPressed:
                                    _selectedPlantId == null
                                        ? null
                                        : () async {
                                          final plant = _plants.firstWhere(
                                            (p) => p.id == _selectedPlantId,
                                            orElse:
                                                () => Plant(
                                                  id: '',
                                                  name: 'Unknown',
                                                  type: '',
                                                  lastWatered: DateTime.now(),
                                                ),
                                          );
                                          if (plant.id.isEmpty) return;
                                          final confirm = await showDialog<
                                            bool
                                          >(
                                            context: context,
                                            builder:
                                                (context) => AlertDialog(
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          20,
                                                        ),
                                                  ),
                                                  title: const Text(
                                                    'Delete Care History',
                                                  ),
                                                  content: Text(
                                                    'Delete all care history for "${plant.name}"?',
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            context,
                                                            false,
                                                          ),
                                                      child: const Text(
                                                        'Cancel',
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            context,
                                                            true,
                                                          ),
                                                      child: const Text(
                                                        'Delete',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                          );
                                          if (confirm == true) {
                                            await _careEventService
                                                .deleteCareEventsByPlantId(
                                                  plant.id,
                                                );
                                            await _loadAllCareEvents();
                                            if (mounted) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Care history for ${plant.name} deleted',
                                                  ),
                                                ),
                                              );
                                            }
                                          }
                                        },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.delete_sweep),
                                label: const Text('Delete by Type'),
                                onPressed:
                                    _searchType.isEmpty
                                        ? null
                                        : () async {
                                          final confirm = await showDialog<
                                            bool
                                          >(
                                            context: context,
                                            builder:
                                                (context) => AlertDialog(
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          20,
                                                        ),
                                                  ),
                                                  title: const Text(
                                                    'Delete Care History',
                                                  ),
                                                  content: Text(
                                                    'Delete all "$_searchType" events${_selectedPlantId != null ? ' for selected plant' : ''}?',
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            context,
                                                            false,
                                                          ),
                                                      child: const Text(
                                                        'Cancel',
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            context,
                                                            true,
                                                          ),
                                                      child: const Text(
                                                        'Delete',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                          );
                                          if (confirm == true) {
                                            await _careEventService
                                                .deleteCareEventsByType(
                                                  _searchType,
                                                  plantId: _selectedPlantId,
                                                );
                                            await _loadAllCareEvents();
                                            if (mounted) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    '$_searchType events deleted',
                                                  ),
                                                ),
                                              );
                                            }
                                          }
                                        },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          // Care Events List
          _isLoadingCareEvents
              ? const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
              : _filteredCareEvents.isEmpty
              ? SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history_outlined,
                        size: 64,
                        color: theme.colorScheme.primary.withOpacity(0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No care history yet',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Start caring for your plants to see history',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              : SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final event = _filteredCareEvents[index];
                    final plant = _plants.firstWhere(
                      (p) => p.id == event.plantId,
                      orElse:
                          () => Plant(
                            id: event.plantId,
                            name: 'Unknown Plant',
                            type: '',
                            lastWatered: event.timestamp,
                            localImagePath: null,
                          ),
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildCareEventCard(event, plant, theme),
                    );
                  }, childCount: _filteredCareEvents.length),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildCareEventCard(CareEvent event, Plant plant, ThemeData theme) {
    Color typeColor;
    IconData typeIcon;
    switch (event.type.toLowerCase()) {
      case 'watered':
        typeColor = Colors.blue;
        typeIcon = Icons.water_drop;
        break;
      case 'fertilized':
        typeColor = Colors.orange;
        typeIcon = Icons.local_florist;
        break;
      case 'pruned':
        typeColor = Colors.purple;
        typeIcon = Icons.content_cut;
        break;
      case 'repotted':
        typeColor = Colors.brown;
        typeIcon = Icons.grass;
        break;
      default:
        typeColor = Colors.grey;
        typeIcon = Icons.event;
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: typeColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(typeIcon, color: typeColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        localizedCareType(context, event.type),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: typeColor,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        DateFormat('MMM dd, yyyy').format(event.timestamp),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    plant.name,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('HH:mm').format(event.timestamp),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                  if (event.note != null && event.note!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          event.note!,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatCareEventDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDay = DateTime(date.year, date.month, date.day);
    if (eventDay == today) {
      return AppLocalizations.of(
        context,
      )!.todayAtTime(DateFormat('HH:mm').format(date));
    } else if (eventDay == today.subtract(const Duration(days: 1))) {
      return AppLocalizations.of(
        context,
      )!.yesterdayAtTime(DateFormat('HH:mm').format(date));
    } else {
      return DateFormat('yyyy-MM-dd HH:mm').format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          _selectedIndex == 1
              ? AppBar(
                title: const Text('My Plants'),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.delete_forever, color: Colors.red),
                    onPressed: _confirmDeleteAllPlants,
                    tooltip: AppLocalizations.of(context)!.deleteAll,
                  ),
                ],
              )
              : null,
      body: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: IndexedStack(
          index: _selectedIndex,
          children: <Widget>[
            _buildHomeView(),
            _buildMyPlantsView(),
            _buildCareHistoryView(),
            ProfileScreen(setLocale: widget.setLocale),
          ],
        ),
      ),
      floatingActionButton:
          _selectedIndex == 2
              ? FloatingActionButton(
                onPressed: _addCareEventDialog,
                child: const Icon(Icons.add),
              )
              : AnimationUtils.heroFAB(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    AnimationUtils.slideRoute(
                      const AddPlantScreen(),
                      begin: const Offset(0.0, 1.0),
                    ),
                  );
                  _loadPlants();
                },
                icon: Icons.add,
                heroTag: 'add_plant_fab',
              ),
      bottomNavigationBar: BottomNavigationBar(
        items: <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: AppLocalizations.of(context)!.home,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.eco),
            label: AppLocalizations.of(context)!.plants,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.history),
            label: AppLocalizations.of(context)!.careHistory,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline),
            label: AppLocalizations.of(context)!.profile,
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: const Color(0xFF4CAF50),
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
      ),
    );
  }
}
