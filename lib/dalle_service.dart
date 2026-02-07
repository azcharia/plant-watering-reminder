// lib/dalle_service.dart

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart'; // Import flutter_dotenv
import 'package:plant_watering_reminder/services/logger_service.dart';

class DalleService {
  final String _endpoint = dotenv.env['AZURE_OPENAI_ENDPOINT']!;
  final String _apiKey = dotenv.env['AZURE_OPENAI_API_KEY']!;
  final String _deploymentName = "dall-e-3";
  final _logger = LoggerService();

  // --- THE FINAL CHANGE: USING THE NEWEST STABLE API VERSION ---
  static const String _apiVersion = "2024-02-01";
  // -----------------------------------------------------------

  Future<Uint8List?> generateImage(String prompt) async {
    // The URL now uses the new API version.
    final Uri submissionUrl = Uri.parse(
      "$_endpoint/openai/deployments/$_deploymentName/images/generations?api-version=$_apiVersion",
    );

    _logger.debug("Sending request to: $submissionUrl", 'DalleService');

    final Map<String, String> headers = {
      'Content-Type': 'application/json',
      'api-key': _apiKey,
    };
    final Map<String, dynamic> body = {
      'prompt':
          "A close-up, professional studio shot of a $prompt plant in a simple white pot.  Crisp lighting and focus.",
      'size': '1024x1024',
      'n': 1,
      'style': 'natural',
    };

    try {
      final response = await http.post(
        submissionUrl,
        headers: headers,
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        _logger.info("Image generation request successful", 'DalleService');
        final data = jsonDecode(response.body);
        final String? imageUrl = data['data'][0]['url'];

        if (imageUrl != null) {
          // Download the image from the temporary URL
          final http.Response imageResponse = await http.get(
            Uri.parse(imageUrl),
          );
          if (imageResponse.statusCode == 200) {
            _logger.info("Image downloaded successfully", 'DalleService');
            return imageResponse.bodyBytes; // Return raw image data
          } else {
            _logger.error(
              "Failed to download image. Status: ${imageResponse.statusCode}",
              'DalleService',
            );
            return null;
          }
        } else {
          _logger.error(
            "Image URL not found in DALL-E response",
            'DalleService',
          );
          return null;
        }
      } else {
        _logger.error(
          "Request rejected by Azure. Status: ${response.statusCode} Body: ${response.body}",
          'DalleService',
        );
        return null;
      }
    } catch (e) {
      _logger.error("Code exception in image generation", 'DalleService', e);
      return null;
    }
  }
}
