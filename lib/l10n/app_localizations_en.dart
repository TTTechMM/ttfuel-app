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
  String get emailOrPhoneHint => '…@gmail.com or 09…';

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
  String get yourStations => 'Your stations';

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
  String get transactionTypeBuy => 'Buy';

  @override
  String get transactionTypeSell => 'Sell';

  @override
  String get transactionTypeExpense => 'Expense';

  @override
  String get companyLevelNoStation => 'Company-level (no station)';

  @override
  String get companyLevel => 'Company-level';

  @override
  String get deleted => 'Deleted';

  @override
  String get noTransactions => 'No transactions in this period';

  @override
  String get filter => 'Filter';

  @override
  String get fuelType => 'Fuel type';

  @override
  String get allFuelTypes => 'All fuel types';

  @override
  String get transactionType => 'Type';

  @override
  String get allTransactionTypes => 'All types';

  @override
  String get deletedTransactions => 'Deleted transactions';

  @override
  String get deletedExclude => 'Leave out';

  @override
  String get deletedInclude => 'Include';

  @override
  String get deletedOnly => 'Only';

  @override
  String get apply => 'Apply';

  @override
  String get transaction => 'Transaction';

  @override
  String get fuelTank => 'Fuel tank';

  @override
  String get fuelPump => 'Fuel pump';

  @override
  String get employee => 'Employee';

  @override
  String get employeeOptional => 'Employee (optional)';

  @override
  String get clear => 'Clear';

  @override
  String get noActiveEmployeesAtStation =>
      'No active employees at this station';

  @override
  String get date => 'Date';

  @override
  String get startedAt => 'Started';

  @override
  String get endedAt => 'Ended';

  @override
  String get literPrice => 'Liter price';

  @override
  String get transportChargePerLiter => 'Transport charge per liter';

  @override
  String get liters => 'Liters';

  @override
  String get amount => 'Amount';

  @override
  String get note => 'Note';

  @override
  String get createdAt => 'Recorded';

  @override
  String get updatedAt => 'Last changed';

  @override
  String get deletedAt => 'Deleted on';

  @override
  String get editNote => 'Edit note';

  @override
  String get noteSaved => 'Note saved.';

  @override
  String get deleteTransaction => 'Delete transaction';

  @override
  String get deleteTransactionQuestion => 'Delete this transaction?';

  @override
  String deleteBuyEffect(String liters, String tank) {
    return 'This will take $liters out of $tank. This can\'t be undone.';
  }

  @override
  String deleteSellEffect(String liters, String tank) {
    return 'This will return $liters to $tank. This can\'t be undone.';
  }

  @override
  String get deleteExpenseEffect =>
      'This has no effect on stock. This can\'t be undone.';

  @override
  String get transactionDeleted => 'Transaction deleted.';

  @override
  String get noStation => 'No station';

  @override
  String get noStations => 'No stations';

  @override
  String get stations => 'Stations';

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
  String get managers => 'Managers';

  @override
  String get noManagers => 'No managers';

  @override
  String get editStation => 'Edit station';

  @override
  String get addStation => 'Add station';

  @override
  String get stationAdded => 'Station added.';

  @override
  String get stationActions => 'Station actions';

  @override
  String get deleteStation => 'Delete station';

  @override
  String deleteStationConfirm(String name) {
    return 'Delete $name? This can\'t be undone. Its transactions stay.';
  }

  @override
  String get stationDeleted => 'Station deleted.';

  @override
  String get cantDeleteStation => 'Can\'t delete station';

  @override
  String get stationNotFound => 'This station no longer exists.';

  @override
  String get addFuelTank => 'Add fuel tank';

  @override
  String get editFuelTank => 'Edit fuel tank';

  @override
  String get deleteFuelTank => 'Delete fuel tank';

  @override
  String get fuelTankActions => 'Fuel tank actions';

  @override
  String get ok => 'OK';

  @override
  String get capacityLiters => 'Capacity (L)';

  @override
  String get capacityTooSmall => 'Enter at least 0.01 L.';

  @override
  String get fuelTypeLocked => 'Empty the tank to change its fuel type';

  @override
  String get fuelTankAdded => 'Fuel tank added.';

  @override
  String get fuelTankDeleted => 'Fuel tank deleted.';

  @override
  String deleteFuelTankConfirm(String name) {
    return 'Delete $name? This can\'t be undone.';
  }

  @override
  String get cantDeleteFuelTank => 'Can\'t delete fuel tank';

  @override
  String get transferFuel => 'Transfer fuel';

  @override
  String freeSpaceOf(String liters) {
    return '$liters free';
  }

  @override
  String get notEnoughSpace => 'Not enough space';

  @override
  String transferFuelConfirm(String liters, String source, String target) {
    return 'Move all $liters from $source to $target?';
  }

  @override
  String get transfer => 'Transfer';

  @override
  String get fuelTransferred => 'Fuel transferred.';

  @override
  String currentCostOf(String amount) {
    return 'Current Cost: $amount';
  }

  @override
  String get users => 'Users';

  @override
  String get roleEmployee => 'Employee';

  @override
  String get role => 'Role';

  @override
  String get email => 'Email';

  @override
  String get statusActive => 'Active';

  @override
  String get statusInactive => 'Inactive';

  @override
  String get searchUsers => 'Search by name, email or phone';

  @override
  String get noUsers => 'No users';

  @override
  String get addUser => 'Add user';

  @override
  String get userAdded => 'User added.';

  @override
  String get editUser => 'Edit user';

  @override
  String get edit => 'Edit';

  @override
  String get status => 'Status';

  @override
  String get userNotFound =>
      'This user no longer exists, or isn\'t yours to manage.';

  @override
  String get passwordKeepHint => 'Leave blank to keep the current password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get confirmNewPassword => 'Confirm new password';

  @override
  String passwordTooShort(int min) {
    return 'Use at least $min characters.';
  }

  @override
  String get passwordsDiffer => 'The passwords do not match.';

  @override
  String get makeInactive => 'Make inactive';

  @override
  String get makeActive => 'Make active';

  @override
  String madeInactive(String name) {
    return '$name is now inactive.';
  }

  @override
  String madeActive(String name) {
    return '$name is now active.';
  }

  @override
  String get deleteUser => 'Delete user';

  @override
  String deleteUserConfirm(String name) {
    return 'Delete $name? They disappear from lists; their past transactions stay.';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get userDeleted => 'User deleted.';

  @override
  String get profitAndLoss => 'Profit and Loss';

  @override
  String get revenueAndExpenses => 'Revenue & Expenses';

  @override
  String get revenue => 'Revenue';

  @override
  String get costOfFuelSold => 'Cost of Fuel Sold';

  @override
  String get grossProfit => 'Gross Profit';

  @override
  String get expenses => 'Expenses';

  @override
  String get stationExpenses => 'Station expenses';

  @override
  String get netProfit => 'Net Profit';

  @override
  String get byStation => 'By station';

  @override
  String get byFuelType => 'By fuel type';

  @override
  String get deletedFuelTank => 'Deleted fuel tank';

  @override
  String get nothingInPeriod => 'Nothing in this period';

  @override
  String get recordTransaction => 'Record a transaction';

  @override
  String newTransaction(String type) {
    return 'New $type';
  }

  @override
  String get transactedAt => 'Date and time';

  @override
  String get totalLiter => 'Total liters';

  @override
  String get totalAmount => 'Total amount';

  @override
  String get chooseStationFirst => 'Choose a station first';

  @override
  String get fieldRequired => 'Required';

  @override
  String get fieldBelowMinimum => 'Must be at least 0.01';

  @override
  String get fieldInFuture => 'Can\'t be in the future';

  @override
  String get fieldBeforeStart => 'Can\'t be before the start';

  @override
  String get transactionRecorded => 'Transaction recorded.';

  @override
  String get addFuelPump => 'Add fuel pump';

  @override
  String get editFuelPump => 'Edit fuel pump';

  @override
  String get deleteFuelPump => 'Delete fuel pump';

  @override
  String deleteFuelPumpQuestion(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteFuelPumpExplained =>
      'It will no longer appear when recording a sell. Transactions already recorded on it are kept.';

  @override
  String get fuelPumpDeleted => 'Fuel pump deleted.';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get managersAskOwner =>
      'Managers: ask your owner to set a new password.';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get forgotPasswordExplained =>
      'Enter the email you sign in with as an owner. We\'ll send you a link to set a new password.';

  @override
  String get sendResetLink => 'Send link';

  @override
  String resetLinkSent(int minutes) {
    return 'If that email belongs to an owner, we\'ve sent a link. It works once, for $minutes minutes.';
  }

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get createNewPassword => 'Create new password';

  @override
  String get createOwnPasswordExplained =>
      'You signed in with a temporary password. Create your own to start using TT Fuel.';

  @override
  String get saveNewPassword => 'Save new password';

  @override
  String get passwordResetDone =>
      'Password reset. Sign in with your new password.';

  @override
  String get resetLinkInvalid =>
      'This link has expired or was already used. Ask for a new one.';

  @override
  String get askForNewLink => 'Ask for a new link';

  @override
  String get useAndroidAppTitle => 'Use the TT Fuel Android app';

  @override
  String get useAndroidAppBody =>
      'On an Android phone, TT Fuel runs as an app, not in the browser. Download it from this address:';

  @override
  String appVersion(String version, int build) {
    return 'Version $version ($build)';
  }

  @override
  String get newVersionAvailable => 'A new version is available.';

  @override
  String get updateApp => 'Update';

  @override
  String get updateLosesUnsaved =>
      'Update now? What you\'ve entered but not saved will be lost.';
}
