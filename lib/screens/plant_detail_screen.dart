import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/services/plant_service.dart';
import 'package:plant_watering_reminder/services/smart_notification_service.dart';
import 'package:plant_watering_reminder/services/ai_plant_care_service.dart';
import 'package:plant_watering_reminder/widgets/plant_care_recommendations.dart';
import 'package:plant_watering_reminder/widgets/plant_health_indicator.dart';
import 'package:plant_watering_reminder/utils/animation_utils.dart';
import 'package:plant_watering_reminder/utils/feedback_utils.dart';
import 'package:intl/intl.dart';
import 'package:plant_watering_reminder/screens/edit_plant_screen.dart';
import 'package:plant_watering_reminder/screens/care_history_analytics_screen.dart';
import 'package:plant_watering_reminder/models/care_event.dart';
import 'package:plant_watering_reminder/services/care_event_service.dart';

import '../main.dart'; // Import Gemini model
import 'package:google_generative_ai/google_generative_ai.dart';
import '../services/localization_utils.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class PlantDetailScreen extends StatefulWidget {
  final Plant plant;
  final Future<void> Function() onDelete; // Change to Future<void> Function()

  const PlantDetailScreen({
    super.key,
    required this.plant,
    required this.onDelete,
  });

  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> {
  late DateTime _lastWatered;
  final PlantService _plantService = PlantService();
  final SmartNotificationService _smartNotificationService =
      SmartNotificationService();
  final CareEventService _careEventService = CareEventService();
  final AIPlantCareService _aiCareService = AIPlantCareService();
  List<CareEvent> _careEvents = [];
  List<PlantCareRecommendation> _aiRecommendations = [];
  PlantHealthScore? _healthScore;
  bool _isLoadingCareEvents = true;
  bool _isLoadingAIRecommendations = true;
  bool _isWatering = false;
  late TextEditingController _notesController;
  Uint8List? _imageData;
  bool _isLoadingImage = true;

  @override
  void initState() {
    super.initState();
    _lastWatered = widget.plant.lastWatered;
    _notesController = TextEditingController(text: widget.plant.notes ?? '');
    _fetchCareEvents();
    _loadImage();
    _fetchAIRecommendations();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    if (widget.plant.localImagePath == null) {
      if (mounted) {
        setState(() => _isLoadingImage = false);
      }
      return;
    }
    try {
      final imageData = await _plantService.getPlantImage(
        widget.plant.localImagePath,
      );
      if (mounted) {
        setState(() {
          _imageData = imageData;
          _isLoadingImage = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingImage = false);
      }
    }
  }

  Future<void> _fetchCareEvents() async {
    setState(() => _isLoadingCareEvents = true);
    try {
      final events = await _careEventService.getCareEventsForPlant(
        widget.plant.id,
      );
      if (mounted) setState(() => _careEvents = events);
    } finally {
      if (mounted) setState(() => _isLoadingCareEvents = false);
    }
  }

  Future<void> _fetchAIRecommendations() async {
    setState(() => _isLoadingAIRecommendations = true);
    try {
      // Get recent care events for AI analysis
      final recentEvents = await _careEventService.getCareEventsForPlant(
        widget.plant.id,
      );

      // Get AI recommendations and health score
      final recommendations = await _aiCareService.getPlantCareRecommendations(
        widget.plant,
        recentEvents.take(10).toList(), // Last 10 events
      );

      final healthScore = await _aiCareService.calculatePlantHealthScore(
        widget.plant,
        recentEvents.take(20).toList(), // Last 20 events for health calculation
      );

      if (mounted) {
        setState(() {
          _aiRecommendations = recommendations;
          _healthScore = healthScore;
        });
      }
    } catch (e) {
      // Handle error silently - AI recommendations are not critical
      if (mounted) {
        setState(() {
          _aiRecommendations = [];
          _healthScore = null;
        });
      }
    } finally {
      if (mounted) setState(() => _isLoadingAIRecommendations = false);
    }
  }

  Future<void> _waterPlant() async {
    setState(() {
      _isWatering = true;
    });

    try {
      final now = DateTime.now();
      final updatedPlant = Plant(
        id: widget.plant.id,
        name: widget.plant.name,
        type: widget.plant.type,
        lastWatered: now,
        localImagePath: widget.plant.localImagePath,
        wateringInterval: widget.plant.wateringInterval, // preserve if exists
      );

      await _plantService.updatePlant(updatedPlant, null);

      // Add care event for watering
      final careEvent = CareEvent(
        id: null,
        plantId: widget.plant.id,
        type: 'Watered',
        timestamp: now,
        note: null,
      );
      await _careEventService.addCareEvent(careEvent);
      await _fetchCareEvents();

      // Refresh AI recommendations after watering
      _fetchAIRecommendations();

      // AI Gemini: Get recommended watering interval
      int? aiInterval;
      try {
        final prompt =
            'How often should I water a ${widget.plant.name} plant? Please answer with only the number of days between waterings.';
        final content = [Content.text(prompt)];
        final response = await model.generateContent(content);
        final text = response.text?.trim() ?? '';
        final match = RegExp(r'(\d+)').firstMatch(text);
        if (match != null) {
          aiInterval = int.tryParse(match.group(1)!);
        }
      } catch (e) {
        aiInterval = null;
      }
      if (aiInterval != null && aiInterval > 0) {
        final plantWithInterval = Plant(
          id: widget.plant.id,
          name: widget.plant.name,
          type: widget.plant.type,
          lastWatered: now,
          localImagePath: widget.plant.localImagePath,
          wateringInterval: aiInterval,
        );
        await _plantService.updatePlant(plantWithInterval, null);
        if (mounted) {
          FeedbackUtils.showSuccessSnackbar(
            context,
            AppLocalizations.of(
              context,
            )!.aiWateringRecommendation(aiInterval.toString()),
          );
        }
      }

      // Cancel previous notification and schedule a smart one
      await _smartNotificationService.cancelNotification(
        widget.plant.id.hashCode,
      );

      // Create updated plant object for smart scheduling
      final plantForNotification = Plant(
        id: widget.plant.id,
        name: widget.plant.name,
        type: widget.plant.type,
        lastWatered: now,
        localImagePath: widget.plant.localImagePath,
        wateringInterval: aiInterval ?? widget.plant.wateringInterval ?? 7,
        notes: widget.plant.notes,
        userId: widget.plant.userId,
      );

      await _smartNotificationService.scheduleSmartNotification(
        plantForNotification,
      );

      if (mounted) {
        // Reload the updated plant from the database to get the latest lastWatered
        final latestPlant = await _plantService.getPlantById(widget.plant.id);
        setState(() {
          _lastWatered = latestPlant?.lastWatered ?? now;
        });
      }
    } catch (e) {
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(
          context,
          AppLocalizations.of(context)!.errorWateringPlant(e.toString()),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isWatering = false;
        });
      }
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context)!.deletePlant),
          content: Text(
            AppLocalizations.of(context)!.confirmDeletePlant(widget.plant.name),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Dismiss dialog
              },
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Dismiss confirmation dialog
                Navigator.of(context).pop(); // Pop PlantDetailScreen
                widget
                    .onDelete(); // Call the delete function (which will reload HomeScreen)
              },
              child: Text(AppLocalizations.of(context)!.delete),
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                title: Row(
                  children: [
                    const Icon(Icons.tips_and_updates, color: Colors.amber),
                    const SizedBox(width: 8),
                    Text('Care Tip for ${plant.name}'),
                  ],
                ),
                content: Text(tip ?? 'No tip available today.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Got it'),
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

  Widget _buildImagePlaceholder() {
    return Container(
      color: Colors.grey[100],
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.eco_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No image available',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final daysSinceWatered = DateTime.now().difference(_lastWatered).inDays;
    final nextWatering = _lastWatered.add(
      Duration(days: widget.plant.wateringInterval ?? 3),
    );
    final daysUntilNext = nextWatering.difference(DateTime.now()).inDays;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.plant.name,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics, color: Colors.blue),
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) => CareHistoryAnalyticsScreen(
                          plantId: widget.plant.id,
                          plantName: widget.plant.name,
                        ),
                  ),
                ),
            tooltip: 'View care analytics',
          ),
          IconButton(
            icon: const Icon(Icons.tips_and_updates, color: Colors.amber),
            onPressed: () => _showDailyTip(widget.plant),
            tooltip: 'Get care tip',
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Image Section
            Stack(
              children: [
                // Plant Image with gradient overlay
                Container(
                  height: 300,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                    child:
                        _isLoadingImage
                            ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimationUtils.shimmerLoading(
                                    width: double.infinity,
                                    height: 200,
                                    borderRadius: const BorderRadius.only(
                                      bottomLeft: Radius.circular(32),
                                      bottomRight: Radius.circular(32),
                                    ),
                                  ),
                                ],
                              ),
                            )
                            : _imageData != null
                            ? Hero(
                              tag: 'plant_image_${widget.plant.id}',
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.0, end: 1.0),
                                duration: AnimationUtils.normalDuration,
                                curve: AnimationUtils.smoothCurve,
                                builder: (context, value, child) {
                                  return Transform.scale(
                                    scale: 0.8 + (value * 0.2),
                                    child: Opacity(
                                      opacity: value,
                                      child: Image.memory(
                                        _imageData!,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            )
                            : Hero(
                              tag: 'plant_image_${widget.plant.id}',
                              child: _buildImagePlaceholder(),
                            ),
                  ),
                ),
                // Gradient overlay
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(32),
                        bottomRight: Radius.circular(32),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.3),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Plant Info Card
                  Container(
                    padding: const EdgeInsets.all(20),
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
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.plant.name,
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.plant.type,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withOpacity(0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color:
                                    daysUntilNext <= 0
                                        ? Colors.red.withOpacity(0.1)
                                        : daysUntilNext <= 2
                                        ? Colors.orange.withOpacity(0.1)
                                        : Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    daysUntilNext <= 0
                                        ? Icons.water_drop
                                        : Icons.schedule,
                                    color:
                                        daysUntilNext <= 0
                                            ? Colors.red
                                            : daysUntilNext <= 2
                                            ? Colors.orange
                                            : Colors.green,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    daysUntilNext <= 0
                                        ? 'Needs water!'
                                        : '$daysUntilNext days',
                                    style: TextStyle(
                                      color:
                                          daysUntilNext <= 0
                                              ? Colors.red
                                              : daysUntilNext <= 2
                                              ? Colors.orange
                                              : Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Plant Health Indicator
                        if (_healthScore != null)
                          PlantHealthIndicator(
                            healthScore: _healthScore,
                            plant: widget.plant,
                            showDetails: true,
                          )
                        else if (_isLoadingAIRecommendations)
                          PlantHealthIndicator(
                            healthScore: null,
                            plant: widget.plant,
                            showDetails: true,
                          ),

                        const SizedBox(height: 20),
                        // Watering Status
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withOpacity(
                                    0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.calendar_today,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Last watered',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: theme.colorScheme.onSurface
                                                .withOpacity(0.6),
                                          ),
                                    ),
                                    Text(
                                      DateFormat(
                                        'MMM dd, yyyy • HH:mm',
                                      ).format(_lastWatered),
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      daysSinceWatered == 0
                                          ? 'Watered today'
                                          : daysSinceWatered == 1
                                          ? 'Watered yesterday'
                                          : 'Watered $daysSinceWatered days ago',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme.colorScheme.onSurface
                                                .withOpacity(0.5),
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  const SizedBox(height: 24),

                  // AI Care Recommendations Section
                  if (_isLoadingAIRecommendations)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_aiRecommendations.isNotEmpty ||
                      _healthScore != null)
                    PlantCareRecommendationsWidget(
                      recommendations: _aiRecommendations,
                      healthScore: _healthScore,
                    ),

                  const SizedBox(height: 24),

                  // Care Actions Section
                  Text(
                    'Care Actions',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildCareActionCard(
                        icon: Icons.water_drop,
                        label: 'Water',
                        color: Colors.blue,
                        onTap: _isWatering ? null : _waterPlant,
                        isLoading: _isWatering,
                      ),
                      _buildCareActionCard(
                        icon: Icons.content_cut,
                        label: 'Prune',
                        color: Colors.purple,
                        onTap: () => _addCareEvent('Pruned'),
                      ),
                      _buildCareActionCard(
                        icon: Icons.local_florist,
                        label: 'Fertilize',
                        color: Colors.orange,
                        onTap: () => _addCareEvent('Fertilized'),
                      ),
                      _buildCareActionCard(
                        icon: Icons.snooze,
                        label: 'Snooze',
                        color: Colors.grey,
                        onTap: _snoozeNotification,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Care History Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Care History',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: _fetchCareEvents,
                        child: const Text('Refresh'),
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
                        _isLoadingCareEvents
                            ? Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                children: [
                                  const PulseLoadingIndicator(size: 32),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Loading care history...',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withOpacity(0.6),
                                    ),
                                  ),
                                ],
                              ),
                            )
                            : _careEvents.isEmpty
                            ? Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.history_outlined,
                                    size: 48,
                                    color: theme.colorScheme.primary
                                        .withOpacity(0.5),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No care history yet',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.7),
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Start caring for your plant to see history',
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
                                ..._careEvents.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final event = entry.value;
                                  return AnimationUtils.staggeredListItem(
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      child: _buildCareHistoryItem(
                                        event,
                                        theme,
                                      ),
                                    ),
                                    index,
                                  );
                                }),
                              ],
                            ),
                  ),
                  const SizedBox(height: 24),

                  // Notes Section
                  Text(
                    'Notes',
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
                    child: TextField(
                      controller: _notesController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Add notes about your plant...',
                        contentPadding: const EdgeInsets.all(20),
                        hintStyle: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                      ),
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) =>
                                        EditPlantScreen(plant: widget.plant),
                              ),
                            );
                            if (result != null && result is Plant) {
                              final latestPlant = await _plantService
                                  .getPlantById(result.id);
                              if (mounted && latestPlant != null) {
                                setState(() {
                                  _lastWatered = latestPlant.lastWatered;
                                });
                                FeedbackUtils.showSuccessSnackbar(
                                  context,
                                  'Plant updated successfully',
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit Plant'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final updatedPlant = Plant(
                              id: widget.plant.id,
                              name: widget.plant.name,
                              type: widget.plant.type,
                              lastWatered: _lastWatered,
                              localImagePath: widget.plant.localImagePath,
                              wateringInterval: widget.plant.wateringInterval,
                              notes: _notesController.text,
                              userId: widget.plant.userId,
                            );
                            await _plantService.updatePlant(updatedPlant, null);
                            if (mounted) {
                              FocusScope.of(context).unfocus();
                              FeedbackUtils.showSuccessSnackbar(
                                context,
                                'Notes saved successfully',
                              );
                            }
                          },
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Save Notes'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCareActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onTap,
    bool isLoading = false,
  }) {
    return AnimatedButton(
      onPressed: onTap,
      backgroundColor: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(16),
      padding: EdgeInsets.zero,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              PulseLoadingIndicator(size: 28, color: color)
            else
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: AnimationUtils.normalDuration,
                curve: AnimationUtils.bounceCurve,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: Icon(icon, color: color, size: 28),
                  );
                },
              ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: AnimationUtils.fastDuration,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCareHistoryItem(CareEvent event, ThemeData theme) {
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: typeColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: typeColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: typeColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(typeIcon, color: typeColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizedCareType(context, event.type),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: typeColor,
                  ),
                ),
                Text(
                  DateFormat('MMM dd, yyyy • HH:mm').format(event.timestamp),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
                if (event.note != null && event.note!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(event.note!, style: theme.textTheme.bodySmall),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addCareEvent(String type) async {
    final now = DateTime.now();
    final careEvent = CareEvent(
      id: null,
      plantId: widget.plant.id,
      type: type,
      timestamp: now,
      note: null,
    );
    await _careEventService.addCareEvent(careEvent);
    await _fetchCareEvents();
    if (mounted) {
      FeedbackUtils.showSuccessSnackbar(context, '$type event added!');
    }
  }

  Future<void> _snoozeNotification() async {
    try {
      await _smartNotificationService.snoozeNotification(widget.plant);
      if (mounted) {
        final snoozeMinutes =
            _smartNotificationService.preferences.snoozeMinutes;
        FeedbackUtils.showInfoSnackbar(
          context,
          'Notification snoozed for $snoozeMinutes minutes',
        );
      }
    } catch (e) {
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(context, 'Error snoozing notification');
      }
    }
  }
}

class _CareActionIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback? onPressed;

  const _CareActionIconButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: color.withOpacity(onPressed == null ? 0.3 : 1.0),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(icon, color: Colors.white),
            onPressed: onPressed,
            iconSize: 32,
            splashRadius: 28,
            disabledColor: Colors.white70,
          ),
        ),
      ),
    );
  }
}
