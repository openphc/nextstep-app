import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextstep_app/features/search/member_api.dart';
import 'package:nextstep_app/features/search/search_bloc.dart';

/// Records calls; each answer can be held back to test slow responses.
class ScriptedApi implements MemberApi {
  final calls = <String>[];
  final pending = <String, Completer<List<MemberSummary>>>{};
  Object? error;

  @override
  Future<List<MemberSummary>> search({String? name, String? phone}) {
    final q = name != null ? 'name:$name' : 'phone:$phone';
    calls.add(q);
    if (error != null) return Future.error(error!);
    return (pending[q] = Completer()).future;
  }

  void answer(String q, List<MemberSummary> results) => pending[q]!.complete(results);
}

const pooja = MemberSummary(id: '1', name: 'Pooja Devi');

void main() {
  late ScriptedApi api;
  setUp(() => api = ScriptedApi());

  blocTest<SearchBloc, SearchState>(
    'fewer than 3 characters asks for more and calls nothing',
    build: () => SearchBloc(api),
    act: (b) => b..add(const QueryChanged('po'))..add(const QueryChanged('98')),
    expect: () => [
      isA<SearchState>().having((s) => s.status, 'status', SearchStatus.tooShort),
      isA<SearchState>().having((s) => s.status, 'status', SearchStatus.tooShort),
    ],
    verify: (_) => expect(api.calls, isEmpty),
  );

  blocTest<SearchBloc, SearchState>(
    'letters search by name, digits by phone, a mix by neither',
    build: () => SearchBloc(api),
    act: (b) async {
      b.add(const QueryChanged(' pooja '));
      b.add(const QueryChanged('98111'));
      b.add(const QueryChanged('pooja 98'));
    },
    verify: (b) {
      expect(api.calls, ['name:pooja', 'phone:98111']);
      expect(b.state.status, SearchStatus.mixedInput);
    },
  );

  blocTest<SearchBloc, SearchState>(
    'results arrive for the current query',
    build: () => SearchBloc(api),
    act: (b) async {
      b.add(const QueryChanged('pooja'));
      await Future<void>.delayed(Duration.zero);
      api.answer('name:pooja', [pooja]);
    },
    skip: 1, // loading
    expect: () => [
      isA<SearchState>().having((s) => s.status, 'status', SearchStatus.results).having((s) => s.results, 'results', [pooja]),
    ],
  );

  blocTest<SearchBloc, SearchState>(
    'a slow answer to an older query never replaces the newer one',
    build: () => SearchBloc(api),
    act: (b) async {
      b.add(const QueryChanged('poo'));
      await Future<void>.delayed(Duration.zero);
      b.add(const QueryChanged('pooja'));
      await Future<void>.delayed(Duration.zero);
      api.answer('name:pooja', [pooja]);
      await Future<void>.delayed(Duration.zero);
      api.answer('name:poo', const []);
    },
    verify: (b) {
      expect(b.state.query, 'pooja');
      expect(b.state.results, [pooja]);
    },
  );

  blocTest<SearchBloc, SearchState>(
    'a network failure and an ended session are reported',
    build: () => SearchBloc(api),
    act: (b) async {
      api.error = const SearchException(SearchError.network);
      b.add(const QueryChanged('pooja'));
      await Future<void>.delayed(Duration.zero);
      api.error = const SearchException(SearchError.sessionExpired);
      b.add(const QueryChanged('rekha'));
    },
    verify: (b) => expect(b.state.error, SearchError.sessionExpired),
    expect: () => contains(isA<SearchState>().having((s) => s.error, 'error', SearchError.network)),
  );

  blocTest<SearchBloc, SearchState>(
    'clearing the box goes back to the start',
    build: () => SearchBloc(api),
    seed: () => const SearchState(query: 'pooja', status: SearchStatus.results, results: [pooja]),
    act: (b) => b.add(const QueryChanged('  ')),
    expect: () => [isA<SearchState>().having((s) => s.status, 'status', SearchStatus.idle)],
  );

  blocTest<SearchBloc, SearchState>(
    'Devanagari digits search by phone',
    build: () => SearchBloc(api),
    act: (b) => b.add(const QueryChanged('९८१११')),
    verify: (_) => expect(api.calls, ['phone:98111']),
  );

  blocTest<SearchBloc, SearchState>(
    'an ended session is reported even if it hit an older query',
    build: () => SearchBloc(api),
    act: (b) async {
      b.add(const QueryChanged('poo'));
      await Future<void>.delayed(Duration.zero);
      b.add(const QueryChanged('pooja'));
      await Future<void>.delayed(Duration.zero);
      api.pending['name:poo']!.completeError(const SearchException(SearchError.sessionExpired));
    },
    verify: (b) => expect(b.state.error, SearchError.sessionExpired),
  );
}
