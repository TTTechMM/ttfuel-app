// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Burmese (`my`).
class L10nMy extends L10n {
  L10nMy([String locale = 'my']) : super(locale);

  @override
  String get appTitle => 'TT Fuel';

  @override
  String get tabHome => 'ပင်မ';

  @override
  String get tabTransactions => 'ငွေလွှဲမှုများ';

  @override
  String get tabStations => 'ဆီဆိုင်များ';

  @override
  String get tabMore => 'နောက်ထပ်';

  @override
  String get roleOwner => 'ပိုင်ရှင်';

  @override
  String get roleManager => 'မန်နေဂျာ';

  @override
  String get signIn => 'အကောင့်ဝင်ရန်';

  @override
  String get signOut => 'အကောင့်မှ ထွက်ရန်';

  @override
  String get emailOrPhone => 'အီးမေးလ် သို့မဟုတ် ဖုန်းနံပါတ်';

  @override
  String get phoneHint => '09…';

  @override
  String get password => 'စကားဝှက်';

  @override
  String get sessionEnded =>
      'အကောင့်ဝင်ထားမှု သက်တမ်းကုန်သွားပါပြီ။ ကျေးဇူးပြု၍ ပြန်လည် ဝင်ရောက်ပါ။';

  @override
  String get wrongCredentials =>
      'အီးမေးလ်/ဖုန်းနံပါတ် သို့မဟုတ် စကားဝှက် မှားယွင်းနေပါသည်။';

  @override
  String get noConnection =>
      'အင်တာနက် ချိတ်ဆက်မှု မရှိပါ။ ချိတ်ဆက်မှုကို စစ်ဆေးပြီး ထပ်ကြိုးစားပါ။';

  @override
  String get tooManyAttempts =>
      'အကြိမ်ရေ များလွန်းနေပါသည်။ ကျေးဇူးပြု၍ တစ်မိနစ်ခန့် စောင့်ပြီး ထပ်ကြိုးစားပါ။';

  @override
  String get somethingWentWrong => 'တစ်ခုခု မှားယွင်းသွားပါသည်။ ထပ်ကြိုးစားပါ။';

  @override
  String get retry => 'ထပ်ကြိုးစားရန်';

  @override
  String get language => 'ဘာသာစကား';

  @override
  String get period => 'ကာလ';

  @override
  String get station => 'ဆီဆိုင်';

  @override
  String get allStations => 'ဆီဆိုင်အားလုံး';

  @override
  String get buyAmount => 'ဝယ်ယူငွေ';

  @override
  String get sellAmount => 'ရောင်းရငွေ';

  @override
  String get expenseAmount => 'အသုံးစရိတ်';

  @override
  String get litersBought => 'ဝယ်ယူသည့် လီတာ';

  @override
  String get litersSold => 'ရောင်းချသည့် လီတာ';

  @override
  String get fuelTankStock => 'ဆီတိုင်ကီ လက်ကျန်';

  @override
  String get noFuelTanks => 'ဆီတိုင်ကီ မရှိပါ';

  @override
  String get fuelTypeOctane92 => 'အောက်တိန်း 92';

  @override
  String get fuelTypeOctane95 => 'အောက်တိန်း 95';

  @override
  String get fuelTypeDiesel => 'ဒီဇယ်';

  @override
  String get fuelTypePremium => 'ပရီမီယံ';
}
