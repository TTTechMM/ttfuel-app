import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_my.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L10n
/// returned by `L10n.of(context)`.
///
/// Applications need to include `L10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L10n.localizationsDelegates,
///   supportedLocales: L10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L10n.supportedLocales
/// property.
abstract class L10n {
  L10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n)!;
  }

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('my'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'TT Fuel'**
  String get appTitle;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get tabTransactions;

  /// No description provided for @tabStations.
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get tabStations;

  /// No description provided for @tabMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get tabMore;

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get roleManager;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @emailOrPhone.
  ///
  /// In en, this message translates to:
  /// **'Email or phone'**
  String get emailOrPhone;

  /// No description provided for @emailOrPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'…@gmail.com or 09…'**
  String get emailOrPhoneHint;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'09…'**
  String get phoneHint;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Please sign in again.'**
  String get sessionEnded;

  /// No description provided for @wrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong email/phone or password.'**
  String get wrongCredentials;

  /// No description provided for @noConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get noConnection;

  /// No description provided for @tooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a minute and try again.'**
  String get tooManyAttempts;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get somethingWentWrong;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// The More item and screen for choosing the app language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @period.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get period;

  /// No description provided for @station.
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get station;

  /// No description provided for @allStations.
  ///
  /// In en, this message translates to:
  /// **'All stations'**
  String get allStations;

  /// No description provided for @buyAmount.
  ///
  /// In en, this message translates to:
  /// **'Buy amount'**
  String get buyAmount;

  /// No description provided for @sellAmount.
  ///
  /// In en, this message translates to:
  /// **'Sell amount'**
  String get sellAmount;

  /// No description provided for @expenseAmount.
  ///
  /// In en, this message translates to:
  /// **'Expense amount'**
  String get expenseAmount;

  /// No description provided for @litersBought.
  ///
  /// In en, this message translates to:
  /// **'Liters bought'**
  String get litersBought;

  /// No description provided for @litersSold.
  ///
  /// In en, this message translates to:
  /// **'Liters sold'**
  String get litersSold;

  /// No description provided for @fuelTankStock.
  ///
  /// In en, this message translates to:
  /// **'Fuel tank stock'**
  String get fuelTankStock;

  /// No description provided for @noFuelTanks.
  ///
  /// In en, this message translates to:
  /// **'No fuel tanks'**
  String get noFuelTanks;

  /// No description provided for @fuelTypeOctane92.
  ///
  /// In en, this message translates to:
  /// **'Octane 92'**
  String get fuelTypeOctane92;

  /// No description provided for @fuelTypeOctane95.
  ///
  /// In en, this message translates to:
  /// **'Octane 95'**
  String get fuelTypeOctane95;

  /// No description provided for @fuelTypeDiesel.
  ///
  /// In en, this message translates to:
  /// **'Diesel'**
  String get fuelTypeDiesel;

  /// No description provided for @fuelTypePremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get fuelTypePremium;

  /// The owner-only More item and screen for the company's details.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get company;

  /// No description provided for @companyName.
  ///
  /// In en, this message translates to:
  /// **'Company name'**
  String get companyName;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// Profile: the read-only list of stations a manager runs (Station Access).
  ///
  /// In en, this message translates to:
  /// **'Your stations'**
  String get yourStations;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get saved;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Your other devices have been signed out.'**
  String get passwordChanged;

  /// No description provided for @transactionTypeBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get transactionTypeBuy;

  /// No description provided for @transactionTypeSell.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get transactionTypeSell;

  /// No description provided for @transactionTypeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get transactionTypeExpense;

  /// The owner's expense station picker option for a Company-level Expense.
  ///
  /// In en, this message translates to:
  /// **'Company-level (no station)'**
  String get companyLevelNoStation;

  /// Shown in place of a station for a Company-level Expense.
  ///
  /// In en, this message translates to:
  /// **'Company-level'**
  String get companyLevel;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @noTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period'**
  String get noTransactions;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @fuelType.
  ///
  /// In en, this message translates to:
  /// **'Fuel type'**
  String get fuelType;

  /// No description provided for @allFuelTypes.
  ///
  /// In en, this message translates to:
  /// **'All fuel types'**
  String get allFuelTypes;

  /// No description provided for @transactionType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get transactionType;

  /// No description provided for @allTransactionTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get allTransactionTypes;

  /// No description provided for @deletedTransactions.
  ///
  /// In en, this message translates to:
  /// **'Deleted transactions'**
  String get deletedTransactions;

  /// No description provided for @deletedExclude.
  ///
  /// In en, this message translates to:
  /// **'Leave out'**
  String get deletedExclude;

  /// No description provided for @deletedInclude.
  ///
  /// In en, this message translates to:
  /// **'Include'**
  String get deletedInclude;

  /// No description provided for @deletedOnly.
  ///
  /// In en, this message translates to:
  /// **'Only'**
  String get deletedOnly;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @transaction.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get transaction;

  /// No description provided for @fuelTank.
  ///
  /// In en, this message translates to:
  /// **'Fuel tank'**
  String get fuelTank;

  /// No description provided for @fuelPump.
  ///
  /// In en, this message translates to:
  /// **'Fuel pump'**
  String get fuelPump;

  /// No description provided for @employee.
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get employee;

  /// The employee picker on a new sell, which may be left empty: the sell is then credited to no one.
  ///
  /// In en, this message translates to:
  /// **'Employee (optional)'**
  String get employeeOptional;

  /// Tooltip on the button that empties an optional picker.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @noActiveEmployeesAtStation.
  ///
  /// In en, this message translates to:
  /// **'No active employees at this station'**
  String get noActiveEmployeesAtStation;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @startedAt.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get startedAt;

  /// No description provided for @endedAt.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get endedAt;

  /// No description provided for @literPrice.
  ///
  /// In en, this message translates to:
  /// **'Liter price'**
  String get literPrice;

  /// No description provided for @transportChargePerLiter.
  ///
  /// In en, this message translates to:
  /// **'Transport charge per liter'**
  String get transportChargePerLiter;

  /// No description provided for @liters.
  ///
  /// In en, this message translates to:
  /// **'Liters'**
  String get liters;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @createdAt.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get createdAt;

  /// No description provided for @updatedAt.
  ///
  /// In en, this message translates to:
  /// **'Last changed'**
  String get updatedAt;

  /// No description provided for @deletedAt.
  ///
  /// In en, this message translates to:
  /// **'Deleted on'**
  String get deletedAt;

  /// No description provided for @editNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get editNote;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved.'**
  String get noteSaved;

  /// No description provided for @deleteTransaction.
  ///
  /// In en, this message translates to:
  /// **'Delete transaction'**
  String get deleteTransaction;

  /// No description provided for @deleteTransactionQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction?'**
  String get deleteTransactionQuestion;

  /// No description provided for @deleteBuyEffect.
  ///
  /// In en, this message translates to:
  /// **'This will take {liters} out of {tank}. This can\'t be undone.'**
  String deleteBuyEffect(String liters, String tank);

  /// No description provided for @deleteSellEffect.
  ///
  /// In en, this message translates to:
  /// **'This will return {liters} to {tank}. This can\'t be undone.'**
  String deleteSellEffect(String liters, String tank);

  /// No description provided for @deleteExpenseEffect.
  ///
  /// In en, this message translates to:
  /// **'This has no effect on stock. This can\'t be undone.'**
  String get deleteExpenseEffect;

  /// No description provided for @transactionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted.'**
  String get transactionDeleted;

  /// Where an employee with no station belongs, on Users rows and detail.
  ///
  /// In en, this message translates to:
  /// **'No station'**
  String get noStation;

  /// No description provided for @noStations.
  ///
  /// In en, this message translates to:
  /// **'No stations'**
  String get noStations;

  /// A manager's Station Access: the chips on the user form and the row on user detail.
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get stations;

  /// No description provided for @stationEquipment.
  ///
  /// In en, this message translates to:
  /// **'{tanks, plural, =1{1 fuel tank} other{{tanks} fuel tanks}} · {pumps, plural, =1{1 fuel pump} other{{pumps} fuel pumps}}'**
  String stationEquipment(int tanks, int pumps);

  /// No description provided for @fuelTanks.
  ///
  /// In en, this message translates to:
  /// **'Fuel tanks'**
  String get fuelTanks;

  /// No description provided for @fuelPumps.
  ///
  /// In en, this message translates to:
  /// **'Fuel pumps'**
  String get fuelPumps;

  /// No description provided for @noFuelPumps.
  ///
  /// In en, this message translates to:
  /// **'No fuel pumps'**
  String get noFuelPumps;

  /// Station detail's read-only list of the managers whose Station Access holds the station.
  ///
  /// In en, this message translates to:
  /// **'Managers'**
  String get managers;

  /// No description provided for @noManagers.
  ///
  /// In en, this message translates to:
  /// **'No managers'**
  String get noManagers;

  /// No description provided for @editStation.
  ///
  /// In en, this message translates to:
  /// **'Edit station'**
  String get editStation;

  /// No description provided for @addStation.
  ///
  /// In en, this message translates to:
  /// **'Add station'**
  String get addStation;

  /// No description provided for @stationAdded.
  ///
  /// In en, this message translates to:
  /// **'Station added.'**
  String get stationAdded;

  /// No description provided for @stationActions.
  ///
  /// In en, this message translates to:
  /// **'Station actions'**
  String get stationActions;

  /// No description provided for @deleteStation.
  ///
  /// In en, this message translates to:
  /// **'Delete station'**
  String get deleteStation;

  /// No description provided for @deleteStationConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}? This can\'t be undone. Its transactions stay.'**
  String deleteStationConfirm(String name);

  /// No description provided for @stationDeleted.
  ///
  /// In en, this message translates to:
  /// **'Station deleted.'**
  String get stationDeleted;

  /// No description provided for @cantDeleteStation.
  ///
  /// In en, this message translates to:
  /// **'Can\'t delete station'**
  String get cantDeleteStation;

  /// Deleting a station that was already deleted elsewhere (404).
  ///
  /// In en, this message translates to:
  /// **'This station no longer exists.'**
  String get stationNotFound;

  /// No description provided for @addFuelTank.
  ///
  /// In en, this message translates to:
  /// **'Add fuel tank'**
  String get addFuelTank;

  /// No description provided for @editFuelTank.
  ///
  /// In en, this message translates to:
  /// **'Edit fuel tank'**
  String get editFuelTank;

  /// No description provided for @deleteFuelTank.
  ///
  /// In en, this message translates to:
  /// **'Delete fuel tank'**
  String get deleteFuelTank;

  /// No description provided for @fuelTankActions.
  ///
  /// In en, this message translates to:
  /// **'Fuel tank actions'**
  String get fuelTankActions;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @capacityLiters.
  ///
  /// In en, this message translates to:
  /// **'Capacity (L)'**
  String get capacityLiters;

  /// A fuel tank's capacity is blank, not a number, or below 0.01 liters.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 0.01 L.'**
  String get capacityTooSmall;

  /// Under a disabled fuel type while the fuel tank still holds fuel.
  ///
  /// In en, this message translates to:
  /// **'Empty the tank to change its fuel type'**
  String get fuelTypeLocked;

  /// No description provided for @fuelTankAdded.
  ///
  /// In en, this message translates to:
  /// **'Fuel tank added.'**
  String get fuelTankAdded;

  /// No description provided for @fuelTankDeleted.
  ///
  /// In en, this message translates to:
  /// **'Fuel tank deleted.'**
  String get fuelTankDeleted;

  /// No description provided for @deleteFuelTankConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}? This can\'t be undone.'**
  String deleteFuelTankConfirm(String name);

  /// No description provided for @cantDeleteFuelTank.
  ///
  /// In en, this message translates to:
  /// **'Can\'t delete fuel tank'**
  String get cantDeleteFuelTank;

  /// Fuel Transfer: move all of a fuel tank's fuel into another tank of the same station and fuel type.
  ///
  /// In en, this message translates to:
  /// **'Transfer fuel'**
  String get transferFuel;

  /// A fuel tank's free space: capacity minus current amount.
  ///
  /// In en, this message translates to:
  /// **'{liters} free'**
  String freeSpaceOf(String liters);

  /// No description provided for @notEnoughSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough space'**
  String get notEnoughSpace;

  /// No description provided for @transferFuelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move all {liters} from {source} to {target}?'**
  String transferFuelConfirm(String liters, String source, String target);

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @fuelTransferred.
  ///
  /// In en, this message translates to:
  /// **'Fuel transferred.'**
  String get fuelTransferred;

  /// What a fuel tank's fuel cost to buy (glossary: Current Cost).
  ///
  /// In en, this message translates to:
  /// **'Current Cost: {amount}'**
  String currentCostOf(String amount);

  /// The More item and screen listing the people this role manages.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @roleEmployee.
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get roleEmployee;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get statusInactive;

  /// No description provided for @searchUsers.
  ///
  /// In en, this message translates to:
  /// **'Search by name, email or phone'**
  String get searchUsers;

  /// No description provided for @noUsers.
  ///
  /// In en, this message translates to:
  /// **'No users'**
  String get noUsers;

  /// No description provided for @addUser.
  ///
  /// In en, this message translates to:
  /// **'Add user'**
  String get addUser;

  /// No description provided for @userAdded.
  ///
  /// In en, this message translates to:
  /// **'User added.'**
  String get userAdded;

  /// No description provided for @editUser.
  ///
  /// In en, this message translates to:
  /// **'Edit user'**
  String get editUser;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @userNotFound.
  ///
  /// In en, this message translates to:
  /// **'This user no longer exists, or isn\'t yours to manage.'**
  String get userNotFound;

  /// No description provided for @passwordKeepHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to keep the current password'**
  String get passwordKeepHint;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmNewPassword;

  /// A new password has fewer than {min} characters.
  ///
  /// In en, this message translates to:
  /// **'Use at least {min} characters.'**
  String passwordTooShort(int min);

  /// No description provided for @passwordsDiffer.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get passwordsDiffer;

  /// No description provided for @makeInactive.
  ///
  /// In en, this message translates to:
  /// **'Make inactive'**
  String get makeInactive;

  /// No description provided for @makeActive.
  ///
  /// In en, this message translates to:
  /// **'Make active'**
  String get makeActive;

  /// No description provided for @madeInactive.
  ///
  /// In en, this message translates to:
  /// **'{name} is now inactive.'**
  String madeInactive(String name);

  /// No description provided for @madeActive.
  ///
  /// In en, this message translates to:
  /// **'{name} is now active.'**
  String madeActive(String name);

  /// No description provided for @deleteUser.
  ///
  /// In en, this message translates to:
  /// **'Delete user'**
  String get deleteUser;

  /// No description provided for @deleteUserConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}? They disappear from lists; their past transactions stay.'**
  String deleteUserConfirm(String name);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @userDeleted.
  ///
  /// In en, this message translates to:
  /// **'User deleted.'**
  String get userDeleted;

  /// The title, for an owner, of Home's card of Revenue, Cost of Fuel Sold, Gross Profit, Expenses and Net Profit, and of the breakdown screen it opens.
  ///
  /// In en, this message translates to:
  /// **'Profit and Loss'**
  String get profitAndLoss;

  /// The title, for a manager, of Home's card of Revenue and Station Expenses, and of the breakdown screen it opens. A manager sees no profit figure, so it has no profit wording.
  ///
  /// In en, this message translates to:
  /// **'Revenue & Expenses'**
  String get revenueAndExpenses;

  /// No description provided for @revenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get revenue;

  /// No description provided for @costOfFuelSold.
  ///
  /// In en, this message translates to:
  /// **'Cost of Fuel Sold'**
  String get costOfFuelSold;

  /// No description provided for @grossProfit.
  ///
  /// In en, this message translates to:
  /// **'Gross Profit'**
  String get grossProfit;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// A manager's expenses, which never include Company-level Expenses.
  ///
  /// In en, this message translates to:
  /// **'Station expenses'**
  String get stationExpenses;

  /// No description provided for @netProfit.
  ///
  /// In en, this message translates to:
  /// **'Net Profit'**
  String get netProfit;

  /// No description provided for @byStation.
  ///
  /// In en, this message translates to:
  /// **'By station'**
  String get byStation;

  /// No description provided for @byFuelType.
  ///
  /// In en, this message translates to:
  /// **'By fuel type'**
  String get byFuelType;

  /// The By fuel type row for sells whose fuel tank was deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted fuel tank'**
  String get deletedFuelTank;

  /// No description provided for @nothingInPeriod.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this period'**
  String get nothingInPeriod;

  /// The Transactions "+" button and the choice of type it opens.
  ///
  /// In en, this message translates to:
  /// **'Record a transaction'**
  String get recordTransaction;

  /// Title of the form recording a transaction of the given type.
  ///
  /// In en, this message translates to:
  /// **'New {type}'**
  String newTransaction(String type);

  /// No description provided for @transactedAt.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get transactedAt;

  /// No description provided for @totalLiter.
  ///
  /// In en, this message translates to:
  /// **'Total liters'**
  String get totalLiter;

  /// No description provided for @totalAmount.
  ///
  /// In en, this message translates to:
  /// **'Total amount'**
  String get totalAmount;

  /// No description provided for @chooseStationFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a station first'**
  String get chooseStationFirst;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get fieldRequired;

  /// No description provided for @fieldBelowMinimum.
  ///
  /// In en, this message translates to:
  /// **'Must be at least 0.01'**
  String get fieldBelowMinimum;

  /// No description provided for @fieldInFuture.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be in the future'**
  String get fieldInFuture;

  /// No description provided for @fieldBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be before the start'**
  String get fieldBeforeStart;

  /// No description provided for @transactionRecorded.
  ///
  /// In en, this message translates to:
  /// **'Transaction recorded.'**
  String get transactionRecorded;

  /// No description provided for @addFuelPump.
  ///
  /// In en, this message translates to:
  /// **'Add fuel pump'**
  String get addFuelPump;

  /// No description provided for @editFuelPump.
  ///
  /// In en, this message translates to:
  /// **'Edit fuel pump'**
  String get editFuelPump;

  /// No description provided for @deleteFuelPump.
  ///
  /// In en, this message translates to:
  /// **'Delete fuel pump'**
  String get deleteFuelPump;

  /// No description provided for @deleteFuelPumpQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteFuelPumpQuestion(String name);

  /// No description provided for @deleteFuelPumpExplained.
  ///
  /// In en, this message translates to:
  /// **'It will no longer appear when recording a sell. Transactions already recorded on it are kept.'**
  String get deleteFuelPumpExplained;

  /// No description provided for @fuelPumpDeleted.
  ///
  /// In en, this message translates to:
  /// **'Fuel pump deleted.'**
  String get fuelPumpDeleted;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @managersAskOwner.
  ///
  /// In en, this message translates to:
  /// **'Managers: ask your owner to set a new password.'**
  String get managersAskOwner;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @forgotPasswordExplained.
  ///
  /// In en, this message translates to:
  /// **'Enter the email you sign in with as an owner. We\'ll send you a link to set a new password.'**
  String get forgotPasswordExplained;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get sendResetLink;

  /// No description provided for @resetLinkSent.
  ///
  /// In en, this message translates to:
  /// **'If that email belongs to an owner, we\'ve sent a link. It works once, for {minutes} minutes.'**
  String resetLinkSent(int minutes);

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// No description provided for @createNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Create new password'**
  String get createNewPassword;

  /// No description provided for @createOwnPasswordExplained.
  ///
  /// In en, this message translates to:
  /// **'You signed in with a temporary password. Create your own to start using TT Fuel.'**
  String get createOwnPasswordExplained;

  /// No description provided for @saveNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get saveNewPassword;

  /// No description provided for @passwordResetDone.
  ///
  /// In en, this message translates to:
  /// **'Password reset. Sign in with your new password.'**
  String get passwordResetDone;

  /// No description provided for @resetLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'This link has expired or was already used. Ask for a new one.'**
  String get resetLinkInvalid;

  /// No description provided for @askForNewLink.
  ///
  /// In en, this message translates to:
  /// **'Ask for a new link'**
  String get askForNewLink;

  /// The Web App opened in a browser on an Android phone.
  ///
  /// In en, this message translates to:
  /// **'Use the TT Fuel Android app'**
  String get useAndroidAppTitle;

  /// No description provided for @useAndroidAppBody.
  ///
  /// In en, this message translates to:
  /// **'On an Android phone, TT Fuel runs as an app, not in the browser. Download it from this address:'**
  String get useAndroidAppBody;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} ({build})'**
  String appVersion(String version, int build);

  /// No description provided for @newVersionAvailable.
  ///
  /// In en, this message translates to:
  /// **'A new version is available.'**
  String get newVersionAvailable;

  /// No description provided for @updateApp.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateApp;

  /// No description provided for @updateLosesUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Update now? What you\'ve entered but not saved will be lost.'**
  String get updateLosesUnsaved;
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();

  @override
  Future<L10n> load(Locale locale) {
    return SynchronousFuture<L10n>(lookupL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'my'].contains(locale.languageCode);

  @override
  bool shouldReload(_L10nDelegate old) => false;
}

L10n lookupL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return L10nEn();
    case 'my':
      return L10nMy();
  }

  throw FlutterError(
    'L10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
