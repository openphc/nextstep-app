import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../search/member_api.dart';
import '../search/search_bloc.dart';

/// Home page with member search (OPHC-175). Worklists join it in later tickets.
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.members, required this.onLogout});

  final MemberApi members;

  /// Also called when the session has ended, so the user lands on the login screen.
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (_) => SearchBloc(members),
      child: BlocListener<SearchBloc, SearchState>(
        listenWhen: (_, s) => s.error == SearchError.sessionExpired,
        listener: (_, _) => onLogout(),
        child: Scaffold(
          appBar: AppBar(
            title: Text(l10n.appTitle),
            actions: [TextButton(onPressed: onLogout, child: Text(l10n.logOut))],
          ),
          body: const SafeArea(child: _Search()),
        ),
      ),
    );
  }
}

class _Search extends StatefulWidget {
  const _Search();

  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  /// Search after a short pause in typing, not on every key (OPHC-175: about 250 ms).
  static const debounce = Duration(milliseconds: 250);
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onChanged(String text) {
    _timer?.cancel();
    _timer = Timer(debounce, () => context.read<SearchBloc>().add(QueryChanged(text)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: l10n.searchLabel,
              hintText: l10n.searchHint,
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
            ),
            onChanged: _onChanged,
            // Enter searches at once, and retries the same text after a network error.
            onSubmitted: (text) {
              _timer?.cancel();
              context.read<SearchBloc>().add(QueryChanged(text));
            },
          ),
        ),
        // Old results stay visible while a new search runs, so show that it is running.
        BlocSelector<SearchBloc, SearchState, bool>(
          selector: (s) => s.status == SearchStatus.loading && s.results.isNotEmpty,
          builder: (_, busy) => SizedBox(height: 4, child: busy ? const LinearProgressIndicator() : null),
        ),
        Expanded(
          child: BlocBuilder<SearchBloc, SearchState>(
            builder: (context, state) => Semantics(
              liveRegion: true, // screen readers announce "no patient found", errors and new results
              child: switch (state.status) {
                SearchStatus.idle => _Message(l10n.searchIntro),
                SearchStatus.tooShort => _Message(l10n.searchTooShort),
                SearchStatus.mixedInput => _Message(l10n.searchMixedInput),
                SearchStatus.loading when state.results.isEmpty => const Center(child: CircularProgressIndicator()),
                SearchStatus.error => _Message(
                  state.error == SearchError.network ? l10n.errorNetwork : l10n.errorUnknown,
                ),
                _ when state.results.isEmpty => _Message(l10n.searchNoResults),
                _ => _Results(state.results),
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results(this.members);

  final List<MemberSummary> members;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView.separated(
      itemCount: members.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final m = members[i];
        final details = [if (m.ageYears != null) l10n.ageYears(m.ageYears!), ?m.village, ?m.mobileLocal].join(' · ');
        return ListTile(
          minVerticalPadding: 12,
          title: Text(m.name),
          subtitle: Text(m.relativeName == null ? details : '${l10n.relative(m.relativeName!)}\n$details'),
          isThreeLine: m.relativeName != null,
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
  );
}
