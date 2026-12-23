import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/use_cases/sync_merge.dart';

/// Sesión de la cuenta (tokens de Supabase Auth).
class CloudSession {
  const CloudSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.expiresAt,
    this.email,
  });

  final String accessToken;
  final String refreshToken;
  final String userId;
  final String? email;
  final DateTime expiresAt;

  bool get expiringSoon =>
      DateTime.now().isAfter(expiresAt.subtract(const Duration(minutes: 2)));

  Map<String, dynamic> toJson() => {
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'userId': userId,
        'email': email,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };

  factory CloudSession.fromJson(Map<String, dynamic> j) => CloudSession(
        accessToken: j['accessToken'] as String,
        refreshToken: j['refreshToken'] as String,
        userId: j['userId'] as String,
        email: j['email'] as String?,
        expiresAt: DateTime.parse(j['expiresAt'] as String),
      );

  /// Respuesta de `/auth/v1/token` o `/auth/v1/signup` con sesión.
  factory CloudSession.fromAuthResponse(Map<String, dynamic> j) {
    final user = Map<String, dynamic>.from(j['user'] as Map);
    final expiresAt = j['expires_at'] is num
        ? DateTime.fromMillisecondsSinceEpoch(
            (j['expires_at'] as num).toInt() * 1000,
            isUtc: true)
        : DateTime.now()
            .add(Duration(seconds: (j['expires_in'] as num?)?.toInt() ?? 3600));
    return CloudSession(
      accessToken: j['access_token'] as String,
      refreshToken: j['refresh_token'] as String,
      userId: user['id'] as String,
      email: user['email'] as String?,
      expiresAt: expiresAt,
    );
  }
}

class CloudException implements Exception {
  CloudException(this.message, {this.status, this.code});

  /// Mensaje en español para mostrar.
  final String message;
  final int? status;
  final String? code;

  bool get unauthorized => status == 401 || code == 'PGRST301' || code == 'PGRST303';

  @override
  String toString() => message;
}

/// Habla con Supabase por su API REST (Auth + PostgREST), sin SDK.
class CloudService {
  CloudService({required String url, required this.key, http.Client? client})
      : url = url.endsWith('/') ? url.substring(0, url.length - 1) : url,
        _client = client ?? http.Client();

  final String url;
  final String key;
  final http.Client _client;
  static const _timeout = Duration(seconds: 20);

  bool get configured => url.isNotEmpty && key.isNotEmpty;

  Map<String, String> _headers([String? token]) => {
        'apikey': key,
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<http.Response> _send(
    String method,
    String path, {
    String? token,
    Object? body,
    Map<String, String> extraHeaders = const {},
  }) async {
    final request = http.Request(method, Uri.parse('$url$path'))
      ..headers.addAll(_headers(token))
      ..headers.addAll(extraHeaders);
    if (body != null) request.body = jsonEncode(body);
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      return await http.Response.fromStream(streamed);
    } catch (_) {
      throw CloudException(
          'No hay conexión con la nube. Revisa tu internet e inténtalo de nuevo.');
    }
  }

