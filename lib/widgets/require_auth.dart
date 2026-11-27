import 'package:flutter/material.dart';

import '../pages/auth_page.dart';
import '../services/auth_service.dart';
import 'common.dart';

/// Makes sure someone is signed in before an action (renting, favoriting).
///
/// Guests get the Sign in / Sign up screen on top of the current page. After signing
/// in it closes, so they land back exactly where they were, and this returns true
/// so the caller can carry on with what they tapped.
Future<bool> requireAuth(BuildContext context, {String? reason}) async {
  if (AuthService.isLoggedIn) return true;

  final signedIn = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => AuthPage(reason: reason),
    ),
  );

  return signedIn == true && AuthService.isLoggedIn;
}

/// Shown on tabs that need an account (Favorites, Rentals) when browsing as a guest.
class SignInPrompt extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final String title;
  final String message;

  const SignInPrompt({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: icon,
      color: color,
      title: title,
      message: message,
      action: SizedBox(
        width: 240,
        child: PrimaryButton(
          label: 'Sign in or create account',
          onPressed: () => requireAuth(context),
        ),
      ),
    );
  }
}
