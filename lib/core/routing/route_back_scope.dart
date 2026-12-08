import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Keeps a direct link inside the app while preserving normal route history.
class RouteBackScope extends StatelessWidget {
  const RouteBackScope({super.key, required this.child, this.fallback});

  final Widget child;
  final String? fallback;

  @override
  Widget build(BuildContext context) {
    final hasPreviousRoute = ModalRoute.canPopOf(context) ?? false;
    return PopScope<Object?>(
      canPop: hasPreviousRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !hasPreviousRoute && fallback != null) {
          context.go(fallback!);
        }
      },
      child: child,
    );
  }
}
