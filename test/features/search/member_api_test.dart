import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nextstep_app/core/auth/auth_repository.dart';
import 'package:nextstep_app/core/auth/fake_auth_api.dart';
import 'package:nextstep_app/features/search/member_api.dart';

import '../../support/memory_store.dart';

void main() {
  late AuthRepository auth;

  setUp(() async {
    auth = AuthRepository(FakeAuthApi(), MemoryStore());
    await auth.verifyOtp(phone: '+919876543210', otp: FakeAuthApi.otp);
  });

  test('searches with POST, the token as a bearer, and the query only in the body', () async {
    late http.Request sent;
    final api = HttpMemberApi('https://dev.example', auth, client: MockClient((request) async {
      sent = request;
      return http.Response(jsonEncode({
        'members': [
          {'id': 'a', 'name': 'Pooja Devi', 'relativeName': 'Ramesh', 'ageYears': 24, 'village': 'V1', 'mobileLocal': '9811100001', 'sex': 'F'},
        ],
      }), 200);
    }));

    final members = await api.search(name: 'pooja');

    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'https://dev.example/api/members/search');
    expect(sent.url.query, isEmpty);
    expect(jsonDecode(sent.body), {'name': 'pooja'});
    expect(sent.headers['Authorization'], startsWith('Bearer fake-access-'));
    expect(members.single.name, 'Pooja Devi');
    expect(members.single.ageYears, 24);
  });

  test('a 401 means the session has ended', () {
    final api = HttpMemberApi('https://dev.example', auth, client: MockClient((_) async => http.Response('', 401)));

    expect(api.search(phone: '981'),
        throwsA(isA<SearchException>().having((e) => e.error, 'error', SearchError.sessionExpired)));
  });

  test('an HTML page from a captive portal is an unknown error, not a crash', () {
    final api = HttpMemberApi('https://dev.example', auth, client: MockClient((_) async => http.Response('<html>', 200)));

    expect(api.search(name: 'pooja'),
        throwsA(isA<SearchException>().having((e) => e.error, 'error', SearchError.unknown)));
  });
}
