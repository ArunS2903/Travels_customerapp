import 'package:flutter/material.dart';

enum BottomNavTab { home, bookings, support, help }

class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({
    super.key,
    required this.onTapHome,
    required this.onTapBookings,
    required this.onTapSupport,
    required this.onTapHelp,
    this.activeTab = BottomNavTab.home,
  });

  final VoidCallback onTapHome;
  final VoidCallback onTapBookings;
  final VoidCallback onTapSupport;
  final VoidCallback onTapHelp;
  final BottomNavTab activeTab;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: NavigationBar(
        selectedIndex: activeTab.index,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) {
          final action = switch (BottomNavTab.values[index]) {
            BottomNavTab.home => onTapHome,
            BottomNavTab.bookings => onTapBookings,
            BottomNavTab.support => onTapSupport,
            BottomNavTab.help => onTapHelp,
          };
          action();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note_rounded),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.headset_mic_outlined),
            selectedIcon: Icon(Icons.headset_mic_rounded),
            label: 'Support',
          ),
          NavigationDestination(
            icon: Icon(Icons.help_outline_rounded),
            selectedIcon: Icon(Icons.help_rounded),
            label: 'Help',
          ),
        ],
      ),
    );
  }
}