  Object? _decode(http.Response res) {
    if (res.body.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  CloudException _error(http.Response res) {
    final body = _decode(res);
    String? code;
    String? raw;
    if (body is Map) {
      code = (body['error_code'] ?? body['code'] ?? body['error'])?.toString();
      raw = (body['msg'] ?? body['message'] ?? body['error_description'])
          ?.toString();
    }
    final message = switch (code) {
      'invalid_credentials' || 'invalid_grant' =>
        'Correo o contraseña incorrectos.',
      'email_not_confirmed' =>
        'Falta confirmar tu correo. Abre el enlace que te llegó y vuelve a intentarlo.',
      'user_already_exists' || 'email_exists' =>
        'Ya existe una cuenta con ese correo. Usa "Entrar".',
      'weak_password' =>
        'La contraseña es muy débil. Usa al menos 8 caracteres.',
      'validation_failed' => 'Revisa el correo y la contraseña.',
      'over_email_send_rate_limit' || 'over_request_rate_limit' =>
        'Demasiados intentos seguidos. Espera un momento.',
      'signup_disabled' => 'El registro de cuentas nuevas está desactivado.',
      'refresh_token_not_found' || 'refresh_token_already_used' ||
      'session_not_found' =>
        'Tu sesión expiró. Vuelve a iniciar sesión.',
      _ when res.statusCode >= 500 =>
        'La nube no responde ahora (si el proyecto de Supabase está pausado, reactívalo).',
      _ => raw ?? 'Error de la nube (${res.statusCode}).',
    };
    return CloudException(message, status: res.statusCode, code: code);
  }

  // ------------------------------------------------------------ Cuenta

  /// Crea la cuenta. Devuelve la sesión, o null si hay que confirmar el
  /// correo antes de entrar.
  Future<CloudSession?> signUp(String email, String password) async {
    final res = await _send('POST', '/auth/v1/signup',
        body: {'email': email, 'password': password});
    if (res.statusCode >= 300) throw _error(res);
    final body = _decode(res);
    if (body is Map && body['access_token'] != null) {
      return CloudSession.fromAuthResponse(Map<String, dynamic>.from(body));
    }
    return null;
  }

  Future<CloudSession> signIn(String email, String password) async {
    final res = await _send('POST', '/auth/v1/token?grant_type=password',
        body: {'email': email, 'password': password});
    if (res.statusCode >= 300) throw _error(res);
    return CloudSession.fromAuthResponse(
        Map<String, dynamic>.from(_decode(res) as Map));
  }

  Future<CloudSession> refresh(CloudSession session) async {
    final res = await _send('POST', '/auth/v1/token?grant_type=refresh_token',
        body: {'refresh_token': session.refreshToken});
    if (res.statusCode >= 300) throw _error(res);
    return CloudSession.fromAuthResponse(
        Map<String, dynamic>.from(_decode(res) as Map));
  }

  Future<void> signOut(CloudSession session) async {
    try {
      await _send('POST', '/auth/v1/logout', token: session.accessToken);
    } catch (_) {
      // Si no hay conexión, la sesión igual se borra en el equipo.
    }
  }

  // ------------------------------------------------------------- Datos

  Future<List<RemoteBook>> fetchBooks(CloudSession s) async {
    final res = await _send(
      'GET',
      '/rest/v1/books?select=id,data,updated_at,deleted',
      token: s.accessToken,
    );
    if (res.statusCode >= 300) throw _error(res);
    final rows = (_decode(res) as List?) ?? const [];
    return [
      for (final r in rows)
        RemoteBook(
          id: (r as Map)['id'] as String,
          data: r['data'] is Map ? Map<String, dynamic>.from(r['data'] as Map) : null,
          updatedAt: DateTime.parse(r['updated_at'] as String),
          deleted: (r['deleted'] as bool?) ?? false,
        ),
    ];
  }

  Future<void> upsertBooks(CloudSession s, List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    final res = await _send(
      'POST',
      '/rest/v1/books?on_conflict=user_id,id',
      token: s.accessToken,
      body: [
        for (final r in rows) {...r, 'user_id': s.userId},
      ],
      extraHeaders: const {
        'Prefer': 'resolution=merge-duplicates,return=minimal',
      },
    );
    if (res.statusCode >= 300) throw _error(res);
  }

  /// Sube una portada al espacio "covers" de Supabase Storage y devuelve su
  /// enlace público. Cada subida usa un nombre nuevo (no reemplaza archivos).
  Future<String> uploadCover(
    CloudSession s,
    String fileName,
    List<int> bytes,
    String contentType,
  ) async {
    final path = '${s.userId}/$fileName';
    final request = http.Request('POST', Uri.parse('$url/storage/v1/object/covers/$path'))
      ..headers.addAll({
        'apikey': key,
        'Authorization': 'Bearer ${s.accessToken}',
        'Content-Type': contentType,
      })
      ..bodyBytes = bytes;
    http.Response res;
    try {
      final streamed = await _client.send(request).timeout(const Duration(seconds: 60));
      res = await http.Response.fromStream(streamed);
    } catch (_) {
      throw CloudException('No se pudo subir la imagen. Revisa tu conexión.');
    }
    if (res.body.contains('Bucket not found')) {
      throw CloudException(
        'Falta crear el espacio "covers" en Supabase (Storage).',
        status: res.statusCode,
        code: 'bucket_missing',
      );
    }
    if (res.statusCode == 403 || res.body.contains('row-level security')) {
      throw CloudException(
        'Faltan los permisos para subir portadas en Supabase.',
        status: res.statusCode,
        code: 'storage_policy',
      );
    }
    if (res.statusCode >= 300) throw _error(res);
    return '$url/storage/v1/object/public/covers/$path';
  }

  Future<List<String>> fetchCollections(CloudSession s) async {
    final res = await _send('GET', '/rest/v1/settings?select=collections',
        token: s.accessToken);
    if (res.statusCode >= 300) throw _error(res);
    final rows = (_decode(res) as List?) ?? const [];
    if (rows.isEmpty) return const [];
    final list = (rows.first as Map)['collections'];
    return list is List ? list.map((e) => e.toString()).toList() : const [];
  }

  Future<void> saveCollections(CloudSession s, List<String> collections) async {
    final res = await _send(
      'POST',
      '/rest/v1/settings?on_conflict=user_id',
      token: s.accessToken,
      body: [
        {'user_id': s.userId, 'collections': collections},
      ],
      extraHeaders: const {
        'Prefer': 'resolution=merge-duplicates,return=minimal',
      },
    );
    if (res.statusCode >= 300) throw _error(res);
  }
}
