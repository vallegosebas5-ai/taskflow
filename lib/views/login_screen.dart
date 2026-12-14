import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Pantalla de inicio de sesión.
///
/// Por ahora es un marcador de posición: la autenticación real con
/// Firebase se agrega en la rama feature/autenticacion.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Iniciar sesión')),
      body: Center(
        child: FilledButton(
          onPressed: () => context.go('/'),
          child: const Text('Entrar'),
        ),
      ),
    );
  }
}
