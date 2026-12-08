import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/safety_models.dart';

/// Lightweight HTTP sync client for pairing and synchronizing state
/// with the SafeNest Node.js backend. Gracefully returns null on offline/demo mode.
class BackendClient {
  String baseUrl;
  bool syncEnabled;

  BackendClient({
    this.baseUrl = 'http://10.0.2.2:8787',
    this.syncEnabled = false,
  });

  Future<bool> checkHealth() async {
    if (!syncEnabled) return false;
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/health'))
          .timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> pushFamilyState(FamilySafetyState state) async {
    if (!syncEnabled) return false;
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/api/family/${state.familyCode}'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(state.toJson()),
          )
          .timeout(const Duration(seconds: 4));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<FamilySafetyState?> fetchFamilyState(String familyCode) async {
    if (!syncEnabled) return null;
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/family/$familyCode'))
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return FamilySafetyState.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
