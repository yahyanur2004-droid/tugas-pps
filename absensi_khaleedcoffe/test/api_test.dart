import 'dart:convert';

import 'package:absensi_khaleedcoffe/core/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'login sends bearer token on later requests and logout clears it',
    () async {
      const token =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      final requests = <http.Request>[];
      final api = Api(
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.queryParameters['route'] == 'login') {
            return http.Response(jsonEncode({'token': token}), 200);
          }
          return http.Response(jsonEncode({'data': []}), 200);
        }),
      );

      await api.login('pegawai', 'secret');
      expect(api.masuk, isTrue);
      await api.request('absensi');
      expect(requests.last.headers['Authorization'], 'Bearer $token');
      await api.logout();
      expect(api.masuk, isFalse);
    },
  );

  test('failed login is reported and does not create a session', () async {
    final api = Api(
      client: MockClient(
        (request) async =>
            http.Response(jsonEncode({'error': 'Login gagal'}), 401),
      ),
    );

    await expectLater(
      api.login('pegawai', 'wrong'),
      throwsA(isA<ApiException>()),
    );
    expect(api.masuk, isFalse);
  });

  test('expired session clears the token', () async {
    const token =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    final api = Api(
      client: MockClient((request) async {
        if (request.url.queryParameters['route'] == 'login') {
          return http.Response(jsonEncode({'token': token}), 200);
        }
        return http.Response(jsonEncode({'error': 'Sesi berakhir'}), 401);
      }),
    );

    await api.login('pegawai', 'secret');
    await expectLater(api.request('profil'), throwsA(isA<ApiException>()));
    expect(api.masuk, isFalse);
  });

  test(
    'redirects are not followed when sending an authenticated request',
    () async {
      const token =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      final requests = <http.Request>[];
      final api = Api(
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.queryParameters['route'] == 'login') {
            return http.Response(jsonEncode({'token': token}), 200);
          }
          return http.Response(
            '',
            302,
            headers: {'location': 'http://example.test/'},
          );
        }),
      );

      await api.login('pegawai', 'secret');
      await expectLater(api.request('profil'), throwsA(isA<ApiException>()));
      expect(requests, hasLength(2));
      expect(requests.last.followRedirects, isFalse);
      expect(requests.last.headers['Authorization'], 'Bearer $token');
    },
  );
}
