import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const userId = '0a1b2c3d-0000-4000-8000-000000000001';

final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);

/// A real Supabase client whose requests are kept in [requests] and answered
/// by [answer].
class MockSupabase {
  MockSupabase(this.answer);

  Response Function(Request request) answer;
  final requests = <Request>[];

  late final client = SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_test',
    httpClient: MockClient((request) async {
      requests.add(request);
      final response = answer(request);
      // The SDK reads the request from the response, as real clients set it.
      return Response.bytes(
        response.bodyBytes,
        response.statusCode,
        headers: response.headers,
        request: request,
      );
    }),
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    postgrestOptions: const PostgrestClientOptions(retryEnabled: false),
  );

  /// Method and path of every request, such as `POST /rest/v1/rpc/name`.
  List<String> get calls => [
    for (final request in requests) '${request.method} ${request.url.path}',
  ];

  Future<void> signIn() => client.auth.recoverSession(
    jsonEncode({
      'access_token': 'access',
      'refresh_token': 'refresh',
      'token_type': 'bearer',
      'expires_in': 3600,
      'user': {
        'id': userId,
        'aud': 'authenticated',
        'app_metadata': <String, dynamic>{},
        'user_metadata': <String, dynamic>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }),
  );
}

/// A [MockSupabase] with a signed-in user.
Future<MockSupabase> signedIn(Response Function(Request request) answer) async {
  final supabase = MockSupabase(answer);
  addTearDown(supabase.client.dispose);
  await supabase.signIn();
  return supabase;
}

Response json(Object? body, {int status = 200}) => Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// The answer to an RPC that returns nothing.
Response get noContent => Response('', 204);

/// The answer when the database runs `raise exception 'code'`.
Response raised(String code) => json({
  'code': 'P0001',
  'message': code,
  'details': null,
  'hint': null,
}, status: 400);
