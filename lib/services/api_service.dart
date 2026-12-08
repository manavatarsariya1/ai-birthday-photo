import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constant/app_constant.dart';
import '../utils/pref_service.dart';
import 'log_event_manager.dart';

/// Why the last call to a URL failed, for callers that got `null` back.
class ApiFailure {
  const ApiFailure({required this.type, this.statusCode, this.message});

  /// `http`, `network`, `timeout` or `unknown`.
  final String type;
  final int? statusCode;
  final String? message;

  /// `network`, `timeout`, `unknown` or `http_<code>`.
  String get reason => type == 'http' ? 'http_$statusCode' : type;
}

class ApiService {
  static const Duration timeoutDuration = Duration(seconds: 30);
  static const JsonEncoder _prettyEncoder = JsonEncoder.withIndent('  ');

  static final http.Client _persistentClient = http.Client();

  // ── Analytics ──────────────────────────────────────────────────────────────
  // Every call logs api_call → api_success / api_fail (LogEventManager).
  // Pass `trackCall: false` for repeated polling: then only api_fail is
  // logged, so a 2-second poll does not flood Analytics.

  static final Map<String, ApiFailure> _lastFailure = {};

  /// Why the last request to [url] failed (cleared when it succeeds).
  static ApiFailure? lastFailure(String url) => _lastFailure[url];

  static final RegExp _idSegment = RegExp(
    r'^([0-9]+|[0-9a-fA-F]{24}|[0-9a-fA-F-]{32,36}|[A-Za-z0-9_-]{20,})$',
  );

  /// Path after the API base, IDs replaced: `generations/job/:id`.
  static String _endpoint(String url) {
    var path = Uri.tryParse(url)?.path ?? url;
    final basePath = Uri.tryParse(baseUrl)?.path ?? '';
    if (basePath.isNotEmpty && path.startsWith(basePath)) {
      path = path.substring(basePath.length);
    }
    final segments = path
        .split('/')
        .where((s) => s.isNotEmpty)
        .map((s) => _idSegment.hasMatch(s) ? ':id' : s)
        .toList();
    return segments.join('/');
  }

  /// Stable short name: `auth/guest-login` → `auth_guest_login`.
  static String _apiName(String endpoint) {
    final name = endpoint
        .split('/')
        .where((s) => s.isNotEmpty && s != ':id')
        .join('_')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    return name.isEmpty ? 'unknown' : name;
  }

