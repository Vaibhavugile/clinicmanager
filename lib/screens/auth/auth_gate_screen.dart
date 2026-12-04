import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../providers/auth_provider.dart';

/// Decides the first screen from the existing Firebase session.
///
/// This prevents a signed-in user from seeing the login screen every
/// time the app is opened. AuthProvider remains the source of truth.
class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({super.key});

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  String? _scheduledRoute;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    String? destination;
    switch (auth.status) {
      case AuthStatus.initializing:
        destination = null;
        break;
      case AuthStatus.unauthenticated:
        destination = AppRoutes.login;
        break;
      case AuthStatus.profileSetupRequired:
        destination = AppRoutes.profileSetup;
        break;
      case AuthStatus.clinicSetupRequired:
        destination = AppRoutes.clinicSetup;
        break;
      case AuthStatus.authenticated:
        destination = AppRoutes.dashboard;
        break;
    }

    if (destination != null && destination != _scheduledRoute) {
      _scheduledRoute = destination;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushNamedAndRemoveUntil(
          destination!,
          (route) => false,
        );
      });
    } else if (destination == null) {
      _scheduledRoute = null;
    }

    return Scaffold(
      backgroundColor: const Color(0xFF101B35),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.10),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: Colors.white.withOpacity(0.16),
                ),
              ),
              child: const Icon(
                Icons.health_and_safety_rounded,
                color: Colors.white,
                size: 35,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'ClinicOS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              auth.errorMessage ?? 'Preparing your clinic workspace…',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.68),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 22),
            if (auth.status == AuthStatus.initializing && !auth.isLoading)
              OutlinedButton.icon(
                onPressed: auth.refreshSession,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: Colors.white.withOpacity(0.35),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Retry'),
              )
            else
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
