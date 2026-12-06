// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Mosque Finder';

  @override
  String get nearbyMosques => 'Nearby Mosques';

  @override
  String get prayerTimes => 'Prayer Times';

  @override
  String get qiblaDirection => 'Qibla Direction';

  @override
  String get favorites => 'Favorites';

  @override
  String get settings => 'Settings';

  @override
  String distanceKm(String distance) {
    return '$distance km away';
  }

  @override
  String get directions => 'Directions';

  @override
  String get callUs => 'Call';

  @override
  String get share => 'Share';

  @override
  String get searchMosques => 'Search mosques...';

  @override
  String get noMosquesFound => 'No mosques found';

  @override
  String get fajr => 'Fajr';

  @override
  String get dhuhr => 'Dhuhr';

  @override
  String get asr => 'Asr';

  @override
  String get maghrib => 'Maghrib';

  @override
  String get isha => 'Isha';

  @override
  String get nextPrayer => 'Next Prayer';

  @override
  String get loading => 'Loading...';

  @override
  String get retry => 'Retry';

  @override
  String get error => 'Error';

  @override
  String get noSavedMosques => 'No saved mosques yet';

  @override
  String get saveFavorites =>
      'Save your favorite mosques to find them easily later.';

  @override
  String get searchAnywhere => 'Search mosques in Egypt...';

  @override
  String get large => 'Large';

  @override
  String get small => 'Small';

  @override
  String get medium => 'Medium';

  @override
  String get nearby => 'Nearby';

  @override
  String get all => 'All';

  @override
  String get details => 'Details';

  @override
  String get osmMap => 'OSM Map';

  @override
  String get guestUser => 'Guest User';

  @override
  String get signIn => 'Sign In';

  @override
  String get signInToSync => 'Sign in to sync your favorites';

  @override
  String get editProfile => 'Edit Profile';

  @override
  String get updatePersonalInfo => 'Update your personal information';

  @override
  String get privacySettings => 'Privacy Settings';

  @override
  String get manageDataPermissions => 'Manage your data and permissions';

  @override
  String get locationServices => 'Location Services';

  @override
  String get allowLocationAccess =>
      'Allow access to your location for nearby mosques';

  @override
  String get prayerReminders => 'Prayer Time Reminders';

  @override
  String get notifyBeforePrayer => 'Get notified before each prayer';

  @override
  String get aboutApp => 'About Mosque Finder';

  @override
  String version(Object version) {
    return 'Version $version';
  }

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get howWeHandleData => 'How we handle your data';

  @override
  String get dataSources => 'Data Sources';

  @override
  String get osmAndAladhan => 'OpenStreetMap & AlAdhan API';

  @override
  String get calculationMethod => 'Calculation Method';

  @override
  String get defaultLocation => 'Default Location';

  @override
  String get mapProvider => 'Map Provider';

  @override
  String get autoRefreshInterval => 'Auto-refresh Interval';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get useDarkTheme => 'Use dark theme throughout the app';

  @override
  String get language => 'Language';

  @override
  String get noResults => 'No results found';

  @override
  String get adjustSearchFilters => 'Try adjusting your search or filters.';

  @override
  String get filterTitle => 'Filter Mosques';

  @override
  String get filterProximity => 'Proximity';

  @override
  String get filterNearby => 'Nearby';

  @override
  String get filterSize => 'Size';

  @override
  String get filterAll => 'All';

  @override
  String get clear => 'Clear';

  @override
  String get apply => 'Apply';
}
