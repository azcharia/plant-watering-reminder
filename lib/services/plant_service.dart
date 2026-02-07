import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/services/local_storage_service.dart';

class PlantService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final LocalStorageService _storage = LocalStorageService();

  Future<List<Plant>> getPlants() async {
    final response = await _supabase
        .from('plants')
        .select()
        .order('last_watered', ascending: false);
    return response.map((json) => Plant.fromJson(json)).toList();
  }

  Future<Plant?> getPlantById(String id) async {
    final response =
        await _supabase.from('plants').select().eq('id', id).maybeSingle();
    if (response != null) {
      return Plant.fromJson(response);
    }
    return null;
  }

  Future<Plant> addPlant(Plant plant, Uint8List? imageData) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be authenticated to add plants');
    }
    plant.userId = currentUser.id; // Ensure userId is set
    // If there's an image, save it locally first
    if (imageData != null) {
      final fileName = await _storage.saveImage(imageData);
      plant.localImagePath = fileName;
    }
    // Save plant to Supabase without image URL
    final response =
        await _supabase.from('plants').insert(plant.toJson()).select().single();
    return Plant.fromJson(response);
  }

  Future<Plant> updatePlant(Plant plant, Uint8List? newImageData) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be authenticated to update plants');
    }
    plant.userId = currentUser.id; // Ensure userId is set
    // Handle image update
    if (newImageData != null) {
      // Delete old image if exists
      if (plant.localImagePath != null) {
        await _storage.deleteImage(plant.localImagePath!);
      }
      // Save new image
      final fileName = await _storage.saveImage(newImageData);
      plant.localImagePath = fileName;
    }
    // Update plant in Supabase with user ID condition
    final response =
        await _supabase
            .from('plants')
            .update(plant.toJson())
            .eq('id', plant.id)
            .eq('user_id', currentUser.id) // Add user ID condition
            .select()
            .single();
    return Plant.fromJson(response);
  }

  Future<void> deletePlant(Plant plant) async {
    // Delete local image if exists
    if (plant.localImagePath != null) {
      await _storage.deleteImage(plant.localImagePath!);
    }

    // Delete from Supabase
    await _supabase.from('plants').delete().eq('id', plant.id);
  }

  Future<Uint8List?> getPlantImage(String? localImagePath) async {
    if (localImagePath == null) return null;
    return await _storage.getImage(localImagePath);
  }

  Future<void> deleteAllPlants() async {
    final plants = await getPlants();
    for (var plant in plants) {
      await deletePlant(plant);
    }
  }
}