  /// Backend error code + message from a JSON error body.
  static (String?, String?) _errorDetails(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final error = decoded['error'];
        String? code;
        String? message = decoded['message']?.toString();
        if (error is Map) {
          code = error['code']?.toString();
          message ??= error['message']?.toString();
        } else if (error != null) {
          message ??= error.toString();
        }
        code ??=
            decoded['code']?.toString() ?? decoded['errorCode']?.toString();
        return (code, message);
      }
    } catch (_) {
      // Not JSON (HTML error page etc.): the status code says enough.
    }
    return (null, null);
  }

  static void _trackCall(String url, String method, bool trackCall) {
    if (!trackCall) return;
    final endpoint = _endpoint(url);
    LogEventManager.logApiCall(
      apiName: _apiName(endpoint),
      method: method,
      endpoint: endpoint,
    );
  }

  static void _trackResponse(
    String url,
    String method,
    http.Response response,
    int durationMs,
    bool trackCall,
  ) {
    final endpoint = _endpoint(url);
    final apiName = _apiName(endpoint);
    final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
    if (isSuccess) {
      _lastFailure.remove(url);
      if (!trackCall) return;
      LogEventManager.logApiSuccess(
        apiName: apiName,
        method: method,
        endpoint: endpoint,
        statusCode: response.statusCode,
        durationMs: durationMs,
      );
      return;
    }
    final (code, message) = _errorDetails(response.body);
    _lastFailure[url] = ApiFailure(
      type: 'http',
      statusCode: response.statusCode,
      message: message,
    );
    LogEventManager.logApiFail(
      apiName: apiName,
      method: method,
      endpoint: endpoint,
      errorType: 'http',
      durationMs: durationMs,
      statusCode: response.statusCode,
      errorCode: code,
      errorMessage: message,
    );
  }

  static void _trackError(
    String url,
    String method,
    String type,
    Object error,
    int durationMs,
  ) {
    final endpoint = _endpoint(url);
    final message = switch (error) {
      SocketException e => e.osError?.message ?? e.message,
      TimeoutException _ => 'timeout',
      _ => error.runtimeType.toString(),
    };
    _lastFailure[url] = ApiFailure(type: type, message: message);
    LogEventManager.logApiFail(
      apiName: _apiName(endpoint),
      method: method,
      endpoint: endpoint,
      errorType: type,
      durationMs: durationMs,
      errorMessage: message,
    );
  }

  // Common Headers
  static Map<String, String> _getHeaders({
    Map<String, String>? extraHeaders,
    bool requiresAuth = true,
  }) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'x-platform': !kIsWeb && Platform.isIOS ? 'ios' : 'android',
      'x-app-version': appVersion,
    };

    if (requiresAuth) {
      final token = PrefService.getString(PrefService.accessToken);
      if (token.isNotEmpty) {
        headers['Authorization'] = token.startsWith('Bearer ')
            ? token
            : 'Bearer $token';
      }
    }

    final deviceId = PrefService.getString(PrefService.deviceId);
    if (deviceId.isNotEmpty) {
      headers['x-device-id'] = deviceId;
    }

    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }

    return headers;
  }

  // Helper to format JSON safely
  static String _prettyFormatJson(dynamic raw) {
    if (raw == null) return 'null';
    try {
      if (raw is String) {
        if (raw.trim().isEmpty) return '';
        final decoded = jsonDecode(raw);
        return _prettyEncoder.convert(decoded);
      } else if (raw is Map || raw is List) {
        return _prettyEncoder.convert(raw);
      }
    } catch (_) {
      // Return raw string if not valid JSON
    }
    return raw.toString();
  }

  // Helper to print box-style pretty log
  static void _logPrettyBox({
    required String header,
    required Map<String, dynamic> entries,
  }) {
    if (!kDebugMode) return;

    final buffer = StringBuffer();
    buffer.writeln(
      '\n┌── $header ──────────────────────────────────────────────',
    );

    entries.forEach((key, value) {
      if (value == null) return;
      final formatted = value is Map || value is List
          ? _prettyFormatJson(value)
          : (value.toString().contains('\n') ||
                    value.toString().startsWith('{') ||
                    value.toString().startsWith('[')
                ? _prettyFormatJson(value)
                : value.toString());

      if (formatted.contains('\n')) {
        buffer.writeln('│ $key:');
        for (final line in formatted.split('\n')) {
          buffer.writeln('│   $line');
        }
      } else {
        buffer.writeln('│ $key: $formatted');
      }
    });

    buffer.write('└──${'─' * 58}');
    debugPrint(buffer.toString());
  }

  // POST Request
  static Future<http.Response?> post({
    required String url,
    dynamic body,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool trackCall = true,
  }) async {
    const method = 'POST';
    final stopwatch = Stopwatch()..start();
    final finalHeaders = _getHeaders(
      extraHeaders: headers,
      requiresAuth: requiresAuth,
    );
    final encodedBody = body != null
        ? (body is String ? body : jsonEncode(body))
        : null;

    _logPrettyBox(
      header: '🌐 [API POST REQUEST]',
      entries: {
        'URL': url,
        'Auth': requiresAuth ? 'Bearer Token Attached' : 'None',
        'Headers': finalHeaders,
        'Body': body ?? 'None',
      },
    );
    _trackCall(url, method, trackCall);

    try {
      final uri = Uri.parse(url);
      final response = await _persistentClient
          .post(uri, headers: finalHeaders, body: encodedBody)
          .timeout(timeoutDuration);

      stopwatch.stop();

      final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
      _logPrettyBox(
        header:
            '${isSuccess ? '📥' : '⚠️'} [API POST RESPONSE (${response.statusCode}) — ${stopwatch.elapsedMilliseconds}ms]',
        entries: {
          'URL': url,
          'Status Code': response.statusCode,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Response Body': response.body,
        },
      );
      _trackResponse(
        url,
        method,
        response,
        stopwatch.elapsedMilliseconds,
        trackCall,
      );

      return response;
    } on SocketException catch (e) {
      stopwatch.stop();
      _logPrettyBox(
        header: '❌ [API NETWORK ERROR — SocketException]',
        entries: {
          'URL': url,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Error': 'No Internet Connection or Host Unreachable: $e',
        },
      );
      _trackError(url, method, 'network', e, stopwatch.elapsedMilliseconds);
      return null;
    } on TimeoutException catch (e) {
      stopwatch.stop();
      _logPrettyBox(
        header: '❌ [API TIMEOUT ERROR — TimeoutException]',
        entries: {
          'URL': url,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Error': 'Request Timed Out (${timeoutDuration.inSeconds}s): $e',
        },
      );
      _trackError(url, method, 'timeout', e, stopwatch.elapsedMilliseconds);
      return null;
    } catch (e) {
      stopwatch.stop();
      _logPrettyBox(
        header: '❌ [API UNKNOWN ERROR]',
        entries: {
          'URL': url,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Error': e.toString(),
        },
      );
      _trackError(url, method, 'unknown', e, stopwatch.elapsedMilliseconds);
      return null;
    }
  }

  // GET Request
  static Future<http.Response?> get({
    required String url,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool trackCall = true,
  }) async {
    const method = 'GET';
    final stopwatch = Stopwatch()..start();
    final finalHeaders = _getHeaders(
      extraHeaders: headers,
      requiresAuth: requiresAuth,
    );

    _logPrettyBox(
      header: '🌐 [API GET REQUEST]',
      entries: {
        'URL': url,
        'Auth': requiresAuth ? 'Bearer Token Attached' : 'None',
        'Headers': finalHeaders,
      },
    );
    _trackCall(url, method, trackCall);

    try {
      final uri = Uri.parse(url);
      final response = await _persistentClient
          .get(uri, headers: finalHeaders)
          .timeout(timeoutDuration);

      stopwatch.stop();

      final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
      _logPrettyBox(
        header:
            '${isSuccess ? '📥' : '⚠️'} [API GET RESPONSE (${response.statusCode}) — ${stopwatch.elapsedMilliseconds}ms]',
        entries: {
          'URL': url,
          'Status Code': response.statusCode,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Response Body': response.body,
        },
      );
      _trackResponse(
        url,
        method,
        response,
        stopwatch.elapsedMilliseconds,
        trackCall,
      );

      return response;
    } on SocketException catch (e) {
      stopwatch.stop();
      _logPrettyBox(
        header: '❌ [API NETWORK ERROR — SocketException]',
        entries: {
          'URL': url,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Error': 'No Internet Connection or Host Unreachable: $e',
        },
      );
      _trackError(url, method, 'network', e, stopwatch.elapsedMilliseconds);
      return null;
    } on TimeoutException catch (e) {
      stopwatch.stop();
      _logPrettyBox(
        header: '❌ [API TIMEOUT ERROR — TimeoutException]',
        entries: {
          'URL': url,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Error': 'Request Timed Out (${timeoutDuration.inSeconds}s): $e',
        },
      );
      _trackError(url, method, 'timeout', e, stopwatch.elapsedMilliseconds);
      return null;
    } catch (e) {
      stopwatch.stop();
      _logPrettyBox(
        header: '❌ [API UNKNOWN ERROR]',
        entries: {
          'URL': url,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Error': e.toString(),
        },
      );
      _trackError(url, method, 'unknown', e, stopwatch.elapsedMilliseconds);
      return null;
    }
  }

  // Multipart POST Request (for File/Image Uploads)
  static Future<http.Response?> multipartPost({
    required String url,
    required Map<String, String> fields,
    required List<http.MultipartFile> files,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool trackCall = true,
  }) async {
    const method = 'MULTIPART_POST';
    final stopwatch = Stopwatch()..start();
    final baseHeaders = _getHeaders(
      extraHeaders: headers,
      requiresAuth: requiresAuth,
    );
    // Remove Content-Type so multipart boundary is generated automatically
    baseHeaders.remove('Content-Type');

    final deviceId = PrefService.getString(PrefService.deviceId);
    if (deviceId.isNotEmpty && !baseHeaders.containsKey('X-Device-Id')) {
      baseHeaders['X-Device-Id'] = deviceId;
    }

    _logPrettyBox(
      header: '🌐 [API MULTIPART POST REQUEST]',
      entries: {
        'URL': url,
        'Auth': requiresAuth ? 'Bearer Token Attached' : 'None',
        'Headers': baseHeaders,
        'Fields': fields,
        'Files': files
            .map((f) => '${f.field}: ${f.filename} (${f.length} bytes)')
            .toList(),
      },
    );
    _trackCall(url, method, trackCall);

    try {
      final uri = Uri.parse(url);
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(baseHeaders);
      request.fields.addAll(fields);
      request.files.addAll(files);

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 60),
      );
      final response = await http.Response.fromStream(streamedResponse);

      stopwatch.stop();

      final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
      _logPrettyBox(
        header:
            '${isSuccess ? '📥' : '⚠️'} [API MULTIPART POST RESPONSE (${response.statusCode}) — ${stopwatch.elapsedMilliseconds}ms]',
        entries: {
          'URL': url,
          'Status Code': response.statusCode,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Response Body': response.body,
        },
      );
      _trackResponse(
        url,
        method,
        response,
        stopwatch.elapsedMilliseconds,
        trackCall,
      );

      return response;
    } on SocketException catch (e) {
      stopwatch.stop();
      _logPrettyBox(
        header: '❌ [API NETWORK ERROR — SocketException]',
        entries: {
          'URL': url,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Error': 'No Internet Connection or Host Unreachable: $e',
        },
      );
      _trackError(url, method, 'network', e, stopwatch.elapsedMilliseconds);
      return null;
    } on TimeoutException catch (e) {
      stopwatch.stop();
      _logPrettyBox(
        header: '❌ [API TIMEOUT ERROR — TimeoutException]',
        entries: {
          'URL': url,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Error': 'Request Timed Out (60s): $e',
        },
      );
      _trackError(url, method, 'timeout', e, stopwatch.elapsedMilliseconds);
      return null;
    } catch (e) {
      stopwatch.stop();
      _logPrettyBox(
        header: '❌ [API UNKNOWN ERROR]',
        entries: {
          'URL': url,
          'Duration': '${stopwatch.elapsedMilliseconds} ms',
          'Error': e.toString(),
        },
      );
      _trackError(url, method, 'unknown', e, stopwatch.elapsedMilliseconds);
      return null;
    }
  }
}
