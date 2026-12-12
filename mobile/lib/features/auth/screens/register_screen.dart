import 'package:material_ui/material_ui.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create account')),
    body: const SafeArea(child: Center(child: Text('Coming in the next step'))),
  );
}
