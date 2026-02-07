import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plant_watering_reminder/models/profile.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';

class ProfileService {
  final _client = Supabase.instance.client;
  final _logger = LoggerService();

  Future<Profile?> getProfile() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        return null;
      }

      final response =
          await _client
              .from('profiles')
              .select('username, created_at, profile_image_url')
              .eq('id', userId)
              .single();

      return Profile.fromMap(response);
    } catch (e) {
      _logger.error('Error fetching profile', 'ProfileService', e);
      return null;
    }
  }

  Future<void> updateProfileImage(String userId, String imageUrl) async {
    try {
      await _client
          .from('profiles')
          .update({'profile_image_url': imageUrl})
          .eq('id', userId);
    } catch (e) {
      _logger.error('Error updating profile image', 'ProfileService', e);
      rethrow;
    }
  }
}
