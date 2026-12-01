import 'package:flutter_bloc/flutter_bloc.dart';

import 'member_api.dart';

enum SearchStatus { idle, tooShort, mixedInput, loading, results, error }

class SearchState {
  const SearchState({
    this.query = '',
    this.status = SearchStatus.idle,
    this.results = const [],
    this.error,
  });

  final String query;
  final SearchStatus status;
  final List<MemberSummary> results;
  final SearchError? error;
}

/// Sent by the page after the 250 ms typing pause (OPHC-175).
class QueryChanged {
  const QueryChanged(this.text);
  final String text;
}

class SearchBloc extends Bloc<QueryChanged, SearchState> {
  SearchBloc(this._api) : super(const SearchState()) {
    on<QueryChanged>(_onQuery);
  }

  /// Name search starts at 3 letters (Dr Garima, 30 Nov); a phone prefix at 3 digits.
  static const minChars = 3;

  final MemberApi _api;

  Future<void> _onQuery(QueryChanged event, Emitter<SearchState> emit) async {
    // Hindi keyboards can type Devanagari digits; the server takes 0-9.
    final q = event.text.trim().replaceAllMapped(RegExp('[०-९]'), (m) => '${m[0]!.codeUnitAt(0) - 0x0966}');
    if (q.isEmpty) return emit(const SearchState());
    final digits = RegExp(r'^[0-9]+$').hasMatch(q);
    if (!digits && RegExp(r'[0-9]').hasMatch(q)) {
      return emit(SearchState(query: q, status: SearchStatus.mixedInput));
    }
    if (q.length < minChars) return emit(SearchState(query: q, status: SearchStatus.tooShort));

    emit(SearchState(query: q, status: SearchStatus.loading, results: state.results));
    try {
      final results = digits ? await _api.search(phone: q) : await _api.search(name: q);
      // A slower answer to an older query must not replace the newer one.
      if (state.query != q) return;
      emit(SearchState(query: q, status: SearchStatus.results, results: results));
    } on SearchException catch (e) {
      // An ended session matters whichever query hit it.
      if (state.query != q && e.error != SearchError.sessionExpired) return;
      emit(SearchState(query: q, status: SearchStatus.error, error: e.error));
    } catch (_) {
      if (state.query != q) return;
      emit(SearchState(query: q, status: SearchStatus.error, error: SearchError.unknown));
    }
  }
}
