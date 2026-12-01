import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const NextStepApp());
}

class NextStepApp extends StatelessWidget {
  const NextStepApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Next Step',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      // Replaced by the login flow in OPHC-105.
      home: const Scaffold(body: Center(child: Text('Next Step'))),
    );
  }
}
