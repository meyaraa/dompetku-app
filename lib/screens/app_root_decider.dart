import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../services/wallet_service.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class AppRootDecider extends StatelessWidget {
  const AppRootDecider({super.key});

  Future<Widget> _resolveStartScreen() async {
    final registered = await StorageService.isRegistered();
    if (!registered) return const RegisterScreen();

    final user = await StorageService.loadUser();
    if (user != null) {
      WalletService.setActiveUser(user); // restore user ke memory
    }
    return const LoginScreen();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _resolveStartScreen(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data!;
      },
    );
  }
}