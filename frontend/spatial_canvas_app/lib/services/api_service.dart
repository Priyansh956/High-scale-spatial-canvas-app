import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:spatial_canvas_app/models/cluster_point.dart';
import '../models/spatial_object.dart';

class ApiService {
  static String get baseUrl =>
      dotenv.env['API_BASE_URL'] ?? 'http://localhost:4000';

  // Render's free tier answers 502-504 straight away while the server wakes up.
  static const _wakingUpCodes = {502, 503, 504};

  /// Returns true once the server is healthy. Keeps trying while it wakes up,
  /// but fails at once on any other problem, such as no internet.
  static Future<bool> checkHealth({
    int maxAttempts = 30,
    Duration retryDelay = const Duration(seconds: 3),
    VoidCallback? onWakingUp,
  }) async {
    try {
      for (var attempt = 1; attempt <= maxAttempts; attempt++) {
        final response = await http
            .get(Uri.parse('$baseUrl/api/health'))
            .timeout(const Duration(seconds: 60));
        if (response.statusCode == 200) return true;
        if (!_wakingUpCodes.contains(response.statusCode)) return false;

        onWakingUp?.call();
        if (attempt < maxAttempts) await Future.delayed(retryDelay);
      }
    } catch (e) {
      debugPrint('Health check failed: $e');
    }
    return false;
  }

  static Future<List<SpatialObject>> fetchObjectsInViewport({
    required double minX,
    required double minY,
    required double maxX,
    required double maxY,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/api/objects?minX=$minX&minY=$minY&maxX=$maxX&maxY=$maxY',
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch objects: ${response.statusCode}');
    }

    final Map<String, dynamic> data = jsonDecode(response.body);
    final List<dynamic> rawObjects = data['objects'];

    return rawObjects
        .map((json) => SpatialObject.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  static Future<SpatialObject> updateObjectPosition(String id, double x, double y) async {
    final uri = Uri.parse('$baseUrl/api/objects/$id');

    final response = await http.patch(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'x': x, 'y': y}),
    );

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      throw Exception(body['error'] ?? 'Failed to update object');
    }

    final data = jsonDecode(response.body);
    return SpatialObject.fromJson(data['object']);
  }

  static Future<List<ClusterPoint>> fetchClusters({
    required double minX,
    required double minY,
    required double maxX,
    required double maxY,
    required double gridSize,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/api/objects/clusters?minX=$minX&minY=$minY&maxX=$maxX&maxY=$maxY&gridSize=$gridSize',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 60));
    if (response.statusCode != 200) {
      throw Exception('Failed to fetch clusters: ${response.statusCode}');
    }
    final data = jsonDecode(response.body);
    return (data['clusters'] as List).map((j) => ClusterPoint.fromJson(j)).toList();
  }
}