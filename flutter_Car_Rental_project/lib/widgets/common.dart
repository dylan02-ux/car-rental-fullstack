import 'package:flutter/material.dart';

bool isDarkMode(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

/// Indigo in light mode, the theme's primary in dark mode (same as the original screens).
Color accentColor(BuildContext context) =>
    isDarkMode(context) ? Theme.of(context).colorScheme.primary : Colors.indigo;

Color pageBackground(BuildContext context) =>
    isDarkMode(context) ? Theme.of(context).colorScheme.surface : const Color(0xFFF7F7F9);

Color cardColor(BuildContext context) =>
    isDarkMode(context) ? Theme.of(context).colorScheme.surfaceContainer : Colors.white;

BoxDecoration cardDecoration(BuildContext context, {double radius = 20}) {
  final dark = isDarkMode(context);
  return BoxDecoration(
    color: cardColor(context),
    borderRadius: BorderRadius.circular(radius),
    border: dark
        ? Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.15))
        : null,
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: dark ? 0.20 : 0.06),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

/// A car photo loaded from the API, with a placeholder while loading or on error.
class CarImage extends StatelessWidget {
  final String? url;
  final double? height;
  final double? width;
  final double iconSize;

  const CarImage({
    super.key,
    required this.url,
    this.height,
    this.width = double.infinity,
    this.iconSize = 60,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget placeholder({bool loading = false}) => Container(
          height: height,
          width: width,
          color: colorScheme.surfaceContainerHighest,
          alignment: Alignment.center,
          child: loading
              ? SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.primary),
                )
              : Icon(Icons.directions_car, size: iconSize, color: colorScheme.primary),
        );

    if (url == null || url!.isEmpty) return placeholder();

    return Image.network(
      url!,
      height: height,
      width: width,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : placeholder(loading: true),
      errorBuilder: (context, error, stackTrace) => placeholder(),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.color,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tint = color ?? accentColor(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 90,
              width: 90,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: isDarkMode(context) ? 0.16 : 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: tint),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 14),
            ),
            if (action != null) ...[
              const SizedBox(height: 22),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorState({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      color: Colors.orange,
      title: 'Something went wrong',
      message: message,
      action: OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Try again'),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 52,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          disabledBackgroundColor: loading
              ? Colors.indigo.withValues(alpha: 0.75)
              : (isDarkMode(context) ? colorScheme.surfaceContainerHighest : Colors.grey.shade300),
          disabledForegroundColor: loading ? Colors.white : colorScheme.onSurfaceVariant,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                  Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ],
              ),
      ),
    );
  }
}

void showMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : null,
        duration: Duration(seconds: error ? 4 : 2),
      ),
    );
}

/// List padding that keeps cards a readable width on wide (desktop browser) screens.
EdgeInsets listPadding(BuildContext context, {double maxWidth = 760}) {
  final width = MediaQuery.sizeOf(context).width;
  final side = width > maxWidth + 32 ? (width - maxWidth) / 2 : 16.0;
  return EdgeInsets.fromLTRB(side, 16, side, 16);
}
