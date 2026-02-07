import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plant_watering_reminder/models/care_event.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';

class CareEventService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final _logger = LoggerService();

  Future<void> addCareEvent(CareEvent event) async {
    final newEvent = CareEvent(
      id: event.id,
      plantId: event.plantId,
      type: event.type,
      timestamp: event.timestamp,
      note: event.note,
      userId: _supabase.auth.currentUser!.id,
    );
    await _supabase.from('care_events').insert(newEvent.toJson());
  }

  Future<List<CareEvent>> getCareEventsForPlant(String plantId) async {
    try {
      final response = await _supabase
          .from('care_events')
          .select()
          .eq('plant_id', plantId)
          .order('timestamp', ascending: false);
      return response
          .map<CareEvent>((json) => CareEvent.fromJson(json))
          .toList();
    } catch (e) {
      _logger.error(
        'Error fetching care events for plant $plantId',
        'CareEventService',
        e,
      );
      return []; // Return an empty list on error
    }
  }

  Future<List<CareEvent>> getAllCareEvents() async {
    final response = await _supabase
        .from('care_events')
        .select()
        .order('timestamp', ascending: false);
    return response.map<CareEvent>((json) => CareEvent.fromJson(json)).toList();
  }

  Future<void> deleteCareEventsByPlantId(String plantId) async {
    await _supabase.from('care_events').delete().eq('plant_id', plantId);
  }

  Future<void> deleteCareEventsByType(String type, {String? plantId}) async {
    var query = _supabase.from('care_events').delete().ilike('type', '%$type%');
    if (plantId != null) {
      query = query.eq('plant_id', plantId);
    }
    await query;
  }
}
