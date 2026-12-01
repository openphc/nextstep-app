import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/auth/auth_api.dart';
import '../../core/auth/auth_repository.dart';

/// One search hit: enough for staff to pick the right woman (OPHC-175).
class MemberSummary {
  const MemberSummary({
    required this.id,
    required this.name,
    this.relativeName,
    this.ageYears,
    this.village,
    this.mobileLocal,
  });

  final String id;
  final String name;
  final String? relativeName;
  final int? ageYears;
  final String? village;
  final String? mobileLocal;

  factory MemberSummary.fromJson(Map<String, dynamic> j) => MemberSummary(
        id: j['id'] as String,
        name: j['name'] as String,
        relativeName: j['relativeName'] as String?,
        ageYears: j['ageYears'] as int?,
        village: j['village'] as String?,
        mobileLocal: j['mobileLocal'] as String?,
      );
}

enum SearchError { network, sessionExpired, unknown }

class SearchException implements Exception {
  const SearchException(this.error);
  final SearchError error;
}

/// Member search in registry-service. Reach is decided by the server from the token, never here.
abstract interface class MemberApi {
  /// Exactly one of [name] or [phone].
  Future<List<MemberSummary>> search({String? name, String? phone});
}

class HttpMemberApi implements MemberApi {
  HttpMemberApi(this._baseUrl, this._auth, {http.Client? client}) : _client = client ?? http.Client();

  final String _baseUrl;
  final AuthRepository _auth;
  final http.Client _client;

  /// POST with a body, so names and phones never appear in URLs or access logs (OPHC-187).
  @override
  Future<List<MemberSummary>> search({String? name, String? phone}) async {
    final http.Response response;
    try {
      final token = await _auth.accessToken();
      response = await _client
          .post(
            Uri.parse('$_baseUrl/api/members/search'),
            headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
            body: jsonEncode({'name': ?name, 'phone': ?phone}),
          )
          .timeout(const Duration(seconds: 20));
    } on AuthException catch (e) {
      throw SearchException(e.error == AuthError.sessionExpired ? SearchError.sessionExpired : SearchError.network);
    } on TimeoutException {
      throw const SearchException(SearchError.network);
    } on http.ClientException {
      throw const SearchException(SearchError.network);
    }
    if (response.statusCode == 401) throw const SearchException(SearchError.sessionExpired);
    if (response.statusCode != 200) throw const SearchException(SearchError.unknown);
    try {
      final members = (jsonDecode(response.body) as Map<String, dynamic>)['members'] as List<dynamic>;
      return members.map((m) => MemberSummary.fromJson(m as Map<String, dynamic>)).toList();
    } catch (_) {
      throw const SearchException(SearchError.unknown);
    }
  }
}

/// Debug-only stand-in until registry-service is deployed (main.dart refuses it in release).
/// Synthetic names and numbers only.
class FakeMemberApi implements MemberApi {
  static const members = [
    MemberSummary(id: '1', name: 'Pooja Devi', relativeName: 'Ramesh Kumar', ageYears: 24, village: 'Village One', mobileLocal: '9811100001'),
    MemberSummary(id: '2', name: 'Puja Kumari', relativeName: 'Suresh Singh', ageYears: 29, village: 'Village Two', mobileLocal: '9811100002'),
    MemberSummary(id: '3', name: 'Rekha Rani', relativeName: 'Mahesh Yadav', ageYears: 31, village: 'Village One', mobileLocal: '9811100003'),
    MemberSummary(id: '4', name: 'Kavita Yadav', ageYears: 52, village: 'Village Three', mobileLocal: '9811100004'),
  ];

  @override
  Future<List<MemberSummary>> search({String? name, String? phone}) async {
    final q = (name ?? phone)!.toLowerCase();
    return members
        .where((m) => name != null ? m.name.toLowerCase().contains(q) : (m.mobileLocal ?? '').startsWith(q))
        .toList();
  }
}
