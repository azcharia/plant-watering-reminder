import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/services/plant_service.dart';
import 'package:plant_watering_reminder/services/notification_service.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';
import 'package:uuid/uuid.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

class AddPlantScreen extends StatefulWidget {
  const AddPlantScreen({super.key});

  @override
  State<AddPlantScreen> createState() => _AddPlantScreenState();
}

class _AddPlantScreenState extends State<AddPlantScreen> {
  final _formKey = GlobalKey<FormState>();
  final _supabase = Supabase.instance.client;
  final _logger = LoggerService();
  final PlantService _plantService = PlantService();
  final NotificationService _notificationService = NotificationService();
  final Uuid _uuid = const Uuid();
  final ImagePicker _picker = ImagePicker();
  GenerativeModel? _model; // Add model instance

  String _plantName = '';
  String? _selectedPlantType;
  bool _isLoading = false;
  bool _isFetchingPlantType = false;
  Uint8List? _imageData;
  Timer? _debounceTimer;
  final TextEditingController _plantNameController = TextEditingController();
  final TextEditingController _plantTypeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: dotenv.env['GEMINI_API_KEY'] ?? '',
    );
    _checkAuth();
    _plantNameController.addListener(_onPlantNameChanged);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _plantNameController.dispose();
    _plantTypeController.dispose();
    super.dispose();
  }

  void _onPlantNameChanged() {
    if (_debounceTimer?.isActive ?? false) {
      _debounceTimer!.cancel();
    }

    _debounceTimer = Timer(const Duration(seconds: 3), () {
      if (_plantNameController.text.isNotEmpty) {
        _fetchPlantType(_plantNameController.text);
      }
    });
  }

  Future<void> _fetchPlantType(String plantName) async {
    if (plantName.isEmpty) return;

    setState(() => _isFetchingPlantType = true);

    try {
      if (_model == null) {
        throw Exception('Gemini model not initialized');
      }

      final prompt =
          "Identify the most common plant type for '$plantName'. "
          "Only respond with the plant type common name, nothing else.";

      final content = Content.text(prompt);
      final response = await _model!.generateContent([content]);
      final plantType = response.text ?? 'Unknown';

      _plantTypeController.text = plantType;
      _selectedPlantType = plantType;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error detecting plant type: $e')),
        );
      }
      _logger.error('Gemini API error', 'AddPlantScreen', e);
    } finally {
      if (mounted) {
        setState(() => _isFetchingPlantType = false);
      }
    }
  }

  void _checkAuth() {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacementNamed('/auth');
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (image != null) {
        final imageBytes = await image.readAsBytes();
        setState(() {
          _imageData = imageBytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
      }
    }
  }

  void _showImageSourceActionSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    _formKey.currentState!.save();
    setState(() => _isLoading = true);

    try {
      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null) {
        throw Exception('User must be authenticated to add plants');
      }

      final plant = Plant(
        id: _uuid.v4(),
        name: _plantName,
        type: _selectedPlantType ?? 'Unknown',
        lastWatered: DateTime.now(),
        wateringInterval: 7, // Default to 7 days
        userId: currentUser.id,
      );

      // Save plant with image
      await _plantService.addPlant(plant, _imageData);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${plant.name} added successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error saving plant: $e')));
      }
      _logger.error('Error saving plant', 'AddPlantScreen', e);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add New Plant')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            TextFormField(
              controller: _plantNameController,
              decoration: const InputDecoration(labelText: 'Plant Name'),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a name';
                }
                return null;
              },
              onSaved: (value) => _plantName = value ?? '',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _plantTypeController,
              decoration: InputDecoration(
                labelText: 'Plant Type',
                suffixIcon:
                    _isFetchingPlantType
                        ? const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                        : null,
              ),
              onSaved: (value) => _selectedPlantType = value,
            ),
            const SizedBox(height: 16),
            if (_imageData != null)
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Image.memory(_imageData!, fit: BoxFit.cover),
              ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _showImageSourceActionSheet,
              icon: const Icon(Icons.image),
              label: const Text('Add Image'),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _handleSubmit,
              child:
                  _isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Save Plant'),
            ),
          ],
        ),
      ),
    );
  }
}
