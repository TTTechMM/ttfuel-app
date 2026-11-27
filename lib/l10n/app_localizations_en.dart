// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class L10nEn extends L10n {
  L10nEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'TT Fuel';

  @override
  String get tabHome => 'Home';

  @override
  String get tabTransactions => 'Transactions';

  @override
  String get tabStations => 'Stations';

  @override
  String get tabMore => 'More';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleManager => 'Manager';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get emailOrPhone => 'Email or phone';

  @override
  String get phoneHint => '09…';

  @override
  String get password => 'Password';

  @override
  String get sessionEnded => 'Your session has ended. Please sign in again.';

  @override
  String get wrongCredentials => 'Wrong email/phone or password.';

  @override
  String get noConnection =>
      'No connection. Check your internet and try again.';

  @override
  String get tooManyAttempts =>
      'Too many attempts. Please wait a minute and try again.';

  @override
  String get somethingWentWrong => 'Something went wrong. Please try again.';

  @override
  String get retry => 'Retry';

  @override
  String get language => 'Language';

  @override
  String get period => 'Period';

  @override
  String get station => 'Station';

  @override
  String get allStations => 'All stations';

  @override
  String get buyAmount => 'Buy amount';

  @override
  String get sellAmount => 'Sell amount';

  @override
  String get expenseAmount => 'Expense amount';

  @override
  String get litersBought => 'Liters bought';

  @override
  String get litersSold => 'Liters sold';

  @override
  String get fuelTankStock => 'Fuel tank stock';

  @override
  String get noFuelTanks => 'No fuel tanks';

  @override
  String get fuelTypeOctane92 => 'Octane 92';

  @override
  String get fuelTypeOctane95 => 'Octane 95';

  @override
  String get fuelTypeDiesel => 'Diesel';

  @override
  String get fuelTypePremium => 'Premium';

  @override
  String get company => 'Company';

  @override
  String get companyName => 'Company name';

  @override
  String get profile => 'Profile';

  @override
  String get name => 'Name';

  @override
  String get phone => 'Phone';

  @override
  String get address => 'Address';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved.';

  @override
  String get changePassword => 'Change password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get passwordChanged =>
      'Password changed. Your other devices have been signed out.';

  @override
  String get searchStations => 'Search stations';

  @override
  String get noStations => 'No stations';

  @override
  String stationEquipment(int tanks, int pumps) {
    String _temp0 = intl.Intl.pluralLogic(
      tanks,
      locale: localeName,
      other: '$tanks fuel tanks',
      one: '1 fuel tank',
    );
    String _temp1 = intl.Intl.pluralLogic(
      pumps,
      locale: localeName,
      other: '$pumps fuel pumps',
      one: '1 fuel pump',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get fuelTanks => 'Fuel tanks';

  @override
  String get fuelPumps => 'Fuel pumps';

  @override
  String get noFuelPumps => 'No fuel pumps';

  @override
  String get editStation => 'Edit station';

  @override
  String currentCostOf(String amount) {
    return 'Current Cost: $amount';
  }
}
