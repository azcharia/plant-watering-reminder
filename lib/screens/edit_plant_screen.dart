import 'package:flutter/material.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/services/plant_service.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class EditPlantScreen extends StatefulWidget {
  final Plant plant;
  const EditPlantScreen({super.key, required this.plant});

  @override
  State<EditPlantScreen> createState() => _EditPlantScreenState();
}

class _EditPlantScreenState extends State<EditPlantScreen> {
  final _formKey = GlobalKey<FormState>();
  final PlantService _plantService = PlantService();
  late String _plantName;
  late String _plantType;
  Uint8List? _imageData;
  bool _isLoadingImage = true;
  final ImagePicker _picker = ImagePicker();
  bool _isPickingImage = false;
  bool _isSaving = false;

  static const List<String> _plantTypes = [
    'Succulent',
    'Fern',
    'Flowering Plant',
    'Herb',
    'Vegetable',
    'Shrub',
    'Tree',
    'Cactus',
    'Orchid',
    'Bonsai',
    'Fruit',
    'Indoor',
    'Outdoor',
    'Tropical',
    'Desert',
    'Aquatic',
    'Carnivorous',
    'Climbing',
    'Groundcover',
  ];

  @override
  void initState() {
    super.initState();
    _plantName = widget.plant.name;
    
    // Ensure the plant type matches exactly with dropdown items
    final plantTypeLower = widget.plant.type.toLowerCase();
    final matchingType = _plantTypes.firstWhere(
      (type) => type.toLowerCase() == plantTypeLower,
      orElse: () => _plantTypes.first,
    );
    
    _plantType = matchingType;
    _loadImage();
  }

  Future<void> _loadImage() async {
    if (widget.plant.localImagePath == null) {
      setState(() => _isLoadingImage = false);
      return;
    }
    try {
      final imageData =
          await _plantService.getPlantImage(widget.plant.localImagePath);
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

  Future<void> _pickImage() async {
    setState(() => _isPickingImage = true);
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _imageData = bytes;
        });
      }
    } finally {
      setState(() => _isPickingImage = false);
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    _formKey.currentState!.save();
    setState(() => _isSaving = true);

    try {
      final plantToUpdate = Plant(
        id: widget.plant.id,
        name: _plantName,
        type: _plantType,
        lastWatered: widget.plant.lastWatered,
        localImagePath: widget.plant.localImagePath,
        wateringInterval: widget.plant.wateringInterval,
        notes: widget.plant.notes,
        userId: widget.plant.userId, // IMPORTANT: Pass the userId
      );

      // The service handles saving the new image and updating the localImagePath
      final updatedPlant =
          await _plantService.updatePlant(plantToUpdate, _imageData);

      if (mounted) {
        Navigator.of(context).pop(updatedPlant);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating plant: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.editPlant),
        actions: [
          IconButton(icon: const Icon(Icons.check), onPressed: _submitForm),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                initialValue: _plantName,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.plantName,
                ),
                validator:
                    (value) =>
                        value == null || value.isEmpty
                            ? AppLocalizations.of(context)!.pleaseEnterName
                            : null,
                onSaved: (value) => _plantName = value ?? '',
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _plantType,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.plantType,
                ),
                items: _plantTypes
                    .map(
                      (type) =>
                          DropdownMenuItem(value: type, child: Text(type)),
                    )
                    .toList(),
                onChanged:
                    (value) => setState(() => _plantType = value ?? _plantType),
                onSaved: (value) => _plantType = value ?? _plantType,
              ),
              const SizedBox(height: 16),
              if (_isLoadingImage || _isPickingImage)
                const Center(child: CircularProgressIndicator())
              else if (_imageData != null)
                Image.memory(_imageData!, height: 150, fit: BoxFit.cover)
              else
                Text(AppLocalizations.of(context)!.noImageSelected),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _isPickingImage ? null : _pickImage,
                child: Text(AppLocalizations.of(context)!.changeImage),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(
                    onPressed: _isSaving ? null : _submitForm,
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(AppLocalizations.of(context)!.save),
                  ),
                  OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                    child: Text(AppLocalizations.of(context)!.cancel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
