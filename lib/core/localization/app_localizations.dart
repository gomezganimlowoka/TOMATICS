import 'package:flutter/widgets.dart';

/// Small built-in translation layer for the app's two supported languages.
/// Keeping this local makes the app fully usable offline.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static AppLocalizations of(BuildContext context) =>
      AppLocalizations(localeOf(context));

  static Locale localeOf(BuildContext context) =>
      Locale(AppLanguageScope.maybeOf(context) ??
          Localizations.localeOf(context).languageCode);

  bool get isChichewa => locale.languageCode == 'ny';

  String t(String key) =>
      _localizedValues[locale.languageCode]?[key] ??
      _localizedValues['en']![key] ??
      key;

  static const Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'language': 'Language',
      'english': 'English',
      'chichewa': 'Chichewa',
      'choose_language': 'Choose your language',
      'skip': 'Skip',
      'next': 'Next',
      'get_started': 'Get Started',
      'snap_title': 'Snap a photo of any leaf',
      'snap_description':
          'Use your camera or pick an existing photo of a tomato plant leaf to get started.',
      'ai_title': 'On-device AI detection',
      'ai_description':
          'A lightweight model analyzes the leaf right on your phone — fast, private, and offline.',
      'track_title': 'Track & manage over time',
      'track_description':
          'Save diagnoses locally with plant tags and field notes to monitor recovery across seasons.',
      'home': 'Home',
      'scan': 'Scan',
      'history': 'History',
      'guide': 'Guide',
      'weather': 'Weather',
      'settings': 'Settings',
      'field_summary': 'Field Summary',
      'view_history': 'View history',
      'total_scans': 'Total Scans',
      'healthy': 'Healthy',
      'active_issues': 'Active Issues',
      'recent_scans': 'Recent Scans',
      'capture_tips': 'Capture tips for best accuracy',
      'start_detection': 'Start Detection',
      'appearance': 'Appearance',
      'preferences': 'Preferences & Local Storage',
      'replay_intro': 'Replay introduction',
      'settings_about': 'Settings & About',
      'account': 'Account',
      'sign_out': 'Sign Out',
      'sign_in': 'Sign In',
      'cancel': 'Cancel',
      'theme': 'Theme',
      'system': 'System',
      'light': 'Light',
      'dark': 'Dark',
      'switch_to_dark': 'Switch to dark mode',
      'switch_to_light': 'Switch to light mode',
    },
    'ny': {
      'language': 'Chiyankhulo',
      'english': 'Chingelezi',
      'chichewa': 'Chichewa',
      'choose_language': 'Sankhani chiyankhulo chanu',
      'skip': 'Dumpha',
      'next': 'Pita patsogolo',
      'get_started': 'Yambani',
      'snap_title': 'Jambulani chithunzi cha tsamba',
      'snap_description':
          'Gwiritsani ntchito kamera kapena sankhani chithunzi cha tsamba la tomato kuti muyambe.',
      'ai_title': 'Kuyezetsa kwa AI pa foni',
      'ai_description':
          'Modeli yopepuka imayang\'ana tsamba pa foni yanu — mwachangu, mwachinsinsi komanso popanda intaneti.',
      'track_title': 'Tsatani ndi kusamalira nthawi',
      'track_description':
          'Sungani matenda ndi ma tag a zomera ndi zolemba kuti muwone kutchira kwa nthawi.',
      'home': 'Panyumba',
      'scan': 'Jambulani',
      'history': 'Mbiri',
      'guide': 'Kalozera',
      'weather': 'Nyengo',
      'settings': 'Makonda',
      'field_summary': 'Chidule cha Munda',
      'view_history': 'Onani mbiri',
      'total_scans': 'Njambulizo zonse',
      'healthy': 'Thanzi',
      'active_issues': 'Mavuto',
      'recent_scans': 'Njambulizo zaposachedwa',
      'capture_tips': 'Malangizo ojambulira bwino',
      'start_detection': 'Yambani Kuyang\'ana',
      'appearance': 'Maonekedwe',
      'preferences': 'Makonda ndi Kusungidwa',
      'replay_intro': 'Yambiraninso mawu oyamba',
      'settings_about': 'Makonda & Za App',
      'account': 'Akaunti',
      'sign_out': 'Tulukani',
      'sign_in': 'Lowani',
      'cancel': 'Letsani',
      'theme': 'Mutu',
      'system': 'Sistemu',
      'light': 'Wowala',
      'dark': 'Wamdima',
      'switch_to_dark': 'Sinthani kupita ku mdima',
      'switch_to_light': 'Sinthani kupita ku kuwala',
    },
  };
}

/// Exposes the app-selected language without changing Flutter's framework
/// locale, since Chichewa is not supported by the built-in Material delegates.
class AppLanguageScope extends InheritedWidget {
  const AppLanguageScope({
    required this.languageCode,
    required super.child,
    super.key,
  });

  final String languageCode;

  static String? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppLanguageScope>()
      ?.languageCode;

  @override
  bool updateShouldNotify(AppLanguageScope oldWidget) =>
      languageCode != oldWidget.languageCode;
}
