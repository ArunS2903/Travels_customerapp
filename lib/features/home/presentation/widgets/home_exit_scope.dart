import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Owns the root back action and shares it with the visible exit control.
class HomeExitScope extends StatefulWidget {
  const HomeExitScope({super.key, required this.builder});

  final Widget Function(BuildContext context, VoidCallback requestExit) builder;

  @override
  State<HomeExitScope> createState() => _HomeExitScopeState();
}

class _HomeExitScopeState extends State<HomeExitScope> {
  bool _isConfirming = false;

  Future<void> _confirmExit() async {
    if (_isConfirming || ModalRoute.isCurrentOf(context) == false) return;

    _isConfirming = true;
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.exit_to_app_rounded),
          title: const Text('Are you sure you want to exit the app?'),
          content: isIOS
              ? const Text(
                  'Swipe up from the bottom or press the Home button to leave the app.',
                )
              : null,
          actions: [
            OutlinedButton(
              autofocus: true,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('No'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Yes'),
            ),
          ],
        ),
      );

      if (confirmed == true &&
          mounted &&
          ModalRoute.isCurrentOf(context) == true &&
          !isIOS) {
        await SystemNavigator.pop();
      }
    } finally {
      _isConfirming = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPreviousRoute = ModalRoute.canPopOf(context) ?? false;
    return PopScope<Object?>(
      canPop: hasPreviousRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !hasPreviousRoute) _confirmExit();
      },
      child: widget.builder(context, _confirmExit),
    );
  }
}
