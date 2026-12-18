import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Loopback-only bridge between the Mobile Studio plugin and this app.
/// It never exposes an internet-facing listener.
class LocalPluginBridge {
  LocalPluginBridge._();
  static final LocalPluginBridge instance = LocalPluginBridge._();

  HttpServer? _server;
  final _tasks = StreamController<String>.broadcast();
  String? _pendingResult;
  String? _lastTask;
  bool get isRunning => _server != null;
  Stream<String> get tasks => _tasks.stream;

  Future<void> start() async {
    if (_server != null) return;
    try {
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8765, shared: true);
      _server!.listen(_handle, onError: (_) {});
    } catch (_) {
      _server = null;
      rethrow;
    }
  }

  Future<void> _handle(HttpRequest request) async {
    request.response.headers.contentType = ContentType.json;
    request.response.headers.set('Access-Control-Allow-Origin', '*');
    request.response.headers.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    request.response.headers.set('Access-Control-Allow-Headers', 'Content-Type');
    if (request.method == 'OPTIONS') {
      request.response.statusCode = HttpStatus.noContent;
      await request.response.close();
      return;
    }
    if (request.uri.path == '/health' && request.method == 'GET') {
      request.response.write(jsonEncode({'ok': true, 'service': 'studio-lite-helper'}));
    } else if (request.uri.path == '/plugin/task' && request.method == 'POST') {
      try {
        final body = await utf8.decoder.bind(request).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final task = (data['task'] ?? '').toString().trim();
        if (task.isEmpty || task.length > 12000) {
          request.response.statusCode = HttpStatus.badRequest;
          request.response.write(jsonEncode({'error': 'Task must contain 1 to 12000 characters.'}));
        } else {
          _lastTask = task;
          _pendingResult = null;
          _tasks.add(task);
          request.response.write(jsonEncode({'accepted': true}));
        }
      } catch (_) {
        request.response.statusCode = HttpStatus.badRequest;
        request.response.write(jsonEncode({'error': 'Invalid JSON request.'}));
      }
    } else if (request.uri.path == '/plugin/result' && request.method == 'GET') {
      final result = _pendingResult;
      if (result == null) {
        request.response.write(jsonEncode({'ready': false}));
      } else {
        _pendingResult = null;
        request.response.write(jsonEncode({'ready': true, 'code': result}));
      }
    } else {
      request.response.statusCode = HttpStatus.notFound;
      request.response.write(jsonEncode({'error': 'Not found'}));
    }
    await request.response.close();
  }

  void submitResult(String value) {
    final result = value.trim();
    if (result.isNotEmpty && result.length <= 100000) _pendingResult = result;
  }

  String? get lastTask => _lastTask;
}
