import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import 'category_screen.dart';
import 'favorites_screen.dart';
import 'form_item_screen.dart';
import 'home_screen.dart';
import 'map_screen.dart';
import 'owner_inbox_screen.dart';
import 'profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  void _goToCatalog() {
    setState(() {
      _currentIndex = 0;
    });
  }

  /// Pembungkus otomatis agar tombol back di AppBar tab lain mengarah ke tab Katalog
  Widget _wrapTabWithCatalogBack(Widget child, String keyName) {
    return Navigator(
      key: ValueKey(keyName),
      onGenerateRoute: (_) => MaterialPageRoute(
        builder: (_) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              _goToCatalog();
            }
          },
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = context.select<AppState, bool>((s) => s.isOwner);

    final List<Widget> screens = isOwner
        ? [
      const HomeScreen(key: ValueKey('owner-home')),
      FormItemScreen(
        key: const ValueKey('owner-form'),
        onNavigateToCatalog: _goToCatalog,
      ),
      _wrapTabWithCatalogBack(const OwnerInboxScreen(key: ValueKey('owner-inbox')), 'nav-stack-inbox'),
      _wrapTabWithCatalogBack(const MapScreen(key: ValueKey('owner-map')), 'nav-stack-map'),
      _wrapTabWithCatalogBack(const CategoryScreen(key: ValueKey('owner-category')), 'nav-stack-category'),
      _wrapTabWithCatalogBack(
        ProfileScreen(
          key: const ValueKey('owner-profil'),
          onNavigateToCatalog: _goToCatalog,
        ),
        'nav-stack-profil',
      ),
    ]
        : [
      const HomeScreen(key: ValueKey('seeker-home')),
      _wrapTabWithCatalogBack(const MapScreen(key: ValueKey('seeker-map')), 'nav-stack-seeker-map'),
      _wrapTabWithCatalogBack(const FavoritesScreen(key: ValueKey('seeker-favorites')), 'nav-stack-seeker-fav'),
      _wrapTabWithCatalogBack(
        ProfileScreen(
          key: const ValueKey('seeker-profil'),
          onNavigateToCatalog: _goToCatalog,
        ),
        'nav-stack-seeker-profil',
      ),
    ];

    final List<NavigationDestination> destinations = isOwner
        ? const [
      NavigationDestination(
        key: ValueKey('nav-owner-katalog'),
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard_rounded),
        label: 'Katalog',
      ),
      NavigationDestination(
        key: ValueKey('nav-owner-tambah'),
        icon: Icon(Icons.add_circle_outline_rounded),
        selectedIcon: Icon(Icons.add_circle_rounded),
        label: 'Tambah',
      ),
      NavigationDestination(
        key: ValueKey('nav-owner-inbox'),
        icon: Icon(Icons.chat_bubble_outline_rounded),
        selectedIcon: Icon(Icons.chat_bubble_rounded),
        label: 'Pesan',
      ),
      NavigationDestination(
        key: ValueKey('nav-owner-peta'),
        icon: Icon(Icons.map_outlined),
        selectedIcon: Icon(Icons.map_rounded),
        label: 'Peta',
      ),
      NavigationDestination(
        key: ValueKey('nav-owner-kategori'),
        icon: Icon(Icons.category_outlined),
        selectedIcon: Icon(Icons.category_rounded),
        label: 'Kategori',
      ),
      NavigationDestination(
        key: ValueKey('nav-owner-profil'),
        icon: Icon(Icons.person_outline_rounded),
        selectedIcon: Icon(Icons.person_rounded),
        label: 'Profil',
      ),
    ]
        : const [
      NavigationDestination(
        key: ValueKey('nav-seeker-home'),
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'Beranda',
      ),
      NavigationDestination(
        key: ValueKey('nav-seeker-peta'),
        icon: Icon(Icons.map_outlined),
        selectedIcon: Icon(Icons.map_rounded),
        label: 'Peta Kos',
      ),
      NavigationDestination(
        key: ValueKey('nav-seeker-favorit'),
        icon: Icon(Icons.bookmark_outline_rounded),
        selectedIcon: Icon(Icons.bookmark_rounded),
        label: 'Tersimpan',
      ),
      NavigationDestination(
        key: ValueKey('nav-seeker-profil'),
        icon: Icon(Icons.person_outline_rounded),
        selectedIcon: Icon(Icons.person_rounded),
        label: 'Profil',
      ),
    ];

    final safeIndex = _currentIndex < screens.length ? _currentIndex : 0;

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _goToCatalog();
      },
      child: Scaffold(
        body: IndexedStack(
          key: ValueKey('main-navigation-stack-$isOwner'),
          index: safeIndex,
          children: screens,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: safeIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: destinations,
        ),
      ),
    );
  }
}