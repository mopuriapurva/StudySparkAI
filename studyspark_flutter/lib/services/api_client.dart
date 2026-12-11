import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_config.dart';

class ApiClientException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  ApiClientException(this.statusCode, this.code, this.message);

  @override
  String toString() => message;
}

class ApiClient {
  final http.Client _http;
  String _baseUrl = AppConfig.defaultBaseUrl;
  String? _accessToken;
  String? _refreshToken;
  Future<bool> Function()? onSessionExpired;

  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  String get baseUrl => _baseUrl;
  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  bool get isAuthenticated => _accessToken != null && _accessToken!.isNotEmpty;

  Future<void> initFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString('studyspark_api_base_url');
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _baseUrl = savedUrl;
    }
    _accessToken = prefs.getString('studyspark_access_token');
    _refreshToken = prefs.getString('studyspark_refresh_token');
  }

  Future<void> setBaseUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    _baseUrl = clean.isEmpty ? AppConfig.defaultBaseUrl : clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('studyspark_api_base_url', _baseUrl);
  }

  Future<void> setTokens({required String accessToken, required String refreshToken}) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('studyspark_access_token', accessToken);
    await prefs.setString('studyspark_refresh_token', refreshToken);
  }

  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('studyspark_access_token');
    await prefs.remove('studyspark_refresh_token');
  }

  Future<dynamic> get(String path, {Map<String, String>? query, bool auth = true}) =>
      _request('GET', path, query: query, auth: auth);

  Future<dynamic> post(String path, {Map<String, dynamic>? body, bool auth = true}) =>
      _request('POST', path, body: body, auth: auth);

  Future<dynamic> put(String path, {Map<String, dynamic>? body, bool auth = true}) =>
      _request('PUT', path, body: body, auth: auth);

  Future<dynamic> patch(String path, {Map<String, dynamic>? body, bool auth = true}) =>
      _request('PATCH', path, body: body, auth: auth);

  Future<dynamic> delete(String path, {bool auth = true}) =>
      _request('DELETE', path, auth: auth);

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool auth = true,
    bool isRetry = false,
  }) async {
    final uri = Uri.parse('$_baseUrl$path').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (auth && _accessToken != null) 'Authorization': 'Bearer $_accessToken',
    };

    late http.Response response;
    try {
      final encoded = body != null ? jsonEncode(body) : null;
      switch (method) {
        case 'GET':
          response = await _http.get(uri, headers: headers).timeout(const Duration(seconds: 20));
          break;
        case 'POST':
          response = await _http
              .post(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 20));
          break;
        case 'PUT':
          response = await _http
              .put(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 20));
          break;
        case 'PATCH':
          response = await _http
              .patch(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 20));
          break;
        case 'DELETE':
          response = await _http.delete(uri, headers: headers).timeout(const Duration(seconds: 20));
          break;
        default:
          throw ApiClientException(400, 'UNSUPPORTED_METHOD', 'Unsupported HTTP method');
      }
    } catch (e) {
      throw ApiClientException(
        0,
        'NETWORK_ERROR',
        'Cannot reach StudySpark server at $_baseUrl. Verify backend is running.',
      );
    }

    if (response.statusCode == 401 && auth && !isRetry && _refreshToken != null) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        return _request(method, path, query: query, body: body, auth: auth, isRetry: true);
      }
      await clearTokens();
      if (onSessionExpired != null) {
        await onSessionExpired!();
      }
    }

    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiClientException(
        response.statusCode,
        'INVALID_RESPONSE',
        'Unexpected server response (${response.statusCode}).',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300 && decoded['success'] == true) {
      return decoded['data'];
    }

    final err = decoded['error'] as Map<String, dynamic>?;
    throw ApiClientException(
      response.statusCode,
      err?['code']?.toString() ?? 'API_ERROR',
      err?['message']?.toString() ?? 'Request failed (${response.statusCode}).',
    );
  }

  Future<bool> _tryRefresh() async {
    if (_refreshToken == null || _refreshToken!.isEmpty) return false;
    try {
      final uri = Uri.parse('$_baseUrl/api/auth/refresh');
      final res = await _http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': _refreshToken}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>;
        await setTokens(
          accessToken: data['access_token'] as String,
          refreshToken: data['refresh_token'] as String,
        );
        return true;
      }
    } catch (_) {}
    return false;
  }
}
