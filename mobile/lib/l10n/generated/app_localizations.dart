import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_uz.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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
    Locale('ru'),
    Locale('uz')
  ];

  /// No description provided for @appName.
  ///
  /// In uz, this message translates to:
  /// **'Nutri AI'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In uz, this message translates to:
  /// **'Sog\'lom hayot — aqlli tanlov bilan!'**
  String get tagline;

  /// No description provided for @retry.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinish'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash'**
  String get save;

  /// No description provided for @continueLabel.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish'**
  String get continueLabel;

  /// No description provided for @back.
  ///
  /// In uz, this message translates to:
  /// **'Orqaga'**
  String get back;

  /// No description provided for @close.
  ///
  /// In uz, this message translates to:
  /// **'Yopish'**
  String get close;

  /// No description provided for @add.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shish'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirish'**
  String get delete;

  /// No description provided for @search.
  ///
  /// In uz, this message translates to:
  /// **'Qidirish'**
  String get search;

  /// No description provided for @loading.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmoqda...'**
  String get loading;

  /// No description provided for @saving.
  ///
  /// In uz, this message translates to:
  /// **'Saqlanmoqda...'**
  String get saving;

  /// No description provided for @errorGeneric.
  ///
  /// In uz, this message translates to:
  /// **'Xatolik yuz berdi. Qayta urinib ko\'ring.'**
  String get errorGeneric;

  /// No description provided for @networkError.
  ///
  /// In uz, this message translates to:
  /// **'Internet aloqasi yo\'q. Qayta urinib ko\'ring.'**
  String get networkError;

  /// No description provided for @notFound.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumot topilmadi'**
  String get notFound;

  /// No description provided for @emptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha bo\'sh'**
  String get emptyTitle;

  /// No description provided for @logout.
  ///
  /// In uz, this message translates to:
  /// **'Chiqish'**
  String get logout;

  /// No description provided for @login.
  ///
  /// In uz, this message translates to:
  /// **'Kirish'**
  String get login;

  /// No description provided for @register.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdan o\'tish'**
  String get register;

  /// No description provided for @premium.
  ///
  /// In uz, this message translates to:
  /// **'Premium'**
  String get premium;

  /// No description provided for @free.
  ///
  /// In uz, this message translates to:
  /// **'Bepul'**
  String get free;

  /// No description provided for @verified.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan'**
  String get verified;

  /// No description provided for @viewAll.
  ///
  /// In uz, this message translates to:
  /// **'Barchasi'**
  String get viewAll;

  /// No description provided for @optional.
  ///
  /// In uz, this message translates to:
  /// **'ixtiyoriy'**
  String get optional;

  /// No description provided for @requiredField.
  ///
  /// In uz, this message translates to:
  /// **'Bu maydon majburiy'**
  String get requiredField;

  /// No description provided for @invalidEmail.
  ///
  /// In uz, this message translates to:
  /// **'Email manzil noto\'g\'ri'**
  String get invalidEmail;

  /// No description provided for @invalidPhone.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqam noto\'g\'ri'**
  String get invalidPhone;

  /// No description provided for @passwordMin.
  ///
  /// In uz, this message translates to:
  /// **'Parol kamida 6 belgidan iborat bo\'lsin'**
  String get passwordMin;

  /// No description provided for @invalidCredentials.
  ///
  /// In uz, this message translates to:
  /// **'Email/telefon yoki parol noto\'g\'ri.'**
  String get invalidCredentials;

  /// No description provided for @loginTimeout.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov vaqti tugadi. Internet aloqasini tekshirib, qayta urinib ko\'ring.'**
  String get loginTimeout;

  /// No description provided for @loginServerError.
  ///
  /// In uz, this message translates to:
  /// **'Server xatoligi ({status}). Birozdan so\'ng qayta urinib ko\'ring.'**
  String loginServerError(String status);

  /// No description provided for @loginAccountInactive.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz faol emas yoki tasdiqlanmagan.'**
  String get loginAccountInactive;

  /// No description provided for @loginParseError.
  ///
  /// In uz, this message translates to:
  /// **'Serverdan noto\'g\'ri javob olindi. Qayta urinib ko\'ring.'**
  String get loginParseError;

  /// No description provided for @sessionExpired.
  ///
  /// In uz, this message translates to:
  /// **'Sessiya muddati tugadi. Qayta kiring.'**
  String get sessionExpired;

  /// No description provided for @forbiddenRole.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsat yo\'q'**
  String get forbiddenRole;

  /// No description provided for @inviteRequired.
  ///
  /// In uz, this message translates to:
  /// **'Yopiq beta uchun taklif kodi kerak.'**
  String get inviteRequired;

  /// No description provided for @loginTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingizga kiring'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Email yoki telefon raqamingiz bilan davom eting'**
  String get loginSubtitle;

  /// No description provided for @identifierLabel.
  ///
  /// In uz, this message translates to:
  /// **'Email yoki telefon'**
  String get identifierLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In uz, this message translates to:
  /// **'Parol'**
  String get passwordLabel;

  /// No description provided for @forgotPassword.
  ///
  /// In uz, this message translates to:
  /// **'Parolni unutdingizmi?'**
  String get forgotPassword;

  /// No description provided for @loginButton.
  ///
  /// In uz, this message translates to:
  /// **'Kirish'**
  String get loginButton;

  /// No description provided for @orDivider.
  ///
  /// In uz, this message translates to:
  /// **'yoki'**
  String get orDivider;

  /// No description provided for @otpButton.
  ///
  /// In uz, this message translates to:
  /// **'Telefon orqali kod olish'**
  String get otpButton;

  /// No description provided for @noAccount.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz yo\'qmi?'**
  String get noAccount;

  /// No description provided for @registerLink.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdan o\'tish'**
  String get registerLink;

  /// No description provided for @registerTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisob yarating'**
  String get registerTitle;

  /// No description provided for @fullNameLabel.
  ///
  /// In uz, this message translates to:
  /// **'To\'liq ism'**
  String get fullNameLabel;

  /// No description provided for @firstNameLabel.
  ///
  /// In uz, this message translates to:
  /// **'Ism'**
  String get firstNameLabel;

  /// No description provided for @lastNameLabel.
  ///
  /// In uz, this message translates to:
  /// **'Familiya'**
  String get lastNameLabel;

  /// No description provided for @emailLabel.
  ///
  /// In uz, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqam'**
  String get phoneLabel;

  /// No description provided for @inviteCodeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Taklif kodi'**
  String get inviteCodeLabel;

  /// No description provided for @consentLabel.
  ///
  /// In uz, this message translates to:
  /// **'Foydalanish shartlariga roziman'**
  String get consentLabel;

  /// No description provided for @termsConsentPrefix.
  ///
  /// In uz, this message translates to:
  /// **'Men '**
  String get termsConsentPrefix;

  /// No description provided for @termsLinkLabel.
  ///
  /// In uz, this message translates to:
  /// **'Foydalanish shartlari'**
  String get termsLinkLabel;

  /// No description provided for @termsConsentSuffix.
  ///
  /// In uz, this message translates to:
  /// **'ga roziman'**
  String get termsConsentSuffix;

  /// No description provided for @termsPrivacyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Foydalanish shartlari va maxfiylik'**
  String get termsPrivacyTitle;

  /// No description provided for @termsPrivacyIntro.
  ///
  /// In uz, this message translates to:
  /// **'Nutri AI xizmatlaridan foydalanishdan oldin quyidagi shartlar va maxfiylik qoidalari bilan tanishib chiqing.'**
  String get termsPrivacyIntro;

  /// No description provided for @termsPrivacyUseTitle.
  ///
  /// In uz, this message translates to:
  /// **'Foydalanish shartlari'**
  String get termsPrivacyUseTitle;

  /// No description provided for @termsPrivacyUseBody.
  ///
  /// In uz, this message translates to:
  /// **'Nutri AI sog\'lom ovqatlanish va kunlik kaloriya hisob-kitoblarini qo\'llab-quvvatlash uchun taqdim etiladi. Xizmatdan foydalanganda kiritilgan ma\'lumotlarning to\'g\'riligi uchun foydalanuvchi javobgar bo\'ladi.\n\nIlovadagi tavsiyalar umumiy axborot xarakteriga ega. Tibbiy holat, homiladorlik yoki surunkali kasallik mavjud bo\'lsa, parhezni o\'zgartirishdan oldin shifokor yoki dietolog bilan maslahatlashing.'**
  String get termsPrivacyUseBody;

  /// No description provided for @termsPrivacyPrivacyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiylik siyosati'**
  String get termsPrivacyPrivacyTitle;

  /// No description provided for @termsPrivacyPrivacyBody.
  ///
  /// In uz, this message translates to:
  /// **'Biz sizning profil ma\'lumotlaringiz, ovqatlanish yozuvlari va ilova sozlamalarini xizmatni taqdim etish, hisob-kitoblarni shaxsiylashtirish va texnik xatolarni bartaraf etish maqsadida qayta ishlaymiz.\n\nMa\'lumotlaringiz uchinchi shaxslarga sotilmaydi. Xizmat doirasida zarur bo\'lgan ma\'lumotlar xavfsiz ulanish orqali uzatiladi va ilova ichidagi maxfiylik sozlamalari orqali boshqariladi.'**
  String get termsPrivacyPrivacyBody;

  /// No description provided for @termsPrivacyHealthTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sog\'liq ma\'lumotlari'**
  String get termsPrivacyHealthTitle;

  /// No description provided for @termsPrivacyHealthBody.
  ///
  /// In uz, this message translates to:
  /// **'Sog\'liq holatlari, allergiyalar va dori-darmonlar haqidagi ma\'lumotlar sizga mos parhez stolini tanlash uchun ishlatiladi. Ushbu ma\'lumotlarni to\'g\'ri va dolzarb saqlash foydalanuvchi zimmasida.\n\nAI tavsiyalari shifokor tashxisi yoki davolash rejasini almashtirmaydi.'**
  String get termsPrivacyHealthBody;

  /// No description provided for @termsPrivacyAiTitle.
  ///
  /// In uz, this message translates to:
  /// **'AI tavsiyalari'**
  String get termsPrivacyAiTitle;

  /// No description provided for @termsPrivacyAiBody.
  ///
  /// In uz, this message translates to:
  /// **'AI yordamchi taqdim etgan javoblar umumiy ma\'lumot uchun mo\'ljallangan bo\'lib, individual tibbiy maslahat hisoblanmaydi. Allergiya yoki salomatlikka oid shubha tug\'ilsa, mutaxassisga murojaat qiling.'**
  String get termsPrivacyAiBody;

  /// No description provided for @termsPrivacyFooter.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgi yangilanish: 2026-yil dekabr. Yakuniy huquqiy matn tasdiqlangach, ushbu sahifa yangilanadi.'**
  String get termsPrivacyFooter;

  /// No description provided for @alreadyHave.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz bormi?'**
  String get alreadyHave;

  /// No description provided for @loginLink.
  ///
  /// In uz, this message translates to:
  /// **'Kirish'**
  String get loginLink;

  /// No description provided for @otpTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kodni kiriting'**
  String get otpTitle;

  /// No description provided for @otpSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'{identifier} raqamiga yuborilgan 6 xonali kod'**
  String otpSubtitle(String identifier);

  /// No description provided for @otpLabel.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash kodi'**
  String get otpLabel;

  /// No description provided for @otpDevHint.
  ///
  /// In uz, this message translates to:
  /// **'Sinov kodi: {code}'**
  String otpDevHint(String code);

  /// No description provided for @sendCode.
  ///
  /// In uz, this message translates to:
  /// **'Kod yuborish'**
  String get sendCode;

  /// No description provided for @verify.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get verify;

  /// No description provided for @resend.
  ///
  /// In uz, this message translates to:
  /// **'Qayta yuborish'**
  String get resend;

  /// No description provided for @pilotTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yopiq beta'**
  String get pilotTitle;

  /// No description provided for @pilotBody.
  ///
  /// In uz, this message translates to:
  /// **'Urganch uchun yopiq beta. Taklif kodi yoki kutish ro\'yxati orqali qo\'shiling.'**
  String get pilotBody;

  /// No description provided for @waitlistButton.
  ///
  /// In uz, this message translates to:
  /// **'Kutish ro\'yxatiga yozilish'**
  String get waitlistButton;

  /// No description provided for @waitlistTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kutish ro\'yxati'**
  String get waitlistTitle;

  /// No description provided for @waitlistSuccess.
  ///
  /// In uz, this message translates to:
  /// **'Siz kutish ro\'yxatiga qo\'shildingiz.'**
  String get waitlistSuccess;

  /// No description provided for @cityLabel.
  ///
  /// In uz, this message translates to:
  /// **'Shahar'**
  String get cityLabel;

  /// No description provided for @onboardingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Siz haqingizda'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadlaringizni hisoblash uchun bir necha savol'**
  String get onboardingSubtitle;

  /// No description provided for @stepProgress.
  ///
  /// In uz, this message translates to:
  /// **'{current}/{total}'**
  String stepProgress(int current, int total);

  /// No description provided for @ageLabel.
  ///
  /// In uz, this message translates to:
  /// **'Yosh'**
  String get ageLabel;

  /// No description provided for @genderLabel.
  ///
  /// In uz, this message translates to:
  /// **'Jins'**
  String get genderLabel;

  /// No description provided for @genderMale.
  ///
  /// In uz, this message translates to:
  /// **'Erkak'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In uz, this message translates to:
  /// **'Ayol'**
  String get genderFemale;

  /// No description provided for @heightLabel.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'y (sm)'**
  String get heightLabel;

  /// No description provided for @currentWeightLabel.
  ///
  /// In uz, this message translates to:
  /// **'Joriy vazn (kg)'**
  String get currentWeightLabel;

  /// No description provided for @targetWeightLabel.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad vazn (kg)'**
  String get targetWeightLabel;

  /// No description provided for @activityLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kundalik harakat'**
  String get activityLabel;

  /// No description provided for @activitySedentary.
  ///
  /// In uz, this message translates to:
  /// **'Kam harakat'**
  String get activitySedentary;

  /// No description provided for @activityLight.
  ///
  /// In uz, this message translates to:
  /// **'Yengil'**
  String get activityLight;

  /// No description provided for @activityModerate.
  ///
  /// In uz, this message translates to:
  /// **'O\'rtacha'**
  String get activityModerate;

  /// No description provided for @activityActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get activityActive;

  /// No description provided for @activityVeryActive.
  ///
  /// In uz, this message translates to:
  /// **'Juda faol'**
  String get activityVeryActive;

  /// No description provided for @goalLabel.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad'**
  String get goalLabel;

  /// No description provided for @goalLose.
  ///
  /// In uz, this message translates to:
  /// **'Vazn yo\'qotish'**
  String get goalLose;

  /// No description provided for @goalMaintain.
  ///
  /// In uz, this message translates to:
  /// **'Saqlab turish'**
  String get goalMaintain;

  /// No description provided for @goalGain.
  ///
  /// In uz, this message translates to:
  /// **'Vazn yig\'ish'**
  String get goalGain;

  /// No description provided for @mealsPerDayLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik ovqatlanish soni'**
  String get mealsPerDayLabel;

  /// No description provided for @restrictionsLabel.
  ///
  /// In uz, this message translates to:
  /// **'Parhez cheklovlari'**
  String get restrictionsLabel;

  /// No description provided for @allergiesLabel.
  ///
  /// In uz, this message translates to:
  /// **'Allergiyalar'**
  String get allergiesLabel;

  /// No description provided for @dislikedLabel.
  ///
  /// In uz, this message translates to:
  /// **'Yoqtirmaydigan mahsulotlar'**
  String get dislikedLabel;

  /// No description provided for @habitsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Odatlar va budjet'**
  String get habitsTitle;

  /// No description provided for @homeCookingLabel.
  ///
  /// In uz, this message translates to:
  /// **'Uyda pishirish'**
  String get homeCookingLabel;

  /// No description provided for @habitMostlyHome.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'pincha uyda'**
  String get habitMostlyHome;

  /// No description provided for @habitBalanced.
  ///
  /// In uz, this message translates to:
  /// **'Aralash'**
  String get habitBalanced;

  /// No description provided for @habitMostlyOrder.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'pincha buyurtma'**
  String get habitMostlyOrder;

  /// No description provided for @budgetLabel.
  ///
  /// In uz, this message translates to:
  /// **'Budjet'**
  String get budgetLabel;

  /// No description provided for @budgetEconomy.
  ///
  /// In uz, this message translates to:
  /// **'Tejamkor'**
  String get budgetEconomy;

  /// No description provided for @budgetStandard.
  ///
  /// In uz, this message translates to:
  /// **'O\'rtacha'**
  String get budgetStandard;

  /// No description provided for @budgetFlexible.
  ///
  /// In uz, this message translates to:
  /// **'Qulay'**
  String get budgetFlexible;

  /// No description provided for @householdLabel.
  ///
  /// In uz, this message translates to:
  /// **'Oila a\'zolari soni'**
  String get householdLabel;

  /// No description provided for @resultTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sizning kunlik me\'yoringiz'**
  String get resultTitle;

  /// No description provided for @bmrLabel.
  ///
  /// In uz, this message translates to:
  /// **'BMR'**
  String get bmrLabel;

  /// No description provided for @tdeeLabel.
  ///
  /// In uz, this message translates to:
  /// **'TDEE'**
  String get tdeeLabel;

  /// No description provided for @bmrSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Dam olish holatida sarflanadigan kaloriya'**
  String get bmrSubtitle;

  /// No description provided for @tdeeSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik jami sarflanadigan kaloriya'**
  String get tdeeSubtitle;

  /// No description provided for @dailyKcal.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik kaloriya'**
  String get dailyKcal;

  /// No description provided for @dailyWater.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik suv'**
  String get dailyWater;

  /// No description provided for @resultNote.
  ///
  /// In uz, this message translates to:
  /// **'Taxminiy hisob; keyin tahrirlash mumkin.'**
  String get resultNote;

  /// No description provided for @safetyConsentLabel.
  ///
  /// In uz, this message translates to:
  /// **'Xavfsizlik shartlariga roziman'**
  String get safetyConsentLabel;

  /// No description provided for @safetyDisclaimer.
  ///
  /// In uz, this message translates to:
  /// **'AI xulosasi va parhez tavsiyalari umumiy ma\'lumot uchun bo\'lib, tibbiy tashxis yoki shifokor maslahati o\'rnini bosmaydi.'**
  String get safetyDisclaimer;

  /// No description provided for @safetyConsentRequired.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish uchun xavfsizlik shartlariga rozilik bering'**
  String get safetyConsentRequired;

  /// No description provided for @editManually.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'lda tahrirlash'**
  String get editManually;

  /// No description provided for @startPlan.
  ///
  /// In uz, this message translates to:
  /// **'Rejamni boshlash'**
  String get startPlan;

  /// No description provided for @greeting.
  ///
  /// In uz, this message translates to:
  /// **'Salom, {name}'**
  String greeting(String name);

  /// No description provided for @todayLabel.
  ///
  /// In uz, this message translates to:
  /// **'Bugun, {date}'**
  String todayLabel(String date);

  /// No description provided for @remainingKcal.
  ///
  /// In uz, this message translates to:
  /// **'Qolgan kaloriya'**
  String get remainingKcal;

  /// No description provided for @ofKcal.
  ///
  /// In uz, this message translates to:
  /// **'{consumed}/{target} kcal'**
  String ofKcal(String consumed, String target);

  /// No description provided for @protein.
  ///
  /// In uz, this message translates to:
  /// **'Oqsil'**
  String get protein;

  /// No description provided for @fat.
  ///
  /// In uz, this message translates to:
  /// **'Yog\''**
  String get fat;

  /// No description provided for @carbs.
  ///
  /// In uz, this message translates to:
  /// **'Uglevod'**
  String get carbs;

  /// No description provided for @addMeal.
  ///
  /// In uz, this message translates to:
  /// **'Ovqat qo\'shish'**
  String get addMeal;

  /// No description provided for @homeKcalLeft.
  ///
  /// In uz, this message translates to:
  /// **'kcal qoldi'**
  String get homeKcalLeft;

  /// No description provided for @homeViewStatistics.
  ///
  /// In uz, this message translates to:
  /// **'Statistikani ko\'rish'**
  String get homeViewStatistics;

  /// No description provided for @homeEaten.
  ///
  /// In uz, this message translates to:
  /// **'Yedim'**
  String get homeEaten;

  /// No description provided for @homeAiCardTitle.
  ///
  /// In uz, this message translates to:
  /// **'AI maslahatchi'**
  String get homeAiCardTitle;

  /// No description provided for @homeAiCardSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Parhez va ovqatlanish bo\'yicha savol bering'**
  String get homeAiCardSubtitle;

  /// No description provided for @chatTitle.
  ///
  /// In uz, this message translates to:
  /// **'AI maslahatchi'**
  String get chatTitle;

  /// No description provided for @chatSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Parhez va ovqatlanish bo\'yicha savol bering'**
  String get chatSubtitle;

  /// No description provided for @chatInputHint.
  ///
  /// In uz, this message translates to:
  /// **'Savolingizni yozing...'**
  String get chatInputHint;

  /// No description provided for @chatSend.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get chatSend;

  /// No description provided for @chatGreeting.
  ///
  /// In uz, this message translates to:
  /// **'Assalomu alaykum! Men Nutri AI maslahatchisiman. Parhez, kaloriya yoki taom tanlash bo\'yicha savol bering.'**
  String get chatGreeting;

  /// No description provided for @chatError.
  ///
  /// In uz, this message translates to:
  /// **'AI javob qaytarmadi. Qayta urinib ko\'ring.'**
  String get chatError;

  /// No description provided for @chatThinking.
  ///
  /// In uz, this message translates to:
  /// **'AI javob yozmoqda...'**
  String get chatThinking;

  /// No description provided for @chatSuggestion1.
  ///
  /// In uz, this message translates to:
  /// **'Kechki ovqatga nima yeyman?'**
  String get chatSuggestion1;

  /// No description provided for @chatSuggestion2.
  ///
  /// In uz, this message translates to:
  /// **'Vazn tashlashga yordam bering'**
  String get chatSuggestion2;

  /// No description provided for @chatSuggestion3.
  ///
  /// In uz, this message translates to:
  /// **'Bugungi kaloriyam qanday?'**
  String get chatSuggestion3;

  /// No description provided for @kundalikTableBadge.
  ///
  /// In uz, this message translates to:
  /// **'Parhez stoli №{number} — {title}'**
  String kundalikTableBadge(int number, String title);

  /// No description provided for @kundalikWhy.
  ///
  /// In uz, this message translates to:
  /// **'Nima uchun sizga shu stol tayinlandi?'**
  String get kundalikWhy;

  /// No description provided for @kundalikCanEat.
  ///
  /// In uz, this message translates to:
  /// **'Yeyish mumkin'**
  String get kundalikCanEat;

  /// No description provided for @kundalikLimit.
  ///
  /// In uz, this message translates to:
  /// **'Cheklangan'**
  String get kundalikLimit;

  /// No description provided for @kundalikAvoid.
  ///
  /// In uz, this message translates to:
  /// **'Cheklash / Taqiqlanadi'**
  String get kundalikAvoid;

  /// No description provided for @kundalikFoodChecker.
  ///
  /// In uz, this message translates to:
  /// **'Taomni tekshirish'**
  String get kundalikFoodChecker;

  /// No description provided for @kundalikFoodCheckerHint.
  ///
  /// In uz, this message translates to:
  /// **'Taom yoki mahsulot nomi...'**
  String get kundalikFoodCheckerHint;

  /// No description provided for @kundalikCheck.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirish'**
  String get kundalikCheck;

  /// No description provided for @kundalikReviewPending.
  ///
  /// In uz, this message translates to:
  /// **'Klinik tekshiruv kutilmoqda'**
  String get kundalikReviewPending;

  /// No description provided for @kundalikReviewNeeded.
  ///
  /// In uz, this message translates to:
  /// **'Dietolog ko\'rigi tavsiya etiladi'**
  String get kundalikReviewNeeded;

  /// No description provided for @kundalikIncomplete.
  ///
  /// In uz, this message translates to:
  /// **'Onboardingni yakunlang'**
  String get kundalikIncomplete;

  /// No description provided for @kundalikEmptySlot.
  ///
  /// In uz, this message translates to:
  /// **'Ushbu bo\'lim bo\'yicha ma\'lumotlar tekshirilmoqda / to\'ldirilmoqda'**
  String get kundalikEmptySlot;

  /// No description provided for @kundalikSuggestedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sizga tavsiya etilgan taomlar'**
  String get kundalikSuggestedTitle;

  /// No description provided for @kundalikSuggestedHint.
  ///
  /// In uz, this message translates to:
  /// **'Yuqoriga surib boshqa tavsiyalarni ko\'ring'**
  String get kundalikSuggestedHint;

  /// No description provided for @bozor.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma'**
  String get bozor;

  /// No description provided for @deliveryPageTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazib berish'**
  String get deliveryPageTitle;

  /// No description provided for @water.
  ///
  /// In uz, this message translates to:
  /// **'Suv'**
  String get water;

  /// No description provided for @weight.
  ///
  /// In uz, this message translates to:
  /// **'Vazn'**
  String get weight;

  /// No description provided for @streak.
  ///
  /// In uz, this message translates to:
  /// **'Seriya'**
  String get streak;

  /// No description provided for @waterAdd.
  ///
  /// In uz, this message translates to:
  /// **'+250 ml'**
  String get waterAdd;

  /// No description provided for @weightAdd.
  ///
  /// In uz, this message translates to:
  /// **'Qayd etish'**
  String get weightAdd;

  /// No description provided for @streakDays.
  ///
  /// In uz, this message translates to:
  /// **'{days} kun'**
  String streakDays(int days);

  /// No description provided for @streakStart.
  ///
  /// In uz, this message translates to:
  /// **'Bugun seriyani boshlang'**
  String get streakStart;

  /// No description provided for @streakContinue.
  ///
  /// In uz, this message translates to:
  /// **'Bugun davom eting'**
  String get streakContinue;

  /// No description provided for @todaysPlan.
  ///
  /// In uz, this message translates to:
  /// **'Bugungi reja'**
  String get todaysPlan;

  /// No description provided for @ateAsPlanned.
  ///
  /// In uz, this message translates to:
  /// **'Rejadagidek yedim'**
  String get ateAsPlanned;

  /// No description provided for @noPlanTitle.
  ///
  /// In uz, this message translates to:
  /// **'7 kunlik AI reja tuzing'**
  String get noPlanTitle;

  /// No description provided for @recentMeals.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgi qo\'shilganlar'**
  String get recentMeals;

  /// No description provided for @relog.
  ///
  /// In uz, this message translates to:
  /// **'Qayta +'**
  String get relog;

  /// No description provided for @dailyScore.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik ball'**
  String get dailyScore;

  /// No description provided for @dailyScoreInfo.
  ///
  /// In uz, this message translates to:
  /// **'Rejaga amallik, makro balans va suv asosida hisoblanadi.'**
  String get dailyScoreInfo;

  /// No description provided for @diaryTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kundalik'**
  String get diaryTitle;

  /// No description provided for @remainingShort.
  ///
  /// In uz, this message translates to:
  /// **'Qolgan {kcal}'**
  String remainingShort(String kcal);

  /// No description provided for @breakfast.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta'**
  String get breakfast;

  /// No description provided for @lunch.
  ///
  /// In uz, this message translates to:
  /// **'Tushlik'**
  String get lunch;

  /// No description provided for @dinner.
  ///
  /// In uz, this message translates to:
  /// **'Kechki ovqat'**
  String get dinner;

  /// No description provided for @snack.
  ///
  /// In uz, this message translates to:
  /// **'Tamaddi'**
  String get snack;

  /// No description provided for @addToSlot.
  ///
  /// In uz, this message translates to:
  /// **'Taom qo\'shish'**
  String get addToSlot;

  /// No description provided for @quickAdd.
  ///
  /// In uz, this message translates to:
  /// **'Tez qo\'shish'**
  String get quickAdd;

  /// No description provided for @photoAi.
  ///
  /// In uz, this message translates to:
  /// **'Foto AI'**
  String get photoAi;

  /// No description provided for @quickAddTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taom qo\'shish'**
  String get quickAddTitle;

  /// No description provided for @searchDishHint.
  ///
  /// In uz, this message translates to:
  /// **'osh, palov, sho\'rva...'**
  String get searchDishHint;

  /// No description provided for @favorites.
  ///
  /// In uz, this message translates to:
  /// **'Sevimlilar'**
  String get favorites;

  /// No description provided for @recent.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgilar'**
  String get recent;

  /// No description provided for @weightGrams.
  ///
  /// In uz, this message translates to:
  /// **'Vazn (g)'**
  String get weightGrams;

  /// No description provided for @rawWeightG.
  ///
  /// In uz, this message translates to:
  /// **'{grams} g'**
  String rawWeightG(String grams);

  /// No description provided for @presetHalf.
  ///
  /// In uz, this message translates to:
  /// **'0.5x'**
  String get presetHalf;

  /// No description provided for @presetOne.
  ///
  /// In uz, this message translates to:
  /// **'1x'**
  String get presetOne;

  /// No description provided for @presetOneHalf.
  ///
  /// In uz, this message translates to:
  /// **'1.5x'**
  String get presetOneHalf;

  /// No description provided for @customEntry.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'lda kiritish'**
  String get customEntry;

  /// No description provided for @entryName.
  ///
  /// In uz, this message translates to:
  /// **'Taom nomi'**
  String get entryName;

  /// No description provided for @entryKcal.
  ///
  /// In uz, this message translates to:
  /// **'Kaloriya (kcal)'**
  String get entryKcal;

  /// No description provided for @entryProtein.
  ///
  /// In uz, this message translates to:
  /// **'Oqsil (g)'**
  String get entryProtein;

  /// No description provided for @entryFat.
  ///
  /// In uz, this message translates to:
  /// **'Yog\' (g)'**
  String get entryFat;

  /// No description provided for @entryCarbs.
  ///
  /// In uz, this message translates to:
  /// **'Uglevod (g)'**
  String get entryCarbs;

  /// No description provided for @portionWeight.
  ///
  /// In uz, this message translates to:
  /// **'Porsiya (g)'**
  String get portionWeight;

  /// No description provided for @addToDiary.
  ///
  /// In uz, this message translates to:
  /// **'Kundalikka qo\'shish'**
  String get addToDiary;

  /// No description provided for @entrySaved.
  ///
  /// In uz, this message translates to:
  /// **'Kundalikka qo\'shildi'**
  String get entrySaved;

  /// No description provided for @entryDeleted.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv o\'chirildi'**
  String get entryDeleted;

  /// No description provided for @undo.
  ///
  /// In uz, this message translates to:
  /// **'Qaytarish'**
  String get undo;

  /// No description provided for @editEntry.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get editEntry;

  /// No description provided for @deleteEntry.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirish'**
  String get deleteEntry;

  /// No description provided for @noEntries.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'limda yozuv yo\'q'**
  String get noEntries;

  /// No description provided for @orderBadge.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma'**
  String get orderBadge;

  /// No description provided for @planBadge.
  ///
  /// In uz, this message translates to:
  /// **'Reja'**
  String get planBadge;

  /// No description provided for @photoBadge.
  ///
  /// In uz, this message translates to:
  /// **'Foto'**
  String get photoBadge;

  /// No description provided for @manualBadge.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'lda'**
  String get manualBadge;

  /// No description provided for @historyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tarix'**
  String get historyTitle;

  /// No description provided for @historyEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Tarix bo\'sh'**
  String get historyEmpty;

  /// No description provided for @dishesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taomlar bazasi'**
  String get dishesTitle;

  /// No description provided for @searchDishesHint.
  ///
  /// In uz, this message translates to:
  /// **'osh, palov, sho\'rva...'**
  String get searchDishesHint;

  /// No description provided for @categoryAll.
  ///
  /// In uz, this message translates to:
  /// **'Barchasi'**
  String get categoryAll;

  /// No description provided for @categoryMain.
  ///
  /// In uz, this message translates to:
  /// **'Asosiy'**
  String get categoryMain;

  /// No description provided for @categorySoup.
  ///
  /// In uz, this message translates to:
  /// **'Sho\'rva'**
  String get categorySoup;

  /// No description provided for @categorySalad.
  ///
  /// In uz, this message translates to:
  /// **'Salat'**
  String get categorySalad;

  /// No description provided for @categoryBreakfast.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta'**
  String get categoryBreakfast;

  /// No description provided for @categoryDrink.
  ///
  /// In uz, this message translates to:
  /// **'Ichimlik'**
  String get categoryDrink;

  /// No description provided for @kcalPerPortion.
  ///
  /// In uz, this message translates to:
  /// **'{kcal} kcal'**
  String kcalPerPortion(String kcal);

  /// No description provided for @portionDetails.
  ///
  /// In uz, this message translates to:
  /// **'Porsiya tafsiloti'**
  String get portionDetails;

  /// No description provided for @ingredientsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Masalliqlar'**
  String get ingredientsTitle;

  /// No description provided for @stepsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tayyorlash'**
  String get stepsTitle;

  /// No description provided for @allergensTitle.
  ///
  /// In uz, this message translates to:
  /// **'Allergenlar'**
  String get allergensTitle;

  /// No description provided for @noAllergens.
  ///
  /// In uz, this message translates to:
  /// **'Allergen yo\'q'**
  String get noAllergens;

  /// No description provided for @nutritionPer100g.
  ///
  /// In uz, this message translates to:
  /// **'100 g uchun'**
  String get nutritionPer100g;

  /// No description provided for @nutritionPerPortion.
  ///
  /// In uz, this message translates to:
  /// **'Porsiya uchun'**
  String get nutritionPerPortion;

  /// No description provided for @variantsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Variantlar'**
  String get variantsTitle;

  /// No description provided for @homeVariant.
  ///
  /// In uz, this message translates to:
  /// **'Uy'**
  String get homeVariant;

  /// No description provided for @restaurantVariant.
  ///
  /// In uz, this message translates to:
  /// **'Restoran'**
  String get restaurantVariant;

  /// No description provided for @noDishes.
  ///
  /// In uz, this message translates to:
  /// **'Taom topilmadi'**
  String get noDishes;

  /// No description provided for @photoTitle.
  ///
  /// In uz, this message translates to:
  /// **'Foto tahlili'**
  String get photoTitle;

  /// No description provided for @photoCaptureTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taomni suratga oling'**
  String get photoCaptureTitle;

  /// No description provided for @photoCaptureBody.
  ///
  /// In uz, this message translates to:
  /// **'Kamera yoki galereyadan rasm tanlang'**
  String get photoCaptureBody;

  /// No description provided for @takePhoto.
  ///
  /// In uz, this message translates to:
  /// **'Kamera'**
  String get takePhoto;

  /// No description provided for @chooseGallery.
  ///
  /// In uz, this message translates to:
  /// **'Galereya'**
  String get chooseGallery;

  /// No description provided for @analyzing.
  ///
  /// In uz, this message translates to:
  /// **'Rasm tahlil qilinmoqda...'**
  String get analyzing;

  /// No description provided for @noteLabel.
  ///
  /// In uz, this message translates to:
  /// **'Izoh (ixtiyoriy)'**
  String get noteLabel;

  /// No description provided for @analysisFailed.
  ///
  /// In uz, this message translates to:
  /// **'Rasmni tahlil qilib bo\'lmadi'**
  String get analysisFailed;

  /// No description provided for @manualEntry.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'lda kiritish'**
  String get manualEntry;

  /// No description provided for @identified.
  ///
  /// In uz, this message translates to:
  /// **'Aniqlangan: {name}'**
  String identified(String name);

  /// No description provided for @confidence.
  ///
  /// In uz, this message translates to:
  /// **'{percent}% ishonch'**
  String confidence(int percent);

  /// No description provided for @chooseDish.
  ///
  /// In uz, this message translates to:
  /// **'Taomni tanlang'**
  String get chooseDish;

  /// No description provided for @additions.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shimchalar'**
  String get additions;

  /// No description provided for @mealSlotLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik ovqat'**
  String get mealSlotLabel;

  /// No description provided for @estimateNotice.
  ///
  /// In uz, this message translates to:
  /// **'AI bahosi — saqlashdan oldin tahrirlashingiz mumkin.'**
  String get estimateNotice;

  /// No description provided for @saveEntry.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash'**
  String get saveEntry;

  /// No description provided for @photoSaved.
  ///
  /// In uz, this message translates to:
  /// **'Foto tahlili kundalikka saqlandi'**
  String get photoSaved;

  /// No description provided for @imageRequired.
  ///
  /// In uz, this message translates to:
  /// **'Avval rasm tanlang'**
  String get imageRequired;

  /// No description provided for @lowConfidenceTitle.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa variantlar'**
  String get lowConfidenceTitle;

  /// No description provided for @candidateSelect.
  ///
  /// In uz, this message translates to:
  /// **'Taomni tanlang'**
  String get candidateSelect;

  /// No description provided for @planTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taomnoma'**
  String get planTitle;

  /// No description provided for @weekPlan.
  ///
  /// In uz, this message translates to:
  /// **'7 kun'**
  String get weekPlan;

  /// No description provided for @oneDay.
  ///
  /// In uz, this message translates to:
  /// **'1 kun'**
  String get oneDay;

  /// No description provided for @planRange.
  ///
  /// In uz, this message translates to:
  /// **'{start}–{end} · {kcal} kcal/kun'**
  String planRange(String start, String end, String kcal);

  /// No description provided for @dayLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kun {n}'**
  String dayLabel(int n);

  /// No description provided for @swap.
  ///
  /// In uz, this message translates to:
  /// **'Almashtirish'**
  String get swap;

  /// No description provided for @swapTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taomni almashtirish'**
  String get swapTitle;

  /// No description provided for @swapRandom.
  ///
  /// In uz, this message translates to:
  /// **'Tasodifiy almashtirish'**
  String get swapRandom;

  /// No description provided for @homeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Uyda'**
  String get homeLabel;

  /// No description provided for @orderLabel.
  ///
  /// In uz, this message translates to:
  /// **'Oshxonadan'**
  String get orderLabel;

  /// No description provided for @orderButton.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma qilish'**
  String get orderButton;

  /// No description provided for @shoppingList.
  ///
  /// In uz, this message translates to:
  /// **'Masalliqlar'**
  String get shoppingList;

  /// No description provided for @planIngredientsHint.
  ///
  /// In uz, this message translates to:
  /// **'Boringizdan taom yarating'**
  String get planIngredientsHint;

  /// No description provided for @orderStatusTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma holati'**
  String get orderStatusTitle;

  /// No description provided for @orderStatusPreparing.
  ///
  /// In uz, this message translates to:
  /// **'Tayyorlanmoqda'**
  String get orderStatusPreparing;

  /// No description provided for @orderStatusOnTheWay.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'lda'**
  String get orderStatusOnTheWay;

  /// No description provided for @orderStatusDelivered.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazildi'**
  String get orderStatusDelivered;

  /// No description provided for @orderStatusEta.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazish: {window}'**
  String orderStatusEta(String window);

  /// No description provided for @orderStatusEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Faol buyurtma yo\'q'**
  String get orderStatusEmptyTitle;

  /// No description provided for @orderStatusEmptyAction.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma berish'**
  String get orderStatusEmptyAction;

  /// No description provided for @appointmentTitle.
  ///
  /// In uz, this message translates to:
  /// **'Shifokor qabuli'**
  String get appointmentTitle;

  /// No description provided for @appointmentModeOnline.
  ///
  /// In uz, this message translates to:
  /// **'Onlayn'**
  String get appointmentModeOnline;

  /// No description provided for @appointmentModeClinic.
  ///
  /// In uz, this message translates to:
  /// **'Klinikada'**
  String get appointmentModeClinic;

  /// No description provided for @appointmentStatusConfirmed.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan'**
  String get appointmentStatusConfirmed;

  /// No description provided for @appointmentStatusPending.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmoqda'**
  String get appointmentStatusPending;

  /// No description provided for @appointmentEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Rejalashtirilgan qabul yo\'q'**
  String get appointmentEmptyTitle;

  /// No description provided for @appointmentEmptyAction.
  ///
  /// In uz, this message translates to:
  /// **'Qabulga yozilish'**
  String get appointmentEmptyAction;

  /// No description provided for @homeStatusError.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumotni yuklab bo\'lmadi'**
  String get homeStatusError;

  /// No description provided for @viewDetails.
  ///
  /// In uz, this message translates to:
  /// **'Batafsil'**
  String get viewDetails;

  /// No description provided for @planGeneratorTitle.
  ///
  /// In uz, this message translates to:
  /// **'Reja turi'**
  String get planGeneratorTitle;

  /// No description provided for @planGeneratorBody.
  ///
  /// In uz, this message translates to:
  /// **'Kunlar soni va afzalliklarni tanlang'**
  String get planGeneratorBody;

  /// No description provided for @generatePlan.
  ///
  /// In uz, this message translates to:
  /// **'Reja tuzish'**
  String get generatePlan;

  /// No description provided for @generatingPlan.
  ///
  /// In uz, this message translates to:
  /// **'Reja tuzilmoqda...'**
  String get generatingPlan;

  /// No description provided for @planLocked.
  ///
  /// In uz, this message translates to:
  /// **'7 kunlik reja, cheksiz almashtirish va masalliqlar Premium obunada mavjud.'**
  String get planLocked;

  /// No description provided for @dayTotal.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik: {actual} / {target} kcal'**
  String dayTotal(String actual, String target);

  /// No description provided for @withinTolerance.
  ///
  /// In uz, this message translates to:
  /// **'±5% ichida'**
  String get withinTolerance;

  /// No description provided for @groceriesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Masalliqlar'**
  String get groceriesTitle;

  /// No description provided for @planUpdated.
  ///
  /// In uz, this message translates to:
  /// **'Reja yangilandi'**
  String get planUpdated;

  /// No description provided for @noPlan.
  ///
  /// In uz, this message translates to:
  /// **'Faol reja yo\'q'**
  String get noPlan;

  /// No description provided for @planPremiumCta.
  ///
  /// In uz, this message translates to:
  /// **'Premiumni ochish'**
  String get planPremiumCta;

  /// No description provided for @marketTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazib berish · Urganch'**
  String get marketTitle;

  /// No description provided for @marketSearchHint.
  ///
  /// In uz, this message translates to:
  /// **'Taom yoki oshxona...'**
  String get marketSearchHint;

  /// No description provided for @filters.
  ///
  /// In uz, this message translates to:
  /// **'Filtrlar'**
  String get filters;

  /// No description provided for @allKitchens.
  ///
  /// In uz, this message translates to:
  /// **'Barcha oshxonalar'**
  String get allKitchens;

  /// No description provided for @addToCart.
  ///
  /// In uz, this message translates to:
  /// **'Savatga qo\'shish'**
  String get addToCart;

  /// No description provided for @cartTitle.
  ///
  /// In uz, this message translates to:
  /// **'Savat'**
  String get cartTitle;

  /// No description provided for @emptyCart.
  ///
  /// In uz, this message translates to:
  /// **'Savat bo\'sh'**
  String get emptyCart;

  /// No description provided for @subtotal.
  ///
  /// In uz, this message translates to:
  /// **'Mahsulotlar'**
  String get subtotal;

  /// No description provided for @deliveryFee.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazish'**
  String get deliveryFee;

  /// No description provided for @total.
  ///
  /// In uz, this message translates to:
  /// **'Jami'**
  String get total;

  /// No description provided for @checkout.
  ///
  /// In uz, this message translates to:
  /// **'Rasmiylashtirish'**
  String get checkout;

  /// No description provided for @addressLabel.
  ///
  /// In uz, this message translates to:
  /// **'Manzil'**
  String get addressLabel;

  /// No description provided for @deliveryZone.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazib berish zonasi'**
  String get deliveryZone;

  /// No description provided for @deliveryWindow.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazib berish vaqti'**
  String get deliveryWindow;

  /// No description provided for @windowAsap.
  ///
  /// In uz, this message translates to:
  /// **'Tez orada'**
  String get windowAsap;

  /// No description provided for @windowLunch.
  ///
  /// In uz, this message translates to:
  /// **'Tushlik'**
  String get windowLunch;

  /// No description provided for @windowDinner.
  ///
  /// In uz, this message translates to:
  /// **'Kechki ovqat'**
  String get windowDinner;

  /// No description provided for @commentLabel.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get commentLabel;

  /// No description provided for @paymentMethod.
  ///
  /// In uz, this message translates to:
  /// **'To\'lov usuli'**
  String get paymentMethod;

  /// No description provided for @payClick.
  ///
  /// In uz, this message translates to:
  /// **'Click'**
  String get payClick;

  /// No description provided for @payPayme.
  ///
  /// In uz, this message translates to:
  /// **'Payme'**
  String get payPayme;

  /// No description provided for @payUzcard.
  ///
  /// In uz, this message translates to:
  /// **'Uzcard'**
  String get payUzcard;

  /// No description provided for @payHumo.
  ///
  /// In uz, this message translates to:
  /// **'Humo'**
  String get payHumo;

  /// No description provided for @payCash.
  ///
  /// In uz, this message translates to:
  /// **'Olishda to\'lash'**
  String get payCash;

  /// No description provided for @confirmOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani tasdiqlash'**
  String get confirmOrder;

  /// No description provided for @orderPlaced.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma qabul qilindi'**
  String get orderPlaced;

  /// No description provided for @remainingStock.
  ///
  /// In uz, this message translates to:
  /// **'Qoldi: {count}'**
  String remainingStock(int count);

  /// No description provided for @ordersTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get ordersTitle;

  /// No description provided for @orderActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get orderActive;

  /// No description provided for @orderDelivered.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazilgan'**
  String get orderDelivered;

  /// No description provided for @orderCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get orderCancelled;

  /// No description provided for @orderEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma topilmadi'**
  String get orderEmpty;

  /// No description provided for @statusPending.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmoqda'**
  String get statusPending;

  /// No description provided for @statusConfirmed.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlandi'**
  String get statusConfirmed;

  /// No description provided for @statusPreparing.
  ///
  /// In uz, this message translates to:
  /// **'Tayyorlanmoqda'**
  String get statusPreparing;

  /// No description provided for @statusReady.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get statusReady;

  /// No description provided for @statusOutForDelivery.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazilmoqda'**
  String get statusOutForDelivery;

  /// No description provided for @statusDelivered.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazildi'**
  String get statusDelivered;

  /// No description provided for @statusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get statusCancelled;

  /// No description provided for @statusRejected.
  ///
  /// In uz, this message translates to:
  /// **'Rad etildi'**
  String get statusRejected;

  /// No description provided for @profileTitle.
  ///
  /// In uz, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// No description provided for @profileEdit.
  ///
  /// In uz, this message translates to:
  /// **'Profilni tahrirlash'**
  String get profileEdit;

  /// No description provided for @subscriptionLabel.
  ///
  /// In uz, this message translates to:
  /// **'Obuna'**
  String get subscriptionLabel;

  /// No description provided for @subscriptionPremium.
  ///
  /// In uz, this message translates to:
  /// **'Premium faol'**
  String get subscriptionPremium;

  /// No description provided for @subscriptionFree.
  ///
  /// In uz, this message translates to:
  /// **'Bepul tarif'**
  String get subscriptionFree;

  /// No description provided for @upgradePremium.
  ///
  /// In uz, this message translates to:
  /// **'Premiumga o\'tish'**
  String get upgradePremium;

  /// No description provided for @dishesLabel.
  ///
  /// In uz, this message translates to:
  /// **'Taomlar bazasi'**
  String get dishesLabel;

  /// No description provided for @dietitiansLabel.
  ///
  /// In uz, this message translates to:
  /// **'Dietologlar'**
  String get dietitiansLabel;

  /// No description provided for @historyLabel.
  ///
  /// In uz, this message translates to:
  /// **'Tarix'**
  String get historyLabel;

  /// No description provided for @ordersLabel.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get ordersLabel;

  /// No description provided for @languageLabel.
  ///
  /// In uz, this message translates to:
  /// **'Til'**
  String get languageLabel;

  /// No description provided for @languageUz.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha'**
  String get languageUz;

  /// No description provided for @premiumPrice.
  ///
  /// In uz, this message translates to:
  /// **'39 000 so\'m/oy'**
  String get premiumPrice;

  /// No description provided for @premiumBenefits.
  ///
  /// In uz, this message translates to:
  /// **'7 kunlik AI reja, cheksiz almashtirish, aqlli masalliqlar va oila rejimi.'**
  String get premiumBenefits;

  /// No description provided for @premiumBillingNote.
  ///
  /// In uz, this message translates to:
  /// **'Har oy avtomatik yangilanadi. Istalgan vaqtda bekor qilishingiz mumkin.'**
  String get premiumBillingNote;

  /// No description provided for @premiumCta.
  ///
  /// In uz, this message translates to:
  /// **'Premiumni boshlash'**
  String get premiumCta;

  /// No description provided for @premiumMockSuccess.
  ///
  /// In uz, this message translates to:
  /// **'Premium sinov rejimida yoqildi'**
  String get premiumMockSuccess;

  /// No description provided for @paywallClose.
  ///
  /// In uz, this message translates to:
  /// **'Keyinroq'**
  String get paywallClose;

  /// No description provided for @editTargetsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik me\'yorlar'**
  String get editTargetsTitle;

  /// No description provided for @manualKcal.
  ///
  /// In uz, this message translates to:
  /// **'Kaloriya (kcal)'**
  String get manualKcal;

  /// No description provided for @manualProtein.
  ///
  /// In uz, this message translates to:
  /// **'Oqsil (g)'**
  String get manualProtein;

  /// No description provided for @manualFat.
  ///
  /// In uz, this message translates to:
  /// **'Yog\' (g)'**
  String get manualFat;

  /// No description provided for @manualCarbs.
  ///
  /// In uz, this message translates to:
  /// **'Uglevod (g)'**
  String get manualCarbs;

  /// No description provided for @manualWater.
  ///
  /// In uz, this message translates to:
  /// **'Suv (ml)'**
  String get manualWater;

  /// No description provided for @clearOverrides.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik hisobga qaytish'**
  String get clearOverrides;

  /// No description provided for @targetsSaved.
  ///
  /// In uz, this message translates to:
  /// **'Me\'yorlar saqlandi'**
  String get targetsSaved;

  /// No description provided for @targetsInfo.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'lda kiritilgan qiymatlar avtomatik hisobdan ustun turadi.'**
  String get targetsInfo;

  /// No description provided for @portalComingSoon.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'lim keyingi bosqichda to\'liq ishga tushadi.'**
  String get portalComingSoon;

  /// No description provided for @roleKitchenOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get roleKitchenOrders;

  /// No description provided for @roleKitchenMenu.
  ///
  /// In uz, this message translates to:
  /// **'Menyu'**
  String get roleKitchenMenu;

  /// No description provided for @roleKitchenReports.
  ///
  /// In uz, this message translates to:
  /// **'Hisobot'**
  String get roleKitchenReports;

  /// No description provided for @roleDietitianClients.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar'**
  String get roleDietitianClients;

  /// No description provided for @roleDietitianConsultations.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiyalar'**
  String get roleDietitianConsultations;

  /// No description provided for @roleB2bEmployees.
  ///
  /// In uz, this message translates to:
  /// **'Xodimlar'**
  String get roleB2bEmployees;

  /// No description provided for @roleB2bOrders.
  ///
  /// In uz, this message translates to:
  /// **'Ommaviy buyurtma'**
  String get roleB2bOrders;

  /// No description provided for @roleB2bHistory.
  ///
  /// In uz, this message translates to:
  /// **'Tarix'**
  String get roleB2bHistory;

  /// No description provided for @roleAdminAnalytics.
  ///
  /// In uz, this message translates to:
  /// **'Tahlil'**
  String get roleAdminAnalytics;

  /// No description provided for @roleAdminDishes.
  ///
  /// In uz, this message translates to:
  /// **'Taomlar'**
  String get roleAdminDishes;

  /// No description provided for @roleAdminPartners.
  ///
  /// In uz, this message translates to:
  /// **'Hamkorlar'**
  String get roleAdminPartners;

  /// No description provided for @roleAdminSettings.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar'**
  String get roleAdminSettings;

  /// No description provided for @roleProfile.
  ///
  /// In uz, this message translates to:
  /// **'Profil'**
  String get roleProfile;

  /// No description provided for @orDividerLower.
  ///
  /// In uz, this message translates to:
  /// **'yoki'**
  String get orDividerLower;

  /// No description provided for @resendIn.
  ///
  /// In uz, this message translates to:
  /// **'Qayta yuborish: {seconds}s'**
  String resendIn(int seconds);

  /// No description provided for @otpSent.
  ///
  /// In uz, this message translates to:
  /// **'Kod yuborildi'**
  String get otpSent;

  /// No description provided for @loginWithPassword.
  ///
  /// In uz, this message translates to:
  /// **'Parol bilan kirish'**
  String get loginWithPassword;

  /// No description provided for @phoneExample.
  ///
  /// In uz, this message translates to:
  /// **'+998 90-123-45-67'**
  String get phoneExample;

  /// No description provided for @consentRequired.
  ///
  /// In uz, this message translates to:
  /// **'Foydalanish shartlariga rozilik bildiring'**
  String get consentRequired;

  /// No description provided for @pilotInviteHint.
  ///
  /// In uz, this message translates to:
  /// **'Beta davrida taklif kodi talab qilinadi.'**
  String get pilotInviteHint;

  /// No description provided for @demoAccessTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sinov hisobi'**
  String get demoAccessTitle;

  /// No description provided for @demoUse.
  ///
  /// In uz, this message translates to:
  /// **'Sinov hisobidan foydalanish'**
  String get demoUse;

  /// No description provided for @inviteHow.
  ///
  /// In uz, this message translates to:
  /// **'Taklif kodi yo\'qmi?'**
  String get inviteHow;

  /// No description provided for @waitlistSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Urganchda ochilganda sizga xabar beramiz.'**
  String get waitlistSubtitle;

  /// No description provided for @step1Title.
  ///
  /// In uz, this message translates to:
  /// **'Asosiy ma\'lumotlar'**
  String get step1Title;

  /// No description provided for @step2Title.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad'**
  String get step2Title;

  /// No description provided for @step3Title.
  ///
  /// In uz, this message translates to:
  /// **'Ovqatlanish afzalliklari'**
  String get step3Title;

  /// No description provided for @step4Title.
  ///
  /// In uz, this message translates to:
  /// **'Odatlar va budjet'**
  String get step4Title;

  /// No description provided for @step5Title.
  ///
  /// In uz, this message translates to:
  /// **'Xonadon'**
  String get step5Title;

  /// No description provided for @restrictionGluten.
  ///
  /// In uz, this message translates to:
  /// **'Gluten'**
  String get restrictionGluten;

  /// No description provided for @restrictionLactose.
  ///
  /// In uz, this message translates to:
  /// **'Laktoza'**
  String get restrictionLactose;

  /// No description provided for @restrictionNuts.
  ///
  /// In uz, this message translates to:
  /// **'Yong\'oq'**
  String get restrictionNuts;

  /// No description provided for @restrictionEggs.
  ///
  /// In uz, this message translates to:
  /// **'Tuxum'**
  String get restrictionEggs;

  /// No description provided for @restrictionFish.
  ///
  /// In uz, this message translates to:
  /// **'Baliq'**
  String get restrictionFish;

  /// No description provided for @restrictionVegetarian.
  ///
  /// In uz, this message translates to:
  /// **'Vegetarian'**
  String get restrictionVegetarian;

  /// No description provided for @addDisliked.
  ///
  /// In uz, this message translates to:
  /// **'Mahsulot qo\'shish'**
  String get addDisliked;

  /// No description provided for @activitySedentaryDesc.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'p o\'tiraman, kam harakat'**
  String get activitySedentaryDesc;

  /// No description provided for @activityLightDesc.
  ///
  /// In uz, this message translates to:
  /// **'Kunda oz harakat, asosan o\'tirib ishlayman'**
  String get activityLightDesc;

  /// No description provided for @activityModerateDesc.
  ///
  /// In uz, this message translates to:
  /// **'Kunda o\'rtacha harakat'**
  String get activityModerateDesc;

  /// No description provided for @activityActiveDesc.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'p harakatlanadigan kundalik ish'**
  String get activityActiveDesc;

  /// No description provided for @activityVeryActiveDesc.
  ///
  /// In uz, this message translates to:
  /// **'Juda faol kunlik ish'**
  String get activityVeryActiveDesc;

  /// No description provided for @weeklyPace.
  ///
  /// In uz, this message translates to:
  /// **'Taxminan {kg} kg/hafta'**
  String weeklyPace(String kg);

  /// No description provided for @invalidAge.
  ///
  /// In uz, this message translates to:
  /// **'Yosh 14 yoki undan katta bo\'lsin'**
  String get invalidAge;

  /// No description provided for @invalidHeight.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'y 100–250 sm orasida bo\'lsin'**
  String get invalidHeight;

  /// No description provided for @invalidWeight.
  ///
  /// In uz, this message translates to:
  /// **'Vazn 30–300 kg orasida bo\'lsin'**
  String get invalidWeight;

  /// No description provided for @householdHint.
  ///
  /// In uz, this message translates to:
  /// **'Retsept va masalliqlar shu songa moslanadi.'**
  String get householdHint;

  /// No description provided for @calculatedTargets.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik hisoblangan'**
  String get calculatedTargets;

  /// No description provided for @favoriteAdded.
  ///
  /// In uz, this message translates to:
  /// **'Sevimlilarga qo\'shildi'**
  String get favoriteAdded;

  /// No description provided for @removeFavorite.
  ///
  /// In uz, this message translates to:
  /// **'Sevimlilardan olib tashlash'**
  String get removeFavorite;

  /// No description provided for @favoritesEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Sevimli taomlar yo\'q'**
  String get favoritesEmpty;

  /// No description provided for @searchNoResults.
  ///
  /// In uz, this message translates to:
  /// **'Natija topilmadi'**
  String get searchNoResults;

  /// No description provided for @filtersTitle.
  ///
  /// In uz, this message translates to:
  /// **'Filtrlar'**
  String get filtersTitle;

  /// No description provided for @verifiedOnly.
  ///
  /// In uz, this message translates to:
  /// **'Faqat tasdiqlangan'**
  String get verifiedOnly;

  /// No description provided for @excludeAllergens.
  ///
  /// In uz, this message translates to:
  /// **'Allergenlarni chiqarib tashlash'**
  String get excludeAllergens;

  /// No description provided for @applyFilters.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'llash'**
  String get applyFilters;

  /// No description provided for @resetFilters.
  ///
  /// In uz, this message translates to:
  /// **'Tozalash'**
  String get resetFilters;

  /// No description provided for @categoryDessert.
  ///
  /// In uz, this message translates to:
  /// **'Pishiriq'**
  String get categoryDessert;

  /// No description provided for @categorySnack.
  ///
  /// In uz, this message translates to:
  /// **'Tamaddi'**
  String get categorySnack;

  /// No description provided for @portion.
  ///
  /// In uz, this message translates to:
  /// **'Porsiya'**
  String get portion;

  /// No description provided for @piece.
  ///
  /// In uz, this message translates to:
  /// **'dona'**
  String get piece;

  /// No description provided for @bowl.
  ///
  /// In uz, this message translates to:
  /// **'kosa'**
  String get bowl;

  /// No description provided for @slice.
  ///
  /// In uz, this message translates to:
  /// **'bo\'lak'**
  String get slice;

  /// No description provided for @priceApprox.
  ///
  /// In uz, this message translates to:
  /// **'Taxminiy narx'**
  String get priceApprox;

  /// No description provided for @localAvailable.
  ///
  /// In uz, this message translates to:
  /// **'Mahalliy mavjud'**
  String get localAvailable;

  /// No description provided for @seasonality.
  ///
  /// In uz, this message translates to:
  /// **'Mavsumiylik'**
  String get seasonality;

  /// No description provided for @chooseSlot.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi ovqatga?'**
  String get chooseSlot;

  /// No description provided for @dishNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Taom topilmadi'**
  String get dishNotFound;

  /// No description provided for @searchIngredients.
  ///
  /// In uz, this message translates to:
  /// **'Masalliq qidirish'**
  String get searchIngredients;

  /// No description provided for @ingredientWeight.
  ///
  /// In uz, this message translates to:
  /// **'Miqdor (g)'**
  String get ingredientWeight;

  /// No description provided for @addIngredient.
  ///
  /// In uz, this message translates to:
  /// **'Masalliq qo\'shish'**
  String get addIngredient;

  /// No description provided for @recipeName.
  ///
  /// In uz, this message translates to:
  /// **'Retsept nomi'**
  String get recipeName;

  /// No description provided for @servings.
  ///
  /// In uz, this message translates to:
  /// **'Porsiya soni'**
  String get servings;

  /// No description provided for @nutritionPreview.
  ///
  /// In uz, this message translates to:
  /// **'Ozuqaviy qiymat'**
  String get nutritionPreview;

  /// No description provided for @perServing.
  ///
  /// In uz, this message translates to:
  /// **'1 porsiya uchun'**
  String get perServing;

  /// No description provided for @saveRecipe.
  ///
  /// In uz, this message translates to:
  /// **'Retseptni saqlash'**
  String get saveRecipe;

  /// No description provided for @recipeSaved.
  ///
  /// In uz, this message translates to:
  /// **'Retsept saqlandi'**
  String get recipeSaved;

  /// No description provided for @myRecipesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsiy retseptlar'**
  String get myRecipesTitle;

  /// No description provided for @noRecipes.
  ///
  /// In uz, this message translates to:
  /// **'Hali shaxsiy retsept yo\'q'**
  String get noRecipes;

  /// No description provided for @createRecipe.
  ///
  /// In uz, this message translates to:
  /// **'Retsept yaratish'**
  String get createRecipe;

  /// No description provided for @deleteRecipeConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Retsept o\'chirilsinmi?'**
  String get deleteRecipeConfirm;

  /// No description provided for @recipeStepsHint.
  ///
  /// In uz, this message translates to:
  /// **'Har bir qadamni alohida yozing'**
  String get recipeStepsHint;

  /// No description provided for @addStep.
  ///
  /// In uz, this message translates to:
  /// **'Qadam qo\'shish'**
  String get addStep;

  /// No description provided for @remove.
  ///
  /// In uz, this message translates to:
  /// **'Olib tashlash'**
  String get remove;

  /// No description provided for @unitLabel.
  ///
  /// In uz, this message translates to:
  /// **'Birlik'**
  String get unitLabel;

  /// No description provided for @photoTakeNew.
  ///
  /// In uz, this message translates to:
  /// **'Qayta suratga olish'**
  String get photoTakeNew;

  /// No description provided for @photoNoteHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: yog\'i kam, 2 porsiya'**
  String get photoNoteHint;

  /// No description provided for @cameraPermission.
  ///
  /// In uz, this message translates to:
  /// **'Kamera yoki galereyaga ruxsat kerak'**
  String get cameraPermission;

  /// No description provided for @imagePickFailed.
  ///
  /// In uz, this message translates to:
  /// **'Rasm tanlab bo\'lmadi'**
  String get imagePickFailed;

  /// No description provided for @photoTrialHint.
  ///
  /// In uz, this message translates to:
  /// **'Premium obunada AI foto tahlili kvotasi cheksiz'**
  String get photoTrialHint;

  /// No description provided for @confidenceLow.
  ///
  /// In uz, this message translates to:
  /// **'Ishonch past — taomni tekshiring'**
  String get confidenceLow;

  /// No description provided for @dishSearchForPhoto.
  ///
  /// In uz, this message translates to:
  /// **'Taomni qidirish'**
  String get dishSearchForPhoto;

  /// No description provided for @selected.
  ///
  /// In uz, this message translates to:
  /// **'Tanlangan'**
  String get selected;

  /// No description provided for @notSelected.
  ///
  /// In uz, this message translates to:
  /// **'Tanlanmagan'**
  String get notSelected;

  /// No description provided for @planPreferencesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Reja afzalliklari'**
  String get planPreferencesTitle;

  /// No description provided for @regenerate.
  ///
  /// In uz, this message translates to:
  /// **'Qayta tuzish'**
  String get regenerate;

  /// No description provided for @regenerateConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Rejani qayta tuzilsinmi?'**
  String get regenerateConfirm;

  /// No description provided for @noAlternatives.
  ///
  /// In uz, this message translates to:
  /// **'Mos variant yo\'q'**
  String get noAlternatives;

  /// No description provided for @orderSheetTitle.
  ///
  /// In uz, this message translates to:
  /// **'Oshxona menyusidan tanlash'**
  String get orderSheetTitle;

  /// No description provided for @orderExternal.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmaga o\'tish'**
  String get orderExternal;

  /// No description provided for @groceryEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Masalliqlar yo\'q'**
  String get groceryEmpty;

  /// No description provided for @mixThem.
  ///
  /// In uz, this message translates to:
  /// **'Aralashtirish'**
  String get mixThem;

  /// No description provided for @mixThemTitle.
  ///
  /// In uz, this message translates to:
  /// **'AI taom g\'oyalari'**
  String get mixThemTitle;

  /// No description provided for @mixThemLoading.
  ///
  /// In uz, this message translates to:
  /// **'Taom g\'oyalari tayyorlanmoqda...'**
  String get mixThemLoading;

  /// No description provided for @mixThemPrompt.
  ///
  /// In uz, this message translates to:
  /// **'Quyidagi masalliqlardan tayyorlash mumkin bo\'lgan 3 ta sog\'lom taom g\'oyasini taklif qiling: {ingredients}. Mening sog\'lig\'im, kasalliklarim, allergiyalarim va yoqtirmaydigan mahsulotlarimni albatta hisobga oling.'**
  String mixThemPrompt(String ingredients);

  /// No description provided for @mixThemConditionsLabel.
  ///
  /// In uz, this message translates to:
  /// **'Sog\'liq holatlari'**
  String get mixThemConditionsLabel;

  /// No description provided for @groceryRemaining.
  ///
  /// In uz, this message translates to:
  /// **'Qolgan'**
  String get groceryRemaining;

  /// No description provided for @familySize.
  ///
  /// In uz, this message translates to:
  /// **'Oila a\'zolari soni'**
  String get familySize;

  /// No description provided for @confirmTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get confirmTitle;

  /// No description provided for @confirm.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get confirm;

  /// No description provided for @yes.
  ///
  /// In uz, this message translates to:
  /// **'Ha'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'q'**
  String get no;

  /// No description provided for @lockedFeature.
  ///
  /// In uz, this message translates to:
  /// **'Bu funksiya Premium obunada mavjud'**
  String get lockedFeature;

  /// No description provided for @cartItemAdded.
  ///
  /// In uz, this message translates to:
  /// **'Savatga qo\'shildi'**
  String get cartItemAdded;

  /// No description provided for @cartItemRemoved.
  ///
  /// In uz, this message translates to:
  /// **'Savatdan olib tashlandi'**
  String get cartItemRemoved;

  /// No description provided for @checkoutTitle.
  ///
  /// In uz, this message translates to:
  /// **'Rasmiylashtirish'**
  String get checkoutTitle;

  /// No description provided for @orderSuccessTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma qabul qilindi'**
  String get orderSuccessTitle;

  /// No description provided for @orderSuccessBody.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma raqami: {id}'**
  String orderSuccessBody(String id);

  /// No description provided for @viewOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani ko\'rish'**
  String get viewOrder;

  /// No description provided for @backToMarket.
  ///
  /// In uz, this message translates to:
  /// **'Menyuga qaytish'**
  String get backToMarket;

  /// No description provided for @minProtein.
  ///
  /// In uz, this message translates to:
  /// **'Oqsil (kamida g)'**
  String get minProtein;

  /// No description provided for @kcalRange.
  ///
  /// In uz, this message translates to:
  /// **'Kaloriya (porsiya)'**
  String get kcalRange;

  /// No description provided for @minPrice.
  ///
  /// In uz, this message translates to:
  /// **'Eng kam narx (so\'m)'**
  String get minPrice;

  /// No description provided for @maxPrice.
  ///
  /// In uz, this message translates to:
  /// **'Eng yuqori narx (so\'m)'**
  String get maxPrice;

  /// No description provided for @sortBy.
  ///
  /// In uz, this message translates to:
  /// **'Saralash'**
  String get sortBy;

  /// No description provided for @sortFit.
  ///
  /// In uz, this message translates to:
  /// **'Mos makro'**
  String get sortFit;

  /// No description provided for @sortPrice.
  ///
  /// In uz, this message translates to:
  /// **'Narx'**
  String get sortPrice;

  /// No description provided for @sortTime.
  ///
  /// In uz, this message translates to:
  /// **'Vaqt'**
  String get sortTime;

  /// No description provided for @sortRating.
  ///
  /// In uz, this message translates to:
  /// **'Reyting'**
  String get sortRating;

  /// No description provided for @fitToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugungi makrolarimga mos'**
  String get fitToday;

  /// No description provided for @budgetFit.
  ///
  /// In uz, this message translates to:
  /// **'Budjetga mos'**
  String get budgetFit;

  /// No description provided for @deliveryTime.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazish vaqti'**
  String get deliveryTime;

  /// No description provided for @minRating.
  ///
  /// In uz, this message translates to:
  /// **'Reyting (kamida)'**
  String get minRating;

  /// No description provided for @kitchensTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hamkor oshxonalar'**
  String get kitchensTitle;

  /// No description provided for @menuTitle.
  ///
  /// In uz, this message translates to:
  /// **'Menyu'**
  String get menuTitle;

  /// No description provided for @itemDetails.
  ///
  /// In uz, this message translates to:
  /// **'Taom tafsiloti'**
  String get itemDetails;

  /// No description provided for @qtyLabel.
  ///
  /// In uz, this message translates to:
  /// **'Miqdor'**
  String get qtyLabel;

  /// No description provided for @addressHint.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'cha, uy, xonadon'**
  String get addressHint;

  /// No description provided for @orderCommentHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: piyozsiz'**
  String get orderCommentHint;

  /// No description provided for @orderTimeline.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bosqichlari'**
  String get orderTimeline;

  /// No description provided for @orderCancelConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bekor qilinsinmi?'**
  String get orderCancelConfirm;

  /// No description provided for @orderCancelledSuccess.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bekor qilindi'**
  String get orderCancelledSuccess;

  /// No description provided for @orderSupportNote.
  ///
  /// In uz, this message translates to:
  /// **'Muammo haqida'**
  String get orderSupportNote;

  /// No description provided for @supportNoteSent.
  ///
  /// In uz, this message translates to:
  /// **'Izoh yuborildi'**
  String get supportNoteSent;

  /// No description provided for @autoLogged.
  ///
  /// In uz, this message translates to:
  /// **'Kundalikka avtomatik qo\'shildi'**
  String get autoLogged;

  /// No description provided for @rateOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani baholang'**
  String get rateOrder;

  /// No description provided for @portionAccuracy.
  ///
  /// In uz, this message translates to:
  /// **'Porsiya aniqligi: vazn va sifat yorliqdagiga mos keldi'**
  String get portionAccuracy;

  /// No description provided for @reviewComment.
  ///
  /// In uz, this message translates to:
  /// **'Sharh (ixtiyoriy)'**
  String get reviewComment;

  /// No description provided for @submitReview.
  ///
  /// In uz, this message translates to:
  /// **'Sharhni yuborish'**
  String get submitReview;

  /// No description provided for @reviewThanks.
  ///
  /// In uz, this message translates to:
  /// **'Sharh uchun rahmat'**
  String get reviewThanks;

  /// No description provided for @orderItems.
  ///
  /// In uz, this message translates to:
  /// **'Taomlar'**
  String get orderItems;

  /// No description provided for @orderAddress.
  ///
  /// In uz, this message translates to:
  /// **'Manzil'**
  String get orderAddress;

  /// No description provided for @paymentLabel.
  ///
  /// In uz, this message translates to:
  /// **'To\'lov'**
  String get paymentLabel;

  /// No description provided for @orderNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma topilmadi'**
  String get orderNotFound;

  /// No description provided for @activeOrders.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get activeOrders;

  /// No description provided for @pastOrders.
  ///
  /// In uz, this message translates to:
  /// **'Tarix'**
  String get pastOrders;

  /// No description provided for @unavailable.
  ///
  /// In uz, this message translates to:
  /// **'Mavjud emas'**
  String get unavailable;

  /// No description provided for @outOfStock.
  ///
  /// In uz, this message translates to:
  /// **'Qolmagan'**
  String get outOfStock;

  /// No description provided for @ingredientsLabel.
  ///
  /// In uz, this message translates to:
  /// **'Tarkibi'**
  String get ingredientsLabel;

  /// No description provided for @personalInfo.
  ///
  /// In uz, this message translates to:
  /// **'Bio ma\'lumotlar'**
  String get personalInfo;

  /// No description provided for @weightHistory.
  ///
  /// In uz, this message translates to:
  /// **'Vazn tarixi'**
  String get weightHistory;

  /// No description provided for @addWeight.
  ///
  /// In uz, this message translates to:
  /// **'Vazn qo\'shish'**
  String get addWeight;

  /// No description provided for @weightKgLabel.
  ///
  /// In uz, this message translates to:
  /// **'Vazn (kg)'**
  String get weightKgLabel;

  /// No description provided for @weightNote.
  ///
  /// In uz, this message translates to:
  /// **'Izoh (ixtiyoriy)'**
  String get weightNote;

  /// No description provided for @weightSaved.
  ///
  /// In uz, this message translates to:
  /// **'Vazn qayd etildi'**
  String get weightSaved;

  /// No description provided for @progressToGoal.
  ///
  /// In uz, this message translates to:
  /// **'Maqsadgacha'**
  String get progressToGoal;

  /// No description provided for @startWeight.
  ///
  /// In uz, this message translates to:
  /// **'Boshlang\'ich vazn'**
  String get startWeight;

  /// No description provided for @targetWeight.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad vazn'**
  String get targetWeight;

  /// No description provided for @noWeights.
  ///
  /// In uz, this message translates to:
  /// **'Vazn yozuvlari yo\'q'**
  String get noWeights;

  /// No description provided for @manageSubscription.
  ///
  /// In uz, this message translates to:
  /// **'Obunani boshqarish'**
  String get manageSubscription;

  /// No description provided for @cancelSubscription.
  ///
  /// In uz, this message translates to:
  /// **'Obunani bekor qilish'**
  String get cancelSubscription;

  /// No description provided for @cancelSubscriptionConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Premium obuna bekor qilinsinmi?'**
  String get cancelSubscriptionConfirm;

  /// No description provided for @subscriptionCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Obuna bekor qilindi'**
  String get subscriptionCancelled;

  /// No description provided for @renewsOn.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi to\'lov: {date}'**
  String renewsOn(String date);

  /// No description provided for @premiumActive.
  ///
  /// In uz, this message translates to:
  /// **'Premium faol'**
  String get premiumActive;

  /// No description provided for @dietitianListTitle.
  ///
  /// In uz, this message translates to:
  /// **'Dietologlar'**
  String get dietitianListTitle;

  /// No description provided for @dietitianBooking.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiyaga yozilish'**
  String get dietitianBooking;

  /// No description provided for @dietitianPrice.
  ///
  /// In uz, this message translates to:
  /// **'Narx: {price}'**
  String dietitianPrice(String price);

  /// No description provided for @consentLabelText.
  ///
  /// In uz, this message translates to:
  /// **'Biometrik va kundalik ma\'lumotlarimni dietolog bilan ulashishga roziman'**
  String get consentLabelText;

  /// No description provided for @consentRequiredError.
  ///
  /// In uz, this message translates to:
  /// **'Avval rozilikni tasdiqlang'**
  String get consentRequiredError;

  /// No description provided for @bookConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Yozilish'**
  String get bookConsultation;

  /// No description provided for @consultationBooked.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiya band qilindi'**
  String get consultationBooked;

  /// No description provided for @myConsultations.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiyalarim'**
  String get myConsultations;

  /// No description provided for @noConsultations.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiya yo\'q'**
  String get noConsultations;

  /// No description provided for @consentManagement.
  ///
  /// In uz, this message translates to:
  /// **'Roziliklar'**
  String get consentManagement;

  /// No description provided for @revokeConsent.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get revokeConsent;

  /// No description provided for @revokeConsentConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Rozilik bekor qilinsinmi?'**
  String get revokeConsentConfirm;

  /// No description provided for @consentRevoked.
  ///
  /// In uz, this message translates to:
  /// **'Rozilik bekor qilindi'**
  String get consentRevoked;

  /// No description provided for @activeConsents.
  ///
  /// In uz, this message translates to:
  /// **'Faol roziliklar'**
  String get activeConsents;

  /// No description provided for @noConsents.
  ///
  /// In uz, this message translates to:
  /// **'Faol rozilik yo\'q'**
  String get noConsents;

  /// No description provided for @selectDate.
  ///
  /// In uz, this message translates to:
  /// **'Sana tanlang'**
  String get selectDate;

  /// No description provided for @selectTime.
  ///
  /// In uz, this message translates to:
  /// **'Vaqt tanlang'**
  String get selectTime;

  /// No description provided for @dietitianSpecialty.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalish'**
  String get dietitianSpecialty;

  /// No description provided for @logoutConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Hisobdan chiqilsinmi?'**
  String get logoutConfirm;

  /// No description provided for @languageEnglishSoon.
  ///
  /// In uz, this message translates to:
  /// **'English (Tez orada)'**
  String get languageEnglishSoon;

  /// No description provided for @profileSaved.
  ///
  /// In uz, this message translates to:
  /// **'Profil yangilandi'**
  String get profileSaved;

  /// No description provided for @editProfileTitle.
  ///
  /// In uz, this message translates to:
  /// **'Profilni tahrirlash'**
  String get editProfileTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar'**
  String get settingsTitle;

  /// No description provided for @autoTargets.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik me\'yor'**
  String get autoTargets;

  /// No description provided for @manualTargets.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'lda kiritilgan'**
  String get manualTargets;

  /// No description provided for @minKcalWarning.
  ///
  /// In uz, this message translates to:
  /// **'Kaloriya 1200 kcal dan past bo\'lmasligi tavsiya etiladi'**
  String get minKcalWarning;

  /// No description provided for @invalidNumber.
  ///
  /// In uz, this message translates to:
  /// **'To\'g\'ri son kiriting'**
  String get invalidNumber;

  /// No description provided for @roleLabel.
  ///
  /// In uz, this message translates to:
  /// **'Rol'**
  String get roleLabel;

  /// No description provided for @memberSince.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdan o\'tgan: {date}'**
  String memberSince(String date);

  /// No description provided for @subscriptionUntil.
  ///
  /// In uz, this message translates to:
  /// **'Amal qiladi: {date}'**
  String subscriptionUntil(String date);

  /// No description provided for @trialMockNote.
  ///
  /// In uz, this message translates to:
  /// **'Sinov rejimida to\'lov simulyatsiya qilinadi.'**
  String get trialMockNote;

  /// No description provided for @payMethod.
  ///
  /// In uz, this message translates to:
  /// **'To\'lov usuli'**
  String get payMethod;

  /// No description provided for @subscriptionSuccess.
  ///
  /// In uz, this message translates to:
  /// **'Premium faollashtirildi'**
  String get subscriptionSuccess;

  /// No description provided for @kitchenQueue.
  ///
  /// In uz, this message translates to:
  /// **'Navbat'**
  String get kitchenQueue;

  /// No description provided for @kitchenNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get kitchenNew;

  /// No description provided for @kitchenPreparing.
  ///
  /// In uz, this message translates to:
  /// **'Tayyorlanmoqda'**
  String get kitchenPreparing;

  /// No description provided for @kitchenReady.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get kitchenReady;

  /// No description provided for @kitchenDelivering.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazilmoqda'**
  String get kitchenDelivering;

  /// No description provided for @kitchenHistory.
  ///
  /// In uz, this message translates to:
  /// **'Tarix'**
  String get kitchenHistory;

  /// No description provided for @acceptOrder.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilish'**
  String get acceptOrder;

  /// No description provided for @rejectOrder.
  ///
  /// In uz, this message translates to:
  /// **'Rad etish'**
  String get rejectOrder;

  /// No description provided for @rejectReason.
  ///
  /// In uz, this message translates to:
  /// **'Rad etish sababi'**
  String get rejectReason;

  /// No description provided for @rejectReasonRequired.
  ///
  /// In uz, this message translates to:
  /// **'Sababni kiriting'**
  String get rejectReasonRequired;

  /// No description provided for @startPreparing.
  ///
  /// In uz, this message translates to:
  /// **'Tayyorlashni boshlash'**
  String get startPreparing;

  /// No description provided for @markReady.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor deb belgilash'**
  String get markReady;

  /// No description provided for @handToDelivery.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazishga topshirish'**
  String get handToDelivery;

  /// No description provided for @markDelivered.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazildi deb belgilash'**
  String get markDelivered;

  /// No description provided for @packingLabel.
  ///
  /// In uz, this message translates to:
  /// **'Qadoqlash yorlig\'i'**
  String get packingLabel;

  /// No description provided for @printShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish / Chop etish'**
  String get printShare;

  /// No description provided for @customerLabel.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get customerLabel;

  /// No description provided for @allergensWarning.
  ///
  /// In uz, this message translates to:
  /// **'Allergenlar'**
  String get allergensWarning;

  /// No description provided for @noOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yo\'q'**
  String get noOrders;

  /// No description provided for @menuItemsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Menyu taomlari'**
  String get menuItemsTitle;

  /// No description provided for @newDish.
  ///
  /// In uz, this message translates to:
  /// **'Yangi taom'**
  String get newDish;

  /// No description provided for @editDish.
  ///
  /// In uz, this message translates to:
  /// **'Taomni tahrirlash'**
  String get editDish;

  /// No description provided for @dishName.
  ///
  /// In uz, this message translates to:
  /// **'Taom nomi'**
  String get dishName;

  /// No description provided for @kcalLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kaloriya'**
  String get kcalLabel;

  /// No description provided for @ingredientsList.
  ///
  /// In uz, this message translates to:
  /// **'Masalliqlar (vergul bilan)'**
  String get ingredientsList;

  /// No description provided for @allergensList.
  ///
  /// In uz, this message translates to:
  /// **'Allergenlar (vergul bilan)'**
  String get allergensList;

  /// No description provided for @priceUzsLabel.
  ///
  /// In uz, this message translates to:
  /// **'Narx (so\'m)'**
  String get priceUzsLabel;

  /// No description provided for @dailyStock.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik zaxira'**
  String get dailyStock;

  /// No description provided for @activeToggle.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get activeToggle;

  /// No description provided for @cloneFromDb.
  ///
  /// In uz, this message translates to:
  /// **'Bazadan nusxalash'**
  String get cloneFromDb;

  /// No description provided for @cloneDish.
  ///
  /// In uz, this message translates to:
  /// **'Taomni tanlash'**
  String get cloneDish;

  /// No description provided for @mandatoryFieldsError.
  ///
  /// In uz, this message translates to:
  /// **'Majburiy maydonlarni to\'ldiring'**
  String get mandatoryFieldsError;

  /// No description provided for @dishSaved.
  ///
  /// In uz, this message translates to:
  /// **'Taom saqlandi'**
  String get dishSaved;

  /// No description provided for @archived.
  ///
  /// In uz, this message translates to:
  /// **'Arxivlangan'**
  String get archived;

  /// No description provided for @activeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get activeLabel;

  /// No description provided for @reportsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisobot'**
  String get reportsTitle;

  /// No description provided for @dateRange.
  ///
  /// In uz, this message translates to:
  /// **'Sana oralig\'i'**
  String get dateRange;

  /// No description provided for @completedOrders.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan buyurtmalar'**
  String get completedOrders;

  /// No description provided for @grossSales.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy tushum'**
  String get grossSales;

  /// No description provided for @commission.
  ///
  /// In uz, this message translates to:
  /// **'Platforma komissiyasi'**
  String get commission;

  /// No description provided for @netPayout.
  ///
  /// In uz, this message translates to:
  /// **'Sof to\'lov'**
  String get netPayout;

  /// No description provided for @orderBreakdown.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar taqsimoti'**
  String get orderBreakdown;

  /// No description provided for @noReportData.
  ///
  /// In uz, this message translates to:
  /// **'Bu davrda ma\'lumot yo\'q'**
  String get noReportData;

  /// No description provided for @clientsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar'**
  String get clientsTitle;

  /// No description provided for @clientsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Rozilik berilgan mijozlar yo\'q'**
  String get clientsEmpty;

  /// No description provided for @clientDetail.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get clientDetail;

  /// No description provided for @adherence.
  ///
  /// In uz, this message translates to:
  /// **'Rejaga amallik'**
  String get adherence;

  /// No description provided for @diaryTab.
  ///
  /// In uz, this message translates to:
  /// **'Kundalik'**
  String get diaryTab;

  /// No description provided for @plansTab.
  ///
  /// In uz, this message translates to:
  /// **'Rejalar'**
  String get plansTab;

  /// No description provided for @sendPersonalPlan.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsiy reja yuborish'**
  String get sendPersonalPlan;

  /// No description provided for @planTitleLabel.
  ///
  /// In uz, this message translates to:
  /// **'Reja nomi'**
  String get planTitleLabel;

  /// No description provided for @planDaysLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kunlar / ovqatlar'**
  String get planDaysLabel;

  /// No description provided for @sendPlan.
  ///
  /// In uz, this message translates to:
  /// **'Rejani yuborish'**
  String get sendPlan;

  /// No description provided for @planSent.
  ///
  /// In uz, this message translates to:
  /// **'Reja mijozga yuborildi'**
  String get planSent;

  /// No description provided for @consultationsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiyalar'**
  String get consultationsTitle;

  /// No description provided for @upcoming.
  ///
  /// In uz, this message translates to:
  /// **'Kutilayotgan'**
  String get upcoming;

  /// No description provided for @completed.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get completed;

  /// No description provided for @completeConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlash'**
  String get completeConsultation;

  /// No description provided for @cancelConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get cancelConsultation;

  /// No description provided for @consultationCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiya yakunlandi'**
  String get consultationCompleted;

  /// No description provided for @consultationCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiya bekor qilindi'**
  String get consultationCancelled;

  /// No description provided for @pricing.
  ///
  /// In uz, this message translates to:
  /// **'Narx va tavsif'**
  String get pricing;

  /// No description provided for @employeesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xodimlar'**
  String get employeesTitle;

  /// No description provided for @seatsUsed.
  ///
  /// In uz, this message translates to:
  /// **'{used}/{total} joy band'**
  String seatsUsed(int used, int total);

  /// No description provided for @budgetPerMember.
  ///
  /// In uz, this message translates to:
  /// **'A\'zoga oyiga {budget}'**
  String budgetPerMember(String budget);

  /// No description provided for @addEmployee.
  ///
  /// In uz, this message translates to:
  /// **'Xodim qo\'shish'**
  String get addEmployee;

  /// No description provided for @editEmployee.
  ///
  /// In uz, this message translates to:
  /// **'Xodimni tahrirlash'**
  String get editEmployee;

  /// No description provided for @employeeName.
  ///
  /// In uz, this message translates to:
  /// **'Xodim ismi'**
  String get employeeName;

  /// No description provided for @monthlyBudget.
  ///
  /// In uz, this message translates to:
  /// **'Oylik budjet (so\'m)'**
  String get monthlyBudget;

  /// No description provided for @removeEmployee.
  ///
  /// In uz, this message translates to:
  /// **'Xodimni olib tashlash'**
  String get removeEmployee;

  /// No description provided for @removeEmployeeConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Xodim olib tashlansinmi?'**
  String get removeEmployeeConfirm;

  /// No description provided for @employeeSaved.
  ///
  /// In uz, this message translates to:
  /// **'Xodim saqlandi'**
  String get employeeSaved;

  /// No description provided for @noEmployees.
  ///
  /// In uz, this message translates to:
  /// **'Xodim yo\'q'**
  String get noEmployees;

  /// No description provided for @bulkOrderTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ommaviy buyurtma'**
  String get bulkOrderTitle;

  /// No description provided for @chooseKitchen.
  ///
  /// In uz, this message translates to:
  /// **'Oshxonani tanlang'**
  String get chooseKitchen;

  /// No description provided for @quantity.
  ///
  /// In uz, this message translates to:
  /// **'Miqdor'**
  String get quantity;

  /// No description provided for @deliveryDate.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazish sanasi'**
  String get deliveryDate;

  /// No description provided for @recurrence.
  ///
  /// In uz, this message translates to:
  /// **'Takrorlanish'**
  String get recurrence;

  /// No description provided for @recurOnce.
  ///
  /// In uz, this message translates to:
  /// **'Bir marta'**
  String get recurOnce;

  /// No description provided for @recurDaily.
  ///
  /// In uz, this message translates to:
  /// **'Har kuni'**
  String get recurDaily;

  /// No description provided for @recurWeekly.
  ///
  /// In uz, this message translates to:
  /// **'Har hafta'**
  String get recurWeekly;

  /// No description provided for @costPreview.
  ///
  /// In uz, this message translates to:
  /// **'Taxminiy narx'**
  String get costPreview;

  /// No description provided for @budgetWarning.
  ///
  /// In uz, this message translates to:
  /// **'Budjetdan oshadi'**
  String get budgetWarning;

  /// No description provided for @placeBulkOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma berish'**
  String get placeBulkOrder;

  /// No description provided for @bulkOrderPlaced.
  ///
  /// In uz, this message translates to:
  /// **'Ommaviy buyurtma rejalashtirildi'**
  String get bulkOrderPlaced;

  /// No description provided for @schedulesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Rejalar'**
  String get schedulesTitle;

  /// No description provided for @noSchedules.
  ///
  /// In uz, this message translates to:
  /// **'Rejalar yo\'q'**
  String get noSchedules;

  /// No description provided for @downloadInvoice.
  ///
  /// In uz, this message translates to:
  /// **'CSV hisob-faktura yuklab olish'**
  String get downloadInvoice;

  /// No description provided for @invoiceReady.
  ///
  /// In uz, this message translates to:
  /// **'Hisob-faktura tayyorlandi'**
  String get invoiceReady;

  /// No description provided for @analyticsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tahlil'**
  String get analyticsTitle;

  /// No description provided for @registeredUsers.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdan o\'tganlar'**
  String get registeredUsers;

  /// No description provided for @mau.
  ///
  /// In uz, this message translates to:
  /// **'Faol foydalanuvchilar (MAU)'**
  String get mau;

  /// No description provided for @activePremium.
  ///
  /// In uz, this message translates to:
  /// **'Faol Premium'**
  String get activePremium;

  /// No description provided for @mrr.
  ///
  /// In uz, this message translates to:
  /// **'MRR'**
  String get mrr;

  /// No description provided for @mrrBreakdown.
  ///
  /// In uz, this message translates to:
  /// **'MRR tarkibi'**
  String get mrrBreakdown;

  /// No description provided for @subscriptionsRevenue.
  ///
  /// In uz, this message translates to:
  /// **'Obunalar'**
  String get subscriptionsRevenue;

  /// No description provided for @commissionRevenue.
  ///
  /// In uz, this message translates to:
  /// **'Komissiya'**
  String get commissionRevenue;

  /// No description provided for @b2bRevenue.
  ///
  /// In uz, this message translates to:
  /// **'B2B'**
  String get b2bRevenue;

  /// No description provided for @consultationsRevenue.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiyalar'**
  String get consultationsRevenue;

  /// No description provided for @completedOrdersKpi.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan buyurtmalar'**
  String get completedOrdersKpi;

  /// No description provided for @gmv.
  ///
  /// In uz, this message translates to:
  /// **'GMV'**
  String get gmv;

  /// No description provided for @avgOrderValue.
  ///
  /// In uz, this message translates to:
  /// **'O\'rtacha chek'**
  String get avgOrderValue;

  /// No description provided for @retentionTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ushlab qolish kohortlari'**
  String get retentionTitle;

  /// No description provided for @planAdherence.
  ///
  /// In uz, this message translates to:
  /// **'Rejaga amallik'**
  String get planAdherence;

  /// No description provided for @photoCorrectionRate.
  ///
  /// In uz, this message translates to:
  /// **'AI foto tuzatish darajasi'**
  String get photoCorrectionRate;

  /// No description provided for @portionAccuracyRate.
  ///
  /// In uz, this message translates to:
  /// **'Porsiya aniqligi'**
  String get portionAccuracyRate;

  /// No description provided for @canonicalDishes.
  ///
  /// In uz, this message translates to:
  /// **'Kanonik taomlar'**
  String get canonicalDishes;

  /// No description provided for @addDishAdmin.
  ///
  /// In uz, this message translates to:
  /// **'Taom qo\'shish'**
  String get addDishAdmin;

  /// No description provided for @searchDishesAdmin.
  ///
  /// In uz, this message translates to:
  /// **'Taom qidirish'**
  String get searchDishesAdmin;

  /// No description provided for @addAliases.
  ///
  /// In uz, this message translates to:
  /// **'Sinonimlar (vergul bilan)'**
  String get addAliases;

  /// No description provided for @prepMinutes.
  ///
  /// In uz, this message translates to:
  /// **'Tayyorlash vaqti (daq)'**
  String get prepMinutes;

  /// No description provided for @categoryLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriya'**
  String get categoryLabel;

  /// No description provided for @kcalPer100Label.
  ///
  /// In uz, this message translates to:
  /// **'100 g kaloriya'**
  String get kcalPer100Label;

  /// No description provided for @proteinPer100.
  ///
  /// In uz, this message translates to:
  /// **'100 g oqsil'**
  String get proteinPer100;

  /// No description provided for @fatPer100.
  ///
  /// In uz, this message translates to:
  /// **'100 g yog\''**
  String get fatPer100;

  /// No description provided for @carbsPer100.
  ///
  /// In uz, this message translates to:
  /// **'100 g uglevod'**
  String get carbsPer100;

  /// No description provided for @portionUnitLabel.
  ///
  /// In uz, this message translates to:
  /// **'Porsiya birligi'**
  String get portionUnitLabel;

  /// No description provided for @portionGramsLabel.
  ///
  /// In uz, this message translates to:
  /// **'Porsiya og\'irligi (g)'**
  String get portionGramsLabel;

  /// No description provided for @verifiedToggle.
  ///
  /// In uz, this message translates to:
  /// **'Dietolog tomonidan tasdiqlangan'**
  String get verifiedToggle;

  /// No description provided for @tagsLabel.
  ///
  /// In uz, this message translates to:
  /// **'Teglar'**
  String get tagsLabel;

  /// No description provided for @approve.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get approve;

  /// No description provided for @archive.
  ///
  /// In uz, this message translates to:
  /// **'Arxivlash'**
  String get archive;

  /// No description provided for @exportJson.
  ///
  /// In uz, this message translates to:
  /// **'JSON eksport'**
  String get exportJson;

  /// No description provided for @exportCsv.
  ///
  /// In uz, this message translates to:
  /// **'CSV eksport'**
  String get exportCsv;

  /// No description provided for @importFile.
  ///
  /// In uz, this message translates to:
  /// **'Import'**
  String get importFile;

  /// No description provided for @moderationQueue.
  ///
  /// In uz, this message translates to:
  /// **'Moderatsiya navbati'**
  String get moderationQueue;

  /// No description provided for @partnersTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hamkorlar'**
  String get partnersTitle;

  /// No description provided for @suspend.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatib turish'**
  String get suspend;

  /// No description provided for @suspendConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Hamkor to\'xtatib turilsinmi?'**
  String get suspendConfirm;

  /// No description provided for @statusActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get statusActive;

  /// No description provided for @statusPendingAdmin.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmoqda'**
  String get statusPendingAdmin;

  /// No description provided for @statusSuspended.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatilgan'**
  String get statusSuspended;

  /// No description provided for @commissionBps.
  ///
  /// In uz, this message translates to:
  /// **'Komissiya (bps)'**
  String get commissionBps;

  /// No description provided for @commissionPreview.
  ///
  /// In uz, this message translates to:
  /// **'Foiz: {percent}%'**
  String commissionPreview(String percent);

  /// No description provided for @suspiciousItems.
  ///
  /// In uz, this message translates to:
  /// **'Shubhali menyu taomlari'**
  String get suspiciousItems;

  /// No description provided for @deliveryZonesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazish zonalari'**
  String get deliveryZonesTitle;

  /// No description provided for @addZone.
  ///
  /// In uz, this message translates to:
  /// **'Zona qo\'shish'**
  String get addZone;

  /// No description provided for @zoneName.
  ///
  /// In uz, this message translates to:
  /// **'Zona nomi'**
  String get zoneName;

  /// No description provided for @deliveryFeeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazish narxi (so\'m)'**
  String get deliveryFeeLabel;

  /// No description provided for @adminSettingsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Platforma sozlamalari'**
  String get adminSettingsTitle;

  /// No description provided for @premiumPriceLabel.
  ///
  /// In uz, this message translates to:
  /// **'Premium narxi (so\'m)'**
  String get premiumPriceLabel;

  /// No description provided for @pilotGateToggle.
  ///
  /// In uz, this message translates to:
  /// **'Yopiq beta rejimi'**
  String get pilotGateToggle;

  /// No description provided for @inviteCodesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taklif kodlari'**
  String get inviteCodesTitle;

  /// No description provided for @createInvite.
  ///
  /// In uz, this message translates to:
  /// **'Taklif kodi yaratish'**
  String get createInvite;

  /// No description provided for @inviteCode.
  ///
  /// In uz, this message translates to:
  /// **'Kod'**
  String get inviteCode;

  /// No description provided for @maxUses.
  ///
  /// In uz, this message translates to:
  /// **'Maks. foydalanish'**
  String get maxUses;

  /// No description provided for @usedCount.
  ///
  /// In uz, this message translates to:
  /// **'Ishlatilgan'**
  String get usedCount;

  /// No description provided for @activeInvite.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get activeInvite;

  /// No description provided for @saveSettings.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalarni saqlash'**
  String get saveSettings;

  /// No description provided for @settingsSaved.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar saqlandi'**
  String get settingsSaved;

  /// No description provided for @overviewTitle.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy ko\'rsatkichlar'**
  String get overviewTitle;

  /// No description provided for @subscriptionsCount.
  ///
  /// In uz, this message translates to:
  /// **'Obunalar'**
  String get subscriptionsCount;

  /// No description provided for @consultationsCount.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiyalar'**
  String get consultationsCount;

  /// No description provided for @b2bAccounts.
  ///
  /// In uz, this message translates to:
  /// **'B2B hisoblar'**
  String get b2bAccounts;

  /// No description provided for @noData.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumot yo\'q'**
  String get noData;

  /// No description provided for @confirmAction.
  ///
  /// In uz, this message translates to:
  /// **'Amalni tasdiqlaysizmi?'**
  String get confirmAction;

  /// No description provided for @deleteConfirm.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirilsinmi?'**
  String get deleteConfirm;

  /// No description provided for @savedSuccess.
  ///
  /// In uz, this message translates to:
  /// **'Saqlandi'**
  String get savedSuccess;

  /// No description provided for @comingSoon.
  ///
  /// In uz, this message translates to:
  /// **'Tez orada'**
  String get comingSoon;

  /// No description provided for @invalidCode.
  ///
  /// In uz, this message translates to:
  /// **'Kod noto\'g\'ri'**
  String get invalidCode;

  /// No description provided for @contactRequired.
  ///
  /// In uz, this message translates to:
  /// **'Email yoki telefon raqamdan birini kiriting'**
  String get contactRequired;

  /// No description provided for @forgotPasswordInfo.
  ///
  /// In uz, this message translates to:
  /// **'Parolni tiklash tez orada qo\'shiladi.'**
  String get forgotPasswordInfo;

  /// No description provided for @showPassword.
  ///
  /// In uz, this message translates to:
  /// **'Parolni ko\'rsatish'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In uz, this message translates to:
  /// **'Parolni yashirish'**
  String get hidePassword;

  /// No description provided for @sending.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilmoqda...'**
  String get sending;

  /// No description provided for @phoneOrEmail.
  ///
  /// In uz, this message translates to:
  /// **'Telefon yoki email'**
  String get phoneOrEmail;

  /// No description provided for @verifying.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirilmoqda...'**
  String get verifying;

  /// No description provided for @yourDetails.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumotlaringiz'**
  String get yourDetails;

  /// No description provided for @notProvided.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rsatilmagan'**
  String get notProvided;

  /// No description provided for @historyDays7.
  ///
  /// In uz, this message translates to:
  /// **'7 kun'**
  String get historyDays7;

  /// No description provided for @historyDays14.
  ///
  /// In uz, this message translates to:
  /// **'14 kun'**
  String get historyDays14;

  /// No description provided for @historyDays30.
  ///
  /// In uz, this message translates to:
  /// **'30 kun'**
  String get historyDays30;

  /// No description provided for @historyChartKcal.
  ///
  /// In uz, this message translates to:
  /// **'Kaloriya'**
  String get historyChartKcal;

  /// No description provided for @historyChartWater.
  ///
  /// In uz, this message translates to:
  /// **'Suv'**
  String get historyChartWater;

  /// No description provided for @historyChartWeight.
  ///
  /// In uz, this message translates to:
  /// **'Vazn'**
  String get historyChartWeight;

  /// No description provided for @averageKcal.
  ///
  /// In uz, this message translates to:
  /// **'O\'rtacha'**
  String get averageKcal;

  /// No description provided for @targetShort.
  ///
  /// In uz, this message translates to:
  /// **'Me\'yor'**
  String get targetShort;

  /// No description provided for @noWaterLogs.
  ///
  /// In uz, this message translates to:
  /// **'Suv yozuvlari yo\'q'**
  String get noWaterLogs;

  /// No description provided for @editGrams.
  ///
  /// In uz, this message translates to:
  /// **'Miqdorni tahrirlash'**
  String get editGrams;

  /// No description provided for @savedEntry.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv yangilandi'**
  String get savedEntry;

  /// No description provided for @quickAddDishTab.
  ///
  /// In uz, this message translates to:
  /// **'Taom bazasi'**
  String get quickAddDishTab;

  /// No description provided for @quickAddManualTab.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'lda'**
  String get quickAddManualTab;

  /// No description provided for @chooseFromRecent.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgilardan tanlang'**
  String get chooseFromRecent;

  /// No description provided for @noRecent.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgi yozuvlar yo\'q'**
  String get noRecent;

  /// No description provided for @allergenFilterHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: Yong\'oq, Sut, Gluten'**
  String get allergenFilterHint;

  /// No description provided for @allergenTag.
  ///
  /// In uz, this message translates to:
  /// **'Allergen'**
  String get allergenTag;

  /// No description provided for @fiber.
  ///
  /// In uz, this message translates to:
  /// **'Tolali'**
  String get fiber;

  /// No description provided for @recipeIngredients.
  ///
  /// In uz, this message translates to:
  /// **'Masalliqlar'**
  String get recipeIngredients;

  /// No description provided for @recipePreview.
  ///
  /// In uz, this message translates to:
  /// **'Retsept hisobi'**
  String get recipePreview;

  /// No description provided for @noIngredientsYet.
  ///
  /// In uz, this message translates to:
  /// **'Hali masalliq qo\'shilmagan'**
  String get noIngredientsYet;

  /// No description provided for @stepHint.
  ///
  /// In uz, this message translates to:
  /// **'Qadam matni'**
  String get stepHint;

  /// No description provided for @optionalNote.
  ///
  /// In uz, this message translates to:
  /// **'Izoh (ixtiyoriy)'**
  String get optionalNote;

  /// No description provided for @photoAnalyze.
  ///
  /// In uz, this message translates to:
  /// **'Tahlil qilish'**
  String get photoAnalyze;

  /// No description provided for @photoRetry.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinish'**
  String get photoRetry;

  /// No description provided for @photoManualFallback.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'lda kiritish'**
  String get photoManualFallback;

  /// No description provided for @photoSourceNote.
  ///
  /// In uz, this message translates to:
  /// **'Foto AI orqali qo\'shildi'**
  String get photoSourceNote;

  /// No description provided for @goToPlan.
  ///
  /// In uz, this message translates to:
  /// **'Rejaga o\'tish'**
  String get goToPlan;

  /// No description provided for @todayPlanEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bugun uchun reja taomlari yo\'q'**
  String get todayPlanEmpty;

  /// No description provided for @mealPlanAdd.
  ///
  /// In uz, this message translates to:
  /// **'Rejaga qo\'shish'**
  String get mealPlanAdd;

  /// No description provided for @planItemSwapped.
  ///
  /// In uz, this message translates to:
  /// **'Taom almashtirildi'**
  String get planItemSwapped;

  /// No description provided for @planSourceToggled.
  ///
  /// In uz, this message translates to:
  /// **'Manba o\'zgartirildi'**
  String get planSourceToggled;

  /// No description provided for @planSourceLabel.
  ///
  /// In uz, this message translates to:
  /// **'Manba'**
  String get planSourceLabel;

  /// No description provided for @basketTitle.
  ///
  /// In uz, this message translates to:
  /// **'Savat'**
  String get basketTitle;

  /// No description provided for @cartEmptyCta.
  ///
  /// In uz, this message translates to:
  /// **'Menyuga o\'tish'**
  String get cartEmptyCta;

  /// No description provided for @addMoreItems.
  ///
  /// In uz, this message translates to:
  /// **'Yana qo\'shish'**
  String get addMoreItems;

  /// No description provided for @orderConfirmedBody.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma qabul qilindi va oshxonaga yuborildi.'**
  String get orderConfirmedBody;

  /// No description provided for @deliveryFeeFrom.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazish: {price}'**
  String deliveryFeeFrom(String price);

  /// No description provided for @loginDemoFill.
  ///
  /// In uz, this message translates to:
  /// **'Sinov hisobi bilan to\'ldirish'**
  String get loginDemoFill;

  /// No description provided for @todayButton.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get todayButton;

  /// No description provided for @noDiaryForDay.
  ///
  /// In uz, this message translates to:
  /// **'Bu kunga yozuv yo\'q'**
  String get noDiaryForDay;

  /// No description provided for @overKcal.
  ///
  /// In uz, this message translates to:
  /// **'Me\'yordan {kcal} ortiq'**
  String overKcal(String kcal);

  /// No description provided for @seasonAllYear.
  ///
  /// In uz, this message translates to:
  /// **'Yil bo\'yi'**
  String get seasonAllYear;

  /// No description provided for @seasonSummer.
  ///
  /// In uz, this message translates to:
  /// **'Yozgi'**
  String get seasonSummer;

  /// No description provided for @seasonWinter.
  ///
  /// In uz, this message translates to:
  /// **'Qishki'**
  String get seasonWinter;

  /// No description provided for @seasonSpring.
  ///
  /// In uz, this message translates to:
  /// **'Bahorgi'**
  String get seasonSpring;

  /// No description provided for @localSeasonal.
  ///
  /// In uz, this message translates to:
  /// **'Mavsumiy mahsulot'**
  String get localSeasonal;

  /// No description provided for @addFavorite.
  ///
  /// In uz, this message translates to:
  /// **'Sevimlilarga qo\'shish'**
  String get addFavorite;

  /// No description provided for @planDayRegenerate.
  ///
  /// In uz, this message translates to:
  /// **'Kunni qayta tuzish'**
  String get planDayRegenerate;

  /// No description provided for @kcalPer100g.
  ///
  /// In uz, this message translates to:
  /// **'100 g uchun'**
  String get kcalPer100g;

  /// No description provided for @cartOtherKitchen.
  ///
  /// In uz, this message translates to:
  /// **'Savatda boshqa oshxona taomlari bor. Yangi taom bilan almashtirilsinmi?'**
  String get cartOtherKitchen;

  /// No description provided for @emptyCartTitle.
  ///
  /// In uz, this message translates to:
  /// **'Savat bo\'sh'**
  String get emptyCartTitle;

  /// No description provided for @emptyCartBody.
  ///
  /// In uz, this message translates to:
  /// **'Hamkor oshxonalardan mazali va foydali taomlarni tanlang.'**
  String get emptyCartBody;

  /// No description provided for @browseMenu.
  ///
  /// In uz, this message translates to:
  /// **'Menyuga o\'tish'**
  String get browseMenu;

  /// No description provided for @clearCart.
  ///
  /// In uz, this message translates to:
  /// **'Savatni tozalash'**
  String get clearCart;

  /// No description provided for @orderDetails.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma tafsilotlari'**
  String get orderDetails;

  /// No description provided for @orderNumber.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma raqami'**
  String get orderNumber;

  /// No description provided for @orderDate.
  ///
  /// In uz, this message translates to:
  /// **'Sana'**
  String get orderDate;

  /// No description provided for @orderTotal.
  ///
  /// In uz, this message translates to:
  /// **'Jami to\'lov'**
  String get orderTotal;

  /// No description provided for @orderSupportTitle.
  ///
  /// In uz, this message translates to:
  /// **'Oshxonaga murojaat'**
  String get orderSupportTitle;

  /// No description provided for @orderSupportHint.
  ///
  /// In uz, this message translates to:
  /// **'Muammo yoki taklifingizni yozing'**
  String get orderSupportHint;

  /// No description provided for @sendNote.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get sendNote;

  /// No description provided for @zoneFee.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazish narxi'**
  String get zoneFee;

  /// No description provided for @deliveryEta.
  ///
  /// In uz, this message translates to:
  /// **'Taxminiy yetkazish vaqti'**
  String get deliveryEta;

  /// No description provided for @reviewTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani baholang'**
  String get reviewTitle;

  /// No description provided for @ratingLabel.
  ///
  /// In uz, this message translates to:
  /// **'Baho'**
  String get ratingLabel;

  /// No description provided for @reviewDone.
  ///
  /// In uz, this message translates to:
  /// **'Sharh yuborilgan'**
  String get reviewDone;

  /// No description provided for @orderDeliveredTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yetkazildi'**
  String get orderDeliveredTitle;

  /// No description provided for @orderActiveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yo\'lda'**
  String get orderActiveTitle;

  /// No description provided for @orderCancelledTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bekor qilingan'**
  String get orderCancelledTitle;

  /// No description provided for @orderRejectedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Oshxona buyurtmani rad etdi'**
  String get orderRejectedTitle;

  /// No description provided for @orderLineQty.
  ///
  /// In uz, this message translates to:
  /// **'{qty} dona'**
  String orderLineQty(int qty);

  /// No description provided for @orderMetaAddress.
  ///
  /// In uz, this message translates to:
  /// **'Manzil'**
  String get orderMetaAddress;

  /// No description provided for @orderMetaWindow.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazish vaqti'**
  String get orderMetaWindow;

  /// No description provided for @orderMetaPayment.
  ///
  /// In uz, this message translates to:
  /// **'To\'lov usuli'**
  String get orderMetaPayment;

  /// No description provided for @profileDishes.
  ///
  /// In uz, this message translates to:
  /// **'Taomlar bazasi'**
  String get profileDishes;

  /// No description provided for @profileMyRecipes.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsiy retseptlar'**
  String get profileMyRecipes;

  /// No description provided for @profileOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalarim'**
  String get profileOrders;

  /// No description provided for @profileWeight.
  ///
  /// In uz, this message translates to:
  /// **'Vazn tarixi'**
  String get profileWeight;

  /// No description provided for @profileTargets.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik me\'yorlar'**
  String get profileTargets;

  /// No description provided for @profileDietitians.
  ///
  /// In uz, this message translates to:
  /// **'Dietologlar'**
  String get profileDietitians;

  /// No description provided for @appearanceScaleTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rinish va o\'lcham'**
  String get appearanceScaleTitle;

  /// No description provided for @appearanceScaleSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Shrift va elementlar o\'lchamini sozlang'**
  String get appearanceScaleSubtitle;

  /// No description provided for @fontScaleLabel.
  ///
  /// In uz, this message translates to:
  /// **'Matn o\'lchami'**
  String get fontScaleLabel;

  /// No description provided for @uiScaleLabel.
  ///
  /// In uz, this message translates to:
  /// **'Elementlar o\'lchami'**
  String get uiScaleLabel;

  /// No description provided for @followSystemFont.
  ///
  /// In uz, this message translates to:
  /// **'Tizim shrift o\'lchamiga moslash'**
  String get followSystemFont;

  /// No description provided for @followSystemFontCaption.
  ///
  /// In uz, this message translates to:
  /// **'Tizim sozlamasi ilova o\'lchami bilan xavfsiz chegarada birlashtiriladi.'**
  String get followSystemFontCaption;

  /// No description provided for @scalePresetSmall.
  ///
  /// In uz, this message translates to:
  /// **'Kichik'**
  String get scalePresetSmall;

  /// No description provided for @scalePresetStandard.
  ///
  /// In uz, this message translates to:
  /// **'Standart'**
  String get scalePresetStandard;

  /// No description provided for @scalePresetLarge.
  ///
  /// In uz, this message translates to:
  /// **'Katta'**
  String get scalePresetLarge;

  /// No description provided for @scalePresetXLarge.
  ///
  /// In uz, this message translates to:
  /// **'Juda katta'**
  String get scalePresetXLarge;

  /// No description provided for @scalePresetCompact.
  ///
  /// In uz, this message translates to:
  /// **'Ixcham'**
  String get scalePresetCompact;

  /// No description provided for @scalePresetWide.
  ///
  /// In uz, this message translates to:
  /// **'Keng'**
  String get scalePresetWide;

  /// No description provided for @resetScaleSettings.
  ///
  /// In uz, this message translates to:
  /// **'Standart holatga qaytarish'**
  String get resetScaleSettings;

  /// No description provided for @scalePreviewTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tovuq palov (yengil)'**
  String get scalePreviewTitle;

  /// No description provided for @scalePreviewMacros.
  ///
  /// In uz, this message translates to:
  /// **'Oqsil 28 g · Yog\' 11 g · Uglevod 45 g'**
  String get scalePreviewMacros;

  /// No description provided for @scalePreviewEaten.
  ///
  /// In uz, this message translates to:
  /// **'Yedim'**
  String get scalePreviewEaten;

  /// No description provided for @profileSubscription.
  ///
  /// In uz, this message translates to:
  /// **'Obuna'**
  String get profileSubscription;

  /// No description provided for @subscriptionFreeDesc.
  ///
  /// In uz, this message translates to:
  /// **'1 kunlik reja va asosiy kundalik.'**
  String get subscriptionFreeDesc;

  /// No description provided for @subscriptionPremiumDesc.
  ///
  /// In uz, this message translates to:
  /// **'Barcha Premium imkoniyatlar faol.'**
  String get subscriptionPremiumDesc;

  /// No description provided for @aboutAge.
  ///
  /// In uz, this message translates to:
  /// **'Yosh'**
  String get aboutAge;

  /// No description provided for @aboutGender.
  ///
  /// In uz, this message translates to:
  /// **'Jins'**
  String get aboutGender;

  /// No description provided for @aboutHeight.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'y'**
  String get aboutHeight;

  /// No description provided for @aboutWeight.
  ///
  /// In uz, this message translates to:
  /// **'Vazn'**
  String get aboutWeight;

  /// No description provided for @aboutGoal.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad'**
  String get aboutGoal;

  /// No description provided for @aboutActivity.
  ///
  /// In uz, this message translates to:
  /// **'Faollik'**
  String get aboutActivity;

  /// No description provided for @aboutHousehold.
  ///
  /// In uz, this message translates to:
  /// **'Oila a\'zolari'**
  String get aboutHousehold;

  /// No description provided for @yearsShort.
  ///
  /// In uz, this message translates to:
  /// **'{n} yosh'**
  String yearsShort(int n);

  /// No description provided for @cmShort.
  ///
  /// In uz, this message translates to:
  /// **'{n} sm'**
  String cmShort(int n);

  /// No description provided for @kgShort.
  ///
  /// In uz, this message translates to:
  /// **'{value} kg'**
  String kgShort(String value);

  /// No description provided for @waterTargetLabel.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad: {value}'**
  String waterTargetLabel(String value);

  /// No description provided for @weightLatest.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgi vazn'**
  String get weightLatest;

  /// No description provided for @weightTrendDown.
  ///
  /// In uz, this message translates to:
  /// **'{value} kg kamaydi'**
  String weightTrendDown(String value);

  /// No description provided for @weightTrendUp.
  ///
  /// In uz, this message translates to:
  /// **'{value} kg oshdi'**
  String weightTrendUp(String value);

  /// No description provided for @weightTrendFlat.
  ///
  /// In uz, this message translates to:
  /// **'Barqaror'**
  String get weightTrendFlat;

  /// No description provided for @dateRangeHint.
  ///
  /// In uz, this message translates to:
  /// **'Sana oralig\'i'**
  String get dateRangeHint;

  /// No description provided for @apply.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'llash'**
  String get apply;

  /// No description provided for @invalidDate.
  ///
  /// In uz, this message translates to:
  /// **'O\'tib ketgan sanani tanlab bo\'lmaydi'**
  String get invalidDate;

  /// No description provided for @roleNameB2c.
  ///
  /// In uz, this message translates to:
  /// **'Foydalanuvchi'**
  String get roleNameB2c;

  /// No description provided for @roleNameKitchen.
  ///
  /// In uz, this message translates to:
  /// **'Oshxona'**
  String get roleNameKitchen;

  /// No description provided for @roleNameDietitian.
  ///
  /// In uz, this message translates to:
  /// **'Dietolog'**
  String get roleNameDietitian;

  /// No description provided for @roleNameB2b.
  ///
  /// In uz, this message translates to:
  /// **'B2B tashkilot'**
  String get roleNameB2b;

  /// No description provided for @roleNameAdmin.
  ///
  /// In uz, this message translates to:
  /// **'Administrator'**
  String get roleNameAdmin;

  /// No description provided for @targetsSummary.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik me\'yorlar'**
  String get targetsSummary;

  /// No description provided for @accountInfo.
  ///
  /// In uz, this message translates to:
  /// **'Hisob ma\'lumotlari'**
  String get accountInfo;

  /// No description provided for @navHome.
  ///
  /// In uz, this message translates to:
  /// **'Bosh'**
  String get navHome;

  /// No description provided for @stepHealthTitle.
  ///
  /// In uz, this message translates to:
  /// **'Salomatlik ko\'rsatkichlari'**
  String get stepHealthTitle;

  /// No description provided for @healthStepTitle.
  ///
  /// In uz, this message translates to:
  /// **'Salomatlik ko\'rsatkichlari'**
  String get healthStepTitle;

  /// No description provided for @rolePortalUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu rol uchun portal hozircha mavjud emas.'**
  String get rolePortalUnavailable;

  /// No description provided for @healthStepSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali kasalliklar, dori-darmonlar va izohlarni belgilang — parhez stolingiz shu ma\'lumotlarga qarab tavsiya etiladi.'**
  String get healthStepSubtitle;

  /// No description provided for @healthConditionsLabel.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali kasalliklar yoki holatlar'**
  String get healthConditionsLabel;

  /// No description provided for @healthConditionsHint.
  ///
  /// In uz, this message translates to:
  /// **'Bir nechta tanlash mumkin; kasallik bo\'lmasa bo\'sh qoldiring.'**
  String get healthConditionsHint;

  /// No description provided for @healthNotesLabel.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shimcha izohlar'**
  String get healthNotesLabel;

  /// No description provided for @healthNotesHint.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy: allergiya, operatsiya yoki boshqa muhim ma\'lumot'**
  String get healthNotesHint;

  /// No description provided for @healthProfileTitle.
  ///
  /// In uz, this message translates to:
  /// **'Salomatlik profili'**
  String get healthProfileTitle;

  /// No description provided for @healthProfileEditTitle.
  ///
  /// In uz, this message translates to:
  /// **'Salomatlik ma\'lumotlarini tahrirlash'**
  String get healthProfileEditTitle;

  /// No description provided for @healthConditionsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali kasallik ko\'rsatilmagan'**
  String get healthConditionsEmpty;

  /// No description provided for @healthSaved.
  ///
  /// In uz, this message translates to:
  /// **'Salomatlik ma\'lumotlari saqlandi'**
  String get healthSaved;

  /// No description provided for @healthInfoLabel.
  ///
  /// In uz, this message translates to:
  /// **'Salomatlik ma\'lumotlari'**
  String get healthInfoLabel;

  /// No description provided for @noChronicConditions.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali kasallik yo\'q'**
  String get noChronicConditions;

  /// No description provided for @medicationsShort.
  ///
  /// In uz, this message translates to:
  /// **'Dori-darmonlar'**
  String get medicationsShort;

  /// No description provided for @notesShort.
  ///
  /// In uz, this message translates to:
  /// **'Izohlar'**
  String get notesShort;

  /// No description provided for @dietTableTitle.
  ///
  /// In uz, this message translates to:
  /// **'Parhez stollari'**
  String get dietTableTitle;

  /// No description provided for @dietTableSectionTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sizning parhez stolingiz'**
  String get dietTableSectionTitle;

  /// No description provided for @dietTableRecommended.
  ///
  /// In uz, this message translates to:
  /// **'Tavsiya etilgan'**
  String get dietTableRecommended;

  /// No description provided for @dietTableAll.
  ///
  /// In uz, this message translates to:
  /// **'Barcha parhez stollari'**
  String get dietTableAll;

  /// No description provided for @dietTablePreviewTitle.
  ///
  /// In uz, this message translates to:
  /// **'15 ta parhez stoli'**
  String get dietTablePreviewTitle;

  /// No description provided for @dietTablePreviewSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Holatingizga mos blokni tanlab, batafsil ko\'ring.'**
  String get dietTablePreviewSubtitle;

  /// No description provided for @dietTableIndications.
  ///
  /// In uz, this message translates to:
  /// **'Kimlarga tavsiya etiladi'**
  String get dietTableIndications;

  /// No description provided for @dietTableAllowed.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsat etilgan mahsulotlar'**
  String get dietTableAllowed;

  /// No description provided for @dietTableAvoid.
  ///
  /// In uz, this message translates to:
  /// **'Cheklash kerak bo\'lgan mahsulotlar'**
  String get dietTableAvoid;

  /// No description provided for @dietTableSampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Kunlik namuna menyu'**
  String get dietTableSampleMenu;

  /// No description provided for @dietTableNumber.
  ///
  /// In uz, this message translates to:
  /// **'{number}-son parhez stoli'**
  String dietTableNumber(int number);

  /// No description provided for @dietTableSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Pevzner bo\'yicha 15 ta standart parhez stoli'**
  String get dietTableSubtitle;

  /// No description provided for @dietTableDisclaimer.
  ///
  /// In uz, this message translates to:
  /// **'Bu tavsiya umumiy ma\'lumot uchun; individual parhezni shifokor yoki dietolog bilan kelishib oling.'**
  String get dietTableDisclaimer;

  /// No description provided for @dietTableBasedOn.
  ///
  /// In uz, this message translates to:
  /// **'Sizning ma\'lumotlaringiz asosida'**
  String get dietTableBasedOn;

  /// No description provided for @dietTableFitForYou.
  ///
  /// In uz, this message translates to:
  /// **'Sizga mos blok'**
  String get dietTableFitForYou;

  /// No description provided for @dietTableCodeLabel.
  ///
  /// In uz, this message translates to:
  /// **'№{number}'**
  String dietTableCodeLabel(int number);

  /// No description provided for @dietTableOpen.
  ///
  /// In uz, this message translates to:
  /// **'Batafsil'**
  String get dietTableOpen;

  /// No description provided for @dietTableAssignedToYou.
  ///
  /// In uz, this message translates to:
  /// **'Sizga tavsiya etilgan'**
  String get dietTableAssignedToYou;

  /// No description provided for @dietTableAllBlocks.
  ///
  /// In uz, this message translates to:
  /// **'Stollar bloklari'**
  String get dietTableAllBlocks;

  /// No description provided for @healthConditionDiabetes.
  ///
  /// In uz, this message translates to:
  /// **'Qandli diabet'**
  String get healthConditionDiabetes;

  /// No description provided for @healthConditionHypertension.
  ///
  /// In uz, this message translates to:
  /// **'Gipertoniya / yurak-qon tomir'**
  String get healthConditionHypertension;

  /// No description provided for @healthConditionUlcer.
  ///
  /// In uz, this message translates to:
  /// **'Oshqozon yoki 12 barmoq ichak yarasi'**
  String get healthConditionUlcer;

  /// No description provided for @healthConditionGastritis.
  ///
  /// In uz, this message translates to:
  /// **'Gastrit (kislotalilik pasaygan)'**
  String get healthConditionGastritis;

  /// No description provided for @healthConditionLiver.
  ///
  /// In uz, this message translates to:
  /// **'Jigar yoki o\'t pufagi kasalligi'**
  String get healthConditionLiver;

  /// No description provided for @healthConditionKidney.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali buyrak kasalligi'**
  String get healthConditionKidney;

  /// No description provided for @healthConditionKidneyFailure.
  ///
  /// In uz, this message translates to:
  /// **'Buyrak yetishmovchiligi'**
  String get healthConditionKidneyFailure;

  /// No description provided for @healthConditionKidneyStones.
  ///
  /// In uz, this message translates to:
  /// **'Buyrak toshlari'**
  String get healthConditionKidneyStones;

  /// No description provided for @healthConditionConstipation.
  ///
  /// In uz, this message translates to:
  /// **'Ich qotishi'**
  String get healthConditionConstipation;

  /// No description provided for @healthConditionDiarrhea.
  ///
  /// In uz, this message translates to:
  /// **'Ich ketishi / o\'tkir ichak kasalligi'**
  String get healthConditionDiarrhea;

  /// No description provided for @healthConditionRespiratory.
  ///
  /// In uz, this message translates to:
  /// **'Bronxial astma / o\'pka kasalligi'**
  String get healthConditionRespiratory;

  /// No description provided for @healthConditionNervous.
  ///
  /// In uz, this message translates to:
  /// **'Asab tizimi kasalligi'**
  String get healthConditionNervous;

  /// No description provided for @healthConditionInfection.
  ///
  /// In uz, this message translates to:
  /// **'O\'tkir infeksion kasallik'**
  String get healthConditionInfection;

  /// No description provided for @healthConditionObesity.
  ///
  /// In uz, this message translates to:
  /// **'Semizlik (vazn ortiqcha)'**
  String get healthConditionObesity;

  /// No description provided for @healthConditionOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa holat'**
  String get healthConditionOther;

  /// No description provided for @healthConditionOtherHint.
  ///
  /// In uz, this message translates to:
  /// **'Kasallik yoki holat nomini yozing'**
  String get healthConditionOtherHint;

  /// No description provided for @dietTable1Title.
  ///
  /// In uz, this message translates to:
  /// **'Oshqozon yarasi'**
  String get dietTable1Title;

  /// No description provided for @dietTable1Desc.
  ///
  /// In uz, this message translates to:
  /// **'Oshqozon va 12 barmoq ichak shilliq qavatini himoya qiluvchi yumshoq, kam tirnaydigan ratsion.'**
  String get dietTable1Desc;

  /// No description provided for @dietTable1Indications.
  ///
  /// In uz, this message translates to:
  /// **'Oshqozon yoki 12 barmoq ichak yarasi, kuchaygan gastrit.'**
  String get dietTable1Indications;

  /// No description provided for @dietTable1Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Suyuq bo\'tqalar, bug\'da pishirilgan tovuq va baliq, tuxum oqi, qaynatilgan sabzavot pyuresi, kam yog\'li sut mahsulotlari, oq non.'**
  String get dietTable1Allowed;

  /// No description provided for @dietTable1Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Achchiq, qovurilgan, dudlangan taomlar, kuchli choy, qahva, gazli ichimliklar, xom sabzavot, sitrus.'**
  String get dietTable1Avoid;

  /// No description provided for @dietTable1SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: sutli guruch bo\'tqasi. Tushlik: bug\'da tovuq va sabzavot pyuresi. Kechki ovqat: baliq kotleti va kartoshka pyuresi.'**
  String get dietTable1SampleMenu;

  /// No description provided for @dietTable2Title.
  ///
  /// In uz, this message translates to:
  /// **'Gastrit (kislotalilik pasaygan)'**
  String get dietTable2Title;

  /// No description provided for @dietTable2Desc.
  ///
  /// In uz, this message translates to:
  /// **'Oshqozon shirasini yumshoq rag\'batlantiradigan, hazm qilishni yengillashtiruvchi ratsion.'**
  String get dietTable2Desc;

  /// No description provided for @dietTable2Indications.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali gastrit kislotalilik pasaygan, oshqozon-ichak sekretsiyasi sustligi.'**
  String get dietTable2Indications;

  /// No description provided for @dietTable2Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Qaynatilgan go\'sht va baliq, sabzavotli sho\'rvalar, tvorog, kefir, tuxum, yumshoq pishloq, meva pyuresi.'**
  String get dietTable2Allowed;

  /// No description provided for @dietTable2Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Juda yog\'li va qovurilgan taomlar, dudlangan mahsulotlar, achchiq ziravorlar, yangi pishiriqlar, spirtli ichimliklar.'**
  String get dietTable2Avoid;

  /// No description provided for @dietTable2SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: tvorog va banan. Tushlik: sabzavotli sho\'rva va qaynatilgan tovuq. Kechki ovqat: bug\'da baliq va grechka.'**
  String get dietTable2SampleMenu;

  /// No description provided for @dietTable3Title.
  ///
  /// In uz, this message translates to:
  /// **'Ich qotishi'**
  String get dietTable3Title;

  /// No description provided for @dietTable3Desc.
  ///
  /// In uz, this message translates to:
  /// **'Tolaga boy, ichak harakatini yaxshilaydigan va ko\'p suyuqlik talab qiladigan ratsion.'**
  String get dietTable3Desc;

  /// No description provided for @dietTable3Indications.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali ich qotishi, ichak harakati sustligi.'**
  String get dietTable3Indications;

  /// No description provided for @dietTable3Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Butun don non, grechka, suli, sabzavot va mevalar, o\'rik, olxo\'ri, kefir, o\'simlik yog\'i.'**
  String get dietTable3Allowed;

  /// No description provided for @dietTable3Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Oq non, shirinliklar, choy va qahvani haddan ortiq ichish, qovurilgan va yog\'li taomlar.'**
  String get dietTable3Avoid;

  /// No description provided for @dietTable3SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: suli bo\'tqasi va olma. Tushlik: grechka, sabzavotli salat va qaynatilgan go\'sht. Kechki ovqat: kefir va bug\'doyli salat.'**
  String get dietTable3SampleMenu;

  /// No description provided for @dietTable4Title.
  ///
  /// In uz, this message translates to:
  /// **'Ich ketishi / o\'tkir ichak'**
  String get dietTable4Title;

  /// No description provided for @dietTable4Desc.
  ///
  /// In uz, this message translates to:
  /// **'Ichakni tinchlantiruvchi, kam tolali va yumshoq taomlardan iborat qisqa muddatli ratsion.'**
  String get dietTable4Desc;

  /// No description provided for @dietTable4Indications.
  ///
  /// In uz, this message translates to:
  /// **'O\'tkir enterokolit, ich ketishi, oshqozon-ichak buzilishi.'**
  String get dietTable4Indications;

  /// No description provided for @dietTable4Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Guruch bo\'tqasi, suvda qaynatilgan tovuq, tuxum, oq non, pishirilgan olma, kam yog\'li qatiq.'**
  String get dietTable4Allowed;

  /// No description provided for @dietTable4Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Yog\'li, achchiq va qovurilgan taomlar, sut, xom sabzavot, meva sharbatlari, dudlangan mahsulotlar.'**
  String get dietTable4Avoid;

  /// No description provided for @dietTable4SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: guruch bo\'tqasi. Tushlik: suvda tovuq va oq non. Kechki ovqat: pishirilgan olma va kam yog\'li qatiq.'**
  String get dietTable4SampleMenu;

  /// No description provided for @dietTable5Title.
  ///
  /// In uz, this message translates to:
  /// **'Jigar va o\'t pufagi'**
  String get dietTable5Title;

  /// No description provided for @dietTable5Desc.
  ///
  /// In uz, this message translates to:
  /// **'Jigar va o\'t yo\'llarini ortiqcha yuklamaydigan, kam yog\'li va pishirilgan ratsion.'**
  String get dietTable5Desc;

  /// No description provided for @dietTable5Indications.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali gepatit, xoletsistit, o\'t pufagi kasalliklari.'**
  String get dietTable5Indications;

  /// No description provided for @dietTable5Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Sabzavotli sho\'rvalar, yog\'siz go\'sht va baliq, tvorog, sutli bo\'tqalar, pishirilgan sabzavotlar, mevalar.'**
  String get dietTable5Allowed;

  /// No description provided for @dietTable5Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Qovurilgan, yog\'li, achchiq taomlar, jigar va buyrak mahsulotlari, tuxum sarig\'i (cheklangan), gazli ichimliklar.'**
  String get dietTable5Avoid;

  /// No description provided for @dietTable5SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: sutli grechka. Tushlik: sabzavotli sho\'rva va bug\'da tovuq. Kechki ovqat: tvorog va pishirilgan olma.'**
  String get dietTable5SampleMenu;

  /// No description provided for @dietTable6Title.
  ///
  /// In uz, this message translates to:
  /// **'Buyrak yetishmovchiligi'**
  String get dietTable6Title;

  /// No description provided for @dietTable6Desc.
  ///
  /// In uz, this message translates to:
  /// **'Oqsil va tuzni cheklaydigan, buyraklarga yukni kamaytiruvchi maxsus ratsion.'**
  String get dietTable6Desc;

  /// No description provided for @dietTable6Indications.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali buyrak yetishmovchiligi, og\'ir nefrit.'**
  String get dietTable6Indications;

  /// No description provided for @dietTable6Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Kam oqsilli sabzavotlar, mevalar, guruch, kartoshka, o\'simlik yog\'i (cheklangan), shifokor ruxsati bilan sut mahsulotlari.'**
  String get dietTable6Allowed;

  /// No description provided for @dietTable6Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Tuz, dudlangan va konservalangan mahsulotlar, go\'sht va baliqni ko\'p iste\'mol qilish, banan va quritilgan mevalar (cheklov bilan).'**
  String get dietTable6Avoid;

  /// No description provided for @dietTable6SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: olma va kam tuzli bo\'tqa. Tushlik: sabzavotli sho\'rva va guruch. Kechki ovqat: pishirilgan kartoshka va sabzavot.'**
  String get dietTable6SampleMenu;

  /// No description provided for @dietTable7Title.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali buyrak kasalligi'**
  String get dietTable7Title;

  /// No description provided for @dietTable7Desc.
  ///
  /// In uz, this message translates to:
  /// **'Buyrak faoliyatini qo\'llab-quvvatlovchi, tuzni cheklaydigan yumshoq ratsion.'**
  String get dietTable7Desc;

  /// No description provided for @dietTable7Indications.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali nefrit, pielonefrit, buyrak kasalligi (yetishmovchiliksiz).'**
  String get dietTable7Indications;

  /// No description provided for @dietTable7Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Yog\'siz go\'sht va baliq, tvorog, sabzavot va mevalar, guruch, grechka, kam tuzli non.'**
  String get dietTable7Allowed;

  /// No description provided for @dietTable7Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Juda sho\'r, dudlangan, konservalangan va achchiq taomlar, ko\'p miqdorda go\'sht, gazli ichimliklar.'**
  String get dietTable7Avoid;

  /// No description provided for @dietTable7SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: tvorog va pishirilgan olma. Tushlik: grechka va qaynatilgan tovuq. Kechki ovqat: sabzavotli salat va baliq.'**
  String get dietTable7SampleMenu;

  /// No description provided for @dietTable8Title.
  ///
  /// In uz, this message translates to:
  /// **'Semizlik / vazn kamaytirish'**
  String get dietTable8Title;

  /// No description provided for @dietTable8Desc.
  ///
  /// In uz, this message translates to:
  /// **'Kaloriya kamaytirilgan, oqsil yetarli va tolaga boy ratsion.'**
  String get dietTable8Desc;

  /// No description provided for @dietTable8Indications.
  ///
  /// In uz, this message translates to:
  /// **'Semizlik, ortiqcha vazn, vazn kamaytirish maqsadi.'**
  String get dietTable8Indications;

  /// No description provided for @dietTable8Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Yog\'siz go\'sht va baliq, tuxum, sabzavotlar, ko\'k mevalar, butun don mahsulotlari, kam yog\'li sut mahsulotlari.'**
  String get dietTable8Allowed;

  /// No description provided for @dietTable8Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Shirinliklar, gazli va shirin ichimliklar, qovurilgan taomlar, tez ovqat, oq non va pishiriqlar.'**
  String get dietTable8Avoid;

  /// No description provided for @dietTable8SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: tuxum va sabzavotli salat. Tushlik: bug\'da tovuq va grechka. Kechki ovqat: baliq va bug\'langan sabzavotlar.'**
  String get dietTable8SampleMenu;

  /// No description provided for @dietTable9Title.
  ///
  /// In uz, this message translates to:
  /// **'Qandli diabet'**
  String get dietTable9Title;

  /// No description provided for @dietTable9Desc.
  ///
  /// In uz, this message translates to:
  /// **'Qondagi shakarni barqaror ushlab turuvchi, sekin hazm bo\'ladigan uglevodlarga asoslangan ratsion.'**
  String get dietTable9Desc;

  /// No description provided for @dietTable9Indications.
  ///
  /// In uz, this message translates to:
  /// **'2-tur qandli diabet, insulin qarshiligi, prediabet.'**
  String get dietTable9Indications;

  /// No description provided for @dietTable9Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Sabzavotlar, butun don mahsulotlari, yog\'siz go\'sht va baliq, tuxum, yong\'oq (o\'lchovli), kam shirin mevalar.'**
  String get dietTable9Allowed;

  /// No description provided for @dietTable9Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Shakar, shirinliklar, shirin ichimliklar, oq non, pishiriqlar, qovurilgan taomlar, alkogol.'**
  String get dietTable9Avoid;

  /// No description provided for @dietTable9SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: tvorog va kam shirin meva. Tushlik: bug\'da tovuq, grechka va salat. Kechki ovqat: baliq va sabzavotlar.'**
  String get dietTable9SampleMenu;

  /// No description provided for @dietTable10Title.
  ///
  /// In uz, this message translates to:
  /// **'Yurak-qon tomir'**
  String get dietTable10Title;

  /// No description provided for @dietTable10Desc.
  ///
  /// In uz, this message translates to:
  /// **'Tuz, to\'yingan yog\' va xolesterinni kamaytiruvchi, yurak uchun foydali ratsion.'**
  String get dietTable10Desc;

  /// No description provided for @dietTable10Indications.
  ///
  /// In uz, this message translates to:
  /// **'Gipertoniya, yurak ishemik kasalligi, ateroskleroz, yurak yetishmovchiligi.'**
  String get dietTable10Indications;

  /// No description provided for @dietTable10Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Sabzavot va mevalar, yog\'siz baliq, tovuq, dukkaklilar, o\'simlik yog\'i, butun don mahsulotlari.'**
  String get dietTable10Allowed;

  /// No description provided for @dietTable10Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Tuz, dudlangan va yog\'li go\'sht, sariyog\', qovurilgan taomlar, shirinliklar, gazli ichimliklar.'**
  String get dietTable10Avoid;

  /// No description provided for @dietTable10SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: suli bo\'tqasi va olma. Tushlik: bug\'da baliq va sabzavotli salat. Kechki ovqat: dukkakli sho\'rva va ozgina oq non.'**
  String get dietTable10SampleMenu;

  /// No description provided for @dietTable11Title.
  ///
  /// In uz, this message translates to:
  /// **'Nafas yo\'llari / bronxial astma'**
  String get dietTable11Title;

  /// No description provided for @dietTable11Desc.
  ///
  /// In uz, this message translates to:
  /// **'Allergiya qo\'zg\'atuvchi mahsulotlarni cheklaydigan, immunitetni qo\'llab-quvvatlovchi ratsion.'**
  String get dietTable11Desc;

  /// No description provided for @dietTable11Indications.
  ///
  /// In uz, this message translates to:
  /// **'Bronxial astma, surunkali o\'pka kasalliklari, nafas yo\'llari allergiyasi.'**
  String get dietTable11Indications;

  /// No description provided for @dietTable11Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Yog\'siz sut mahsulotlari, tovuq, baliq, sabzavotlar, grechka, suli, pishirilgan mevalar.'**
  String get dietTable11Allowed;

  /// No description provided for @dietTable11Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Asal, yong\'oq, sitrus, achchiq ziravorlar, dudlangan va konservalangan mahsulotlar, gazli ichimliklar.'**
  String get dietTable11Avoid;

  /// No description provided for @dietTable11SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: suli bo\'tqasi. Tushlik: bug\'da tovuq va grechka. Kechki ovqat: pishirilgan sabzavotlar va baliq.'**
  String get dietTable11SampleMenu;

  /// No description provided for @dietTable12Title.
  ///
  /// In uz, this message translates to:
  /// **'Asab tizimi'**
  String get dietTable12Title;

  /// No description provided for @dietTable12Desc.
  ///
  /// In uz, this message translates to:
  /// **'Magniyga boy, tinchlantiruvchi va uyquni yaxshilovchi ratsion.'**
  String get dietTable12Desc;

  /// No description provided for @dietTable12Indications.
  ///
  /// In uz, this message translates to:
  /// **'Surunkali stress, asab tizimi kasalliklari, uyqu buzilishi.'**
  String get dietTable12Indications;

  /// No description provided for @dietTable12Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Grechka, suli, yong\'oq (o\'lchovli), banan, sabzavotlar, yog\'siz sut mahsulotlari, baliq.'**
  String get dietTable12Allowed;

  /// No description provided for @dietTable12Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Kuchli choy va qahva, energetik ichimliklar, alkogol, achchiq va qovurilgan taomlar, shirinliklar.'**
  String get dietTable12Avoid;

  /// No description provided for @dietTable12SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: suli va banan. Tushlik: grechka va bug\'da baliq. Kechki ovqat: tvorog va pishirilgan sabzavotlar.'**
  String get dietTable12SampleMenu;

  /// No description provided for @dietTable13Title.
  ///
  /// In uz, this message translates to:
  /// **'O\'tkir infeksiyalar'**
  String get dietTable13Title;

  /// No description provided for @dietTable13Desc.
  ///
  /// In uz, this message translates to:
  /// **'Istmani tushiruvchi, suyuqlik va yengil hazm bo\'ladigan oziq-ovqatga boy ratsion.'**
  String get dietTable13Desc;

  /// No description provided for @dietTable13Indications.
  ///
  /// In uz, this message translates to:
  /// **'O\'tkir infeksion kasalliklar, istima, tiklanish davri.'**
  String get dietTable13Indications;

  /// No description provided for @dietTable13Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Suyuq bo\'tqalar, sabzavotli sho\'rvalar, qaynatilgan tovuq, kompot, meva pyuresi, ko\'p suv.'**
  String get dietTable13Allowed;

  /// No description provided for @dietTable13Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Yog\'li, qovurilgan, dudlangan taomlar, achchiq ziravorlar, gazli ichimliklar, alkogol.'**
  String get dietTable13Avoid;

  /// No description provided for @dietTable13SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: guruch bo\'tqasi. Tushlik: tovuqli sabzavotli sho\'rva. Kechki ovqat: sabzavot pyuresi va kompot.'**
  String get dietTable13SampleMenu;

  /// No description provided for @dietTable14Title.
  ///
  /// In uz, this message translates to:
  /// **'Buyrak toshlari'**
  String get dietTable14Title;

  /// No description provided for @dietTable14Desc.
  ///
  /// In uz, this message translates to:
  /// **'Siydik tarkibini yaxshilaydigan, ko\'p suyuqlik talab qiladigan va tosh hosil qiluvchi mahsulotlarni cheklaydigan ratsion.'**
  String get dietTable14Desc;

  /// No description provided for @dietTable14Indications.
  ///
  /// In uz, this message translates to:
  /// **'Buyrak toshlari, urolitiaz, siydik kislotasi yuqori.'**
  String get dietTable14Indications;

  /// No description provided for @dietTable14Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'p suv (2-2,5 l), sabzavot va mevalar, guruch, grechka, kam yog\'li sut mahsulotlari.'**
  String get dietTable14Allowed;

  /// No description provided for @dietTable14Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Oksalatga boy mahsulotlar (ispenak, shokolad), sho\'r va dudlangan taomlar, kuchli choy, ichki organlar.'**
  String get dietTable14Avoid;

  /// No description provided for @dietTable14SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: suli bo\'tqasi va olma. Tushlik: sabzavotli sho\'rva va qaynatilgan tovuq. Kechki ovqat: guruch va bug\'langan sabzavotlar.'**
  String get dietTable14SampleMenu;

  /// No description provided for @dietTable15Title.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy sog\'lom ratsion'**
  String get dietTable15Title;

  /// No description provided for @dietTable15Desc.
  ///
  /// In uz, this message translates to:
  /// **'Maxsus cheklovlarsiz, sog\'lom va muvozanatli ovqatlanish uchun umumiy ratsion.'**
  String get dietTable15Desc;

  /// No description provided for @dietTable15Indications.
  ///
  /// In uz, this message translates to:
  /// **'Salomatlikni saqlash, sog\'lom turmush tarzi, maxsus parhez talab qilinmagan holatlar.'**
  String get dietTable15Indications;

  /// No description provided for @dietTable15Allowed.
  ///
  /// In uz, this message translates to:
  /// **'Sabzavot va mevalar, to\'liq don mahsulotlari, yog\'siz oqsil manbalari, sut mahsulotlari, sog\'lom yog\'lar.'**
  String get dietTable15Allowed;

  /// No description provided for @dietTable15Avoid.
  ///
  /// In uz, this message translates to:
  /// **'Shirinliklar va gazli ichimliklarni haddan ortiq iste\'mol qilish, qovurilgan taomlar, alkogol.'**
  String get dietTable15Avoid;

  /// No description provided for @dietTable15SampleMenu.
  ///
  /// In uz, this message translates to:
  /// **'Nonushta: tvorog va meva. Tushlik: tovuq, grechka va salat. Kechki ovqat: baliq va bug\'langan sabzavotlar.'**
  String get dietTable15SampleMenu;

  /// No description provided for @restrictionDairy.
  ///
  /// In uz, this message translates to:
  /// **'Sut mahsulotlari'**
  String get restrictionDairy;

  /// No description provided for @targetWeightRulerLabel.
  ///
  /// In uz, this message translates to:
  /// **'Maqsad vazn (kg)'**
  String get targetWeightRulerLabel;

  /// No description provided for @bmiStatusUnderweight.
  ///
  /// In uz, this message translates to:
  /// **'Vazn yetishmaydi'**
  String get bmiStatusUnderweight;

  /// No description provided for @bmiStatusNormal.
  ///
  /// In uz, this message translates to:
  /// **'Me\'yoriy vazn'**
  String get bmiStatusNormal;

  /// No description provided for @bmiStatusOverweight.
  ///
  /// In uz, this message translates to:
  /// **'Ortiqcha vazn'**
  String get bmiStatusOverweight;

  /// No description provided for @bmiStatusObese.
  ///
  /// In uz, this message translates to:
  /// **'Semizlik darajasi'**
  String get bmiStatusObese;

  /// No description provided for @suggestedPlanForYou.
  ///
  /// In uz, this message translates to:
  /// **'BMI tahlili bo\'yicha tavsiya: {goal}'**
  String suggestedPlanForYou(String goal);

  /// No description provided for @noHealthConditionsLabel.
  ///
  /// In uz, this message translates to:
  /// **'Hech qanday muammo yo\'q'**
  String get noHealthConditionsLabel;

  /// No description provided for @aiConclusionTitle.
  ///
  /// In uz, this message translates to:
  /// **'AI xulosa va parhez'**
  String get aiConclusionTitle;

  /// No description provided for @aiAnalyzingLabel.
  ///
  /// In uz, this message translates to:
  /// **'AI sizning vazningiz, holatingiz va afzalliklaringizni tahlil qilmoqda...'**
  String get aiAnalyzingLabel;

  /// No description provided for @aiMemoryTitle.
  ///
  /// In uz, this message translates to:
  /// **'AI xotira'**
  String get aiMemoryTitle;

  /// No description provided for @aiMemorySubtitle.
  ///
  /// In uz, this message translates to:
  /// **'AI yodda tutadigan ma\'lumotlar va qaydlar'**
  String get aiMemorySubtitle;

  /// No description provided for @aiMemoryIntro.
  ///
  /// In uz, this message translates to:
  /// **'AI maslahatchi suhbat davomida siz aytgan afzalliklar, allergiyalar, odatlar va sog\'liq holatlarini qurilmada saqlaydi va keyingi javoblarda hisobga oladi.'**
  String get aiMemoryIntro;

  /// No description provided for @aiMemoryProfileSummaryTitle.
  ///
  /// In uz, this message translates to:
  /// **'Profil ma\'lumotlari'**
  String get aiMemoryProfileSummaryTitle;

  /// No description provided for @aiMemorySavedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Saqlangan qaydlar ({count})'**
  String aiMemorySavedTitle(int count);

  /// No description provided for @aiMemoryEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha shaxsiy qaydlar yo\'q'**
  String get aiMemoryEmptyTitle;

  /// No description provided for @aiMemoryEmptyMessage.
  ///
  /// In uz, this message translates to:
  /// **'Odatlaringiz, afzalliklaringiz yoki eslatmalarni qo\'shing. Suhbatda aytilgan muhim ma\'lumotlar ham avtomatik saqlanadi.'**
  String get aiMemoryEmptyMessage;

  /// No description provided for @aiMemoryAdd.
  ///
  /// In uz, this message translates to:
  /// **'Qayd qo\'shish'**
  String get aiMemoryAdd;

  /// No description provided for @aiMemoryEditTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xotirani tahrirlash'**
  String get aiMemoryEditTitle;

  /// No description provided for @aiMemoryDeleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xotirani o\'chirish'**
  String get aiMemoryDeleteTitle;

  /// No description provided for @aiMemoryHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: Kechqurun 20:00 dan keyin shirinlik va non yemayman'**
  String get aiMemoryHint;

  /// No description provided for @aiMemoryCategory.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriya'**
  String get aiMemoryCategory;

  /// No description provided for @aiMemorySavedToast.
  ///
  /// In uz, this message translates to:
  /// **'Xotira saqlandi'**
  String get aiMemorySavedToast;

  /// No description provided for @aiMemoryUpdatedToast.
  ///
  /// In uz, this message translates to:
  /// **'Xotira yangilandi'**
  String get aiMemoryUpdatedToast;

  /// No description provided for @aiMemoryDeletedToast.
  ///
  /// In uz, this message translates to:
  /// **'Xotira o\'chirildi'**
  String get aiMemoryDeletedToast;

  /// No description provided for @aiMemoryUpdatedOn.
  ///
  /// In uz, this message translates to:
  /// **'Yangilangan: {date}'**
  String aiMemoryUpdatedOn(String date);

  /// No description provided for @aiMemoryCategoryDislike.
  ///
  /// In uz, this message translates to:
  /// **'Yoqtirmaydigan'**
  String get aiMemoryCategoryDislike;

  /// No description provided for @aiMemoryCategoryLike.
  ///
  /// In uz, this message translates to:
  /// **'Yoqtiradigan'**
  String get aiMemoryCategoryLike;

  /// No description provided for @aiMemoryCategoryAllergy.
  ///
  /// In uz, this message translates to:
  /// **'Allergiya'**
  String get aiMemoryCategoryAllergy;

  /// No description provided for @aiMemoryCategoryDietHabit.
  ///
  /// In uz, this message translates to:
  /// **'Parhez odati'**
  String get aiMemoryCategoryDietHabit;

  /// No description provided for @aiMemoryCategoryHealthFact.
  ///
  /// In uz, this message translates to:
  /// **'Salomatlik holati'**
  String get aiMemoryCategoryHealthFact;

  /// No description provided for @aiMemoryCategoryGeneral.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy'**
  String get aiMemoryCategoryGeneral;

  /// No description provided for @chatErrorOffline.
  ///
  /// In uz, this message translates to:
  /// **'Internet aloqasi yo\'q. Ulanishni tekshirib, qayta urinib ko\'ring.'**
  String get chatErrorOffline;

  /// No description provided for @chatErrorTimeout.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov juda uzoq davom etdi. Sekin ulanishda qayta urinib ko\'ring.'**
  String get chatErrorTimeout;

  /// No description provided for @chatErrorRateLimit.
  ///
  /// In uz, this message translates to:
  /// **'Juda ko\'p so\'rov yuborildi. Birozdan so\'ng qayta urinib ko\'ring.'**
  String get chatErrorRateLimit;

  /// No description provided for @chatErrorServer.
  ///
  /// In uz, this message translates to:
  /// **'Serverda xatolik yuz berdi. Keyinroq qayta urinib ko\'ring.'**
  String get chatErrorServer;

  /// No description provided for @chatErrorEmptyResponse.
  ///
  /// In uz, this message translates to:
  /// **'AI bo\'sh yoki bloklangan javob qaytardi. Qayta urinib ko\'ring.'**
  String get chatErrorEmptyResponse;

  /// No description provided for @chatErrorParse.
  ///
  /// In uz, this message translates to:
  /// **'AI javobini o\'qib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get chatErrorParse;

  /// No description provided for @themeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Mavzu'**
  String get themeLabel;

  /// No description provided for @themeLight.
  ///
  /// In uz, this message translates to:
  /// **'Yorug\''**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In uz, this message translates to:
  /// **'Qora'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In uz, this message translates to:
  /// **'Tizim'**
  String get themeSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In uz, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageRussian.
  ///
  /// In uz, this message translates to:
  /// **'Русский'**
  String get languageRussian;

  /// No description provided for @chatClearHistory.
  ///
  /// In uz, this message translates to:
  /// **'Tarixni tozalash'**
  String get chatClearHistory;

  /// No description provided for @welcomeNewYearBadge.
  ///
  /// In uz, this message translates to:
  /// **'2027'**
  String get welcomeNewYearBadge;

  /// No description provided for @welcomeHeroTitle.
  ///
  /// In uz, this message translates to:
  /// **'Milliy taomlar bilan sog\'lom ovqatlaning'**
  String get welcomeHeroTitle;

  /// No description provided for @welcomeHeroSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbek taomlari, shifokor parhez stollari va shaxsiy AI yordamchi — barchasi kundalik hayotingizga mos.'**
  String get welcomeHeroSubtitle;

  /// No description provided for @welcomeTrustPevzner.
  ///
  /// In uz, this message translates to:
  /// **'15 ta Pevzner stoli'**
  String get welcomeTrustPevzner;

  /// No description provided for @welcomeTrustDishes.
  ///
  /// In uz, this message translates to:
  /// **'48+ milliy taom'**
  String get welcomeTrustDishes;

  /// No description provided for @welcomeTrustAi.
  ///
  /// In uz, this message translates to:
  /// **'AI parhez nazorati'**
  String get welcomeTrustAi;

  /// No description provided for @welcomePrimaryCta.
  ///
  /// In uz, this message translates to:
  /// **'Boshlash'**
  String get welcomePrimaryCta;

  /// No description provided for @welcomeDemoQuickLabel.
  ///
  /// In uz, this message translates to:
  /// **'Sinov hisoblari'**
  String get welcomeDemoQuickLabel;

  /// No description provided for @welcomePlanPreviewTitle.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsiy kunlik reja'**
  String get welcomePlanPreviewTitle;

  /// No description provided for @welcomeKicker.
  ///
  /// In uz, this message translates to:
  /// **'Yangi yil — yangi odat'**
  String get welcomeKicker;

  /// No description provided for @welcomeEditorialTitle.
  ///
  /// In uz, this message translates to:
  /// **'Milliy taomlar bilan sog\'lom ovqatlaning'**
  String get welcomeEditorialTitle;

  /// No description provided for @welcomeEditorialBody.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbek taomlari, shifokor parhez stollari va shaxsiy AI yordamchi — barchasi kundalik hayotingizga mos.'**
  String get welcomeEditorialBody;

  /// No description provided for @welcomeStartCta.
  ///
  /// In uz, this message translates to:
  /// **'Boshlash'**
  String get welcomeStartCta;

  /// No description provided for @welcomeSignInCta.
  ///
  /// In uz, this message translates to:
  /// **'Hisobga kirish'**
  String get welcomeSignInCta;

  /// No description provided for @welcomeQuickDemoTrigger.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor sinov kirishi'**
  String get welcomeQuickDemoTrigger;

  /// No description provided for @welcomeDemoSheetTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sinov hisoblari'**
  String get welcomeDemoSheetTitle;

  /// No description provided for @chatNewThread.
  ///
  /// In uz, this message translates to:
  /// **'Yangi suhbat'**
  String get chatNewThread;

  /// No description provided for @chatConversations.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatlar'**
  String get chatConversations;

  /// No description provided for @chatNoConversations.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha saqlangan suhbat yo\'q'**
  String get chatNoConversations;

  /// No description provided for @chatMedicineRefusal.
  ///
  /// In uz, this message translates to:
  /// **'Nutri AI dori-darmon yoki tibbiy preparatlar tavsiya qilmaydi — dorilar bo\'yicha shifokorga murojaat qiling.'**
  String get chatMedicineRefusal;

  /// No description provided for @chatSafetyPrecaution.
  ///
  /// In uz, this message translates to:
  /// **'Eslatma: allergiya va shaxsiy holatingizni hisobga oling; surunkali kasallikda shifokor bilan maslahatlashing.'**
  String get chatSafetyPrecaution;

  /// No description provided for @unitKcal.
  ///
  /// In uz, this message translates to:
  /// **'kkal'**
  String get unitKcal;

  /// No description provided for @unitGram.
  ///
  /// In uz, this message translates to:
  /// **'g'**
  String get unitGram;

  /// No description provided for @unitMilliliter.
  ///
  /// In uz, this message translates to:
  /// **'ml'**
  String get unitMilliliter;

  /// No description provided for @unitKilogram.
  ///
  /// In uz, this message translates to:
  /// **'kg'**
  String get unitKilogram;

  /// No description provided for @unitLiter.
  ///
  /// In uz, this message translates to:
  /// **'l'**
  String get unitLiter;

  /// No description provided for @ingredientCatMeatFish.
  ///
  /// In uz, this message translates to:
  /// **'Go\'sht va baliq'**
  String get ingredientCatMeatFish;

  /// No description provided for @ingredientCatEggsDairy.
  ///
  /// In uz, this message translates to:
  /// **'Tuxum va sut mahsulotlari'**
  String get ingredientCatEggsDairy;

  /// No description provided for @ingredientCatGrains.
  ///
  /// In uz, this message translates to:
  /// **'Don va kraxmal'**
  String get ingredientCatGrains;

  /// No description provided for @ingredientCatLegumes.
  ///
  /// In uz, this message translates to:
  /// **'Dukkaklilar'**
  String get ingredientCatLegumes;

  /// No description provided for @ingredientCatVegetables.
  ///
  /// In uz, this message translates to:
  /// **'Sabzavotlar'**
  String get ingredientCatVegetables;

  /// No description provided for @ingredientCatGreens.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'kat va ziravorlar'**
  String get ingredientCatGreens;

  /// No description provided for @ingredientCatFruits.
  ///
  /// In uz, this message translates to:
  /// **'Mevalar'**
  String get ingredientCatFruits;

  /// No description provided for @ingredientCatOilsFats.
  ///
  /// In uz, this message translates to:
  /// **'Yog\'lar'**
  String get ingredientCatOilsFats;

  /// No description provided for @ingredientCatNuts.
  ///
  /// In uz, this message translates to:
  /// **'Yong\'oqlar'**
  String get ingredientCatNuts;

  /// No description provided for @ingredientCatBeverages.
  ///
  /// In uz, this message translates to:
  /// **'Ichimliklar'**
  String get ingredientCatBeverages;

  /// No description provided for @ingredientCatSpicesSweets.
  ///
  /// In uz, this message translates to:
  /// **'Shirinlik va ziravorlar'**
  String get ingredientCatSpicesSweets;

  /// No description provided for @ingredientCatOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa'**
  String get ingredientCatOther;

  /// No description provided for @ingredientsSearchHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalliq qidirish (uz, ru, en)'**
  String get ingredientsSearchHint;

  /// No description provided for @ingredientsSearchEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Masalliq topilmadi'**
  String get ingredientsSearchEmptyTitle;

  /// No description provided for @ingredientsSearchEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa nom bilan qidiring yoki qidiruvni tozalang.'**
  String get ingredientsSearchEmptyBody;

  /// No description provided for @ingredientsResetSearch.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruvni tozalash'**
  String get ingredientsResetSearch;

  /// No description provided for @ingredientsClearSelection.
  ///
  /// In uz, this message translates to:
  /// **'Tozalash'**
  String get ingredientsClearSelection;

  /// No description provided for @ingredientsSelectedCount.
  ///
  /// In uz, this message translates to:
  /// **'Tanlangan: {count}'**
  String ingredientsSelectedCount(String count);

  /// No description provided for @ingredientsUnmatchedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Katalogda topilmagan'**
  String get ingredientsUnmatchedTitle;

  /// No description provided for @ingredientsUnmatchedHint.
  ///
  /// In uz, this message translates to:
  /// **'Bu nomlar katalogda yo\'q, ularni qo\'lda tanlang.'**
  String get ingredientsUnmatchedHint;

  /// No description provided for @ingredientsMixCta.
  ///
  /// In uz, this message translates to:
  /// **'Aralashtirish ({count})'**
  String ingredientsMixCta(String count);

  /// No description provided for @ingredientsMixEmptySelection.
  ///
  /// In uz, this message translates to:
  /// **'Avval kamida bitta masalliq tanlang.'**
  String get ingredientsMixEmptySelection;

  /// No description provided for @aiActionConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Kundalikka qo\'shish'**
  String get aiActionConfirm;

  /// No description provided for @aiActionEdit.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get aiActionEdit;

  /// No description provided for @aiActionDismiss.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get aiActionDismiss;

  /// No description provided for @aiActionLogged.
  ///
  /// In uz, this message translates to:
  /// **'Kundalikka qo\'shildi'**
  String get aiActionLogged;

  /// No description provided for @aiActionUndo.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get aiActionUndo;

  /// No description provided for @aiActionWaterLogged.
  ///
  /// In uz, this message translates to:
  /// **'Qayd etildi'**
  String get aiActionWaterLogged;

  /// No description provided for @aiActionEditTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yozuvni tahrirlash'**
  String get aiActionEditTitle;

  /// No description provided for @aiActionMealSlot.
  ///
  /// In uz, this message translates to:
  /// **'Ovqat vaqti'**
  String get aiActionMealSlot;

  /// No description provided for @aiActionAmountGrams.
  ///
  /// In uz, this message translates to:
  /// **'Miqdor (g)'**
  String get aiActionAmountGrams;

  /// No description provided for @aiActionAmountMl.
  ///
  /// In uz, this message translates to:
  /// **'Suv (ml)'**
  String get aiActionAmountMl;

  /// No description provided for @aiActionSave.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash'**
  String get aiActionSave;

  /// No description provided for @aiActionReady.
  ///
  /// In uz, this message translates to:
  /// **'Kundalikka qo\'shishni tasdiqlaysizmi?'**
  String get aiActionReady;

  /// No description provided for @aiActionLogFailed.
  ///
  /// In uz, this message translates to:
  /// **'Kundalikka yozib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get aiActionLogFailed;

  /// No description provided for @aiActionUndone.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv o\'chirildi'**
  String get aiActionUndone;

  /// No description provided for @aiActionDismissed.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get aiActionDismissed;

  /// No description provided for @aiActionLogging.
  ///
  /// In uz, this message translates to:
  /// **'Saqlanmoqda...'**
  String get aiActionLogging;

  /// No description provided for @aiActionWaterTitle.
  ///
  /// In uz, this message translates to:
  /// **'Suv qayd etish'**
  String get aiActionWaterTitle;

  /// No description provided for @aiActionMealTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taomni kundalikka qo\'shish'**
  String get aiActionMealTitle;

  /// No description provided for @aiActionNoItems.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv uchun ma\'lumot yetarli emas.'**
  String get aiActionNoItems;

  /// No description provided for @aiIngredientBridgeTitle.
  ///
  /// In uz, this message translates to:
  /// **'Masalliqlar'**
  String get aiIngredientBridgeTitle;

  /// No description provided for @aiIngredientBridgeUnmatched.
  ///
  /// In uz, this message translates to:
  /// **'Katalogda yo\'q: {terms}'**
  String aiIngredientBridgeUnmatched(String terms);

  /// No description provided for @aiIngredientBridgeOpen.
  ///
  /// In uz, this message translates to:
  /// **'Masalliqlarda ochish ({count})'**
  String aiIngredientBridgeOpen(String count);

  /// No description provided for @aiIngredientBridgeNoMatch.
  ///
  /// In uz, this message translates to:
  /// **'Mos masalliq topilmadi.'**
  String get aiIngredientBridgeNoMatch;

  /// No description provided for @ingredientsPlanPreselected.
  ///
  /// In uz, this message translates to:
  /// **'Reja bo\'yicha tanlangan masalliqlar'**
  String get ingredientsPlanPreselected;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru', 'uz'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
    case 'uz':
      return AppLocalizationsUz();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
