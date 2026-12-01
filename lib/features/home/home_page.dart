import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// Placeholder until the home page with search (OPHC-175).
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [TextButton(onPressed: onLogout, child: Text(l10n.logOut))],
      ),
      body: Center(child: Text(l10n.loggedIn)),
    );
  }
}
