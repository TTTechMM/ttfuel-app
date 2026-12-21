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
  String get emailOrPhoneHint => '…@gmail.com သို့မဟုတ် 09…';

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
  String get buyAmount => 'ဆီဝယ်ယူငွေ';

  @override
  String get sellAmount => 'ဆီရောင်းရငွေ';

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

  @override
  String get company => 'ကုမ္ပဏီ';

  @override
  String get companyName => 'ကုမ္ပဏီအမည်';

  @override
  String get profile => 'ကိုယ်ရေးအချက်အလက်';

  @override
  String get yourStations => 'သင့်ဆီဆိုင်များ';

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

  @override
  String get transactionTypeBuy => 'ဆီဝယ်';

  @override
  String get transactionTypeSell => 'ဆီရောင်း';

  @override
  String get transactionTypeExpense => 'အသုံးစရိတ်';

  @override
  String get companyLevelNoStation => 'ကုမ္ပဏီ (ဆီဆိုင် မရှိ)';

  @override
  String get companyLevel => 'ကုမ္ပဏီ';

  @override
  String get deleted => 'ဖျက်ထားသည်';

  @override
  String get noTransactions => 'ဤကာလတွင် အရောင်းအဝယ် မရှိပါ';

  @override
  String get filter => 'စစ်ထုတ်ရန်';

  @override
  String get fuelType => 'ဆီအမျိုးအစား';

  @override
  String get allFuelTypes => 'ဆီအမျိုးအစားအားလုံး';

  @override
  String get transactionType => 'အမျိုးအစား';

  @override
  String get allTransactionTypes => 'အမျိုးအစားအားလုံး';

  @override
  String get deletedTransactions => 'ဖျက်ထားသော အရောင်းအဝယ်များ';

  @override
  String get deletedExclude => 'မပါ';

  @override
  String get deletedInclude => 'ပါ';

  @override
  String get deletedOnly => 'သာ';

  @override
  String get apply => 'အသုံးပြုရန်';

  @override
  String get transaction => 'အရောင်းအဝယ်';

  @override
  String get fuelTank => 'ဆီတိုင်ကီ';

  @override
  String get fuelPump => 'ဆီပန့်';

  @override
  String get employee => 'ဝန်ထမ်း';

  @override
  String get employeeOptional => 'ဝန်ထမ်း (မထည့်လည်း ရပါသည်)';

  @override
  String get clear => 'ရှင်းလင်းရန်';

  @override
  String get noActiveEmployeesAtStation =>
      'ဤဆီဆိုင်တွင် အလုပ်ဆင်းနေသော ဝန်ထမ်း မရှိပါ';

  @override
  String get date => 'ရက်စွဲ';

  @override
  String get startedAt => 'စတင်ချိန်';

  @override
  String get endedAt => 'ပြီးဆုံးချိန်';

  @override
  String get literPrice => 'တစ်လီတာဈေး';

  @override
  String get transportChargePerLiter => 'တစ်လီတာ သယ်ယူစရိတ်';

  @override
  String get liters => 'လီတာ';

  @override
  String get amount => 'ငွေပမာဏ';

  @override
  String get note => 'မှတ်ချက်';

  @override
  String get createdAt => 'မှတ်တမ်းတင်ချိန်';

  @override
  String get updatedAt => 'နောက်ဆုံးပြင်ဆင်ချိန်';

  @override
  String get deletedAt => 'ဖျက်ချိန်';

  @override
  String get editNote => 'မှတ်ချက် ပြင်ရန်';

  @override
  String get noteSaved => 'မှတ်ချက် သိမ်းပြီးပါပြီ။';

  @override
  String get deleteTransaction => 'အရောင်းအဝယ် ဖျက်ရန်';

  @override
  String get deleteTransactionQuestion => 'ဤအရောင်းအဝယ်ကို ဖျက်မလား။';

  @override
  String deleteBuyEffect(String liters, String tank) {
    return '$tank မှ $liters ထွက်သွားပါမည်။ ပြန်ပြင်၍ မရပါ။';
  }

  @override
  String deleteSellEffect(String liters, String tank) {
    return '$liters ကို $tank သို့ ပြန်ထည့်ပါမည်။ ပြန်ပြင်၍ မရပါ။';
  }

  @override
  String get deleteExpenseEffect => 'ဆီလက်ကျန်ကို မထိခိုက်ပါ။ ပြန်ပြင်၍ မရပါ။';

  @override
  String get transactionDeleted => 'အရောင်းအဝယ် ဖျက်ပြီးပါပြီ။';

  @override
  String get noStation => 'ဆီဆိုင် မသတ်မှတ်ရသေးပါ';

  @override
  String get noStations => 'ဆီဆိုင် မရှိပါ';

  @override
  String get stations => 'ဆီဆိုင်များ';

  @override
  String stationEquipment(int tanks, int pumps) {
    return 'ဆီတိုင်ကီ $tanks လုံး · ဆီပန့် $pumps လုံး';
  }

  @override
  String get fuelTanks => 'ဆီတိုင်ကီများ';

  @override
  String get fuelPumps => 'ဆီပန့်များ';

  @override
  String get noFuelPumps => 'ဆီပန့် မရှိပါ';

  @override
  String get managers => 'မန်နေဂျာများ';

  @override
  String get noManagers => 'မန်နေဂျာ မရှိပါ';

  @override
  String get editStation => 'ဆီဆိုင် ပြင်ရန်';

  @override
  String get addStation => 'ဆီဆိုင် ထည့်ရန်';

  @override
  String get stationAdded => 'ဆီဆိုင် ထည့်ပြီးပါပြီ။';

  @override
  String get stationActions => 'ဆီဆိုင် လုပ်ဆောင်ချက်များ';

  @override
  String get deleteStation => 'ဆီဆိုင် ဖျက်ရန်';

  @override
  String deleteStationConfirm(String name) {
    return '$name ကို ဖျက်မလား။ ပြန်ယူ၍ မရပါ။ ၎င်း၏ အရောင်းအဝယ်များ ကျန်ရှိပါမည်။';
  }

  @override
  String get stationDeleted => 'ဆီဆိုင် ဖျက်ပြီးပါပြီ။';

  @override
  String get cantDeleteStation => 'ဆီဆိုင် ဖျက်၍ မရပါ';

  @override
  String get stationNotFound => 'ဤဆီဆိုင် မရှိတော့ပါ။';

  @override
  String get addFuelTank => 'ဆီတိုင်ကီ ထည့်ရန်';

  @override
  String get editFuelTank => 'ဆီတိုင်ကီ ပြင်ရန်';

  @override
  String get deleteFuelTank => 'ဆီတိုင်ကီ ဖျက်ရန်';

  @override
  String get fuelTankActions => 'ဆီတိုင်ကီ လုပ်ဆောင်ချက်များ';

  @override
  String get ok => 'အိုကေ';

  @override
  String get capacityLiters => 'ဆံ့နိုင်မှု (လီတာ)';

  @override
  String get capacityTooSmall => 'အနည်းဆုံး 0.01 လီတာ ထည့်ပါ။';

  @override
  String get fuelTypeLocked =>
      'ဆီအမျိုးအစား ပြောင်းရန် ဆီတိုင်ကီကို အရင် ကုန်အောင် လုပ်ပါ';

  @override
  String get fuelTankAdded => 'ဆီတိုင်ကီ ထည့်ပြီးပါပြီ။';

  @override
  String get fuelTankDeleted => 'ဆီတိုင်ကီ ဖျက်ပြီးပါပြီ။';

  @override
  String deleteFuelTankConfirm(String name) {
    return '$name ကို ဖျက်မလား။ ပြန်ယူ၍ မရပါ။';
  }

  @override
  String get cantDeleteFuelTank => 'ဆီတိုင်ကီ ဖျက်၍ မရပါ';

  @override
  String get transferFuel => 'ဆီ လွှဲပြောင်းရန်';

  @override
  String freeSpaceOf(String liters) {
    return '$liters လွတ်';
  }

  @override
  String get notEnoughSpace => 'နေရာ မလောက်ပါ';

  @override
  String transferFuelConfirm(String liters, String source, String target) {
    return '$source မှ $liters အားလုံးကို $target သို့ ရွှေ့မလား။';
  }

  @override
  String get transfer => 'လွှဲပြောင်းရန်';

  @override
  String get fuelTransferred => 'ဆီ လွှဲပြောင်းပြီးပါပြီ။';

  @override
  String currentCostOf(String amount) {
    return 'လက်ကျန်ဆီကုန်ကျစရိတ်: $amount';
  }

  @override
  String get users => 'ဝန်ထမ်းများ';

  @override
  String get roleEmployee => 'ဝန်ထမ်း';

  @override
  String get role => 'ရာထူး';

  @override
  String get email => 'အီးမေးလ်';

  @override
  String get statusActive => 'အလုပ်ဆင်းနေသူ';

  @override
  String get statusInactive => 'အလုပ်မဆင်းတော့သူ';

  @override
  String get searchUsers => 'အမည်၊ အီးမေးလ် သို့မဟုတ် ဖုန်းနံပါတ်ဖြင့် ရှာရန်';

  @override
  String get noUsers => 'ဝန်ထမ်း မရှိပါ';

  @override
  String get addUser => 'ဝန်ထမ်း ထည့်ရန်';

  @override
  String get userAdded => 'ဝန်ထမ်း ထည့်ပြီးပါပြီ။';

  @override
  String get editUser => 'ဝန်ထမ်း ပြင်ရန်';

  @override
  String get edit => 'ပြင်ရန်';

  @override
  String get status => 'အခြေအနေ';

  @override
  String get userNotFound =>
      'ဤဝန်ထမ်း မရှိတော့ပါ သို့မဟုတ် သင် စီမံခွင့် မရှိပါ။';

  @override
  String get passwordKeepHint => 'လက်ရှိ စကားဝှက်ကို ဆက်ထားရန် ကွက်လပ်ထားပါ';

  @override
  String get confirmPassword => 'စကားဝှက် အတည်ပြုရန်';

  @override
  String get confirmNewPassword => 'စကားဝှက် အသစ် အတည်ပြုရန်';

  @override
  String passwordTooShort(int min) {
    return 'အနည်းဆုံး စာလုံး $min လုံး ထည့်ပါ။';
  }

  @override
  String get passwordsDiffer => 'စကားဝှက်များ မကိုက်ညီပါ။';

  @override
  String get makeInactive => 'အလုပ်မဆင်းတော့သူ အဖြစ် သတ်မှတ်ရန်';

  @override
  String get makeActive => 'အလုပ်ဆင်းနေသူ အဖြစ် သတ်မှတ်ရန်';

  @override
  String madeInactive(String name) {
    return '$name ကို အလုပ်မဆင်းတော့သူ အဖြစ် သတ်မှတ်ပြီးပါပြီ။';
  }

  @override
  String madeActive(String name) {
    return '$name ကို အလုပ်ဆင်းနေသူ အဖြစ် သတ်မှတ်ပြီးပါပြီ။';
  }

  @override
  String get deleteUser => 'ဝန်ထမ်း ဖျက်ရန်';

  @override
  String deleteUserConfirm(String name) {
    return '$name ကို ဖျက်မလား။ စာရင်းများမှ ပျောက်သွားမည်ဖြစ်ပြီး ယခင် အရောင်းအဝယ်များ ဆက်ရှိနေပါမည်။';
  }

  @override
  String get cancel => 'မလုပ်တော့ပါ';

  @override
  String get delete => 'ဖျက်ရန်';

  @override
  String get userDeleted => 'ဝန်ထမ်း ဖျက်ပြီးပါပြီ။';

  @override
  String get profitAndLoss => 'အရှုံးအမြတ်';

  @override
  String get revenueAndExpenses => 'ဝင်ငွေနှင့် အသုံးစရိတ်';

  @override
  String get revenue => 'ဝင်ငွေ';

  @override
  String get costOfFuelSold => 'ရောင်းချသည့်ဆီ၏ ကုန်ကျစရိတ်';

  @override
  String get grossProfit => 'အကြမ်းအမြတ်';

  @override
  String get expenses => 'အသုံးစရိတ်';

  @override
  String get stationExpenses => 'ဆီဆိုင် အသုံးစရိတ်';

  @override
  String get netProfit => 'အသားတင်အမြတ်';

  @override
  String get byStation => 'ဆီဆိုင်အလိုက်';

  @override
  String get byFuelType => 'ဆီအမျိုးအစားအလိုက်';

  @override
  String get deletedFuelTank => 'ဖျက်ထားသော ဆီတိုင်ကီ';

  @override
  String get nothingInPeriod => 'ဤကာလတွင် မရှိပါ';

  @override
  String get recordTransaction => 'အရောင်းအဝယ် မှတ်ရန်';

  @override
  String newTransaction(String type) {
    return '$type အသစ်';
  }

  @override
  String get transactedAt => 'ရက်စွဲနှင့် အချိန်';

  @override
  String get totalLiter => 'စုစုပေါင်း လီတာ';

  @override
  String get totalAmount => 'စုစုပေါင်း ငွေပမာဏ';

  @override
  String get chooseStationFirst => 'ဆီဆိုင်ကို အရင်ရွေးပါ';

  @override
  String get fieldRequired => 'ဖြည့်ရန် လိုအပ်သည်';

  @override
  String get fieldBelowMinimum => 'အနည်းဆုံး 0.01 ဖြစ်ရမည်';

  @override
  String get fieldInFuture => 'အနာဂတ်အချိန် မဖြစ်ရပါ';

  @override
  String get fieldBeforeStart => 'စတင်ချိန်မတိုင်မီ မဖြစ်ရပါ';

  @override
  String get transactionRecorded => 'အရောင်းအဝယ် မှတ်တမ်းတင်ပြီးပါပြီ။';

  @override
  String get addFuelPump => 'ဆီပန့် ထည့်ရန်';

  @override
  String get editFuelPump => 'ဆီပန့် ပြင်ရန်';

  @override
  String get deleteFuelPump => 'ဆီပန့် ဖျက်ရန်';

  @override
  String deleteFuelPumpQuestion(String name) {
    return '$name ကို ဖျက်မလား။';
  }

  @override
  String get deleteFuelPumpExplained =>
      'အရောင်း မှတ်တမ်းတင်ရာတွင် ပေါ်တော့မည် မဟုတ်ပါ။ ၎င်းဖြင့် မှတ်ထားပြီးသော အရောင်းအဝယ်များ ကျန်ရှိနေပါမည်။';

  @override
  String get fuelPumpDeleted => 'ဆီပန့် ဖျက်ပြီးပါပြီ။';

  @override
  String get forgotPassword => 'စကားဝှက် မေ့နေပါသလား။';

  @override
  String get managersAskOwner =>
      'မန်နေဂျာများသည် စကားဝှက် အသစ် သတ်မှတ်ပေးရန် ပိုင်ရှင်ကို တောင်းဆိုပါ။';

  @override
  String get resetPassword => 'စကားဝှက် ပြန်သတ်မှတ်ရန်';

  @override
  String get forgotPasswordExplained =>
      'ပိုင်ရှင်အဖြစ် အကောင့်ဝင်သည့် အီးမေးလ်ကို ထည့်ပါ။ စကားဝှက် အသစ် သတ်မှတ်ရန် လင့်ခ်တစ်ခု ပို့ပေးပါမည်။';

  @override
  String get sendResetLink => 'လင့်ခ် ပို့ရန်';

  @override
  String resetLinkSent(int minutes) {
    return 'ထိုအီးမေးလ်သည် ပိုင်ရှင်တစ်ဦးနှင့် သက်ဆိုင်ပါက လင့်ခ်တစ်ခု ပို့ပြီးပါပြီ။ ၎င်းကို $minutes မိနစ်အတွင်း တစ်ကြိမ်သာ အသုံးပြုနိုင်ပါသည်။';
  }

  @override
  String get backToSignIn => 'အကောင့်ဝင်ရန် ပြန်သွားရန်';

  @override
  String get createNewPassword => 'စကားဝှက် အသစ် ဖန်တီးရန်';

  @override
  String get createOwnPasswordExplained =>
      'ယာယီ စကားဝှက်ဖြင့် အကောင့်ဝင်ထားပါသည်။ TT Fuel ကို စတင်အသုံးပြုရန် ကိုယ်ပိုင် စကားဝှက် ဖန်တီးပါ။';

  @override
  String get saveNewPassword => 'စကားဝှက် အသစ် သိမ်းရန်';

  @override
  String get passwordResetDone =>
      'စကားဝှက် ပြန်သတ်မှတ်ပြီးပါပြီ။ စကားဝှက် အသစ်ဖြင့် အကောင့်ဝင်ပါ။';

  @override
  String get resetLinkInvalid =>
      'ဤလင့်ခ် သက်တမ်းကုန်သွားပါပြီ သို့မဟုတ် အသုံးပြုပြီး ဖြစ်ပါသည်။ လင့်ခ်အသစ် တောင်းပါ။';

  @override
  String get askForNewLink => 'လင့်ခ်အသစ် တောင်းရန်';

  @override
  String get useAndroidAppTitle => 'TT Fuel Android အက်ပ်ကို သုံးပါ';

  @override
  String get useAndroidAppBody =>
      'Android ဖုန်းတွင် TT Fuel ကို ဘရောက်ဇာထဲတွင် မဟုတ်ဘဲ အက်ပ်အဖြစ် သုံးရပါသည်။ ဤလိပ်စာမှ ဒေါင်းလုဒ်လုပ်ပါ -';

  @override
  String appVersion(String version, int build) {
    return 'ဗားရှင်း $version ($build)';
  }

  @override
  String get newVersionAvailable => 'ဗားရှင်းအသစ် ရနိုင်ပါပြီ။';

  @override
  String get updateApp => 'အပ်ဒိတ်လုပ်ရန်';

  @override
  String get updateLosesUnsaved =>
      'ယခု အပ်ဒိတ်လုပ်မလား။ မသိမ်းရသေးသော အချက်အလက်များ ပျောက်သွားပါမည်။';
}
