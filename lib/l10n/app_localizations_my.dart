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
  String get company => 'ကုမ္ပဏီ';

  @override
  String get companyName => 'ကုမ္ပဏီအမည်';

  @override
  String get profile => 'ကိုယ်ရေးအချက်အလက်';

  @override
  String get name => 'အမည်';

  @override
  String get phone => 'ဖုန်းနံပါတ်';

  @override
  String get address => 'လိပ်စာ';

  @override
  String get save => 'သိမ်းရန်';

  @override
  String get saved => 'သိမ်းပြီးပါပြီ။';

  @override
  String get changePassword => 'စကားဝှက် ပြောင်းရန်';

  @override
  String get currentPassword => 'လက်ရှိ စကားဝှက်';

  @override
  String get newPassword => 'စကားဝှက် အသစ်';

  @override
  String get passwordChanged =>
      'စကားဝှက် ပြောင်းပြီးပါပြီ။ အခြားစက်များမှ အကောင့်ထွက်ပြီး ဖြစ်ပါသည်။';
}
