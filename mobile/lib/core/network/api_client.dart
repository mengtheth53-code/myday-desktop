import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';

/// Exception thrown when the backend API returns an error response or fails network connectivity.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic details;

  ApiException(this.message, {this.statusCode, this.details});

  @override
  String toString() => 'ApiException(code: $statusCode, message: $message)';
}

/// Centralized HTTP client managing Bearer token authorization,
/// JSON serialization, and Spring Boot ApiResponse unboxing.
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  String? _authToken;

  /// Update the active authentication token
  void setToken(String? token) {
    _authToken = token;
  }

  String? get token => _authToken;

  /// Clear token on user logout
  void clearToken() {
    _authToken = null;
  }

  /// Construct standard HTTP headers
  Map<String, String> _headers([Map<String, String>? extra]) {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_authToken != null && _authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    if (extra != null) {
      headers.addAll(extra);
    }
    return headers;
  }

  /// Execute an HTTP GET request
  Future<dynamic> get(String endpoint, {Map<String, String>? queryParams}) async {
    Uri uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }

    try {
      final response = await http.get(uri, headers: _headers());
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network connection failed: $e');
    }
  }

  /// Execute an HTTP POST request
  Future<dynamic> post(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
    try {
      final response = await http.post(
        uri,
        headers: _headers(),
        body: body != null ? jsonEncode(body) : null,
      );
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network connection failed: $e');
    }
  }

  /// Execute an HTTP PUT request
  Future<dynamic> put(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
    try {
      final response = await http.put(
        uri,
        headers: _headers(),
        body: body != null ? jsonEncode(body) : null,
      );
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network connection failed: $e');
    }
  }

  /// Execute an HTTP PATCH request
  Future<dynamic> patch(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
    try {
      final response = await http.patch(
        uri,
        headers: _headers(),
        body: body != null ? jsonEncode(body) : null,
      );
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network connection failed: $e');
    }
  }

  /// Execute an HTTP DELETE request
  Future<dynamic> delete(String endpoint) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
    try {
      final response = await http.delete(uri, headers: _headers());
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network connection failed: $e');
    }
  }

  /// Decode JSON response and extract payload from Spring Boot ApiResponse envelope
  dynamic _processResponse(http.Response response) {
    final int code = response.statusCode;
    dynamic json;
    try {
      if (response.body.isNotEmpty) {
        json = jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      throw ApiException('Invalid server response format (HTTP $code)', statusCode: code);
    }

    if (code >= 200 && code < 300) {
      if (json is Map<String, dynamic> && json.containsKey('data')) {
        return json['data'];
      }
      return json;
    } else {
      String errorMessage = 'Server returned error status $code';
      dynamic errorDetails;
      if (json is Map<String, dynamic>) {
        if (json.containsKey('message')) {
          errorMessage = json['message'].toString();
        }
        if (json.containsKey('data')) {
          errorDetails = json['data'];
        }
      }
      throw ApiException(errorMessage, statusCode: code, details: errorDetails);
    }
  }
}
