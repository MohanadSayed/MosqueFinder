import 'package:flutter/material.dart';
import 'package:mosquefinder_app/core/service_locator.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/views/map_screen.dart';
import 'package:mosquefinder_app/ui/screens/favorites/favorites_screen.dart';
import 'package:mosquefinder_app/ui/screens/prayer_times/prayer_times_screen.dart';
import 'package:mosquefinder_app/ui/screens/profile/profile_screen.dart';
import 'package:mosquefinder_app/ui/screens/search/search_screen.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Main 5-tab navigation shell preserving tab state via [IndexedStack].
class AppHome extends StatefulWidget {
  final MosqueViewModel? viewModel;

  const AppHome({super.key, this.viewModel});

  @override
  State<AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends State<AppHome> {
  int _selectedIndex = 0;
  late final List<Widget> _pages;
  late final MosqueViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = widget.viewModel ?? ServiceLocator.getViewModel();
    _pages = [
      MapScreen(viewModel: _vm),
      SearchScreen(viewModel: _vm),
      FavoritesScreen(viewModel: _vm),
      const PrayerTimesScreen(
        latitude: AppConstants.cairoLat,
        longitude: AppConstants.cairoLon,
        locationName: 'Cairo, Egypt',
      ),
      const ProfileScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        indicatorColor: AppConstants.primaryLight.withValues(alpha: 0.4),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.access_time_outlined),
            selectedIcon: Icon(Icons.access_time),
            label: 'Prayers',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
