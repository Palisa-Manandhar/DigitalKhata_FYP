import 'package:material_ui/material_ui.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Log in')),
    body: const SafeArea(child: Center(child: Text('Coming in the next step'))),
  );
}
