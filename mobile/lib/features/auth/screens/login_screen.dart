import 'package:material_ui/material_ui.dart';

import '../widgets/auth_form.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) => const AuthForm(register: false);
}
