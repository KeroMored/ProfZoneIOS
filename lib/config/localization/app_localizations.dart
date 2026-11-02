import 'package:flutter/widgets.dart';

import 'ar.dart';
import 'en.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('ar'),
    Locale('en'),
  ];

  Map<String, String> get _localizedStrings {
    switch (locale.languageCode) {
      case 'ar':
        return ArTranslations.translations;
      case 'en':
        return EnTranslations.translations;
      default:
        return EnTranslations.translations;
    }
  }

  String translate(String key) {
    return _localizedStrings[key] ?? key;
  }

  String get appName => translate('app_name');
  String get login => translate('login');
  String get register => translate('register');
  String get email => translate('email');
  String get password => translate('password');
  String get forgotPassword => translate('forgot_password');
  String get confirmPassword => translate('confirm_password');
  String get fullName => translate('full_name');
  String get phoneNumber => translate('phone_number');
  String get userType => translate('user_type');
  String get teacher => translate('teacher');
  String get student => translate('student');
  String get admin => translate('admin');
  String get logout => translate('logout');
  String get home => translate('home');
  String get profile => translate('profile');
  String get settings => translate('settings');
  String get students => translate('students');
  String get groups => translate('groups');
  String get attendance => translate('attendance');
  String get homework => translate('homework');
  String get payments => translate('payments');
  String get notifications => translate('notifications');
  String get reports => translate('reports');
  String get analytics => translate('analytics');
  String get subscription => translate('subscription');
  String get advertisements => translate('advertisements');
  String get save => translate('save');
  String get cancel => translate('cancel');
  String get delete => translate('delete');
  String get edit => translate('edit');
  String get add => translate('add');
  String get search => translate('search');
  String get filter => translate('filter');
  String get sort => translate('sort');
  String get loading => translate('loading');
  String get error => translate('error');
  String get success => translate('success');
  String get noData => translate('no_data');
  String get retry => translate('retry');
  String get confirm => translate('confirm');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['ar', 'en'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
