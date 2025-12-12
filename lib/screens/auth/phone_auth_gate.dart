import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/auth_service.dart';
import '../home/home_shell.dart';
import 'phone_login_screen.dart';
import 'profile_setup_screen.dart';

class PhoneAuthGate extends StatefulWidget {
  const PhoneAuthGate({super.key});

  @override
  State<PhoneAuthGate> createState() => _PhoneAuthGateState();
}

class _PhoneAuthGateState extends State<PhoneAuthGate> {
  bool _profileChecked = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.authStateChanges(),
      builder: (_, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        // Sin usuario -> login por teléfono
        if (user == null) {
          _profileChecked = false; // reset para la siguiente sesión
          return const PhoneLoginScreen();
        }

        // Hay usuario -> revisar perfil una sola vez
        if (!_profileChecked) {
          _profileChecked = true;
          _checkProfileAndMaybeOpenSetup();
        }

        // Mientras tanto mostramos el Home
        return const HomeShell();
      },
    );
  }

  Future<void> _checkProfileAndMaybeOpenSetup() async {
    try {
      final appUser = await AuthService.getCurrentAppUser();
      if (!mounted) return;

      if (appUser == null) {
        // No hay documento en 'users/uid' -> abrir pantalla de completar perfil
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const ProfileSetupScreen(),
            ),
          );
        });
      }
    } catch (e) {
      // ignore: avoid_print
      print('Error en _checkProfileAndMaybeOpenSetup: $e');
      // En caso extremo solo no abrimos nada extra.
    }
  }
}
