import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/supabase_config.dart';

class BotApiException implements Exception {
  final int statusCode;
  final String message;

  const BotApiException(this.statusCode, this.message);

  @override
  String toString() => 'BotApiException($statusCode): $message';
}

class BotApiClient {
  BotApiClient({
    SupabaseClient? supabaseClient,
    String? baseUrl,
    http.Client? httpClient,
  }) : _supabase = supabaseClient ?? Supabase.instance.client,
       _baseUrl = (baseUrl ?? kBackendApiUrl).replaceAll(RegExp(r'/$'), ''),
       _http = httpClient ?? http.Client();

  final SupabaseClient _supabase;
  final String _baseUrl;
  final http.Client _http;

  Uri _itemsUri([Map<String, String>? query]) =>
      Uri.parse('$_baseUrl/api/items').replace(queryParameters: query);

  Future<String> _getAccessTokenOrThrow() async {
    final token = _supabase.auth.currentSession?.accessToken;
    if (token == null || token.isEmpty) {
      throw const BotApiException(401, 'No active Supabase session');
    }
    return token;
  }

  Future<http.Response> _sendWithAuthRetry(
    Future<http.Response> Function(String accessToken) send,
  ) async {
    final token = await _getAccessTokenOrThrow();
    var resp = await send(token);
    if (resp.statusCode != 401) return resp;

    await _supabase.auth.refreshSession();
    final refreshed = await _getAccessTokenOrThrow();
    resp = await send(refreshed);
    return resp;
  }

  Never _throwIfFailed(http.Response resp) {
    String msg = resp.body;
    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is Map && decoded['error'] != null) {
        msg = decoded['error'].toString();
      }
    } catch (_) {}
    throw BotApiException(resp.statusCode, msg);
  }

  Future<Map<String, dynamic>> getItem({
    required String type,
    required String id,
  }) async {
    final resp = await _sendWithAuthRetry(
      (token) => _http.get(
        _itemsUri({'type': type, 'id': id}),
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) _throwIfFailed(resp);
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (data['item'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> listItems({
    required String type,
    int limit = 50,
  }) async {
    final resp = await _sendWithAuthRetry(
      (token) => _http.get(
        _itemsUri({'type': type, 'limit': limit.toString()}),
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) _throwIfFailed(resp);
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final items = (data['items'] as List?) ?? const [];
    return items
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> createItem({
    required String type,
    required Map<String, dynamic> payload,
  }) async {
    final body = <String, dynamic>{'type': type, ...payload};
    final resp = await _sendWithAuthRetry(
      (token) => _http.post(
        _itemsUri(),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      ),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) _throwIfFailed(resp);
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (data['item'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
  }

  Future<Map<String, dynamic>> updateItem({
    required String type,
    required String id,
    required Map<String, dynamic> patch,
  }) async {
    final body = <String, dynamic>{'type': type, 'id': id, 'patch': patch};
    final resp = await _sendWithAuthRetry(
      (token) => _http.patch(
        _itemsUri(),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      ),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) _throwIfFailed(resp);
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (data['item'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
  }

  Future<void> deleteItem({
    required String type,
    required String id,
  }) async {
    final resp = await _sendWithAuthRetry(
      (token) => _http.delete(
        _itemsUri({'type': type, 'id': id}),
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) _throwIfFailed(resp);
  }
}
