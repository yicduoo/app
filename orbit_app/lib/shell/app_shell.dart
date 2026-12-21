import 'package:material_ui/material_ui.dart';

import '../shared/placeholder_page.dart';

/// Das Geruest der App: unten die Navigationsleiste, darueber der aktive Bereich.
/// Spaeter ersetzen wir jede PlaceholderPage durch den echten Bildschirm
/// aus dem jeweiligen Ordner unter lib/features/.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  // Welcher Tab gerade aktiv ist (0 = Discover, 1 = Create, ...)
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    PlaceholderPage(
      title: 'Discover',
      icon: Icons.explore,
      hint: 'Hier kommt der Feed mit Beitraegen und Empfehlungen hin.',
    ),
    PlaceholderPage(
      title: 'Create',
      icon: Icons.add_circle,
      hint: 'Hier erstellst du Beitraege.',
    ),
    PlaceholderPage(
      title: 'Ranking',
      icon: Icons.leaderboard,
      hint: 'Hier siehst du die Ranglisten.',
    ),
    PlaceholderPage(
      title: 'NOVA',
      icon: Icons.auto_awesome,
      hint: 'Hier wohnt der KI-Assistent.',
    ),
    PlaceholderPage(
      title: 'My Identity',
      icon: Icons.person,
      hint: 'Hier siehst du Avatar, Level und Freischaltungen.',
    ),
  ];

  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      icon: Icon(Icons.explore_outlined),
      selectedIcon: Icon(Icons.explore),
      label: 'Discover',
    ),
    NavigationDestination(
      icon: Icon(Icons.add_circle_outline),
      selectedIcon: Icon(Icons.add_circle),
      label: 'Create',
    ),
    NavigationDestination(
      icon: Icon(Icons.leaderboard_outlined),
      selectedIcon: Icon(Icons.leaderboard),
      label: 'Ranking',
    ),
    NavigationDestination(
      icon: Icon(Icons.auto_awesome_outlined),
      selectedIcon: Icon(Icons.auto_awesome),
      label: 'NOVA',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: 'Identity',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack haelt alle Tabs im Speicher, damit z.B. die
      // Scroll-Position beim Wechseln nicht verloren geht.
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: _pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        destinations: _destinations,
        onDestinationSelected: (index) {
          // setState sagt Flutter: "Der Zustand hat sich geaendert, zeichne neu."
          setState(() => _selectedIndex = index);
        },
      ),
    );
  }
}
