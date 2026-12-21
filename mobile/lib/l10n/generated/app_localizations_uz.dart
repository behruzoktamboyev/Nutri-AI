// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

  @override
  String get appName => 'Nutri AI';

  @override
  String get tagline => 'Sog\'lom hayot — aqlli tanlov bilan!';

  @override
  String get retry => 'Qayta urinish';

  @override
  String get cancel => 'Bekor qilish';

  @override
  String get save => 'Saqlash';

  @override
  String get continueLabel => 'Davom etish';

  @override
  String get back => 'Orqaga';

  @override
  String get close => 'Yopish';

  @override
  String get add => 'Qo\'shish';

  @override
  String get edit => 'Tahrirlash';

  @override
  String get delete => 'O\'chirish';

  @override
  String get search => 'Qidirish';

  @override
  String get loading => 'Yuklanmoqda...';

  @override
  String get saving => 'Saqlanmoqda...';

  @override
  String get errorGeneric => 'Xatolik yuz berdi. Qayta urinib ko\'ring.';

  @override
  String get networkError => 'Internet aloqasi yo\'q. Qayta urinib ko\'ring.';

  @override
  String get notFound => 'Ma\'lumot topilmadi';

  @override
  String get emptyTitle => 'Hozircha bo\'sh';

  @override
  String get logout => 'Chiqish';

  @override
  String get login => 'Kirish';

  @override
  String get register => 'Ro\'yxatdan o\'tish';

  @override
  String get premium => 'Premium';

  @override
  String get free => 'Bepul';

  @override
  String get verified => 'Tasdiqlangan';

  @override
  String get viewAll => 'Barchasi';

  @override
  String get optional => 'ixtiyoriy';

  @override
  String get requiredField => 'Bu maydon majburiy';

  @override
  String get invalidEmail => 'Email manzil noto\'g\'ri';

  @override
  String get invalidPhone => 'Telefon raqam noto\'g\'ri';

  @override
  String get passwordMin => 'Parol kamida 6 belgidan iborat bo\'lsin';

  @override
  String get invalidCredentials => 'Email/telefon yoki parol noto\'g\'ri.';

  @override
  String get loginTimeout =>
      'So\'rov vaqti tugadi. Internet aloqasini tekshirib, qayta urinib ko\'ring.';

  @override
  String loginServerError(String status) {
    return 'Server xatoligi ($status). Birozdan so\'ng qayta urinib ko\'ring.';
  }

  @override
  String get loginAccountInactive =>
      'Hisobingiz faol emas yoki tasdiqlanmagan.';

  @override
  String get loginParseError =>
      'Serverdan noto\'g\'ri javob olindi. Qayta urinib ko\'ring.';

  @override
  String get sessionExpired => 'Sessiya muddati tugadi. Qayta kiring.';

  @override
  String get forbiddenRole => 'Ruxsat yo\'q';

  @override
  String get inviteRequired => 'Yopiq beta uchun taklif kodi kerak.';

  @override
  String get loginTitle => 'Hisobingizga kiring';

  @override
  String get loginSubtitle => 'Email yoki telefon raqamingiz bilan davom eting';

  @override
  String get identifierLabel => 'Email yoki telefon';

  @override
  String get passwordLabel => 'Parol';

  @override
  String get forgotPassword => 'Parolni unutdingizmi?';

  @override
  String get loginButton => 'Kirish';

  @override
  String get orDivider => 'yoki';

  @override
  String get otpButton => 'Telefon orqali kod olish';

  @override
  String get noAccount => 'Hisobingiz yo\'qmi?';

  @override
  String get registerLink => 'Ro\'yxatdan o\'tish';

  @override
  String get registerTitle => 'Hisob yarating';

  @override
  String get fullNameLabel => 'To\'liq ism';

  @override
  String get firstNameLabel => 'Ism';

  @override
  String get lastNameLabel => 'Familiya';

  @override
  String get emailLabel => 'Email';

  @override
  String get phoneLabel => 'Telefon raqam';

  @override
  String get inviteCodeLabel => 'Taklif kodi';

  @override
  String get consentLabel => 'Foydalanish shartlariga roziman';

  @override
  String get termsConsentPrefix => 'Men ';

  @override
  String get termsLinkLabel => 'Foydalanish shartlari';

  @override
  String get termsConsentSuffix => 'ga roziman';

  @override
  String get termsPrivacyTitle => 'Foydalanish shartlari va maxfiylik';

  @override
  String get termsPrivacyIntro =>
      'Nutri AI xizmatlaridan foydalanishdan oldin quyidagi shartlar va maxfiylik qoidalari bilan tanishib chiqing.';

  @override
  String get termsPrivacyUseTitle => 'Foydalanish shartlari';

  @override
  String get termsPrivacyUseBody =>
      'Nutri AI sog\'lom ovqatlanish va kunlik kaloriya hisob-kitoblarini qo\'llab-quvvatlash uchun taqdim etiladi. Xizmatdan foydalanganda kiritilgan ma\'lumotlarning to\'g\'riligi uchun foydalanuvchi javobgar bo\'ladi.\n\nIlovadagi tavsiyalar umumiy axborot xarakteriga ega. Tibbiy holat, homiladorlik yoki surunkali kasallik mavjud bo\'lsa, parhezni o\'zgartirishdan oldin shifokor yoki dietolog bilan maslahatlashing.';

  @override
  String get termsPrivacyPrivacyTitle => 'Maxfiylik siyosati';

  @override
  String get termsPrivacyPrivacyBody =>
      'Biz sizning profil ma\'lumotlaringiz, ovqatlanish yozuvlari va ilova sozlamalarini xizmatni taqdim etish, hisob-kitoblarni shaxsiylashtirish va texnik xatolarni bartaraf etish maqsadida qayta ishlaymiz.\n\nMa\'lumotlaringiz uchinchi shaxslarga sotilmaydi. Xizmat doirasida zarur bo\'lgan ma\'lumotlar xavfsiz ulanish orqali uzatiladi va ilova ichidagi maxfiylik sozlamalari orqali boshqariladi.';

  @override
  String get termsPrivacyHealthTitle => 'Sog\'liq ma\'lumotlari';

  @override
  String get termsPrivacyHealthBody =>
      'Sog\'liq holatlari, allergiyalar va dori-darmonlar haqidagi ma\'lumotlar sizga mos parhez stolini tanlash uchun ishlatiladi. Ushbu ma\'lumotlarni to\'g\'ri va dolzarb saqlash foydalanuvchi zimmasida.\n\nAI tavsiyalari shifokor tashxisi yoki davolash rejasini almashtirmaydi.';

  @override
  String get termsPrivacyAiTitle => 'AI tavsiyalari';

  @override
  String get termsPrivacyAiBody =>
      'AI yordamchi taqdim etgan javoblar umumiy ma\'lumot uchun mo\'ljallangan bo\'lib, individual tibbiy maslahat hisoblanmaydi. Allergiya yoki salomatlikka oid shubha tug\'ilsa, mutaxassisga murojaat qiling.';

  @override
  String get termsPrivacyFooter =>
      'Oxirgi yangilanish: 2026-yil dekabr. Yakuniy huquqiy matn tasdiqlangach, ushbu sahifa yangilanadi.';

  @override
  String get alreadyHave => 'Hisobingiz bormi?';

  @override
  String get loginLink => 'Kirish';

  @override
  String get otpTitle => 'Kodni kiriting';

  @override
  String otpSubtitle(String identifier) {
    return '$identifier raqamiga yuborilgan 6 xonali kod';
  }

  @override
  String get otpLabel => 'Tasdiqlash kodi';

  @override
  String otpDevHint(String code) {
    return 'Sinov kodi: $code';
  }

  @override
  String get sendCode => 'Kod yuborish';

  @override
  String get verify => 'Tasdiqlash';

  @override
  String get resend => 'Qayta yuborish';

  @override
  String get pilotTitle => 'Yopiq beta';

  @override
  String get pilotBody =>
      'Urganch uchun yopiq beta. Taklif kodi yoki kutish ro\'yxati orqali qo\'shiling.';

  @override
  String get waitlistButton => 'Kutish ro\'yxatiga yozilish';

  @override
  String get waitlistTitle => 'Kutish ro\'yxati';

  @override
  String get waitlistSuccess => 'Siz kutish ro\'yxatiga qo\'shildingiz.';

  @override
  String get cityLabel => 'Shahar';

  @override
  String get onboardingTitle => 'Siz haqingizda';

  @override
  String get onboardingSubtitle =>
      'Maqsadlaringizni hisoblash uchun bir necha savol';

  @override
  String stepProgress(int current, int total) {
    return '$current/$total';
  }

  @override
  String get ageLabel => 'Yosh';

  @override
  String get genderLabel => 'Jins';

  @override
  String get genderMale => 'Erkak';

  @override
  String get genderFemale => 'Ayol';

  @override
  String get heightLabel => 'Bo\'y (sm)';

  @override
  String get currentWeightLabel => 'Joriy vazn (kg)';

  @override
  String get targetWeightLabel => 'Maqsad vazn (kg)';

  @override
  String get activityLabel => 'Kundalik harakat';

  @override
  String get activitySedentary => 'Kam harakat';

  @override
  String get activityLight => 'Yengil';

  @override
  String get activityModerate => 'O\'rtacha';

  @override
  String get activityActive => 'Faol';

  @override
  String get activityVeryActive => 'Juda faol';

  @override
  String get goalLabel => 'Maqsad';

  @override
  String get goalLose => 'Vazn yo\'qotish';

  @override
  String get goalMaintain => 'Saqlab turish';

  @override
  String get goalGain => 'Vazn yig\'ish';

  @override
  String get mealsPerDayLabel => 'Kunlik ovqatlanish soni';

  @override
  String get restrictionsLabel => 'Parhez cheklovlari';

  @override
  String get allergiesLabel => 'Allergiyalar';

  @override
  String get dislikedLabel => 'Yoqtirmaydigan mahsulotlar';

  @override
  String get habitsTitle => 'Odatlar va budjet';

  @override
  String get homeCookingLabel => 'Uyda pishirish';

  @override
  String get habitMostlyHome => 'Ko\'pincha uyda';

  @override
  String get habitBalanced => 'Aralash';

  @override
  String get habitMostlyOrder => 'Ko\'pincha buyurtma';

  @override
  String get budgetLabel => 'Budjet';

  @override
  String get budgetEconomy => 'Tejamkor';

  @override
  String get budgetStandard => 'O\'rtacha';

  @override
  String get budgetFlexible => 'Qulay';

  @override
  String get householdLabel => 'Oila a\'zolari soni';

  @override
  String get resultTitle => 'Sizning kunlik me\'yoringiz';

  @override
  String get bmrLabel => 'BMR';

  @override
  String get tdeeLabel => 'TDEE';

  @override
  String get bmrSubtitle => 'Dam olish holatida sarflanadigan kaloriya';

  @override
  String get tdeeSubtitle => 'Kunlik jami sarflanadigan kaloriya';

  @override
  String get dailyKcal => 'Kunlik kaloriya';

  @override
  String get dailyWater => 'Kunlik suv';

  @override
  String get resultNote => 'Taxminiy hisob; keyin tahrirlash mumkin.';

  @override
  String get safetyConsentLabel => 'Xavfsizlik shartlariga roziman';

  @override
  String get safetyDisclaimer =>
      'AI xulosasi va parhez tavsiyalari umumiy ma\'lumot uchun bo\'lib, tibbiy tashxis yoki shifokor maslahati o\'rnini bosmaydi.';

  @override
  String get safetyConsentRequired =>
      'Davom etish uchun xavfsizlik shartlariga rozilik bering';

  @override
  String get editManually => 'Qo\'lda tahrirlash';

  @override
  String get startPlan => 'Rejamni boshlash';

  @override
  String greeting(String name) {
    return 'Salom, $name';
  }

  @override
  String todayLabel(String date) {
    return 'Bugun, $date';
  }

  @override
  String get remainingKcal => 'Qolgan kaloriya';

  @override
  String ofKcal(String consumed, String target) {
    return '$consumed/$target kcal';
  }

  @override
  String get protein => 'Oqsil';

  @override
  String get fat => 'Yog\'';

  @override
  String get carbs => 'Uglevod';

  @override
  String get addMeal => 'Ovqat qo\'shish';

  @override
  String get homeKcalLeft => 'kcal qoldi';

  @override
  String get homeViewStatistics => 'Statistikani ko\'rish';

  @override
  String get homeEaten => 'Yedim';

  @override
  String get homeAiCardTitle => 'AI maslahatchi';

  @override
  String get homeAiCardSubtitle =>
      'Parhez va ovqatlanish bo\'yicha savol bering';

  @override
  String get chatTitle => 'AI maslahatchi';

  @override
  String get chatSubtitle => 'Parhez va ovqatlanish bo\'yicha savol bering';

  @override
  String get chatInputHint => 'Savolingizni yozing...';

  @override
  String get chatSend => 'Yuborish';

  @override
  String get chatGreeting =>
      'Assalomu alaykum! Men Nutri AI maslahatchisiman. Parhez, kaloriya yoki taom tanlash bo\'yicha savol bering.';

  @override
  String get chatError => 'AI javob qaytarmadi. Qayta urinib ko\'ring.';

  @override
  String get chatThinking => 'AI javob yozmoqda...';

  @override
  String get chatSuggestion1 => 'Kechki ovqatga nima yeyman?';

  @override
  String get chatSuggestion2 => 'Vazn tashlashga yordam bering';

  @override
  String get chatSuggestion3 => 'Bugungi kaloriyam qanday?';

  @override
  String kundalikTableBadge(int number, String title) {
    return 'Parhez stoli №$number — $title';
  }

  @override
  String get kundalikWhy => 'Nima uchun sizga shu stol tayinlandi?';

  @override
  String get kundalikCanEat => 'Yeyish mumkin';

  @override
  String get kundalikLimit => 'Cheklangan';

  @override
  String get kundalikAvoid => 'Cheklash / Taqiqlanadi';

  @override
  String get kundalikFoodChecker => 'Taomni tekshirish';

  @override
  String get kundalikFoodCheckerHint => 'Taom yoki mahsulot nomi...';

  @override
  String get kundalikCheck => 'Tekshirish';

  @override
  String get kundalikReviewPending => 'Klinik tekshiruv kutilmoqda';

  @override
  String get kundalikReviewNeeded => 'Dietolog ko\'rigi tavsiya etiladi';

  @override
  String get kundalikIncomplete => 'Onboardingni yakunlang';

  @override
  String get kundalikEmptySlot =>
      'Ushbu bo\'lim bo\'yicha ma\'lumotlar tekshirilmoqda / to\'ldirilmoqda';

  @override
  String get kundalikSuggestedTitle => 'Sizga tavsiya etilgan taomlar';

  @override
  String get kundalikSuggestedHint =>
      'Yuqoriga surib boshqa tavsiyalarni ko\'ring';

  @override
  String get bozor => 'Buyurtma';

  @override
  String get deliveryPageTitle => 'Yetkazib berish';

  @override
  String get water => 'Suv';

  @override
  String get weight => 'Vazn';

  @override
  String get streak => 'Seriya';

  @override
  String get waterAdd => '+250 ml';

  @override
  String get weightAdd => 'Qayd etish';

  @override
  String streakDays(int days) {
    return '$days kun';
  }

  @override
  String get streakStart => 'Bugun seriyani boshlang';

  @override
  String get streakContinue => 'Bugun davom eting';

  @override
  String get todaysPlan => 'Bugungi reja';

  @override
  String get ateAsPlanned => 'Rejadagidek yedim';

  @override
  String get noPlanTitle => '7 kunlik AI reja tuzing';

  @override
  String get recentMeals => 'Oxirgi qo\'shilganlar';

  @override
  String get relog => 'Qayta +';

  @override
  String get dailyScore => 'Kunlik ball';

  @override
  String get dailyScoreInfo =>
      'Rejaga amallik, makro balans va suv asosida hisoblanadi.';

  @override
  String get diaryTitle => 'Kundalik';

  @override
  String remainingShort(String kcal) {
    return 'Qolgan $kcal';
  }

  @override
  String get breakfast => 'Nonushta';

  @override
  String get lunch => 'Tushlik';

  @override
  String get dinner => 'Kechki ovqat';

  @override
  String get snack => 'Tamaddi';

  @override
  String get addToSlot => 'Taom qo\'shish';

  @override
  String get quickAdd => 'Tez qo\'shish';

  @override
  String get photoAi => 'Foto AI';

  @override
  String get quickAddTitle => 'Taom qo\'shish';

  @override
  String get searchDishHint => 'osh, palov, sho\'rva...';

  @override
  String get favorites => 'Sevimlilar';

  @override
  String get recent => 'Oxirgilar';

  @override
  String get weightGrams => 'Vazn (g)';

  @override
  String rawWeightG(String grams) {
    return '$grams g';
  }

  @override
  String get presetHalf => '0.5x';

  @override
  String get presetOne => '1x';

  @override
  String get presetOneHalf => '1.5x';

  @override
  String get customEntry => 'Qo\'lda kiritish';

  @override
  String get entryName => 'Taom nomi';

  @override
  String get entryKcal => 'Kaloriya (kcal)';

  @override
  String get entryProtein => 'Oqsil (g)';

  @override
  String get entryFat => 'Yog\' (g)';

  @override
  String get entryCarbs => 'Uglevod (g)';

  @override
  String get portionWeight => 'Porsiya (g)';

  @override
  String get addToDiary => 'Kundalikka qo\'shish';

  @override
  String get entrySaved => 'Kundalikka qo\'shildi';

  @override
  String get entryDeleted => 'Yozuv o\'chirildi';

  @override
  String get undo => 'Qaytarish';

  @override
  String get editEntry => 'Tahrirlash';

  @override
  String get deleteEntry => 'O\'chirish';

  @override
  String get noEntries => 'Bu bo\'limda yozuv yo\'q';

  @override
  String get orderBadge => 'Buyurtma';

  @override
  String get planBadge => 'Reja';

  @override
  String get photoBadge => 'Foto';

  @override
  String get manualBadge => 'Qo\'lda';

  @override
  String get historyTitle => 'Tarix';

  @override
  String get historyEmpty => 'Tarix bo\'sh';

  @override
  String get dishesTitle => 'Taomlar bazasi';

  @override
  String get searchDishesHint => 'osh, palov, sho\'rva...';

  @override
  String get categoryAll => 'Barchasi';

  @override
  String get categoryMain => 'Asosiy';

  @override
  String get categorySoup => 'Sho\'rva';

  @override
  String get categorySalad => 'Salat';

  @override
  String get categoryBreakfast => 'Nonushta';

  @override
  String get categoryDrink => 'Ichimlik';

  @override
  String kcalPerPortion(String kcal) {
    return '$kcal kcal';
  }

  @override
  String get portionDetails => 'Porsiya tafsiloti';

  @override
  String get ingredientsTitle => 'Masalliqlar';

  @override
  String get stepsTitle => 'Tayyorlash';

  @override
  String get allergensTitle => 'Allergenlar';

  @override
  String get noAllergens => 'Allergen yo\'q';

  @override
  String get nutritionPer100g => '100 g uchun';

  @override
  String get nutritionPerPortion => 'Porsiya uchun';

  @override
  String get variantsTitle => 'Variantlar';

  @override
  String get homeVariant => 'Uy';

  @override
  String get restaurantVariant => 'Restoran';

  @override
  String get noDishes => 'Taom topilmadi';

  @override
  String get photoTitle => 'Foto tahlili';

  @override
  String get photoCaptureTitle => 'Taomni suratga oling';

  @override
  String get photoCaptureBody => 'Kamera yoki galereyadan rasm tanlang';

  @override
  String get takePhoto => 'Kamera';

  @override
  String get chooseGallery => 'Galereya';

  @override
  String get analyzing => 'Rasm tahlil qilinmoqda...';

  @override
  String get noteLabel => 'Izoh (ixtiyoriy)';

  @override
  String get analysisFailed => 'Rasmni tahlil qilib bo\'lmadi';

  @override
  String get manualEntry => 'Qo\'lda kiritish';

  @override
  String identified(String name) {
    return 'Aniqlangan: $name';
  }

  @override
  String confidence(int percent) {
    return '$percent% ishonch';
  }

  @override
  String get chooseDish => 'Taomni tanlang';

  @override
  String get additions => 'Qo\'shimchalar';

  @override
  String get mealSlotLabel => 'Kunlik ovqat';

  @override
  String get estimateNotice =>
      'AI bahosi — saqlashdan oldin tahrirlashingiz mumkin.';

  @override
  String get saveEntry => 'Saqlash';

  @override
  String get photoSaved => 'Foto tahlili kundalikka saqlandi';

  @override
  String get imageRequired => 'Avval rasm tanlang';

  @override
  String get lowConfidenceTitle => 'Boshqa variantlar';

  @override
  String get candidateSelect => 'Taomni tanlang';

  @override
  String get planTitle => 'Taomnoma';

  @override
  String get weekPlan => '7 kun';

  @override
  String get oneDay => '1 kun';

  @override
  String planRange(String start, String end, String kcal) {
    return '$start–$end · $kcal kcal/kun';
  }

  @override
  String dayLabel(int n) {
    return 'Kun $n';
  }

  @override
  String get swap => 'Almashtirish';

  @override
  String get swapTitle => 'Taomni almashtirish';

  @override
  String get swapRandom => 'Tasodifiy almashtirish';

  @override
  String get homeLabel => 'Uyda';

  @override
  String get orderLabel => 'Oshxonadan';

  @override
  String get orderButton => 'Buyurtma qilish';

  @override
  String get shoppingList => 'Masalliqlar';

  @override
  String get planIngredientsHint => 'Boringizdan taom yarating';

  @override
  String get orderStatusTitle => 'Buyurtma holati';

  @override
  String get orderStatusPreparing => 'Tayyorlanmoqda';

  @override
  String get orderStatusOnTheWay => 'Yo\'lda';

  @override
  String get orderStatusDelivered => 'Yetkazildi';

  @override
  String orderStatusEta(String window) {
    return 'Yetkazish: $window';
  }

  @override
  String get orderStatusEmptyTitle => 'Faol buyurtma yo\'q';

  @override
  String get orderStatusEmptyAction => 'Buyurtma berish';

  @override
  String get appointmentTitle => 'Shifokor qabuli';

  @override
  String get appointmentModeOnline => 'Onlayn';

  @override
  String get appointmentModeClinic => 'Klinikada';

  @override
  String get appointmentStatusConfirmed => 'Tasdiqlangan';

  @override
  String get appointmentStatusPending => 'Kutilmoqda';

  @override
  String get appointmentEmptyTitle => 'Rejalashtirilgan qabul yo\'q';

  @override
  String get appointmentEmptyAction => 'Qabulga yozilish';

  @override
  String get homeStatusError => 'Ma\'lumotni yuklab bo\'lmadi';

  @override
  String get viewDetails => 'Batafsil';

  @override
  String get planGeneratorTitle => 'Reja turi';

  @override
  String get planGeneratorBody => 'Kunlar soni va afzalliklarni tanlang';

  @override
  String get generatePlan => 'Reja tuzish';

  @override
  String get generatingPlan => 'Reja tuzilmoqda...';

  @override
  String get planLocked =>
      '7 kunlik reja, cheksiz almashtirish va masalliqlar Premium obunada mavjud.';

  @override
  String dayTotal(String actual, String target) {
    return 'Kunlik: $actual / $target kcal';
  }

  @override
  String get withinTolerance => '±5% ichida';

  @override
  String get groceriesTitle => 'Masalliqlar';

  @override
  String get planUpdated => 'Reja yangilandi';

  @override
  String get noPlan => 'Faol reja yo\'q';

  @override
  String get planPremiumCta => 'Premiumni ochish';

  @override
  String get marketTitle => 'Yetkazib berish · Urganch';

  @override
  String get marketSearchHint => 'Taom yoki oshxona...';

  @override
  String get filters => 'Filtrlar';

  @override
  String get allKitchens => 'Barcha oshxonalar';

  @override
  String get addToCart => 'Savatga qo\'shish';

  @override
  String get cartTitle => 'Savat';

  @override
  String get emptyCart => 'Savat bo\'sh';

  @override
  String get subtotal => 'Mahsulotlar';

  @override
  String get deliveryFee => 'Yetkazish';

  @override
  String get total => 'Jami';

  @override
  String get checkout => 'Rasmiylashtirish';

  @override
  String get addressLabel => 'Manzil';

  @override
  String get deliveryZone => 'Yetkazib berish zonasi';

  @override
  String get deliveryWindow => 'Yetkazib berish vaqti';

  @override
  String get windowAsap => 'Tez orada';

  @override
  String get windowLunch => 'Tushlik';

  @override
  String get windowDinner => 'Kechki ovqat';

  @override
  String get commentLabel => 'Izoh';

  @override
  String get paymentMethod => 'To\'lov usuli';

  @override
  String get payClick => 'Click';

  @override
  String get payPayme => 'Payme';

  @override
  String get payUzcard => 'Uzcard';

  @override
  String get payHumo => 'Humo';

  @override
  String get payCash => 'Olishda to\'lash';

  @override
  String get confirmOrder => 'Buyurtmani tasdiqlash';

  @override
  String get orderPlaced => 'Buyurtma qabul qilindi';

  @override
  String remainingStock(int count) {
    return 'Qoldi: $count';
  }

  @override
  String get ordersTitle => 'Buyurtmalar';

  @override
  String get orderActive => 'Faol';

  @override
  String get orderDelivered => 'Yetkazilgan';

  @override
  String get orderCancelled => 'Bekor qilingan';

  @override
  String get orderEmpty => 'Buyurtma topilmadi';

  @override
  String get statusPending => 'Kutilmoqda';

  @override
  String get statusConfirmed => 'Tasdiqlandi';

  @override
  String get statusPreparing => 'Tayyorlanmoqda';

  @override
  String get statusReady => 'Tayyor';

  @override
  String get statusOutForDelivery => 'Yetkazilmoqda';

  @override
  String get statusDelivered => 'Yetkazildi';

  @override
  String get statusCancelled => 'Bekor qilindi';

  @override
  String get statusRejected => 'Rad etildi';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileEdit => 'Profilni tahrirlash';

  @override
  String get subscriptionLabel => 'Obuna';

  @override
  String get subscriptionPremium => 'Premium faol';

  @override
  String get subscriptionFree => 'Bepul tarif';

  @override
  String get upgradePremium => 'Premiumga o\'tish';

  @override
  String get dishesLabel => 'Taomlar bazasi';

  @override
  String get dietitiansLabel => 'Dietologlar';

  @override
  String get historyLabel => 'Tarix';

  @override
  String get ordersLabel => 'Buyurtmalar';

  @override
  String get languageLabel => 'Til';

  @override
  String get languageUz => 'O\'zbekcha';

  @override
  String get premiumPrice => '39 000 so\'m/oy';

  @override
  String get premiumBenefits =>
      '7 kunlik AI reja, cheksiz almashtirish, aqlli masalliqlar va oila rejimi.';

  @override
  String get premiumBillingNote =>
      'Har oy avtomatik yangilanadi. Istalgan vaqtda bekor qilishingiz mumkin.';

  @override
  String get premiumCta => 'Premiumni boshlash';

  @override
  String get premiumMockSuccess => 'Premium sinov rejimida yoqildi';

  @override
  String get paywallClose => 'Keyinroq';

  @override
  String get editTargetsTitle => 'Kunlik me\'yorlar';

  @override
  String get manualKcal => 'Kaloriya (kcal)';

  @override
  String get manualProtein => 'Oqsil (g)';

  @override
  String get manualFat => 'Yog\' (g)';

  @override
  String get manualCarbs => 'Uglevod (g)';

  @override
  String get manualWater => 'Suv (ml)';

  @override
  String get clearOverrides => 'Avtomatik hisobga qaytish';

  @override
  String get targetsSaved => 'Me\'yorlar saqlandi';

  @override
  String get targetsInfo =>
      'Qo\'lda kiritilgan qiymatlar avtomatik hisobdan ustun turadi.';

  @override
  String get portalComingSoon =>
      'Bu bo\'lim keyingi bosqichda to\'liq ishga tushadi.';

  @override
  String get roleKitchenOrders => 'Buyurtmalar';

  @override
  String get roleKitchenMenu => 'Menyu';

  @override
  String get roleKitchenReports => 'Hisobot';

  @override
  String get roleDietitianClients => 'Mijozlar';

  @override
  String get roleDietitianConsultations => 'Konsultatsiyalar';

  @override
  String get roleB2bEmployees => 'Xodimlar';

  @override
  String get roleB2bOrders => 'Ommaviy buyurtma';

  @override
  String get roleB2bHistory => 'Tarix';

  @override
  String get roleAdminAnalytics => 'Tahlil';

  @override
  String get roleAdminDishes => 'Taomlar';

  @override
  String get roleAdminPartners => 'Hamkorlar';

  @override
  String get roleAdminSettings => 'Sozlamalar';

  @override
  String get roleProfile => 'Profil';

  @override
  String get orDividerLower => 'yoki';

  @override
  String resendIn(int seconds) {
    return 'Qayta yuborish: ${seconds}s';
  }

  @override
  String get otpSent => 'Kod yuborildi';

  @override
  String get loginWithPassword => 'Parol bilan kirish';

  @override
  String get phoneExample => '+998 90-123-45-67';

  @override
  String get consentRequired => 'Foydalanish shartlariga rozilik bildiring';

  @override
  String get pilotInviteHint => 'Beta davrida taklif kodi talab qilinadi.';

  @override
  String get demoAccessTitle => 'Sinov hisobi';

  @override
  String get demoUse => 'Sinov hisobidan foydalanish';

  @override
  String get inviteHow => 'Taklif kodi yo\'qmi?';

  @override
  String get waitlistSubtitle => 'Urganchda ochilganda sizga xabar beramiz.';

  @override
  String get step1Title => 'Asosiy ma\'lumotlar';

  @override
  String get step2Title => 'Maqsad';

  @override
  String get step3Title => 'Ovqatlanish afzalliklari';

  @override
  String get step4Title => 'Odatlar va budjet';

  @override
  String get step5Title => 'Xonadon';

  @override
  String get restrictionGluten => 'Gluten';

  @override
  String get restrictionLactose => 'Laktoza';

  @override
  String get restrictionNuts => 'Yong\'oq';

  @override
  String get restrictionEggs => 'Tuxum';

  @override
  String get restrictionFish => 'Baliq';

  @override
  String get restrictionVegetarian => 'Vegetarian';

  @override
  String get addDisliked => 'Mahsulot qo\'shish';

  @override
  String get activitySedentaryDesc => 'Ko\'p o\'tiraman, kam harakat';

  @override
  String get activityLightDesc => 'Kunda oz harakat, asosan o\'tirib ishlayman';

  @override
  String get activityModerateDesc => 'Kunda o\'rtacha harakat';

  @override
  String get activityActiveDesc => 'Ko\'p harakatlanadigan kundalik ish';

  @override
  String get activityVeryActiveDesc => 'Juda faol kunlik ish';

  @override
  String weeklyPace(String kg) {
    return 'Taxminan $kg kg/hafta';
  }

  @override
  String get invalidAge => 'Yosh 14 yoki undan katta bo\'lsin';

  @override
  String get invalidHeight => 'Bo\'y 100–250 sm orasida bo\'lsin';

  @override
  String get invalidWeight => 'Vazn 30–300 kg orasida bo\'lsin';

  @override
  String get householdHint => 'Retsept va masalliqlar shu songa moslanadi.';

  @override
  String get calculatedTargets => 'Avtomatik hisoblangan';

  @override
  String get favoriteAdded => 'Sevimlilarga qo\'shildi';

  @override
  String get removeFavorite => 'Sevimlilardan olib tashlash';

  @override
  String get favoritesEmpty => 'Sevimli taomlar yo\'q';

  @override
  String get searchNoResults => 'Natija topilmadi';

  @override
  String get filtersTitle => 'Filtrlar';

  @override
  String get verifiedOnly => 'Faqat tasdiqlangan';

  @override
  String get excludeAllergens => 'Allergenlarni chiqarib tashlash';

  @override
  String get applyFilters => 'Qo\'llash';

  @override
  String get resetFilters => 'Tozalash';

  @override
  String get categoryDessert => 'Pishiriq';

  @override
  String get categorySnack => 'Tamaddi';

  @override
  String get portion => 'Porsiya';

  @override
  String get piece => 'dona';

  @override
  String get bowl => 'kosa';

  @override
  String get slice => 'bo\'lak';

  @override
  String get priceApprox => 'Taxminiy narx';

  @override
  String get localAvailable => 'Mahalliy mavjud';

  @override
  String get seasonality => 'Mavsumiylik';

  @override
  String get chooseSlot => 'Qaysi ovqatga?';

  @override
  String get dishNotFound => 'Taom topilmadi';

  @override
  String get searchIngredients => 'Masalliq qidirish';

  @override
  String get ingredientWeight => 'Miqdor (g)';

  @override
  String get addIngredient => 'Masalliq qo\'shish';

  @override
  String get recipeName => 'Retsept nomi';

  @override
  String get servings => 'Porsiya soni';

  @override
  String get nutritionPreview => 'Ozuqaviy qiymat';

  @override
  String get perServing => '1 porsiya uchun';

  @override
  String get saveRecipe => 'Retseptni saqlash';

  @override
  String get recipeSaved => 'Retsept saqlandi';

  @override
  String get myRecipesTitle => 'Shaxsiy retseptlar';

  @override
  String get noRecipes => 'Hali shaxsiy retsept yo\'q';

  @override
  String get createRecipe => 'Retsept yaratish';

  @override
  String get deleteRecipeConfirm => 'Retsept o\'chirilsinmi?';

  @override
  String get recipeStepsHint => 'Har bir qadamni alohida yozing';

  @override
  String get addStep => 'Qadam qo\'shish';

  @override
  String get remove => 'Olib tashlash';

  @override
  String get unitLabel => 'Birlik';

  @override
  String get photoTakeNew => 'Qayta suratga olish';

  @override
  String get photoNoteHint => 'Masalan: yog\'i kam, 2 porsiya';

  @override
  String get cameraPermission => 'Kamera yoki galereyaga ruxsat kerak';

  @override
  String get imagePickFailed => 'Rasm tanlab bo\'lmadi';

  @override
  String get photoTrialHint =>
      'Premium obunada AI foto tahlili kvotasi cheksiz';

  @override
  String get confidenceLow => 'Ishonch past — taomni tekshiring';

  @override
  String get dishSearchForPhoto => 'Taomni qidirish';

  @override
  String get selected => 'Tanlangan';

  @override
  String get notSelected => 'Tanlanmagan';

  @override
  String get planPreferencesTitle => 'Reja afzalliklari';

  @override
  String get regenerate => 'Qayta tuzish';

  @override
  String get regenerateConfirm => 'Rejani qayta tuzilsinmi?';

  @override
  String get noAlternatives => 'Mos variant yo\'q';

  @override
  String get orderSheetTitle => 'Oshxona menyusidan tanlash';

  @override
  String get orderExternal => 'Buyurtmaga o\'tish';

  @override
  String get groceryEmpty => 'Masalliqlar yo\'q';

  @override
  String get mixThem => 'Aralashtirish';

  @override
  String get mixThemTitle => 'AI taom g\'oyalari';

  @override
  String get mixThemLoading => 'Taom g\'oyalari tayyorlanmoqda...';

  @override
  String mixThemPrompt(String ingredients) {
    return 'Quyidagi masalliqlardan tayyorlash mumkin bo\'lgan 3 ta sog\'lom taom g\'oyasini taklif qiling: $ingredients. Mening sog\'lig\'im, kasalliklarim, allergiyalarim va yoqtirmaydigan mahsulotlarimni albatta hisobga oling.';
  }

  @override
  String get mixThemConditionsLabel => 'Sog\'liq holatlari';

  @override
  String get groceryRemaining => 'Qolgan';

  @override
  String get familySize => 'Oila a\'zolari soni';

  @override
  String get confirmTitle => 'Tasdiqlash';

  @override
  String get confirm => 'Tasdiqlash';

  @override
  String get yes => 'Ha';

  @override
  String get no => 'Yo\'q';

  @override
  String get lockedFeature => 'Bu funksiya Premium obunada mavjud';

  @override
  String get cartItemAdded => 'Savatga qo\'shildi';

  @override
  String get cartItemRemoved => 'Savatdan olib tashlandi';

  @override
  String get checkoutTitle => 'Rasmiylashtirish';

  @override
  String get orderSuccessTitle => 'Buyurtma qabul qilindi';

  @override
  String orderSuccessBody(String id) {
    return 'Buyurtma raqami: $id';
  }

  @override
  String get viewOrder => 'Buyurtmani ko\'rish';

  @override
  String get backToMarket => 'Menyuga qaytish';

  @override
  String get minProtein => 'Oqsil (kamida g)';

  @override
  String get kcalRange => 'Kaloriya (porsiya)';

  @override
  String get minPrice => 'Eng kam narx (so\'m)';

  @override
  String get maxPrice => 'Eng yuqori narx (so\'m)';

  @override
  String get sortBy => 'Saralash';

  @override
  String get sortFit => 'Mos makro';

  @override
  String get sortPrice => 'Narx';

  @override
  String get sortTime => 'Vaqt';

  @override
  String get sortRating => 'Reyting';

  @override
  String get fitToday => 'Bugungi makrolarimga mos';

  @override
  String get budgetFit => 'Budjetga mos';

  @override
  String get deliveryTime => 'Yetkazish vaqti';

  @override
  String get minRating => 'Reyting (kamida)';

  @override
  String get kitchensTitle => 'Hamkor oshxonalar';

  @override
  String get menuTitle => 'Menyu';

  @override
  String get itemDetails => 'Taom tafsiloti';

  @override
  String get qtyLabel => 'Miqdor';

  @override
  String get addressHint => 'Ko\'cha, uy, xonadon';

  @override
  String get orderCommentHint => 'Masalan: piyozsiz';

  @override
  String get orderTimeline => 'Buyurtma bosqichlari';

  @override
  String get orderCancelConfirm => 'Buyurtma bekor qilinsinmi?';

  @override
  String get orderCancelledSuccess => 'Buyurtma bekor qilindi';

  @override
  String get orderSupportNote => 'Muammo haqida';

  @override
  String get supportNoteSent => 'Izoh yuborildi';

  @override
  String get autoLogged => 'Kundalikka avtomatik qo\'shildi';

  @override
  String get rateOrder => 'Buyurtmani baholang';

  @override
  String get portionAccuracy =>
      'Porsiya aniqligi: vazn va sifat yorliqdagiga mos keldi';

  @override
  String get reviewComment => 'Sharh (ixtiyoriy)';

  @override
  String get submitReview => 'Sharhni yuborish';

  @override
  String get reviewThanks => 'Sharh uchun rahmat';

  @override
  String get orderItems => 'Taomlar';

  @override
  String get orderAddress => 'Manzil';

  @override
  String get paymentLabel => 'To\'lov';

  @override
  String get orderNotFound => 'Buyurtma topilmadi';

  @override
  String get activeOrders => 'Faol';

  @override
  String get pastOrders => 'Tarix';

  @override
  String get unavailable => 'Mavjud emas';

  @override
  String get outOfStock => 'Qolmagan';

  @override
  String get ingredientsLabel => 'Tarkibi';

  @override
  String get personalInfo => 'Bio ma\'lumotlar';

  @override
  String get weightHistory => 'Vazn tarixi';

  @override
  String get addWeight => 'Vazn qo\'shish';

  @override
  String get weightKgLabel => 'Vazn (kg)';

  @override
  String get weightNote => 'Izoh (ixtiyoriy)';

  @override
  String get weightSaved => 'Vazn qayd etildi';

  @override
  String get progressToGoal => 'Maqsadgacha';

  @override
  String get startWeight => 'Boshlang\'ich vazn';

  @override
  String get targetWeight => 'Maqsad vazn';

  @override
  String get noWeights => 'Vazn yozuvlari yo\'q';

  @override
  String get manageSubscription => 'Obunani boshqarish';

  @override
  String get cancelSubscription => 'Obunani bekor qilish';

  @override
  String get cancelSubscriptionConfirm => 'Premium obuna bekor qilinsinmi?';

  @override
  String get subscriptionCancelled => 'Obuna bekor qilindi';

  @override
  String renewsOn(String date) {
    return 'Keyingi to\'lov: $date';
  }

  @override
  String get premiumActive => 'Premium faol';

  @override
  String get dietitianListTitle => 'Dietologlar';

  @override
  String get dietitianBooking => 'Konsultatsiyaga yozilish';

  @override
  String dietitianPrice(String price) {
    return 'Narx: $price';
  }

  @override
  String get consentLabelText =>
      'Biometrik va kundalik ma\'lumotlarimni dietolog bilan ulashishga roziman';

  @override
  String get consentRequiredError => 'Avval rozilikni tasdiqlang';

  @override
  String get bookConsultation => 'Yozilish';

  @override
  String get consultationBooked => 'Konsultatsiya band qilindi';

  @override
  String get myConsultations => 'Konsultatsiyalarim';

  @override
  String get noConsultations => 'Konsultatsiya yo\'q';

  @override
  String get consentManagement => 'Roziliklar';

  @override
  String get revokeConsent => 'Bekor qilish';

  @override
  String get revokeConsentConfirm => 'Rozilik bekor qilinsinmi?';

  @override
  String get consentRevoked => 'Rozilik bekor qilindi';

  @override
  String get activeConsents => 'Faol roziliklar';

  @override
  String get noConsents => 'Faol rozilik yo\'q';

  @override
  String get selectDate => 'Sana tanlang';

  @override
  String get selectTime => 'Vaqt tanlang';

  @override
  String get dietitianSpecialty => 'Yo\'nalish';

  @override
  String get logoutConfirm => 'Hisobdan chiqilsinmi?';

  @override
  String get languageEnglishSoon => 'English (Tez orada)';

  @override
  String get profileSaved => 'Profil yangilandi';

  @override
  String get editProfileTitle => 'Profilni tahrirlash';

  @override
  String get settingsTitle => 'Sozlamalar';

  @override
  String get autoTargets => 'Avtomatik me\'yor';

  @override
  String get manualTargets => 'Qo\'lda kiritilgan';

  @override
  String get minKcalWarning =>
      'Kaloriya 1200 kcal dan past bo\'lmasligi tavsiya etiladi';

  @override
  String get invalidNumber => 'To\'g\'ri son kiriting';

  @override
  String get roleLabel => 'Rol';

  @override
  String memberSince(String date) {
    return 'Ro\'yxatdan o\'tgan: $date';
  }

  @override
  String subscriptionUntil(String date) {
    return 'Amal qiladi: $date';
  }

  @override
  String get trialMockNote => 'Sinov rejimida to\'lov simulyatsiya qilinadi.';

  @override
  String get payMethod => 'To\'lov usuli';

  @override
  String get subscriptionSuccess => 'Premium faollashtirildi';

  @override
  String get kitchenQueue => 'Navbat';

  @override
  String get kitchenNew => 'Yangi';

  @override
  String get kitchenPreparing => 'Tayyorlanmoqda';

  @override
  String get kitchenReady => 'Tayyor';

  @override
  String get kitchenDelivering => 'Yetkazilmoqda';

  @override
  String get kitchenHistory => 'Tarix';

  @override
  String get acceptOrder => 'Qabul qilish';

  @override
  String get rejectOrder => 'Rad etish';

  @override
  String get rejectReason => 'Rad etish sababi';

  @override
  String get rejectReasonRequired => 'Sababni kiriting';

  @override
  String get startPreparing => 'Tayyorlashni boshlash';

  @override
  String get markReady => 'Tayyor deb belgilash';

  @override
  String get handToDelivery => 'Yetkazishga topshirish';

  @override
  String get markDelivered => 'Yetkazildi deb belgilash';

  @override
  String get packingLabel => 'Qadoqlash yorlig\'i';

  @override
  String get printShare => 'Ulashish / Chop etish';

  @override
  String get customerLabel => 'Mijoz';

  @override
  String get allergensWarning => 'Allergenlar';

  @override
  String get noOrders => 'Buyurtma yo\'q';

  @override
  String get menuItemsTitle => 'Menyu taomlari';

  @override
  String get newDish => 'Yangi taom';

  @override
  String get editDish => 'Taomni tahrirlash';

  @override
  String get dishName => 'Taom nomi';

  @override
  String get kcalLabel => 'Kaloriya';

  @override
  String get ingredientsList => 'Masalliqlar (vergul bilan)';

  @override
  String get allergensList => 'Allergenlar (vergul bilan)';

  @override
  String get priceUzsLabel => 'Narx (so\'m)';

  @override
  String get dailyStock => 'Kunlik zaxira';

  @override
  String get activeToggle => 'Faol';

  @override
  String get cloneFromDb => 'Bazadan nusxalash';

  @override
  String get cloneDish => 'Taomni tanlash';

  @override
  String get mandatoryFieldsError => 'Majburiy maydonlarni to\'ldiring';

  @override
  String get dishSaved => 'Taom saqlandi';

  @override
  String get archived => 'Arxivlangan';

  @override
  String get activeLabel => 'Faol';

  @override
  String get reportsTitle => 'Hisobot';

  @override
  String get dateRange => 'Sana oralig\'i';

  @override
  String get completedOrders => 'Yakunlangan buyurtmalar';

  @override
  String get grossSales => 'Umumiy tushum';

  @override
  String get commission => 'Platforma komissiyasi';

  @override
  String get netPayout => 'Sof to\'lov';

  @override
  String get orderBreakdown => 'Buyurtmalar taqsimoti';

  @override
  String get noReportData => 'Bu davrda ma\'lumot yo\'q';

  @override
  String get clientsTitle => 'Mijozlar';

  @override
  String get clientsEmpty => 'Rozilik berilgan mijozlar yo\'q';

  @override
  String get clientDetail => 'Mijoz';

  @override
  String get adherence => 'Rejaga amallik';

  @override
  String get diaryTab => 'Kundalik';

  @override
  String get plansTab => 'Rejalar';

  @override
  String get sendPersonalPlan => 'Shaxsiy reja yuborish';

  @override
  String get planTitleLabel => 'Reja nomi';

  @override
  String get planDaysLabel => 'Kunlar / ovqatlar';

  @override
  String get sendPlan => 'Rejani yuborish';

  @override
  String get planSent => 'Reja mijozga yuborildi';

  @override
  String get consultationsTitle => 'Konsultatsiyalar';

  @override
  String get upcoming => 'Kutilayotgan';

  @override
  String get completed => 'Yakunlangan';

  @override
  String get completeConsultation => 'Yakunlash';

  @override
  String get cancelConsultation => 'Bekor qilish';

  @override
  String get consultationCompleted => 'Konsultatsiya yakunlandi';

  @override
  String get consultationCancelled => 'Konsultatsiya bekor qilindi';

  @override
  String get pricing => 'Narx va tavsif';

  @override
  String get employeesTitle => 'Xodimlar';

  @override
  String seatsUsed(int used, int total) {
    return '$used/$total joy band';
  }

  @override
  String budgetPerMember(String budget) {
    return 'A\'zoga oyiga $budget';
  }

  @override
  String get addEmployee => 'Xodim qo\'shish';

  @override
  String get editEmployee => 'Xodimni tahrirlash';

  @override
  String get employeeName => 'Xodim ismi';

  @override
  String get monthlyBudget => 'Oylik budjet (so\'m)';

  @override
  String get removeEmployee => 'Xodimni olib tashlash';

  @override
  String get removeEmployeeConfirm => 'Xodim olib tashlansinmi?';

  @override
  String get employeeSaved => 'Xodim saqlandi';

  @override
  String get noEmployees => 'Xodim yo\'q';

  @override
  String get bulkOrderTitle => 'Ommaviy buyurtma';

  @override
  String get chooseKitchen => 'Oshxonani tanlang';

  @override
  String get quantity => 'Miqdor';

  @override
  String get deliveryDate => 'Yetkazish sanasi';

  @override
  String get recurrence => 'Takrorlanish';

  @override
  String get recurOnce => 'Bir marta';

  @override
  String get recurDaily => 'Har kuni';

  @override
  String get recurWeekly => 'Har hafta';

  @override
  String get costPreview => 'Taxminiy narx';

  @override
  String get budgetWarning => 'Budjetdan oshadi';

  @override
  String get placeBulkOrder => 'Buyurtma berish';

  @override
  String get bulkOrderPlaced => 'Ommaviy buyurtma rejalashtirildi';

  @override
  String get schedulesTitle => 'Rejalar';

  @override
  String get noSchedules => 'Rejalar yo\'q';

  @override
  String get downloadInvoice => 'CSV hisob-faktura yuklab olish';

  @override
  String get invoiceReady => 'Hisob-faktura tayyorlandi';

  @override
  String get analyticsTitle => 'Tahlil';

  @override
  String get registeredUsers => 'Ro\'yxatdan o\'tganlar';

  @override
  String get mau => 'Faol foydalanuvchilar (MAU)';

  @override
  String get activePremium => 'Faol Premium';

  @override
  String get mrr => 'MRR';

  @override
  String get mrrBreakdown => 'MRR tarkibi';

  @override
  String get subscriptionsRevenue => 'Obunalar';

  @override
  String get commissionRevenue => 'Komissiya';

  @override
  String get b2bRevenue => 'B2B';

  @override
  String get consultationsRevenue => 'Konsultatsiyalar';

  @override
  String get completedOrdersKpi => 'Yakunlangan buyurtmalar';

  @override
  String get gmv => 'GMV';

  @override
  String get avgOrderValue => 'O\'rtacha chek';

  @override
  String get retentionTitle => 'Ushlab qolish kohortlari';

  @override
  String get planAdherence => 'Rejaga amallik';

  @override
  String get photoCorrectionRate => 'AI foto tuzatish darajasi';

  @override
  String get portionAccuracyRate => 'Porsiya aniqligi';

  @override
  String get canonicalDishes => 'Kanonik taomlar';

  @override
  String get addDishAdmin => 'Taom qo\'shish';

  @override
  String get searchDishesAdmin => 'Taom qidirish';

  @override
  String get addAliases => 'Sinonimlar (vergul bilan)';

  @override
  String get prepMinutes => 'Tayyorlash vaqti (daq)';

  @override
  String get categoryLabel => 'Kategoriya';

  @override
  String get kcalPer100Label => '100 g kaloriya';

  @override
  String get proteinPer100 => '100 g oqsil';

  @override
  String get fatPer100 => '100 g yog\'';

  @override
  String get carbsPer100 => '100 g uglevod';

  @override
  String get portionUnitLabel => 'Porsiya birligi';

  @override
  String get portionGramsLabel => 'Porsiya og\'irligi (g)';

  @override
  String get verifiedToggle => 'Dietolog tomonidan tasdiqlangan';

  @override
  String get tagsLabel => 'Teglar';

  @override
  String get approve => 'Tasdiqlash';

  @override
  String get archive => 'Arxivlash';

  @override
  String get exportJson => 'JSON eksport';

  @override
  String get exportCsv => 'CSV eksport';

  @override
  String get importFile => 'Import';

  @override
  String get moderationQueue => 'Moderatsiya navbati';

  @override
  String get partnersTitle => 'Hamkorlar';

  @override
  String get suspend => 'To\'xtatib turish';

  @override
  String get suspendConfirm => 'Hamkor to\'xtatib turilsinmi?';

  @override
  String get statusActive => 'Faol';

  @override
  String get statusPendingAdmin => 'Kutilmoqda';

  @override
  String get statusSuspended => 'To\'xtatilgan';

  @override
  String get commissionBps => 'Komissiya (bps)';

  @override
  String commissionPreview(String percent) {
    return 'Foiz: $percent%';
  }

  @override
  String get suspiciousItems => 'Shubhali menyu taomlari';

  @override
  String get deliveryZonesTitle => 'Yetkazish zonalari';

  @override
  String get addZone => 'Zona qo\'shish';

  @override
  String get zoneName => 'Zona nomi';

  @override
  String get deliveryFeeLabel => 'Yetkazish narxi (so\'m)';

  @override
  String get adminSettingsTitle => 'Platforma sozlamalari';

  @override
  String get premiumPriceLabel => 'Premium narxi (so\'m)';

  @override
  String get pilotGateToggle => 'Yopiq beta rejimi';

  @override
  String get inviteCodesTitle => 'Taklif kodlari';

  @override
  String get createInvite => 'Taklif kodi yaratish';

  @override
  String get inviteCode => 'Kod';

  @override
  String get maxUses => 'Maks. foydalanish';

  @override
  String get usedCount => 'Ishlatilgan';

  @override
  String get activeInvite => 'Faol';

  @override
  String get saveSettings => 'Sozlamalarni saqlash';

  @override
  String get settingsSaved => 'Sozlamalar saqlandi';

  @override
  String get overviewTitle => 'Umumiy ko\'rsatkichlar';

  @override
  String get subscriptionsCount => 'Obunalar';

  @override
  String get consultationsCount => 'Konsultatsiyalar';

  @override
  String get b2bAccounts => 'B2B hisoblar';

  @override
  String get noData => 'Ma\'lumot yo\'q';

  @override
  String get confirmAction => 'Amalni tasdiqlaysizmi?';

  @override
  String get deleteConfirm => 'O\'chirilsinmi?';

  @override
  String get savedSuccess => 'Saqlandi';

  @override
  String get comingSoon => 'Tez orada';

  @override
  String get invalidCode => 'Kod noto\'g\'ri';

  @override
  String get contactRequired => 'Email yoki telefon raqamdan birini kiriting';

  @override
  String get forgotPasswordInfo => 'Parolni tiklash tez orada qo\'shiladi.';

  @override
  String get showPassword => 'Parolni ko\'rsatish';

  @override
  String get hidePassword => 'Parolni yashirish';

  @override
  String get sending => 'Yuborilmoqda...';

  @override
  String get phoneOrEmail => 'Telefon yoki email';

  @override
  String get verifying => 'Tekshirilmoqda...';

  @override
  String get yourDetails => 'Ma\'lumotlaringiz';

  @override
  String get notProvided => 'Ko\'rsatilmagan';

  @override
  String get historyDays7 => '7 kun';

  @override
  String get historyDays14 => '14 kun';

  @override
  String get historyDays30 => '30 kun';

  @override
  String get historyChartKcal => 'Kaloriya';

  @override
  String get historyChartWater => 'Suv';

  @override
  String get historyChartWeight => 'Vazn';

  @override
  String get averageKcal => 'O\'rtacha';

  @override
  String get targetShort => 'Me\'yor';

  @override
  String get noWaterLogs => 'Suv yozuvlari yo\'q';

  @override
  String get editGrams => 'Miqdorni tahrirlash';

  @override
  String get savedEntry => 'Yozuv yangilandi';

  @override
  String get quickAddDishTab => 'Taom bazasi';

  @override
  String get quickAddManualTab => 'Qo\'lda';

  @override
  String get chooseFromRecent => 'Oxirgilardan tanlang';

  @override
  String get noRecent => 'Oxirgi yozuvlar yo\'q';

  @override
  String get allergenFilterHint => 'Masalan: Yong\'oq, Sut, Gluten';

  @override
  String get allergenTag => 'Allergen';

  @override
  String get fiber => 'Tolali';

  @override
  String get recipeIngredients => 'Masalliqlar';

  @override
  String get recipePreview => 'Retsept hisobi';

  @override
  String get noIngredientsYet => 'Hali masalliq qo\'shilmagan';

  @override
  String get stepHint => 'Qadam matni';

  @override
  String get optionalNote => 'Izoh (ixtiyoriy)';

  @override
  String get photoAnalyze => 'Tahlil qilish';

  @override
  String get photoRetry => 'Qayta urinish';

  @override
  String get photoManualFallback => 'Qo\'lda kiritish';

  @override
  String get photoSourceNote => 'Foto AI orqali qo\'shildi';

  @override
  String get goToPlan => 'Rejaga o\'tish';

  @override
  String get todayPlanEmpty => 'Bugun uchun reja taomlari yo\'q';

  @override
  String get mealPlanAdd => 'Rejaga qo\'shish';

  @override
  String get planItemSwapped => 'Taom almashtirildi';

  @override
  String get planSourceToggled => 'Manba o\'zgartirildi';

  @override
  String get planSourceLabel => 'Manba';

  @override
  String get basketTitle => 'Savat';

  @override
  String get cartEmptyCta => 'Menyuga o\'tish';

  @override
  String get addMoreItems => 'Yana qo\'shish';

  @override
  String get orderConfirmedBody =>
      'Buyurtma qabul qilindi va oshxonaga yuborildi.';

  @override
  String deliveryFeeFrom(String price) {
    return 'Yetkazish: $price';
  }

  @override
  String get loginDemoFill => 'Sinov hisobi bilan to\'ldirish';

  @override
  String get todayButton => 'Bugun';

  @override
  String get noDiaryForDay => 'Bu kunga yozuv yo\'q';

  @override
  String overKcal(String kcal) {
    return 'Me\'yordan $kcal ortiq';
  }

  @override
  String get seasonAllYear => 'Yil bo\'yi';

  @override
  String get seasonSummer => 'Yozgi';

  @override
  String get seasonWinter => 'Qishki';

  @override
  String get seasonSpring => 'Bahorgi';

  @override
  String get localSeasonal => 'Mavsumiy mahsulot';

  @override
  String get addFavorite => 'Sevimlilarga qo\'shish';

  @override
  String get planDayRegenerate => 'Kunni qayta tuzish';

  @override
  String get kcalPer100g => '100 g uchun';

  @override
  String get cartOtherKitchen =>
      'Savatda boshqa oshxona taomlari bor. Yangi taom bilan almashtirilsinmi?';

  @override
  String get emptyCartTitle => 'Savat bo\'sh';

  @override
  String get emptyCartBody =>
      'Hamkor oshxonalardan mazali va foydali taomlarni tanlang.';

  @override
  String get browseMenu => 'Menyuga o\'tish';

  @override
  String get clearCart => 'Savatni tozalash';

  @override
  String get orderDetails => 'Buyurtma tafsilotlari';

  @override
  String get orderNumber => 'Buyurtma raqami';

  @override
  String get orderDate => 'Sana';

  @override
  String get orderTotal => 'Jami to\'lov';

  @override
  String get orderSupportTitle => 'Oshxonaga murojaat';

  @override
  String get orderSupportHint => 'Muammo yoki taklifingizni yozing';

  @override
  String get sendNote => 'Yuborish';

  @override
  String get zoneFee => 'Yetkazish narxi';

  @override
  String get deliveryEta => 'Taxminiy yetkazish vaqti';

  @override
  String get reviewTitle => 'Buyurtmani baholang';

  @override
  String get ratingLabel => 'Baho';

  @override
  String get reviewDone => 'Sharh yuborilgan';

  @override
  String get orderDeliveredTitle => 'Buyurtma yetkazildi';

  @override
  String get orderActiveTitle => 'Buyurtma yo\'lda';

  @override
  String get orderCancelledTitle => 'Buyurtma bekor qilingan';

  @override
  String get orderRejectedTitle => 'Oshxona buyurtmani rad etdi';

  @override
  String orderLineQty(int qty) {
    return '$qty dona';
  }

  @override
  String get orderMetaAddress => 'Manzil';

  @override
  String get orderMetaWindow => 'Yetkazish vaqti';

  @override
  String get orderMetaPayment => 'To\'lov usuli';

  @override
  String get profileDishes => 'Taomlar bazasi';

  @override
  String get profileMyRecipes => 'Shaxsiy retseptlar';

  @override
  String get profileOrders => 'Buyurtmalarim';

  @override
  String get profileWeight => 'Vazn tarixi';

  @override
  String get profileTargets => 'Kunlik me\'yorlar';

  @override
  String get profileDietitians => 'Dietologlar';

  @override
  String get appearanceScaleTitle => 'Ko\'rinish va o\'lcham';

  @override
  String get appearanceScaleSubtitle =>
      'Shrift va elementlar o\'lchamini sozlang';

  @override
  String get fontScaleLabel => 'Matn o\'lchami';

  @override
  String get uiScaleLabel => 'Elementlar o\'lchami';

  @override
  String get followSystemFont => 'Tizim shrift o\'lchamiga moslash';

  @override
  String get followSystemFontCaption =>
      'Tizim sozlamasi ilova o\'lchami bilan xavfsiz chegarada birlashtiriladi.';

  @override
  String get scalePresetSmall => 'Kichik';

  @override
  String get scalePresetStandard => 'Standart';

  @override
  String get scalePresetLarge => 'Katta';

  @override
  String get scalePresetXLarge => 'Juda katta';

  @override
  String get scalePresetCompact => 'Ixcham';

  @override
  String get scalePresetWide => 'Keng';

  @override
  String get resetScaleSettings => 'Standart holatga qaytarish';

  @override
  String get scalePreviewTitle => 'Tovuq palov (yengil)';

  @override
  String get scalePreviewMacros => 'Oqsil 28 g · Yog\' 11 g · Uglevod 45 g';

  @override
  String get scalePreviewEaten => 'Yedim';

  @override
  String get profileSubscription => 'Obuna';

  @override
  String get subscriptionFreeDesc => '1 kunlik reja va asosiy kundalik.';

  @override
  String get subscriptionPremiumDesc => 'Barcha Premium imkoniyatlar faol.';

  @override
  String get aboutAge => 'Yosh';

  @override
  String get aboutGender => 'Jins';

  @override
  String get aboutHeight => 'Bo\'y';

  @override
  String get aboutWeight => 'Vazn';

  @override
  String get aboutGoal => 'Maqsad';

  @override
  String get aboutActivity => 'Faollik';

  @override
  String get aboutHousehold => 'Oila a\'zolari';

  @override
  String yearsShort(int n) {
    return '$n yosh';
  }

  @override
  String cmShort(int n) {
    return '$n sm';
  }

  @override
  String kgShort(String value) {
    return '$value kg';
  }

  @override
  String waterTargetLabel(String value) {
    return 'Maqsad: $value';
  }

  @override
  String get weightLatest => 'Oxirgi vazn';

  @override
  String weightTrendDown(String value) {
    return '$value kg kamaydi';
  }

  @override
  String weightTrendUp(String value) {
    return '$value kg oshdi';
  }

  @override
  String get weightTrendFlat => 'Barqaror';

  @override
  String get dateRangeHint => 'Sana oralig\'i';

  @override
  String get apply => 'Qo\'llash';

  @override
  String get invalidDate => 'O\'tib ketgan sanani tanlab bo\'lmaydi';

  @override
  String get roleNameB2c => 'Foydalanuvchi';

  @override
  String get roleNameKitchen => 'Oshxona';

  @override
  String get roleNameDietitian => 'Dietolog';

  @override
  String get roleNameB2b => 'B2B tashkilot';

  @override
  String get roleNameAdmin => 'Administrator';

  @override
  String get targetsSummary => 'Kunlik me\'yorlar';

  @override
  String get accountInfo => 'Hisob ma\'lumotlari';

  @override
  String get navHome => 'Bosh';

  @override
  String get stepHealthTitle => 'Salomatlik ko\'rsatkichlari';

  @override
  String get healthStepTitle => 'Salomatlik ko\'rsatkichlari';

  @override
  String get rolePortalUnavailable =>
      'Bu rol uchun portal hozircha mavjud emas.';

  @override
  String get healthStepSubtitle =>
      'Surunkali kasalliklar, dori-darmonlar va izohlarni belgilang — parhez stolingiz shu ma\'lumotlarga qarab tavsiya etiladi.';

  @override
  String get healthConditionsLabel => 'Surunkali kasalliklar yoki holatlar';

  @override
  String get healthConditionsHint =>
      'Bir nechta tanlash mumkin; kasallik bo\'lmasa bo\'sh qoldiring.';

  @override
  String get healthNotesLabel => 'Qo\'shimcha izohlar';

  @override
  String get healthNotesHint =>
      'Ixtiyoriy: allergiya, operatsiya yoki boshqa muhim ma\'lumot';

  @override
  String get healthProfileTitle => 'Salomatlik profili';

  @override
  String get healthProfileEditTitle => 'Salomatlik ma\'lumotlarini tahrirlash';

  @override
  String get healthConditionsEmpty => 'Surunkali kasallik ko\'rsatilmagan';

  @override
  String get healthSaved => 'Salomatlik ma\'lumotlari saqlandi';

  @override
  String get healthInfoLabel => 'Salomatlik ma\'lumotlari';

  @override
  String get noChronicConditions => 'Surunkali kasallik yo\'q';

  @override
  String get medicationsShort => 'Dori-darmonlar';

  @override
  String get notesShort => 'Izohlar';

  @override
  String get dietTableTitle => 'Parhez stollari';

  @override
  String get dietTableSectionTitle => 'Sizning parhez stolingiz';

  @override
  String get dietTableRecommended => 'Tavsiya etilgan';

  @override
  String get dietTableAll => 'Barcha parhez stollari';

  @override
  String get dietTablePreviewTitle => '15 ta parhez stoli';

  @override
  String get dietTablePreviewSubtitle =>
      'Holatingizga mos blokni tanlab, batafsil ko\'ring.';

  @override
  String get dietTableIndications => 'Kimlarga tavsiya etiladi';

  @override
  String get dietTableAllowed => 'Ruxsat etilgan mahsulotlar';

  @override
  String get dietTableAvoid => 'Cheklash kerak bo\'lgan mahsulotlar';

  @override
  String get dietTableSampleMenu => 'Kunlik namuna menyu';

  @override
  String dietTableNumber(int number) {
    return '$number-son parhez stoli';
  }

  @override
  String get dietTableSubtitle =>
      'Pevzner bo\'yicha 15 ta standart parhez stoli';

  @override
  String get dietTableDisclaimer =>
      'Bu tavsiya umumiy ma\'lumot uchun; individual parhezni shifokor yoki dietolog bilan kelishib oling.';

  @override
  String get dietTableBasedOn => 'Sizning ma\'lumotlaringiz asosida';

  @override
  String get dietTableFitForYou => 'Sizga mos blok';

  @override
  String dietTableCodeLabel(int number) {
    return '№$number';
  }

  @override
  String get dietTableOpen => 'Batafsil';

  @override
  String get dietTableAssignedToYou => 'Sizga tavsiya etilgan';

  @override
  String get dietTableAllBlocks => 'Stollar bloklari';

  @override
  String get healthConditionDiabetes => 'Qandli diabet';

  @override
  String get healthConditionHypertension => 'Gipertoniya / yurak-qon tomir';

  @override
  String get healthConditionUlcer => 'Oshqozon yoki 12 barmoq ichak yarasi';

  @override
  String get healthConditionGastritis => 'Gastrit (kislotalilik pasaygan)';

  @override
  String get healthConditionLiver => 'Jigar yoki o\'t pufagi kasalligi';

  @override
  String get healthConditionKidney => 'Surunkali buyrak kasalligi';

  @override
  String get healthConditionKidneyFailure => 'Buyrak yetishmovchiligi';

  @override
  String get healthConditionKidneyStones => 'Buyrak toshlari';

  @override
  String get healthConditionConstipation => 'Ich qotishi';

  @override
  String get healthConditionDiarrhea => 'Ich ketishi / o\'tkir ichak kasalligi';

  @override
  String get healthConditionRespiratory => 'Bronxial astma / o\'pka kasalligi';

  @override
  String get healthConditionNervous => 'Asab tizimi kasalligi';

  @override
  String get healthConditionInfection => 'O\'tkir infeksion kasallik';

  @override
  String get healthConditionObesity => 'Semizlik (vazn ortiqcha)';

  @override
  String get healthConditionOther => 'Boshqa holat';

  @override
  String get healthConditionOtherHint => 'Kasallik yoki holat nomini yozing';

  @override
  String get dietTable1Title => 'Oshqozon yarasi';

  @override
  String get dietTable1Desc =>
      'Oshqozon va 12 barmoq ichak shilliq qavatini himoya qiluvchi yumshoq, kam tirnaydigan ratsion.';

  @override
  String get dietTable1Indications =>
      'Oshqozon yoki 12 barmoq ichak yarasi, kuchaygan gastrit.';

  @override
  String get dietTable1Allowed =>
      'Suyuq bo\'tqalar, bug\'da pishirilgan tovuq va baliq, tuxum oqi, qaynatilgan sabzavot pyuresi, kam yog\'li sut mahsulotlari, oq non.';

  @override
  String get dietTable1Avoid =>
      'Achchiq, qovurilgan, dudlangan taomlar, kuchli choy, qahva, gazli ichimliklar, xom sabzavot, sitrus.';

  @override
  String get dietTable1SampleMenu =>
      'Nonushta: sutli guruch bo\'tqasi. Tushlik: bug\'da tovuq va sabzavot pyuresi. Kechki ovqat: baliq kotleti va kartoshka pyuresi.';

  @override
  String get dietTable2Title => 'Gastrit (kislotalilik pasaygan)';

  @override
  String get dietTable2Desc =>
      'Oshqozon shirasini yumshoq rag\'batlantiradigan, hazm qilishni yengillashtiruvchi ratsion.';

  @override
  String get dietTable2Indications =>
      'Surunkali gastrit kislotalilik pasaygan, oshqozon-ichak sekretsiyasi sustligi.';

  @override
  String get dietTable2Allowed =>
      'Qaynatilgan go\'sht va baliq, sabzavotli sho\'rvalar, tvorog, kefir, tuxum, yumshoq pishloq, meva pyuresi.';

  @override
  String get dietTable2Avoid =>
      'Juda yog\'li va qovurilgan taomlar, dudlangan mahsulotlar, achchiq ziravorlar, yangi pishiriqlar, spirtli ichimliklar.';

  @override
  String get dietTable2SampleMenu =>
      'Nonushta: tvorog va banan. Tushlik: sabzavotli sho\'rva va qaynatilgan tovuq. Kechki ovqat: bug\'da baliq va grechka.';

  @override
  String get dietTable3Title => 'Ich qotishi';

  @override
  String get dietTable3Desc =>
      'Tolaga boy, ichak harakatini yaxshilaydigan va ko\'p suyuqlik talab qiladigan ratsion.';

  @override
  String get dietTable3Indications =>
      'Surunkali ich qotishi, ichak harakati sustligi.';

  @override
  String get dietTable3Allowed =>
      'Butun don non, grechka, suli, sabzavot va mevalar, o\'rik, olxo\'ri, kefir, o\'simlik yog\'i.';

  @override
  String get dietTable3Avoid =>
      'Oq non, shirinliklar, choy va qahvani haddan ortiq ichish, qovurilgan va yog\'li taomlar.';

  @override
  String get dietTable3SampleMenu =>
      'Nonushta: suli bo\'tqasi va olma. Tushlik: grechka, sabzavotli salat va qaynatilgan go\'sht. Kechki ovqat: kefir va bug\'doyli salat.';

  @override
  String get dietTable4Title => 'Ich ketishi / o\'tkir ichak';

  @override
  String get dietTable4Desc =>
      'Ichakni tinchlantiruvchi, kam tolali va yumshoq taomlardan iborat qisqa muddatli ratsion.';

  @override
  String get dietTable4Indications =>
      'O\'tkir enterokolit, ich ketishi, oshqozon-ichak buzilishi.';

  @override
  String get dietTable4Allowed =>
      'Guruch bo\'tqasi, suvda qaynatilgan tovuq, tuxum, oq non, pishirilgan olma, kam yog\'li qatiq.';

  @override
  String get dietTable4Avoid =>
      'Yog\'li, achchiq va qovurilgan taomlar, sut, xom sabzavot, meva sharbatlari, dudlangan mahsulotlar.';

  @override
  String get dietTable4SampleMenu =>
      'Nonushta: guruch bo\'tqasi. Tushlik: suvda tovuq va oq non. Kechki ovqat: pishirilgan olma va kam yog\'li qatiq.';

  @override
  String get dietTable5Title => 'Jigar va o\'t pufagi';

  @override
  String get dietTable5Desc =>
      'Jigar va o\'t yo\'llarini ortiqcha yuklamaydigan, kam yog\'li va pishirilgan ratsion.';

  @override
  String get dietTable5Indications =>
      'Surunkali gepatit, xoletsistit, o\'t pufagi kasalliklari.';

  @override
  String get dietTable5Allowed =>
      'Sabzavotli sho\'rvalar, yog\'siz go\'sht va baliq, tvorog, sutli bo\'tqalar, pishirilgan sabzavotlar, mevalar.';

  @override
  String get dietTable5Avoid =>
      'Qovurilgan, yog\'li, achchiq taomlar, jigar va buyrak mahsulotlari, tuxum sarig\'i (cheklangan), gazli ichimliklar.';

  @override
  String get dietTable5SampleMenu =>
      'Nonushta: sutli grechka. Tushlik: sabzavotli sho\'rva va bug\'da tovuq. Kechki ovqat: tvorog va pishirilgan olma.';

  @override
  String get dietTable6Title => 'Buyrak yetishmovchiligi';

  @override
  String get dietTable6Desc =>
      'Oqsil va tuzni cheklaydigan, buyraklarga yukni kamaytiruvchi maxsus ratsion.';

  @override
  String get dietTable6Indications =>
      'Surunkali buyrak yetishmovchiligi, og\'ir nefrit.';

  @override
  String get dietTable6Allowed =>
      'Kam oqsilli sabzavotlar, mevalar, guruch, kartoshka, o\'simlik yog\'i (cheklangan), shifokor ruxsati bilan sut mahsulotlari.';

  @override
  String get dietTable6Avoid =>
      'Tuz, dudlangan va konservalangan mahsulotlar, go\'sht va baliqni ko\'p iste\'mol qilish, banan va quritilgan mevalar (cheklov bilan).';

  @override
  String get dietTable6SampleMenu =>
      'Nonushta: olma va kam tuzli bo\'tqa. Tushlik: sabzavotli sho\'rva va guruch. Kechki ovqat: pishirilgan kartoshka va sabzavot.';

  @override
  String get dietTable7Title => 'Surunkali buyrak kasalligi';

  @override
  String get dietTable7Desc =>
      'Buyrak faoliyatini qo\'llab-quvvatlovchi, tuzni cheklaydigan yumshoq ratsion.';

  @override
  String get dietTable7Indications =>
      'Surunkali nefrit, pielonefrit, buyrak kasalligi (yetishmovchiliksiz).';

  @override
  String get dietTable7Allowed =>
      'Yog\'siz go\'sht va baliq, tvorog, sabzavot va mevalar, guruch, grechka, kam tuzli non.';

  @override
  String get dietTable7Avoid =>
      'Juda sho\'r, dudlangan, konservalangan va achchiq taomlar, ko\'p miqdorda go\'sht, gazli ichimliklar.';

  @override
  String get dietTable7SampleMenu =>
      'Nonushta: tvorog va pishirilgan olma. Tushlik: grechka va qaynatilgan tovuq. Kechki ovqat: sabzavotli salat va baliq.';

  @override
  String get dietTable8Title => 'Semizlik / vazn kamaytirish';

  @override
  String get dietTable8Desc =>
      'Kaloriya kamaytirilgan, oqsil yetarli va tolaga boy ratsion.';

  @override
  String get dietTable8Indications =>
      'Semizlik, ortiqcha vazn, vazn kamaytirish maqsadi.';

  @override
  String get dietTable8Allowed =>
      'Yog\'siz go\'sht va baliq, tuxum, sabzavotlar, ko\'k mevalar, butun don mahsulotlari, kam yog\'li sut mahsulotlari.';

  @override
  String get dietTable8Avoid =>
      'Shirinliklar, gazli va shirin ichimliklar, qovurilgan taomlar, tez ovqat, oq non va pishiriqlar.';

  @override
  String get dietTable8SampleMenu =>
      'Nonushta: tuxum va sabzavotli salat. Tushlik: bug\'da tovuq va grechka. Kechki ovqat: baliq va bug\'langan sabzavotlar.';

  @override
  String get dietTable9Title => 'Qandli diabet';

  @override
  String get dietTable9Desc =>
      'Qondagi shakarni barqaror ushlab turuvchi, sekin hazm bo\'ladigan uglevodlarga asoslangan ratsion.';

  @override
  String get dietTable9Indications =>
      '2-tur qandli diabet, insulin qarshiligi, prediabet.';

  @override
  String get dietTable9Allowed =>
      'Sabzavotlar, butun don mahsulotlari, yog\'siz go\'sht va baliq, tuxum, yong\'oq (o\'lchovli), kam shirin mevalar.';

  @override
  String get dietTable9Avoid =>
      'Shakar, shirinliklar, shirin ichimliklar, oq non, pishiriqlar, qovurilgan taomlar, alkogol.';

  @override
  String get dietTable9SampleMenu =>
      'Nonushta: tvorog va kam shirin meva. Tushlik: bug\'da tovuq, grechka va salat. Kechki ovqat: baliq va sabzavotlar.';

  @override
  String get dietTable10Title => 'Yurak-qon tomir';

  @override
  String get dietTable10Desc =>
      'Tuz, to\'yingan yog\' va xolesterinni kamaytiruvchi, yurak uchun foydali ratsion.';

  @override
  String get dietTable10Indications =>
      'Gipertoniya, yurak ishemik kasalligi, ateroskleroz, yurak yetishmovchiligi.';

  @override
  String get dietTable10Allowed =>
      'Sabzavot va mevalar, yog\'siz baliq, tovuq, dukkaklilar, o\'simlik yog\'i, butun don mahsulotlari.';

  @override
  String get dietTable10Avoid =>
      'Tuz, dudlangan va yog\'li go\'sht, sariyog\', qovurilgan taomlar, shirinliklar, gazli ichimliklar.';

  @override
  String get dietTable10SampleMenu =>
      'Nonushta: suli bo\'tqasi va olma. Tushlik: bug\'da baliq va sabzavotli salat. Kechki ovqat: dukkakli sho\'rva va ozgina oq non.';

  @override
  String get dietTable11Title => 'Nafas yo\'llari / bronxial astma';

  @override
  String get dietTable11Desc =>
      'Allergiya qo\'zg\'atuvchi mahsulotlarni cheklaydigan, immunitetni qo\'llab-quvvatlovchi ratsion.';

  @override
  String get dietTable11Indications =>
      'Bronxial astma, surunkali o\'pka kasalliklari, nafas yo\'llari allergiyasi.';

  @override
  String get dietTable11Allowed =>
      'Yog\'siz sut mahsulotlari, tovuq, baliq, sabzavotlar, grechka, suli, pishirilgan mevalar.';

  @override
  String get dietTable11Avoid =>
      'Asal, yong\'oq, sitrus, achchiq ziravorlar, dudlangan va konservalangan mahsulotlar, gazli ichimliklar.';

  @override
  String get dietTable11SampleMenu =>
      'Nonushta: suli bo\'tqasi. Tushlik: bug\'da tovuq va grechka. Kechki ovqat: pishirilgan sabzavotlar va baliq.';

  @override
  String get dietTable12Title => 'Asab tizimi';

  @override
  String get dietTable12Desc =>
      'Magniyga boy, tinchlantiruvchi va uyquni yaxshilovchi ratsion.';

  @override
  String get dietTable12Indications =>
      'Surunkali stress, asab tizimi kasalliklari, uyqu buzilishi.';

  @override
  String get dietTable12Allowed =>
      'Grechka, suli, yong\'oq (o\'lchovli), banan, sabzavotlar, yog\'siz sut mahsulotlari, baliq.';

  @override
  String get dietTable12Avoid =>
      'Kuchli choy va qahva, energetik ichimliklar, alkogol, achchiq va qovurilgan taomlar, shirinliklar.';

  @override
  String get dietTable12SampleMenu =>
      'Nonushta: suli va banan. Tushlik: grechka va bug\'da baliq. Kechki ovqat: tvorog va pishirilgan sabzavotlar.';

  @override
  String get dietTable13Title => 'O\'tkir infeksiyalar';

  @override
  String get dietTable13Desc =>
      'Istmani tushiruvchi, suyuqlik va yengil hazm bo\'ladigan oziq-ovqatga boy ratsion.';

  @override
  String get dietTable13Indications =>
      'O\'tkir infeksion kasalliklar, istima, tiklanish davri.';

  @override
  String get dietTable13Allowed =>
      'Suyuq bo\'tqalar, sabzavotli sho\'rvalar, qaynatilgan tovuq, kompot, meva pyuresi, ko\'p suv.';

  @override
  String get dietTable13Avoid =>
      'Yog\'li, qovurilgan, dudlangan taomlar, achchiq ziravorlar, gazli ichimliklar, alkogol.';

  @override
  String get dietTable13SampleMenu =>
      'Nonushta: guruch bo\'tqasi. Tushlik: tovuqli sabzavotli sho\'rva. Kechki ovqat: sabzavot pyuresi va kompot.';

  @override
  String get dietTable14Title => 'Buyrak toshlari';

  @override
  String get dietTable14Desc =>
      'Siydik tarkibini yaxshilaydigan, ko\'p suyuqlik talab qiladigan va tosh hosil qiluvchi mahsulotlarni cheklaydigan ratsion.';

  @override
  String get dietTable14Indications =>
      'Buyrak toshlari, urolitiaz, siydik kislotasi yuqori.';

  @override
  String get dietTable14Allowed =>
      'Ko\'p suv (2-2,5 l), sabzavot va mevalar, guruch, grechka, kam yog\'li sut mahsulotlari.';

  @override
  String get dietTable14Avoid =>
      'Oksalatga boy mahsulotlar (ispenak, shokolad), sho\'r va dudlangan taomlar, kuchli choy, ichki organlar.';

  @override
  String get dietTable14SampleMenu =>
      'Nonushta: suli bo\'tqasi va olma. Tushlik: sabzavotli sho\'rva va qaynatilgan tovuq. Kechki ovqat: guruch va bug\'langan sabzavotlar.';

  @override
  String get dietTable15Title => 'Umumiy sog\'lom ratsion';

  @override
  String get dietTable15Desc =>
      'Maxsus cheklovlarsiz, sog\'lom va muvozanatli ovqatlanish uchun umumiy ratsion.';

  @override
  String get dietTable15Indications =>
      'Salomatlikni saqlash, sog\'lom turmush tarzi, maxsus parhez talab qilinmagan holatlar.';

  @override
  String get dietTable15Allowed =>
      'Sabzavot va mevalar, to\'liq don mahsulotlari, yog\'siz oqsil manbalari, sut mahsulotlari, sog\'lom yog\'lar.';

  @override
  String get dietTable15Avoid =>
      'Shirinliklar va gazli ichimliklarni haddan ortiq iste\'mol qilish, qovurilgan taomlar, alkogol.';

  @override
  String get dietTable15SampleMenu =>
      'Nonushta: tvorog va meva. Tushlik: tovuq, grechka va salat. Kechki ovqat: baliq va bug\'langan sabzavotlar.';

  @override
  String get restrictionDairy => 'Sut mahsulotlari';

  @override
  String get targetWeightRulerLabel => 'Maqsad vazn (kg)';

  @override
  String get bmiStatusUnderweight => 'Vazn yetishmaydi';

  @override
  String get bmiStatusNormal => 'Me\'yoriy vazn';

  @override
  String get bmiStatusOverweight => 'Ortiqcha vazn';

  @override
  String get bmiStatusObese => 'Semizlik darajasi';

  @override
  String suggestedPlanForYou(String goal) {
    return 'BMI tahlili bo\'yicha tavsiya: $goal';
  }

  @override
  String get noHealthConditionsLabel => 'Hech qanday muammo yo\'q';

  @override
  String get aiConclusionTitle => 'AI xulosa va parhez';

  @override
  String get aiAnalyzingLabel =>
      'AI sizning vazningiz, holatingiz va afzalliklaringizni tahlil qilmoqda...';

  @override
  String get aiMemoryTitle => 'AI xotira';

  @override
  String get aiMemorySubtitle => 'AI yodda tutadigan ma\'lumotlar va qaydlar';

  @override
  String get aiMemoryIntro =>
      'AI maslahatchi suhbat davomida siz aytgan afzalliklar, allergiyalar, odatlar va sog\'liq holatlarini qurilmada saqlaydi va keyingi javoblarda hisobga oladi.';

  @override
  String get aiMemoryProfileSummaryTitle => 'Profil ma\'lumotlari';

  @override
  String aiMemorySavedTitle(int count) {
    return 'Saqlangan qaydlar ($count)';
  }

  @override
  String get aiMemoryEmptyTitle => 'Hozircha shaxsiy qaydlar yo\'q';

  @override
  String get aiMemoryEmptyMessage =>
      'Odatlaringiz, afzalliklaringiz yoki eslatmalarni qo\'shing. Suhbatda aytilgan muhim ma\'lumotlar ham avtomatik saqlanadi.';

  @override
  String get aiMemoryAdd => 'Qayd qo\'shish';

  @override
  String get aiMemoryEditTitle => 'Xotirani tahrirlash';

  @override
  String get aiMemoryDeleteTitle => 'Xotirani o\'chirish';

  @override
  String get aiMemoryHint =>
      'Masalan: Kechqurun 20:00 dan keyin shirinlik va non yemayman';

  @override
  String get aiMemoryCategory => 'Kategoriya';

  @override
  String get aiMemorySavedToast => 'Xotira saqlandi';

  @override
  String get aiMemoryUpdatedToast => 'Xotira yangilandi';

  @override
  String get aiMemoryDeletedToast => 'Xotira o\'chirildi';

  @override
  String aiMemoryUpdatedOn(String date) {
    return 'Yangilangan: $date';
  }

  @override
  String get aiMemoryCategoryDislike => 'Yoqtirmaydigan';

  @override
  String get aiMemoryCategoryLike => 'Yoqtiradigan';

  @override
  String get aiMemoryCategoryAllergy => 'Allergiya';

  @override
  String get aiMemoryCategoryDietHabit => 'Parhez odati';

  @override
  String get aiMemoryCategoryHealthFact => 'Salomatlik holati';

  @override
  String get aiMemoryCategoryGeneral => 'Umumiy';

  @override
  String get chatErrorOffline =>
      'Internet aloqasi yo\'q. Ulanishni tekshirib, qayta urinib ko\'ring.';

  @override
  String get chatErrorTimeout =>
      'So\'rov juda uzoq davom etdi. Sekin ulanishda qayta urinib ko\'ring.';

  @override
  String get chatErrorRateLimit =>
      'Juda ko\'p so\'rov yuborildi. Birozdan so\'ng qayta urinib ko\'ring.';

  @override
  String get chatErrorServer =>
      'Serverda xatolik yuz berdi. Keyinroq qayta urinib ko\'ring.';

  @override
  String get chatErrorEmptyResponse =>
      'AI bo\'sh yoki bloklangan javob qaytardi. Qayta urinib ko\'ring.';

  @override
  String get chatErrorParse =>
      'AI javobini o\'qib bo\'lmadi. Qayta urinib ko\'ring.';

  @override
  String get themeLabel => 'Mavzu';

  @override
  String get themeLight => 'Yorug\'';

  @override
  String get themeDark => 'Qora';

  @override
  String get themeSystem => 'Tizim';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageRussian => 'Русский';

  @override
  String get chatClearHistory => 'Tarixni tozalash';

  @override
  String get welcomeNewYearBadge => '2027';

  @override
  String get welcomeHeroTitle => 'Milliy taomlar bilan sog\'lom ovqatlaning';

  @override
  String get welcomeHeroSubtitle =>
      'O\'zbek taomlari, shifokor parhez stollari va shaxsiy AI yordamchi — barchasi kundalik hayotingizga mos.';

  @override
  String get welcomeTrustPevzner => '15 ta Pevzner stoli';

  @override
  String get welcomeTrustDishes => '48+ milliy taom';

  @override
  String get welcomeTrustAi => 'AI parhez nazorati';

  @override
  String get welcomePrimaryCta => 'Boshlash';

  @override
  String get welcomeDemoQuickLabel => 'Sinov hisoblari';

  @override
  String get welcomePlanPreviewTitle => 'Shaxsiy kunlik reja';

  @override
  String get welcomeKicker => 'Yangi yil — yangi odat';

  @override
  String get welcomeEditorialTitle =>
      'Milliy taomlar bilan sog\'lom ovqatlaning';

  @override
  String get welcomeEditorialBody =>
      'O\'zbek taomlari, shifokor parhez stollari va shaxsiy AI yordamchi — barchasi kundalik hayotingizga mos.';

  @override
  String get welcomeStartCta => 'Boshlash';

  @override
  String get welcomeSignInCta => 'Hisobga kirish';

  @override
  String get welcomeQuickDemoTrigger => 'Tezkor sinov kirishi';

  @override
  String get welcomeDemoSheetTitle => 'Sinov hisoblari';

  @override
  String get chatNewThread => 'Yangi suhbat';

  @override
  String get chatConversations => 'Suhbatlar';

  @override
  String get chatNoConversations => 'Hozircha saqlangan suhbat yo\'q';

  @override
  String get chatMedicineRefusal =>
      'Nutri AI dori-darmon yoki tibbiy preparatlar tavsiya qilmaydi — dorilar bo\'yicha shifokorga murojaat qiling.';

  @override
  String get chatSafetyPrecaution =>
      'Eslatma: allergiya va shaxsiy holatingizni hisobga oling; surunkali kasallikda shifokor bilan maslahatlashing.';

  @override
  String get unitKcal => 'kkal';

  @override
  String get unitGram => 'g';

  @override
  String get unitMilliliter => 'ml';

  @override
  String get unitKilogram => 'kg';

  @override
  String get unitLiter => 'l';

  @override
  String get ingredientCatMeatFish => 'Go\'sht va baliq';

  @override
  String get ingredientCatEggsDairy => 'Tuxum va sut mahsulotlari';

  @override
  String get ingredientCatGrains => 'Don va kraxmal';

  @override
  String get ingredientCatLegumes => 'Dukkaklilar';

  @override
  String get ingredientCatVegetables => 'Sabzavotlar';

  @override
  String get ingredientCatGreens => 'Ko\'kat va ziravorlar';

  @override
  String get ingredientCatFruits => 'Mevalar';

  @override
  String get ingredientCatOilsFats => 'Yog\'lar';

  @override
  String get ingredientCatNuts => 'Yong\'oqlar';

  @override
  String get ingredientCatBeverages => 'Ichimliklar';

  @override
  String get ingredientCatSpicesSweets => 'Shirinlik va ziravorlar';

  @override
  String get ingredientCatOther => 'Boshqa';

  @override
  String get ingredientsSearchHint => 'Masalliq qidirish (uz, ru, en)';

  @override
  String get ingredientsSearchEmptyTitle => 'Masalliq topilmadi';

  @override
  String get ingredientsSearchEmptyBody =>
      'Boshqa nom bilan qidiring yoki qidiruvni tozalang.';

  @override
  String get ingredientsResetSearch => 'Qidiruvni tozalash';

  @override
  String get ingredientsClearSelection => 'Tozalash';

  @override
  String ingredientsSelectedCount(String count) {
    return 'Tanlangan: $count';
  }

  @override
  String get ingredientsUnmatchedTitle => 'Katalogda topilmagan';

  @override
  String get ingredientsUnmatchedHint =>
      'Bu nomlar katalogda yo\'q, ularni qo\'lda tanlang.';

  @override
  String ingredientsMixCta(String count) {
    return 'Aralashtirish ($count)';
  }

  @override
  String get ingredientsMixEmptySelection =>
      'Avval kamida bitta masalliq tanlang.';

  @override
  String get aiActionConfirm => 'Kundalikka qo\'shish';

  @override
  String get aiActionEdit => 'Tahrirlash';

  @override
  String get aiActionDismiss => 'Bekor qilish';

  @override
  String get aiActionLogged => 'Kundalikka qo\'shildi';

  @override
  String get aiActionUndo => 'Bekor qilish';

  @override
  String get aiActionWaterLogged => 'Qayd etildi';

  @override
  String get aiActionEditTitle => 'Yozuvni tahrirlash';

  @override
  String get aiActionMealSlot => 'Ovqat vaqti';

  @override
  String get aiActionAmountGrams => 'Miqdor (g)';

  @override
  String get aiActionAmountMl => 'Suv (ml)';

  @override
  String get aiActionSave => 'Saqlash';

  @override
  String get aiActionReady => 'Kundalikka qo\'shishni tasdiqlaysizmi?';

  @override
  String get aiActionLogFailed =>
      'Kundalikka yozib bo\'lmadi. Qayta urinib ko\'ring.';

  @override
  String get aiActionUndone => 'Yozuv o\'chirildi';

  @override
  String get aiActionDismissed => 'Bekor qilindi';

  @override
  String get aiActionLogging => 'Saqlanmoqda...';

  @override
  String get aiActionWaterTitle => 'Suv qayd etish';

  @override
  String get aiActionMealTitle => 'Taomni kundalikka qo\'shish';

  @override
  String get aiActionNoItems => 'Yozuv uchun ma\'lumot yetarli emas.';

  @override
  String get aiIngredientBridgeTitle => 'Masalliqlar';

  @override
  String aiIngredientBridgeUnmatched(String terms) {
    return 'Katalogda yo\'q: $terms';
  }

  @override
  String aiIngredientBridgeOpen(String count) {
    return 'Masalliqlarda ochish ($count)';
  }

  @override
  String get aiIngredientBridgeNoMatch => 'Mos masalliq topilmadi.';

  @override
  String get ingredientsPlanPreselected =>
      'Reja bo\'yicha tanlangan masalliqlar';
}
