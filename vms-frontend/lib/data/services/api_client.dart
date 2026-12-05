import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../../app/config.dart';
import 'api_exception.dart';
import 'auth_session.dart';

/// Lightweight, reusable HTTP client for the Spring Boot backend.
class ApiClient {
  final String baseUrl;
  final http.Client _httpClient;
  final Duration timeout;
  final TokenProvider? _tokenProvider;

  ApiClient({
    AppConfig? config,
    String? baseUrl,
    http.Client? httpClient,
    Duration? timeout,
    TokenProvider? tokenProvider,
  }) : this._resolved(
         config: config ?? AppConfig.fromEnvironment(),
         baseUrl: baseUrl,
         httpClient: httpClient,
         timeout: timeout,
         tokenProvider: tokenProvider,
       );

  ApiClient._resolved({
    required AppConfig config,
    String? baseUrl,
    http.Client? httpClient,
    Duration? timeout,
    this._tokenProvider,
  }) : baseUrl = baseUrl != null
           ? AppConfig.normalizeBaseUrl(baseUrl)
           : config.apiBaseUrl,
       _httpClient = httpClient ?? http.Client(),
       timeout = timeout ?? config.requestTimeout;

  Map<String, String> get _headers {
    final token = _tokenProvider?.token;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> get(String path) =>
      _send(path, () => _httpClient.get(_uri(path), headers: _headers));

  Future<dynamic> post(String path, Map<String, dynamic> body) => _send(path,
      () => _httpClient.post(_uri(path), headers: _headers, body: jsonEncode(body)));

  Future<dynamic> put(String path, Map<String, dynamic> body) => _send(path,
      () => _httpClient.put(_uri(path), headers: _headers, body: jsonEncode(body)));

  Future<dynamic> patch(String path, Map<String, dynamic> body) => _send(path,
      () => _httpClient.patch(_uri(path), headers: _headers, body: jsonEncode(body)));

  Future<dynamic> delete(String path) =>
      _send(path, () => _httpClient.delete(_uri(path), headers: _headers));

  Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required List<int> fileBytes,
    required String fileName,
  }) => _send(path, () async {
    final request = http.MultipartRequest('POST', _uri(path));
    final token = _tokenProvider?.token;
    request.headers['Accept'] = 'application/json';
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.fields.addAll(fields);
    request.files.add(
      http.MultipartFile.fromBytes(fileField, fileBytes, filename: fileName),
    );
    final streamed = await _httpClient.send(request);
    return http.Response.fromStream(streamed);
  });

  Future<Uint8List> getBytes(String path) async {
    try {
      final token = _tokenProvider?.token;
      final headers = <String, String>{
        if (token != null) 'Authorization': 'Bearer $token',
      };
      final response = await _httpClient
          .get(_uri(path), headers: headers)
          .timeout(timeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response.bodyBytes;
      }
      _processResponse(path, response);
      return Uint8List(0);
    } on TimeoutException {
      throw ApiException.timeout();
    } on SocketException catch (e) {
      throw ApiException.unreachable(e);
    } on http.ClientException catch (e) {
      throw ApiException.unreachable(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException.unreachable(e);
    }
  }

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<dynamic> _send(String path, Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(timeout);
      return _processResponse(path, response);
    } on TimeoutException {
      throw ApiException.timeout();
    } on SocketException catch (e) {
      throw ApiException.unreachable(e);
    } on http.ClientException catch (e) {
      throw ApiException.unreachable(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException.unreachable(e);
    }
  }

  dynamic _processResponse(String path, http.Response response) {
    final statusCode = response.statusCode;
    final body = response.body.trim();

    dynamic decoded;
    if (body.isNotEmpty) {
      try {
        decoded = jsonDecode(body);
      } catch (_) {
        decoded = null;
      }
    }

    if (statusCode >= 200 && statusCode < 300) {
      return decoded;
    }

    // Expired or invalid token on a protected call: drop the session so the
    // router sends the user back to the login screen.
    if (statusCode == 401 && !path.startsWith('/api/auth/')) {
      _tokenProvider?.clear();
    }

    if (decoded is Map<String, dynamic>) {
      throw ApiException.fromJson(statusCode, decoded);
    }

    throw ApiException(
      message: 'Server returned HTTP $statusCode: ${response.reasonPhrase ?? "Error"}',
      statusCode: statusCode,
    );
  }

  void close() {
    _httpClient.close();
  }
}