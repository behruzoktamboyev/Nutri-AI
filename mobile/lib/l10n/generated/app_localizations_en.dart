// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Nutri AI';

  @override
  String get tagline => 'Healthy living — with smarter choices!';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get continueLabel => 'Continue';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get add => 'Add';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get search => 'Search';

  @override
  String get loading => 'Loading...';

  @override
  String get saving => 'Saving...';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get networkError => 'No internet connection. Please try again.';

  @override
  String get notFound => 'Not found';

  @override
  String get emptyTitle => 'Nothing here yet';

  @override
  String get logout => 'Log out';

  @override
  String get login => 'Sign in';

  @override
  String get register => 'Sign up';

  @override
  String get premium => 'Premium';

  @override
  String get free => 'Free';

  @override
  String get verified => 'Verified';

  @override
  String get viewAll => 'View all';

  @override
  String get optional => 'optional';

  @override
  String get requiredField => 'This field is required';

  @override
  String get invalidEmail => 'Invalid email address';

  @override
  String get invalidPhone => 'Invalid phone number';

  @override
  String get passwordMin => 'Password must be at least 6 characters';

  @override
  String get invalidCredentials => 'Incorrect email/phone or password.';

  @override
  String get loginTimeout =>
      'The request timed out. Check your connection and try again.';

  @override
  String loginServerError(String status) {
    return 'Server error ($status). Please try again shortly.';
  }

  @override
  String get loginAccountInactive => 'Your account is inactive or unverified.';

  @override
  String get loginParseError =>
      'The server returned an invalid response. Please try again.';

  @override
  String get sessionExpired => 'Session expired. Please sign in again.';

  @override
  String get forbiddenRole => 'Access denied';

  @override
  String get inviteRequired => 'An invite code is required for closed beta.';

  @override
  String get loginTitle => 'Sign in to your account';

  @override
  String get loginSubtitle => 'Continue with your email or phone number';

  @override
  String get identifierLabel => 'Email or phone';

  @override
  String get passwordLabel => 'Password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get loginButton => 'Sign in';

  @override
  String get orDivider => 'or';

  @override
  String get otpButton => 'Get code via SMS';

  @override
  String get noAccount => 'Don\'t have an account?';

  @override
  String get registerLink => 'Sign up';

  @override
  String get registerTitle => 'Create your account';

  @override
  String get fullNameLabel => 'Full name';

  @override
  String get firstNameLabel => 'First name';

  @override
  String get lastNameLabel => 'Last name';

  @override
  String get emailLabel => 'Email';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get inviteCodeLabel => 'Invite code';

  @override
  String get consentLabel => 'I agree to the Terms of Use';

  @override
  String get termsConsentPrefix => 'I agree to the ';

  @override
  String get termsLinkLabel => 'Terms of Use';

  @override
  String get termsConsentSuffix => '';

  @override
  String get termsPrivacyTitle => 'Terms of Use & Privacy';

  @override
  String get termsPrivacyIntro =>
      'Please review these terms and privacy practices before using Nutri AI.';

  @override
  String get termsPrivacyUseTitle => 'Terms of Use';

  @override
  String get termsPrivacyUseBody =>
      'Nutri AI is provided to support healthy eating and daily calorie tracking. You are responsible for the accuracy of the information you enter.\n\nRecommendations in the app are general information. If you have a medical condition, are pregnant, or have a chronic illness, consult a doctor or dietitian before changing your diet.';

  @override
  String get termsPrivacyPrivacyTitle => 'Privacy Policy';

  @override
  String get termsPrivacyPrivacyBody =>
      'We process your profile details, food logs, and app settings to provide the service, personalize calculations, and troubleshoot technical issues.\n\nYour information is not sold to third parties. Data needed for the service is transmitted over a secure connection and can be managed through the app\'s settings.';

  @override
  String get termsPrivacyHealthTitle => 'Health information';

  @override
  String get termsPrivacyHealthBody =>
      'Information about health conditions, allergies, and medications is used to select an appropriate diet table for you. Keeping this information accurate and current is your responsibility.\n\nAI recommendations do not replace a medical diagnosis or treatment plan.';

  @override
  String get termsPrivacyAiTitle => 'AI recommendations';

  @override
  String get termsPrivacyAiBody =>
      'Responses from the AI assistant are for general information and are not individual medical advice. If you have concerns about allergies or your health, contact a qualified professional.';

  @override
  String get termsPrivacyFooter =>
      'Last updated: December 2026. This page will be updated when the final legal text is approved.';

  @override
  String get alreadyHave => 'Already have an account?';

  @override
  String get loginLink => 'Sign in';

  @override
  String get otpTitle => 'Enter verification code';

  @override
  String otpSubtitle(String identifier) {
    return '6-digit code sent to $identifier';
  }

  @override
  String get otpLabel => 'Verification code';

  @override
  String otpDevHint(String code) {
    return 'Test code: $code';
  }

  @override
  String get sendCode => 'Send code';

  @override
  String get verify => 'Verify';

  @override
  String get resend => 'Resend';

  @override
  String get pilotTitle => 'Closed Beta';

  @override
  String get pilotBody =>
      'Closed beta for Urgench. Join using an invite code or the waitlist.';

  @override
  String get waitlistButton => 'Join waitlist';

  @override
  String get waitlistTitle => 'Waitlist';

  @override
  String get waitlistSuccess => 'You have been added to the waitlist.';

  @override
  String get cityLabel => 'City';

  @override
  String get onboardingTitle => 'About you';

  @override
  String get onboardingSubtitle =>
      'A few quick details to personalize your plan';

  @override
  String stepProgress(int current, int total) {
    return '$current/$total';
  }

  @override
  String get ageLabel => 'Age';

  @override
  String get genderLabel => 'Gender';

  @override
  String get genderMale => 'Male';

  @override
  String get genderFemale => 'Female';

  @override
  String get heightLabel => 'Height (cm)';

  @override
  String get currentWeightLabel => 'Current weight (kg)';

  @override
  String get targetWeightLabel => 'Target weight (kg)';

  @override
  String get activityLabel => 'Daily activity';

  @override
  String get activitySedentary => 'Sedentary';

  @override
  String get activityLight => 'Light';

  @override
  String get activityModerate => 'Moderate';

  @override
  String get activityActive => 'Active';

  @override
  String get activityVeryActive => 'Very active';

  @override
  String get goalLabel => 'Goal';

  @override
  String get goalLose => 'Lose weight';

  @override
  String get goalMaintain => 'Maintain weight';

  @override
  String get goalGain => 'Gain weight';

  @override
  String get mealsPerDayLabel => 'Meals per day';

  @override
  String get restrictionsLabel => 'Dietary preferences';

  @override
  String get allergiesLabel => 'Allergies';

  @override
  String get dislikedLabel => 'Disliked foods';

  @override
  String get habitsTitle => 'Habits & budget';

  @override
  String get homeCookingLabel => 'Cooking preference';

  @override
  String get habitMostlyHome => 'Mostly home';

  @override
  String get habitBalanced => 'Balanced';

  @override
  String get habitMostlyOrder => 'Mostly order';

  @override
  String get budgetLabel => 'Budget';

  @override
  String get budgetEconomy => 'Economy';

  @override
  String get budgetStandard => 'Standard';

  @override
  String get budgetFlexible => 'Flexible';

  @override
  String get householdLabel => 'Household size';

  @override
  String get resultTitle => 'Your daily targets';

  @override
  String get bmrLabel => 'BMR';

  @override
  String get tdeeLabel => 'TDEE';

  @override
  String get bmrSubtitle => 'Calories burned at rest';

  @override
  String get tdeeSubtitle => 'Total calories burned per day';

  @override
  String get dailyKcal => 'Daily calories';

  @override
  String get dailyWater => 'Daily water';

  @override
  String get resultNote => 'Estimated calculation; you can adjust anytime.';

  @override
  String get safetyConsentLabel => 'I agree to the safety terms';

  @override
  String get safetyDisclaimer =>
      'AI conclusions and diet recommendations are general information and do not replace medical diagnosis or a doctor\'s advice.';

  @override
  String get safetyConsentRequired =>
      'Please accept the safety terms to continue';

  @override
  String get editManually => 'Edit manually';

  @override
  String get startPlan => 'Start my plan';

  @override
  String greeting(String name) {
    return 'Hi, $name';
  }

  @override
  String todayLabel(String date) {
    return 'Today, $date';
  }

  @override
  String get remainingKcal => 'Calories left';

  @override
  String ofKcal(String consumed, String target) {
    return '$consumed/$target kcal';
  }

  @override
  String get protein => 'Protein';

  @override
  String get fat => 'Fat';

  @override
  String get carbs => 'Carbohydrates';

  @override
  String get addMeal => 'Add meal';

  @override
  String get homeKcalLeft => 'kcal left';

  @override
  String get homeViewStatistics => 'View stats';

  @override
  String get homeEaten => 'Eaten';

  @override
  String get homeAiCardTitle => 'AI advisor';

  @override
  String get homeAiCardSubtitle => 'Ask anything about diet & nutrition';

  @override
  String get chatTitle => 'AI advisor';

  @override
  String get chatSubtitle => 'Ask anything about diet & nutrition';

  @override
  String get chatInputHint => 'Write your question...';

  @override
  String get chatSend => 'Send';

  @override
  String get chatGreeting =>
      'Hello! I\'m your Nutri AI advisor. Ask me about your diet table, calories, or meal choices.';

  @override
  String get chatError => 'AI could not respond. Please try again.';

  @override
  String get chatThinking => 'AI is typing...';

  @override
  String get chatSuggestion1 => 'What should I eat for dinner?';

  @override
  String get chatSuggestion2 => 'Help me lose weight safely';

  @override
  String get chatSuggestion3 => 'How are my calories today?';

  @override
  String kundalikTableBadge(int number, String title) {
    return 'Diet Table #$number — $title';
  }

  @override
  String get kundalikWhy => 'Why this diet table was assigned?';

  @override
  String get kundalikCanEat => 'Recommended';

  @override
  String get kundalikLimit => 'Limit';

  @override
  String get kundalikAvoid => 'Avoid / Restricted';

  @override
  String get kundalikFoodChecker => 'Check a food';

  @override
  String get kundalikFoodCheckerHint => 'Dish or ingredient name...';

  @override
  String get kundalikCheck => 'Check';

  @override
  String get kundalikReviewPending => 'Clinical review pending';

  @override
  String get kundalikReviewNeeded => 'Dietitian review recommended';

  @override
  String get kundalikIncomplete => 'Finish setup first';

  @override
  String get kundalikEmptySlot =>
      'Recommendations for this slot are being prepared';

  @override
  String get kundalikSuggestedTitle => 'Suggested meals for you';

  @override
  String get kundalikSuggestedHint => 'Swipe up to see more suggestions';

  @override
  String get bozor => 'Order';

  @override
  String get deliveryPageTitle => 'Delivery';

  @override
  String get water => 'Water';

  @override
  String get weight => 'Weight';

  @override
  String get streak => 'Streak';

  @override
  String get waterAdd => '+250 ml';

  @override
  String get weightAdd => 'Log weight';

  @override
  String streakDays(int days) {
    return '$days days';
  }

  @override
  String get streakStart => 'Start your streak today';

  @override
  String get streakContinue => 'Keep going today';

  @override
  String get todaysPlan => 'Today\'s plan';

  @override
  String get ateAsPlanned => 'Ate as planned';

  @override
  String get noPlanTitle => 'Create a 7-day AI plan';

  @override
  String get recentMeals => 'Recently logged';

  @override
  String get relog => 'Re-log +';

  @override
  String get dailyScore => 'Daily score';

  @override
  String get dailyScoreInfo =>
      'Calculated from plan adherence, macro balance, and water.';

  @override
  String get diaryTitle => 'Diary';

  @override
  String remainingShort(String kcal) {
    return '$kcal left';
  }

  @override
  String get breakfast => 'Breakfast';

  @override
  String get lunch => 'Lunch';

  @override
  String get dinner => 'Dinner';

  @override
  String get snack => 'Snack';

  @override
  String get addToSlot => 'Add food';

  @override
  String get quickAdd => 'Quick add';

  @override
  String get photoAi => 'Photo AI';

  @override
  String get quickAddTitle => 'Add meal';

  @override
  String get searchDishHint => 'plov, soup, salad...';

  @override
  String get favorites => 'Favorites';

  @override
  String get recent => 'Recent';

  @override
  String get weightGrams => 'Weight (g)';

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
  String get customEntry => 'Custom entry';

  @override
  String get entryName => 'Dish name';

  @override
  String get entryKcal => 'Calories (kcal)';

  @override
  String get entryProtein => 'Protein (g)';

  @override
  String get entryFat => 'Fat (g)';

  @override
  String get entryCarbs => 'Carbohydrates (g)';

  @override
  String get portionWeight => 'Portion (g)';

  @override
  String get addToDiary => 'Add to diary';

  @override
  String get entrySaved => 'Added to diary';

  @override
  String get entryDeleted => 'Entry removed';

  @override
  String get undo => 'Undo';

  @override
  String get editEntry => 'Edit entry';

  @override
  String get deleteEntry => 'Delete entry';

  @override
  String get noEntries => 'No entries for this meal';

  @override
  String get orderBadge => 'Order';

  @override
  String get planBadge => 'Plan';

  @override
  String get photoBadge => 'Photo';

  @override
  String get manualBadge => 'Manual';

  @override
  String get historyTitle => 'History';

  @override
  String get historyEmpty => 'No history yet';

  @override
  String get dishesTitle => 'Dish database';

  @override
  String get searchDishesHint => 'plov, soup, salad...';

  @override
  String get categoryAll => 'All';

  @override
  String get categoryMain => 'Main';

  @override
  String get categorySoup => 'Soup';

  @override
  String get categorySalad => 'Salad';

  @override
  String get categoryBreakfast => 'Breakfast';

  @override
  String get categoryDrink => 'Drink';

  @override
  String kcalPerPortion(String kcal) {
    return '$kcal kcal';
  }

  @override
  String get portionDetails => 'Portion details';

  @override
  String get ingredientsTitle => 'Ingredients';

  @override
  String get stepsTitle => 'Preparation';

  @override
  String get allergensTitle => 'Allergens';

  @override
  String get noAllergens => 'No allergens';

  @override
  String get nutritionPer100g => 'Per 100 g';

  @override
  String get nutritionPerPortion => 'Per portion';

  @override
  String get variantsTitle => 'Variants';

  @override
  String get homeVariant => 'Home';

  @override
  String get restaurantVariant => 'Restaurant';

  @override
  String get noDishes => 'No dishes found';

  @override
  String get photoTitle => 'Photo analysis';

  @override
  String get photoCaptureTitle => 'Snap your meal';

  @override
  String get photoCaptureBody => 'Choose an image from camera or gallery';

  @override
  String get takePhoto => 'Camera';

  @override
  String get chooseGallery => 'Gallery';

  @override
  String get analyzing => 'Analyzing photo...';

  @override
  String get noteLabel => 'Note (optional)';

  @override
  String get analysisFailed => 'Could not analyze image';

  @override
  String get manualEntry => 'Enter manually';

  @override
  String identified(String name) {
    return 'Detected: $name';
  }

  @override
  String confidence(int percent) {
    return '$percent% confidence';
  }

  @override
  String get chooseDish => 'Choose dish';

  @override
  String get additions => 'Add-ons';

  @override
  String get mealSlotLabel => 'Meal slot';

  @override
  String get estimateNotice => 'AI estimate — you can adjust before saving.';

  @override
  String get saveEntry => 'Save';

  @override
  String get photoSaved => 'Photo analysis saved to diary';

  @override
  String get imageRequired => 'Select an image first';

  @override
  String get lowConfidenceTitle => 'Other matches';

  @override
  String get candidateSelect => 'Select dish';

  @override
  String get planTitle => 'Meal plan';

  @override
  String get weekPlan => '7 days';

  @override
  String get oneDay => '1 day';

  @override
  String planRange(String start, String end, String kcal) {
    return '$start–$end · $kcal kcal/day';
  }

  @override
  String dayLabel(int n) {
    return 'Day $n';
  }

  @override
  String get swap => 'Swap';

  @override
  String get swapTitle => 'Swap meal';

  @override
  String get swapRandom => 'Random swap';

  @override
  String get homeLabel => 'Home';

  @override
  String get orderLabel => 'Order';

  @override
  String get orderButton => 'Order now';

  @override
  String get shoppingList => 'Ingredients';

  @override
  String get planIngredientsHint => 'Create a dish from what you have';

  @override
  String get orderStatusTitle => 'Order status';

  @override
  String get orderStatusPreparing => 'Preparing';

  @override
  String get orderStatusOnTheWay => 'On the way';

  @override
  String get orderStatusDelivered => 'Delivered';

  @override
  String orderStatusEta(String window) {
    return 'Delivery: $window';
  }

  @override
  String get orderStatusEmptyTitle => 'No active order';

  @override
  String get orderStatusEmptyAction => 'Place an order';

  @override
  String get appointmentTitle => 'Doctor appointment';

  @override
  String get appointmentModeOnline => 'Online';

  @override
  String get appointmentModeClinic => 'At clinic';

  @override
  String get appointmentStatusConfirmed => 'Confirmed';

  @override
  String get appointmentStatusPending => 'Pending';

  @override
  String get appointmentEmptyTitle => 'No upcoming appointment';

  @override
  String get appointmentEmptyAction => 'Book an appointment';

  @override
  String get homeStatusError => 'Could not load data';

  @override
  String get viewDetails => 'Details';

  @override
  String get planGeneratorTitle => 'Plan type';

  @override
  String get planGeneratorBody => 'Select duration and preferences';

  @override
  String get generatePlan => 'Generate plan';

  @override
  String get generatingPlan => 'Generating plan...';

  @override
  String get planLocked =>
      '7-day plans, unlimited swaps, and ingredients are included with Premium.';

  @override
  String dayTotal(String actual, String target) {
    return 'Daily total: $actual / $target kcal';
  }

  @override
  String get withinTolerance => 'Within ±5%';

  @override
  String get groceriesTitle => 'Ingredients';

  @override
  String get planUpdated => 'Plan updated';

  @override
  String get noPlan => 'No active plan';

  @override
  String get planPremiumCta => 'Unlock Premium';

  @override
  String get marketTitle => 'Delivery · Urgench';

  @override
  String get marketSearchHint => 'Dish or kitchen...';

  @override
  String get filters => 'Filters';

  @override
  String get allKitchens => 'All kitchens';

  @override
  String get addToCart => 'Add to cart';

  @override
  String get cartTitle => 'Cart';

  @override
  String get emptyCart => 'Cart is empty';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get deliveryFee => 'Delivery';

  @override
  String get total => 'Total';

  @override
  String get checkout => 'Checkout';

  @override
  String get addressLabel => 'Address';

  @override
  String get deliveryZone => 'Delivery zone';

  @override
  String get deliveryWindow => 'Delivery window';

  @override
  String get windowAsap => 'ASAP';

  @override
  String get windowLunch => 'Lunch';

  @override
  String get windowDinner => 'Dinner';

  @override
  String get commentLabel => 'Note';

  @override
  String get paymentMethod => 'Payment method';

  @override
  String get payClick => 'Click';

  @override
  String get payPayme => 'Payme';

  @override
  String get payUzcard => 'Uzcard';

  @override
  String get payHumo => 'Humo';

  @override
  String get payCash => 'Cash on delivery';

  @override
  String get confirmOrder => 'Confirm order';

  @override
  String get orderPlaced => 'Order placed';

  @override
  String remainingStock(int count) {
    return 'Left: $count';
  }

  @override
  String get ordersTitle => 'Orders';

  @override
  String get orderActive => 'Active';

  @override
  String get orderDelivered => 'Delivered';

  @override
  String get orderCancelled => 'Cancelled';

  @override
  String get orderEmpty => 'No orders found';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusConfirmed => 'Confirmed';

  @override
  String get statusPreparing => 'Preparing';

  @override
  String get statusReady => 'Ready';

  @override
  String get statusOutForDelivery => 'On the way';

  @override
  String get statusDelivered => 'Delivered';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileEdit => 'Edit profile';

  @override
  String get subscriptionLabel => 'Subscription';

  @override
  String get subscriptionPremium => 'Premium active';

  @override
  String get subscriptionFree => 'Free plan';

  @override
  String get upgradePremium => 'Upgrade to Premium';

  @override
  String get dishesLabel => 'Dish database';

  @override
  String get dietitiansLabel => 'Dietitians';

  @override
  String get historyLabel => 'History';

  @override
  String get ordersLabel => 'Orders';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageUz => 'O\'zbekcha';

  @override
  String get premiumPrice => '39,000 UZS/mo';

  @override
  String get premiumBenefits =>
      '7-day AI meal plans, unlimited swaps, smart ingredient lists, and family scaling.';

  @override
  String get premiumBillingNote => 'Renews monthly. Cancel anytime.';

  @override
  String get premiumCta => 'Start Premium';

  @override
  String get premiumMockSuccess => 'Premium activated in test mode';

  @override
  String get paywallClose => 'Maybe later';

  @override
  String get editTargetsTitle => 'Daily targets';

  @override
  String get manualKcal => 'Calories (kcal)';

  @override
  String get manualProtein => 'Protein (g)';

  @override
  String get manualFat => 'Fat (g)';

  @override
  String get manualCarbs => 'Carbohydrates (g)';

  @override
  String get manualWater => 'Water (ml)';

  @override
  String get clearOverrides => 'Reset to auto calculation';

  @override
  String get targetsSaved => 'Targets saved';

  @override
  String get targetsInfo =>
      'Manual overrides take priority over automatic calculations.';

  @override
  String get portalComingSoon => 'This portal is coming in a future update.';

  @override
  String get roleKitchenOrders => 'Orders';

  @override
  String get roleKitchenMenu => 'Menu';

  @override
  String get roleKitchenReports => 'Reports';

  @override
  String get roleDietitianClients => 'Clients';

  @override
  String get roleDietitianConsultations => 'Consultations';

  @override
  String get roleB2bEmployees => 'Employees';

  @override
  String get roleB2bOrders => 'Bulk orders';

  @override
  String get roleB2bHistory => 'History';

  @override
  String get roleAdminAnalytics => 'Analytics';

  @override
  String get roleAdminDishes => 'Dishes';

  @override
  String get roleAdminPartners => 'Partners';

  @override
  String get roleAdminSettings => 'Settings';

  @override
  String get roleProfile => 'Profile';

  @override
  String get orDividerLower => 'or';

  @override
  String resendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get otpSent => 'Code sent';

  @override
  String get loginWithPassword => 'Sign in with password';

  @override
  String get phoneExample => '+998 90-123-45-67';

  @override
  String get consentRequired => 'Please accept the Terms of Use';

  @override
  String get pilotInviteHint => 'An invite code is required during beta.';

  @override
  String get demoAccessTitle => 'Demo account';

  @override
  String get demoUse => 'Use demo account';

  @override
  String get inviteHow => 'No invite code?';

  @override
  String get waitlistSubtitle =>
      'We will notify you when Urgench access opens.';

  @override
  String get step1Title => 'Profile & Target Weight';

  @override
  String get step2Title => 'Goal';

  @override
  String get step3Title => 'Food Preferences';

  @override
  String get step4Title => 'Habits & budget';

  @override
  String get step5Title => 'Household';

  @override
  String get restrictionGluten => 'Gluten';

  @override
  String get restrictionLactose => 'Lactose';

  @override
  String get restrictionNuts => 'Nuts';

  @override
  String get restrictionEggs => 'Eggs';

  @override
  String get restrictionFish => 'Fish';

  @override
  String get restrictionVegetarian => 'Vegetarian';

  @override
  String get addDisliked => 'Add food';

  @override
  String get activitySedentaryDesc => 'Mostly sitting, minimal movement';

  @override
  String get activityLightDesc => 'Light daily movement, desk work';

  @override
  String get activityModerateDesc => 'Moderate daily activity';

  @override
  String get activityActiveDesc => 'Physically active daily routine';

  @override
  String get activityVeryActiveDesc => 'Very demanding daily activity';

  @override
  String weeklyPace(String kg) {
    return 'Approx. $kg kg/week';
  }

  @override
  String get invalidAge => 'Age must be 14 or older';

  @override
  String get invalidHeight => 'Height must be between 100 and 250 cm';

  @override
  String get invalidWeight => 'Weight must be between 30 and 300 kg';

  @override
  String get householdHint => 'Recipes and ingredients scale to this size.';

  @override
  String get calculatedTargets => 'Auto-calculated';

  @override
  String get favoriteAdded => 'Added to favorites';

  @override
  String get removeFavorite => 'Remove favorite';

  @override
  String get favoritesEmpty => 'No favorite dishes yet';

  @override
  String get searchNoResults => 'No results found';

  @override
  String get filtersTitle => 'Filters';

  @override
  String get verifiedOnly => 'Verified only';

  @override
  String get excludeAllergens => 'Exclude allergens';

  @override
  String get applyFilters => 'Apply';

  @override
  String get resetFilters => 'Reset';

  @override
  String get categoryDessert => 'Pastry / Dessert';

  @override
  String get categorySnack => 'Snack';

  @override
  String get portion => 'Portion';

  @override
  String get piece => 'pcs';

  @override
  String get bowl => 'bowl';

  @override
  String get slice => 'slice';

  @override
  String get priceApprox => 'Approx. price';

  @override
  String get localAvailable => 'Locally available';

  @override
  String get seasonality => 'Seasonality';

  @override
  String get chooseSlot => 'Which meal?';

  @override
  String get dishNotFound => 'Dish not found';

  @override
  String get searchIngredients => 'Search ingredients';

  @override
  String get ingredientWeight => 'Amount (g)';

  @override
  String get addIngredient => 'Add ingredient';

  @override
  String get recipeName => 'Recipe name';

  @override
  String get servings => 'Servings';

  @override
  String get nutritionPreview => 'Nutrition preview';

  @override
  String get perServing => 'Per serving';

  @override
  String get saveRecipe => 'Save recipe';

  @override
  String get recipeSaved => 'Recipe saved';

  @override
  String get myRecipesTitle => 'My recipes';

  @override
  String get noRecipes => 'No personal recipes yet';

  @override
  String get createRecipe => 'Create recipe';

  @override
  String get deleteRecipeConfirm => 'Delete this recipe?';

  @override
  String get recipeStepsHint => 'Write each step separately';

  @override
  String get addStep => 'Add step';

  @override
  String get remove => 'Remove';

  @override
  String get unitLabel => 'Unit';

  @override
  String get photoTakeNew => 'Retake photo';

  @override
  String get photoNoteHint => 'e.g., low oil, 2 servings';

  @override
  String get cameraPermission => 'Camera or gallery permission is required';

  @override
  String get imagePickFailed => 'Could not pick image';

  @override
  String get photoTrialHint => 'Premium includes unlimited photo analysis';

  @override
  String get confidenceLow => 'Low confidence — please verify dish';

  @override
  String get dishSearchForPhoto => 'Search dish';

  @override
  String get selected => 'Selected';

  @override
  String get notSelected => 'Not selected';

  @override
  String get planPreferencesTitle => 'Plan preferences';

  @override
  String get regenerate => 'Regenerate';

  @override
  String get regenerateConfirm => 'Regenerate this day\'s plan?';

  @override
  String get noAlternatives => 'No matching alternatives';

  @override
  String get orderSheetTitle => 'Choose from kitchen menu';

  @override
  String get orderExternal => 'Go to orders';

  @override
  String get groceryEmpty => 'No ingredients';

  @override
  String get mixThem => 'Mix them';

  @override
  String get mixThemTitle => 'AI meal ideas';

  @override
  String get mixThemLoading => 'Preparing meal ideas...';

  @override
  String mixThemPrompt(String ingredients) {
    return 'Suggest 3 healthy meal ideas that can be made with these ingredients: $ingredients. Strictly consider my health conditions, allergies, and disliked foods.';
  }

  @override
  String get mixThemConditionsLabel => 'Health conditions';

  @override
  String get groceryRemaining => 'Remaining';

  @override
  String get familySize => 'Family size';

  @override
  String get confirmTitle => 'Confirm';

  @override
  String get confirm => 'Confirm';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get lockedFeature => 'Available on Premium';

  @override
  String get cartItemAdded => 'Added to cart';

  @override
  String get cartItemRemoved => 'Removed from cart';

  @override
  String get checkoutTitle => 'Checkout';

  @override
  String get orderSuccessTitle => 'Order confirmed';

  @override
  String orderSuccessBody(String id) {
    return 'Order number: $id';
  }

  @override
  String get viewOrder => 'View order';

  @override
  String get backToMarket => 'Back to order';

  @override
  String get minProtein => 'Min protein (g)';

  @override
  String get kcalRange => 'Calories (per serving)';

  @override
  String get minPrice => 'Min price (UZS)';

  @override
  String get maxPrice => 'Max price (UZS)';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortFit => 'Best macro fit';

  @override
  String get sortPrice => 'Price';

  @override
  String get sortTime => 'Time';

  @override
  String get sortRating => 'Rating';

  @override
  String get fitToday => 'Fits remaining macros';

  @override
  String get budgetFit => 'Within budget';

  @override
  String get deliveryTime => 'Delivery time';

  @override
  String get minRating => 'Min rating';

  @override
  String get kitchensTitle => 'Partner kitchens';

  @override
  String get menuTitle => 'Menu';

  @override
  String get itemDetails => 'Item details';

  @override
  String get qtyLabel => 'Quantity';

  @override
  String get addressHint => 'Street, house, apartment';

  @override
  String get orderCommentHint => 'e.g., no onions';

  @override
  String get orderTimeline => 'Order timeline';

  @override
  String get orderCancelConfirm => 'Cancel this order?';

  @override
  String get orderCancelledSuccess => 'Order cancelled';

  @override
  String get orderSupportNote => 'Report an issue';

  @override
  String get supportNoteSent => 'Note sent';

  @override
  String get autoLogged => 'Automatically logged to diary';

  @override
  String get rateOrder => 'Rate order';

  @override
  String get portionAccuracy => 'Portion accuracy matched nutrition label';

  @override
  String get reviewComment => 'Comment (optional)';

  @override
  String get submitReview => 'Submit review';

  @override
  String get reviewThanks => 'Thank you for your review';

  @override
  String get orderItems => 'Items';

  @override
  String get orderAddress => 'Address';

  @override
  String get paymentLabel => 'Payment';

  @override
  String get orderNotFound => 'Order not found';

  @override
  String get activeOrders => 'Active';

  @override
  String get pastOrders => 'History';

  @override
  String get unavailable => 'Unavailable';

  @override
  String get outOfStock => 'Out of stock';

  @override
  String get ingredientsLabel => 'Ingredients';

  @override
  String get personalInfo => 'Body metrics';

  @override
  String get weightHistory => 'Weight history';

  @override
  String get addWeight => 'Log weight';

  @override
  String get weightKgLabel => 'Weight (kg)';

  @override
  String get weightNote => 'Note (optional)';

  @override
  String get weightSaved => 'Weight logged';

  @override
  String get progressToGoal => 'To goal';

  @override
  String get startWeight => 'Starting weight';

  @override
  String get targetWeight => 'Target weight';

  @override
  String get noWeights => 'No weight entries yet';

  @override
  String get manageSubscription => 'Manage subscription';

  @override
  String get cancelSubscription => 'Cancel subscription';

  @override
  String get cancelSubscriptionConfirm => 'Cancel Premium subscription?';

  @override
  String get subscriptionCancelled => 'Subscription cancelled';

  @override
  String renewsOn(String date) {
    return 'Next billing: $date';
  }

  @override
  String get premiumActive => 'Premium active';

  @override
  String get dietitianListTitle => 'Dietitians';

  @override
  String get dietitianBooking => 'Book consultation';

  @override
  String dietitianPrice(String price) {
    return 'Fee: $price';
  }

  @override
  String get consentLabelText =>
      'I consent to sharing my biometrics and diary with this dietitian';

  @override
  String get consentRequiredError => 'Please grant consent first';

  @override
  String get bookConsultation => 'Book';

  @override
  String get consultationBooked => 'Consultation booked';

  @override
  String get myConsultations => 'My consultations';

  @override
  String get noConsultations => 'No consultations';

  @override
  String get consentManagement => 'Consents';

  @override
  String get revokeConsent => 'Revoke';

  @override
  String get revokeConsentConfirm => 'Revoke consent?';

  @override
  String get consentRevoked => 'Consent revoked';

  @override
  String get activeConsents => 'Active consents';

  @override
  String get noConsents => 'No active consents';

  @override
  String get selectDate => 'Select date';

  @override
  String get selectTime => 'Select time';

  @override
  String get dietitianSpecialty => 'Specialty';

  @override
  String get logoutConfirm => 'Log out of your account?';

  @override
  String get languageEnglishSoon => 'English (Coming soon)';

  @override
  String get profileSaved => 'Profile updated';

  @override
  String get editProfileTitle => 'Edit profile';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get autoTargets => 'Auto targets';

  @override
  String get manualTargets => 'Manual targets';

  @override
  String get minKcalWarning =>
      'Keeping calories at least 1,200 kcal is recommended';

  @override
  String get invalidNumber => 'Enter a valid number';

  @override
  String get roleLabel => 'Role';

  @override
  String memberSince(String date) {
    return 'Member since $date';
  }

  @override
  String subscriptionUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get trialMockNote => 'Payment is simulated in test mode.';

  @override
  String get payMethod => 'Payment method';

  @override
  String get subscriptionSuccess => 'Premium activated';

  @override
  String get kitchenQueue => 'Queue';

  @override
  String get kitchenNew => 'New';

  @override
  String get kitchenPreparing => 'Preparing';

  @override
  String get kitchenReady => 'Ready';

  @override
  String get kitchenDelivering => 'Delivering';

  @override
  String get kitchenHistory => 'History';

  @override
  String get acceptOrder => 'Accept';

  @override
  String get rejectOrder => 'Reject';

  @override
  String get rejectReason => 'Rejection reason';

  @override
  String get rejectReasonRequired => 'Enter a reason';

  @override
  String get startPreparing => 'Start preparing';

  @override
  String get markReady => 'Mark ready';

  @override
  String get handToDelivery => 'Hand to courier';

  @override
  String get markDelivered => 'Mark delivered';

  @override
  String get packingLabel => 'Packing label';

  @override
  String get printShare => 'Share / Print';

  @override
  String get customerLabel => 'Customer';

  @override
  String get allergensWarning => 'Allergens';

  @override
  String get noOrders => 'No orders';

  @override
  String get menuItemsTitle => 'Menu items';

  @override
  String get newDish => 'New dish';

  @override
  String get editDish => 'Edit dish';

  @override
  String get dishName => 'Dish name';

  @override
  String get kcalLabel => 'Calories';

  @override
  String get ingredientsList => 'Ingredients (comma separated)';

  @override
  String get allergensList => 'Allergens (comma separated)';

  @override
  String get priceUzsLabel => 'Price (UZS)';

  @override
  String get dailyStock => 'Daily stock';

  @override
  String get activeToggle => 'Active';

  @override
  String get cloneFromDb => 'Clone from catalog';

  @override
  String get cloneDish => 'Select dish';

  @override
  String get mandatoryFieldsError => 'Fill in all required fields';

  @override
  String get dishSaved => 'Dish saved';

  @override
  String get archived => 'Archived';

  @override
  String get activeLabel => 'Active';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get dateRange => 'Date range';

  @override
  String get completedOrders => 'Completed orders';

  @override
  String get grossSales => 'Gross revenue';

  @override
  String get commission => 'Platform fee';

  @override
  String get netPayout => 'Net payout';

  @override
  String get orderBreakdown => 'Order breakdown';

  @override
  String get noReportData => 'No data in this range';

  @override
  String get clientsTitle => 'Clients';

  @override
  String get clientsEmpty => 'No consented clients yet';

  @override
  String get clientDetail => 'Client';

  @override
  String get adherence => 'Adherence';

  @override
  String get diaryTab => 'Diary';

  @override
  String get plansTab => 'Plans';

  @override
  String get sendPersonalPlan => 'Send custom plan';

  @override
  String get planTitleLabel => 'Plan title';

  @override
  String get planDaysLabel => 'Days / meals';

  @override
  String get sendPlan => 'Send plan';

  @override
  String get planSent => 'Plan sent to client';

  @override
  String get consultationsTitle => 'Consultations';

  @override
  String get upcoming => 'Upcoming';

  @override
  String get completed => 'Completed';

  @override
  String get completeConsultation => 'Complete';

  @override
  String get cancelConsultation => 'Cancel';

  @override
  String get consultationCompleted => 'Consultation completed';

  @override
  String get consultationCancelled => 'Consultation cancelled';

  @override
  String get pricing => 'Pricing & bio';

  @override
  String get employeesTitle => 'Employees';

  @override
  String seatsUsed(int used, int total) {
    return '$used/$total seats used';
  }

  @override
  String budgetPerMember(String budget) {
    return '$budget/mo per member';
  }

  @override
  String get addEmployee => 'Add employee';

  @override
  String get editEmployee => 'Edit employee';

  @override
  String get employeeName => 'Employee name';

  @override
  String get monthlyBudget => 'Monthly budget (UZS)';

  @override
  String get removeEmployee => 'Remove employee';

  @override
  String get removeEmployeeConfirm => 'Remove this employee?';

  @override
  String get employeeSaved => 'Employee saved';

  @override
  String get noEmployees => 'No employees yet';

  @override
  String get bulkOrderTitle => 'Bulk order';

  @override
  String get chooseKitchen => 'Choose kitchen';

  @override
  String get quantity => 'Quantity';

  @override
  String get deliveryDate => 'Delivery date';

  @override
  String get recurrence => 'Recurrence';

  @override
  String get recurOnce => 'Once';

  @override
  String get recurDaily => 'Daily';

  @override
  String get recurWeekly => 'Weekly';

  @override
  String get costPreview => 'Estimated cost';

  @override
  String get budgetWarning => 'Exceeds budget';

  @override
  String get placeBulkOrder => 'Place order';

  @override
  String get bulkOrderPlaced => 'Bulk order scheduled';

  @override
  String get schedulesTitle => 'Schedules';

  @override
  String get noSchedules => 'No schedules';

  @override
  String get downloadInvoice => 'Download CSV invoice';

  @override
  String get invoiceReady => 'Invoice ready';

  @override
  String get analyticsTitle => 'Analytics';

  @override
  String get registeredUsers => 'Registered users';

  @override
  String get mau => 'Monthly active users (MAU)';

  @override
  String get activePremium => 'Active Premium';

  @override
  String get mrr => 'MRR';

  @override
  String get mrrBreakdown => 'MRR breakdown';

  @override
  String get subscriptionsRevenue => 'Subscriptions';

  @override
  String get commissionRevenue => 'Commission';

  @override
  String get b2bRevenue => 'B2B';

  @override
  String get consultationsRevenue => 'Consultations';

  @override
  String get completedOrdersKpi => 'Completed orders';

  @override
  String get gmv => 'GMV';

  @override
  String get avgOrderValue => 'Average order value';

  @override
  String get retentionTitle => 'Retention cohorts';

  @override
  String get planAdherence => 'Plan adherence';

  @override
  String get photoCorrectionRate => 'AI photo correction rate';

  @override
  String get portionAccuracyRate => 'Portion accuracy';

  @override
  String get canonicalDishes => 'Canonical dishes';

  @override
  String get addDishAdmin => 'Add dish';

  @override
  String get searchDishesAdmin => 'Search dishes';

  @override
  String get addAliases => 'Synonyms (comma separated)';

  @override
  String get prepMinutes => 'Prep time (min)';

  @override
  String get categoryLabel => 'Category';

  @override
  String get kcalPer100Label => 'Kcal per 100 g';

  @override
  String get proteinPer100 => 'Protein per 100 g';

  @override
  String get fatPer100 => 'Fat per 100 g';

  @override
  String get carbsPer100 => 'Carbohydrates per 100 g';

  @override
  String get portionUnitLabel => 'Portion unit';

  @override
  String get portionGramsLabel => 'Portion weight (g)';

  @override
  String get verifiedToggle => 'Dietitian verified';

  @override
  String get tagsLabel => 'Tags';

  @override
  String get approve => 'Approve';

  @override
  String get archive => 'Archive';

  @override
  String get exportJson => 'Export JSON';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get importFile => 'Import';

  @override
  String get moderationQueue => 'Moderation queue';

  @override
  String get partnersTitle => 'Partners';

  @override
  String get suspend => 'Suspend';

  @override
  String get suspendConfirm => 'Suspend this partner?';

  @override
  String get statusActive => 'Active';

  @override
  String get statusPendingAdmin => 'Pending';

  @override
  String get statusSuspended => 'Suspended';

  @override
  String get commissionBps => 'Commission (bps)';

  @override
  String commissionPreview(String percent) {
    return 'Rate: $percent%';
  }

  @override
  String get suspiciousItems => 'Flagged menu items';

  @override
  String get deliveryZonesTitle => 'Delivery zones';

  @override
  String get addZone => 'Add zone';

  @override
  String get zoneName => 'Zone name';

  @override
  String get deliveryFeeLabel => 'Delivery fee (UZS)';

  @override
  String get adminSettingsTitle => 'Platform settings';

  @override
  String get premiumPriceLabel => 'Premium price (UZS)';

  @override
  String get pilotGateToggle => 'Closed beta mode';

  @override
  String get inviteCodesTitle => 'Invite codes';

  @override
  String get createInvite => 'Create invite code';

  @override
  String get inviteCode => 'Code';

  @override
  String get maxUses => 'Max uses';

  @override
  String get usedCount => 'Used';

  @override
  String get activeInvite => 'Active';

  @override
  String get saveSettings => 'Save settings';

  @override
  String get settingsSaved => 'Settings saved';

  @override
  String get overviewTitle => 'Overview';

  @override
  String get subscriptionsCount => 'Subscriptions';

  @override
  String get consultationsCount => 'Consultations';

  @override
  String get b2bAccounts => 'B2B accounts';

  @override
  String get noData => 'No data';

  @override
  String get confirmAction => 'Confirm this action?';

  @override
  String get deleteConfirm => 'Delete this item?';

  @override
  String get savedSuccess => 'Saved';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get invalidCode => 'Invalid code';

  @override
  String get contactRequired => 'Enter an email or phone number';

  @override
  String get forgotPasswordInfo => 'Password reset is coming soon.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get sending => 'Sending...';

  @override
  String get phoneOrEmail => 'Phone or email';

  @override
  String get verifying => 'Verifying...';

  @override
  String get yourDetails => 'Your details';

  @override
  String get notProvided => 'Not provided';

  @override
  String get historyDays7 => '7 days';

  @override
  String get historyDays14 => '14 days';

  @override
  String get historyDays30 => '30 days';

  @override
  String get historyChartKcal => 'Calories';

  @override
  String get historyChartWater => 'Water';

  @override
  String get historyChartWeight => 'Weight';

  @override
  String get averageKcal => 'Average';

  @override
  String get targetShort => 'Target';

  @override
  String get noWaterLogs => 'No water logs yet';

  @override
  String get editGrams => 'Edit amount';

  @override
  String get savedEntry => 'Entry updated';

  @override
  String get quickAddDishTab => 'Dishes';

  @override
  String get quickAddManualTab => 'Manual';

  @override
  String get chooseFromRecent => 'Choose from recent';

  @override
  String get noRecent => 'No recent entries';

  @override
  String get allergenFilterHint => 'e.g., Nuts, Dairy, Eggs';

  @override
  String get allergenTag => 'Allergen';

  @override
  String get fiber => 'Fiber';

  @override
  String get recipeIngredients => 'Ingredients';

  @override
  String get recipePreview => 'Nutrition summary';

  @override
  String get noIngredientsYet => 'No ingredients added yet';

  @override
  String get stepHint => 'Step description';

  @override
  String get optionalNote => 'Note (optional)';

  @override
  String get photoAnalyze => 'Analyze';

  @override
  String get photoRetry => 'Retry';

  @override
  String get photoManualFallback => 'Enter manually';

  @override
  String get photoSourceNote => 'Added via Photo AI';

  @override
  String get goToPlan => 'Go to plan';

  @override
  String get todayPlanEmpty => 'No planned meals for today';

  @override
  String get mealPlanAdd => 'Add to plan';

  @override
  String get planItemSwapped => 'Meal swapped';

  @override
  String get planSourceToggled => 'Source updated';

  @override
  String get planSourceLabel => 'Source';

  @override
  String get basketTitle => 'Cart';

  @override
  String get cartEmptyCta => 'Go to orders';

  @override
  String get addMoreItems => 'Add more items';

  @override
  String get orderConfirmedBody =>
      'Your order was received and sent to the kitchen.';

  @override
  String deliveryFeeFrom(String price) {
    return 'Delivery: $price';
  }

  @override
  String get loginDemoFill => 'Fill with demo account';

  @override
  String get todayButton => 'Today';

  @override
  String get noDiaryForDay => 'No entries for this day';

  @override
  String overKcal(String kcal) {
    return '$kcal over target';
  }

  @override
  String get seasonAllYear => 'Year-round';

  @override
  String get seasonSummer => 'Summer';

  @override
  String get seasonWinter => 'Winter';

  @override
  String get seasonSpring => 'Spring';

  @override
  String get localSeasonal => 'Seasonal ingredient';

  @override
  String get addFavorite => 'Add to favorites';

  @override
  String get planDayRegenerate => 'Regenerate day';

  @override
  String get kcalPer100g => 'Per 100 g';

  @override
  String get cartOtherKitchen =>
      'Your cart has items from another kitchen. Replace with this item?';

  @override
  String get emptyCartTitle => 'Cart is empty';

  @override
  String get emptyCartBody => 'Explore healthy meals from partner kitchens.';

  @override
  String get browseMenu => 'Browse menu';

  @override
  String get clearCart => 'Clear cart';

  @override
  String get orderDetails => 'Order details';

  @override
  String get orderNumber => 'Order number';

  @override
  String get orderDate => 'Date';

  @override
  String get orderTotal => 'Total paid';

  @override
  String get orderSupportTitle => 'Contact kitchen';

  @override
  String get orderSupportHint => 'Write your question or issue';

  @override
  String get sendNote => 'Send';

  @override
  String get zoneFee => 'Delivery fee';

  @override
  String get deliveryEta => 'Estimated delivery';

  @override
  String get reviewTitle => 'Rate order';

  @override
  String get ratingLabel => 'Rating';

  @override
  String get reviewDone => 'Review submitted';

  @override
  String get orderDeliveredTitle => 'Order delivered';

  @override
  String get orderActiveTitle => 'Order on the way';

  @override
  String get orderCancelledTitle => 'Order cancelled';

  @override
  String get orderRejectedTitle => 'Kitchen rejected the order';

  @override
  String orderLineQty(int qty) {
    return '$qty pcs';
  }

  @override
  String get orderMetaAddress => 'Address';

  @override
  String get orderMetaWindow => 'Delivery window';

  @override
  String get orderMetaPayment => 'Payment method';

  @override
  String get profileDishes => 'Dish database';

  @override
  String get profileMyRecipes => 'My recipes';

  @override
  String get profileOrders => 'My orders';

  @override
  String get profileWeight => 'Weight history';

  @override
  String get profileTargets => 'Daily targets';

  @override
  String get profileDietitians => 'Dietitians';

  @override
  String get appearanceScaleTitle => 'Appearance & size';

  @override
  String get appearanceScaleSubtitle => 'Adjust text and element sizes';

  @override
  String get fontScaleLabel => 'Text size';

  @override
  String get uiScaleLabel => 'Element size';

  @override
  String get followSystemFont => 'Follow system font size';

  @override
  String get followSystemFontCaption =>
      'The system setting is combined with the app scale and safely clamped.';

  @override
  String get scalePresetSmall => 'Small';

  @override
  String get scalePresetStandard => 'Standard';

  @override
  String get scalePresetLarge => 'Large';

  @override
  String get scalePresetXLarge => 'Extra large';

  @override
  String get scalePresetCompact => 'Compact';

  @override
  String get scalePresetWide => 'Wide';

  @override
  String get resetScaleSettings => 'Reset to defaults';

  @override
  String get scalePreviewTitle => 'Light chicken pilaf';

  @override
  String get scalePreviewMacros => 'Protein 28 g · Fat 11 g · Carbs 45 g';

  @override
  String get scalePreviewEaten => 'Eaten';

  @override
  String get profileSubscription => 'Subscription';

  @override
  String get subscriptionFreeDesc => '1-day plan and core nutrition diary.';

  @override
  String get subscriptionPremiumDesc => 'All Premium features active.';

  @override
  String get aboutAge => 'Age';

  @override
  String get aboutGender => 'Gender';

  @override
  String get aboutHeight => 'Height';

  @override
  String get aboutWeight => 'Weight';

  @override
  String get aboutGoal => 'Goal';

  @override
  String get aboutActivity => 'Activity';

  @override
  String get aboutHousehold => 'Household';

  @override
  String yearsShort(int n) {
    return '$n yrs';
  }

  @override
  String cmShort(int n) {
    return '$n cm';
  }

  @override
  String kgShort(String value) {
    return '$value kg';
  }

  @override
  String waterTargetLabel(String value) {
    return 'Target: $value';
  }

  @override
  String get weightLatest => 'Latest weight';

  @override
  String weightTrendDown(String value) {
    return 'Down $value kg';
  }

  @override
  String weightTrendUp(String value) {
    return 'Up $value kg';
  }

  @override
  String get weightTrendFlat => 'Steady';

  @override
  String get dateRangeHint => 'Date range';

  @override
  String get apply => 'Apply';

  @override
  String get invalidDate => 'Cannot select a past date';

  @override
  String get roleNameB2c => 'User';

  @override
  String get roleNameKitchen => 'Kitchen';

  @override
  String get roleNameDietitian => 'Dietitian';

  @override
  String get roleNameB2b => 'B2B organization';

  @override
  String get roleNameAdmin => 'Administrator';

  @override
  String get targetsSummary => 'Daily targets';

  @override
  String get accountInfo => 'Account details';

  @override
  String get navHome => 'Home';

  @override
  String get stepHealthTitle => 'Health conditions';

  @override
  String get healthStepTitle => 'Health conditions';

  @override
  String get rolePortalUnavailable =>
      'This role portal is not available in the mobile app yet.';

  @override
  String get healthStepSubtitle =>
      'Select conditions below to tailor your recommended diet table.';

  @override
  String get healthConditionsLabel => 'Select any conditions you have';

  @override
  String get healthConditionsHint => 'Select all that apply, or pick none.';

  @override
  String get healthNotesLabel => 'Additional notes';

  @override
  String get healthNotesHint => 'Optional: operations or other health notes';

  @override
  String get healthProfileTitle => 'Health profile';

  @override
  String get healthProfileEditTitle => 'Edit health details';

  @override
  String get healthConditionsEmpty => 'No chronic conditions reported';

  @override
  String get healthSaved => 'Health details saved';

  @override
  String get healthInfoLabel => 'Health & body profile';

  @override
  String get noChronicConditions => 'No chronic conditions';

  @override
  String get medicationsShort => 'Medications';

  @override
  String get notesShort => 'Notes';

  @override
  String get dietTableTitle => 'Diet tables';

  @override
  String get dietTableSectionTitle => 'Your recommended diet table';

  @override
  String get dietTableRecommended => 'Recommended';

  @override
  String get dietTableAll => 'All diet tables';

  @override
  String get dietTablePreviewTitle => '15 Pevzner Diet Tables';

  @override
  String get dietTablePreviewSubtitle =>
      'Tap a block to inspect allowed and avoided foods.';

  @override
  String get dietTableIndications => 'Who it is recommended for';

  @override
  String get dietTableAllowed => 'Allowed foods';

  @override
  String get dietTableAvoid => 'Foods to avoid / limit';

  @override
  String get dietTableSampleMenu => 'Sample daily menu';

  @override
  String dietTableNumber(int number) {
    return 'Diet Table #$number';
  }

  @override
  String get dietTableSubtitle => '15 clinical Pevzner therapeutic diet tables';

  @override
  String get dietTableDisclaimer =>
      'For general guidance only; confirm medical diets with your physician or dietitian.';

  @override
  String get dietTableBasedOn => 'Based on your profile';

  @override
  String get dietTableFitForYou => 'Best match for you';

  @override
  String dietTableCodeLabel(int number) {
    return '#$number';
  }

  @override
  String get dietTableOpen => 'Details';

  @override
  String get dietTableAssignedToYou => 'Assigned to you';

  @override
  String get dietTableAllBlocks => 'All table blocks';

  @override
  String get healthConditionDiabetes => 'Diabetes';

  @override
  String get healthConditionHypertension => 'Hypertension / Cardiovascular';

  @override
  String get healthConditionUlcer => 'Peptic / Duodenal Ulcer';

  @override
  String get healthConditionGastritis => 'Gastritis';

  @override
  String get healthConditionLiver => 'Liver or Gallbladder disease';

  @override
  String get healthConditionKidney => 'Chronic Kidney disease';

  @override
  String get healthConditionKidneyFailure => 'Kidney insufficiency';

  @override
  String get healthConditionKidneyStones => 'Kidney stones';

  @override
  String get healthConditionConstipation => 'Constipation';

  @override
  String get healthConditionDiarrhea => 'Diarrhea / Acute bowel issue';

  @override
  String get healthConditionRespiratory => 'Asthma / Lung condition';

  @override
  String get healthConditionNervous => 'Nervous system / Stress';

  @override
  String get healthConditionInfection => 'Acute infection / Fever';

  @override
  String get healthConditionObesity => 'Obesity / Overweight';

  @override
  String get healthConditionOther => 'Other condition';

  @override
  String get healthConditionOtherHint => 'Describe the condition';

  @override
  String get dietTable1Title => 'Peptic Ulcer & Acid Gastritis';

  @override
  String get dietTable1Desc =>
      'Gentle, low-irritation nutrition protecting the stomach lining.';

  @override
  String get dietTable1Indications =>
      'Stomach or duodenal ulcer, acute/acid gastritis.';

  @override
  String get dietTable1Allowed =>
      'Soft porridges, steamed chicken & fish, egg whites, mashed cooked vegetables, low-fat dairy, white toast.';

  @override
  String get dietTable1Avoid =>
      'Spicy, fried, smoked foods, strong tea, coffee, fizzy drinks, raw vegetables, citrus.';

  @override
  String get dietTable1SampleMenu =>
      'Breakfast: milk rice porridge. Lunch: steamed chicken & veg puree. Dinner: fish patties & mashed potato.';

  @override
  String get dietTable2Title => 'Gastritis (Low Acidity)';

  @override
  String get dietTable2Desc =>
      'Supports gentle digestion and mild gastric stimulation.';

  @override
  String get dietTable2Indications =>
      'Chronic low-acid gastritis, sluggish digestion.';

  @override
  String get dietTable2Allowed =>
      'Boiled lean meat & fish, vegetable soups, cottage cheese, kefir, eggs, mild cheese, fruit purees.';

  @override
  String get dietTable2Avoid =>
      'Very fatty or fried foods, smoked meats, hot spices, fresh rich pastries, alcohol.';

  @override
  String get dietTable2SampleMenu =>
      'Breakfast: cottage cheese & banana. Lunch: vegetable soup & boiled chicken. Dinner: steamed fish & buckwheat.';

  @override
  String get dietTable3Title => 'Constipation & Motility';

  @override
  String get dietTable3Desc =>
      'High-fiber plan supporting gut motility and hydration.';

  @override
  String get dietTable3Indications =>
      'Chronic constipation, slow bowel transit.';

  @override
  String get dietTable3Allowed =>
      'Whole-grain bread, buckwheat, oats, vegetables, fruits, apricots, prunes, kefir, vegetable oils.';

  @override
  String get dietTable3Avoid =>
      'White bread, sweets, excessive strong tea/coffee, fried & greasy foods.';

  @override
  String get dietTable3SampleMenu =>
      'Breakfast: oatmeal & apple. Lunch: buckwheat, veg salad & boiled meat. Dinner: kefir & greens.';

  @override
  String get dietTable4Title => 'Diarrhea / Acute Bowel Rest';

  @override
  String get dietTable4Desc =>
      'Short-term soothing, low-fiber plan calming intestinal irritation.';

  @override
  String get dietTable4Indications =>
      'Acute enterocolitis, diarrhea, upset stomach.';

  @override
  String get dietTable4Allowed =>
      'Water-cooked rice porridge, boiled chicken, eggs, toast, baked apple, low-fat yogurt.';

  @override
  String get dietTable4Avoid =>
      'Fatty, spicy, fried foods, whole milk, raw vegetables, fruit juices, smoked meats.';

  @override
  String get dietTable4SampleMenu =>
      'Breakfast: plain rice porridge. Lunch: boiled chicken & toast. Dinner: baked apple & low-fat yogurt.';

  @override
  String get dietTable5Title => 'Liver & Gallbladder Care';

  @override
  String get dietTable5Desc =>
      'Low-fat, gently cooked meals easing load on the liver and bile ducts.';

  @override
  String get dietTable5Indications =>
      'Chronic hepatitis, cholecystitis, gallbladder conditions.';

  @override
  String get dietTable5Allowed =>
      'Vegetable soups, lean meat & fish, cottage cheese, mild porridges, steamed/baked vegetables, fruits.';

  @override
  String get dietTable5Avoid =>
      'Fried, fatty, spicy dishes, organ meats, excess egg yolks, carbonated drinks.';

  @override
  String get dietTable5SampleMenu =>
      'Breakfast: buckwheat with milk. Lunch: vegetable soup & steamed chicken. Dinner: cottage cheese & baked apple.';

  @override
  String get dietTable6Title => 'Kidney Insufficiency';

  @override
  String get dietTable6Desc =>
      'Protein- and sodium-controlled diet reducing renal workload.';

  @override
  String get dietTable6Indications =>
      'Chronic renal insufficiency, severe nephritis.';

  @override
  String get dietTable6Allowed =>
      'Low-protein vegetables, fruits, rice, potato, measured vegetable oil, doctor-approved dairy.';

  @override
  String get dietTable6Avoid =>
      'Salt, smoked or canned foods, heavy meat/fish intake, excess dried fruit.';

  @override
  String get dietTable6SampleMenu =>
      'Breakfast: apple & low-salt porridge. Lunch: vegetable soup & rice. Dinner: baked potato & vegetables.';

  @override
  String get dietTable7Title => 'Chronic Kidney Support';

  @override
  String get dietTable7Desc =>
      'Salt-restricted, balanced plan supporting kidney function.';

  @override
  String get dietTable7Indications =>
      'Chronic nephritis, pyelonephritis without failure.';

  @override
  String get dietTable7Allowed =>
      'Lean meat & fish, cottage cheese, vegetables & fruits, rice, buckwheat, low-salt bread.';

  @override
  String get dietTable7Avoid =>
      'Salty, smoked, canned, spicy foods, heavy red meat, carbonated drinks.';

  @override
  String get dietTable7SampleMenu =>
      'Breakfast: cottage cheese & baked apple. Lunch: buckwheat & boiled chicken. Dinner: veg salad & fish.';

  @override
  String get dietTable8Title => 'Weight Loss & Obesity Care';

  @override
  String get dietTable8Desc =>
      'Calorie-controlled, protein-sufficient, fiber-rich nutrition.';

  @override
  String get dietTable8Indications =>
      'Overweight, obesity, safe fat-loss goals.';

  @override
  String get dietTable8Allowed =>
      'Lean meat & fish, eggs, non-starchy vegetables, berries, whole grains, low-fat dairy.';

  @override
  String get dietTable8Avoid =>
      'Sweets, sugary sodas, fried foods, fast food, white bread and rich pastries.';

  @override
  String get dietTable8SampleMenu =>
      'Breakfast: eggs & fresh veg salad. Lunch: steamed chicken & buckwheat. Dinner: fish & steamed veggies.';

  @override
  String get dietTable9Title => 'Diabetes & Blood Sugar Control';

  @override
  String get dietTable9Desc =>
      'Low-glycemic, slow-digesting carbohydrate plan stabilizing blood sugar.';

  @override
  String get dietTable9Indications =>
      'Type 2 diabetes, insulin resistance, prediabetes.';

  @override
  String get dietTable9Allowed =>
      'Vegetables, whole grains, lean meat & fish, eggs, measured nuts, low-sugar fruits.';

  @override
  String get dietTable9Avoid =>
      'Sugar, sweets, sweet drinks, white bread, pastries, fried foods, alcohol.';

  @override
  String get dietTable9SampleMenu =>
      'Breakfast: cottage cheese & berries. Lunch: steamed chicken, buckwheat & salad. Dinner: fish & veggies.';

  @override
  String get dietTable10Title => 'Cardiovascular & Blood Pressure';

  @override
  String get dietTable10Desc =>
      'Heart-healthy nutrition reducing sodium, saturated fat, and cholesterol.';

  @override
  String get dietTable10Indications =>
      'Hypertension, coronary heart disease, atherosclerosis.';

  @override
  String get dietTable10Allowed =>
      'Fruits & vegetables, lean fish, poultry, legumes, olive/vegetable oil, whole grains.';

  @override
  String get dietTable10Avoid =>
      'Table salt, smoked & fatty meats, butter, fried dishes, sweets, sodas.';

  @override
  String get dietTable10SampleMenu =>
      'Breakfast: oatmeal & apple. Lunch: steamed fish & salad. Dinner: lentil soup & a slice of whole bread.';

  @override
  String get dietTable11Title => 'Respiratory / Asthma Care';

  @override
  String get dietTable11Desc =>
      'Immune-supporting plan avoiding common histamine/allergy triggers.';

  @override
  String get dietTable11Indications =>
      'Bronchial asthma, chronic lung conditions, airway sensitivities.';

  @override
  String get dietTable11Allowed =>
      'Low-fat dairy, poultry, fish, vegetables, buckwheat, oats, baked fruits.';

  @override
  String get dietTable11Avoid =>
      'Honey, nuts, citrus triggers, hot spices, smoked & canned products, fizzy drinks.';

  @override
  String get dietTable11SampleMenu =>
      'Breakfast: oatmeal. Lunch: steamed chicken & buckwheat. Dinner: baked vegetables & fish.';

  @override
  String get dietTable12Title => 'Nervous System & Recovery';

  @override
  String get dietTable12Desc =>
      'Magnesium-rich, calming nutrition supporting focus and sleep.';

  @override
  String get dietTable12Indications =>
      'Chronic stress, nervous fatigue, sleep disturbances.';

  @override
  String get dietTable12Allowed =>
      'Buckwheat, oats, measured nuts, banana, greens, low-fat dairy, fish.';

  @override
  String get dietTable12Avoid =>
      'Strong tea & coffee, energy drinks, alcohol, spicy & fried dishes, sweets.';

  @override
  String get dietTable12SampleMenu =>
      'Breakfast: oats & banana. Lunch: buckwheat & steamed fish. Dinner: cottage cheese & baked vegetables.';

  @override
  String get dietTable13Title => 'Acute Infection & Recovery';

  @override
  String get dietTable13Desc =>
      'Hydrating, easily digestible meals supporting fever recovery.';

  @override
  String get dietTable13Indications =>
      'Acute infections, fever, post-illness recovery.';

  @override
  String get dietTable13Allowed =>
      'Soft porridges, light broths & veg soups, boiled chicken, compote, fruit puree, plenty of water.';

  @override
  String get dietTable13Avoid =>
      'Fatty, fried, smoked foods, hot spices, fizzy drinks, alcohol.';

  @override
  String get dietTable13SampleMenu =>
      'Breakfast: rice porridge. Lunch: chicken veg soup. Dinner: veg puree & fruit compote.';

  @override
  String get dietTable14Title => 'Kidney Stones & Urolithiasis';

  @override
  String get dietTable14Desc =>
      'Hydration-focused diet balancing urine pH and limiting stone formers.';

  @override
  String get dietTable14Indications =>
      'Kidney stones, urolithiasis, elevated uric acid.';

  @override
  String get dietTable14Allowed =>
      'Plentiful water (2–2.5 L), vegetables, fruits, rice, buckwheat, low-fat dairy.';

  @override
  String get dietTable14Avoid =>
      'High-oxalate foods (spinach, chocolate), salty & smoked foods, strong tea, organ meats.';

  @override
  String get dietTable14SampleMenu =>
      'Breakfast: oatmeal & apple. Lunch: veg soup & boiled chicken. Dinner: rice & steamed vegetables.';

  @override
  String get dietTable15Title => 'General Balanced Nutrition';

  @override
  String get dietTable15Desc =>
      'Balanced everyday diet for healthy adults with no special restrictions.';

  @override
  String get dietTable15Indications =>
      'General wellness, healthy lifestyle, maintenance.';

  @override
  String get dietTable15Allowed =>
      'Vegetables, fruits, whole grains, lean proteins, dairy, healthy plant oils.';

  @override
  String get dietTable15Avoid =>
      'Excessive sugar, sugary sodas, deep-fried foods, alcohol.';

  @override
  String get dietTable15SampleMenu =>
      'Breakfast: cottage cheese & fruit. Lunch: chicken, buckwheat & salad. Dinner: fish & steamed vegetables.';

  @override
  String get restrictionDairy => 'Dairy';

  @override
  String get targetWeightRulerLabel => 'Target weight (kg)';

  @override
  String get bmiStatusUnderweight => 'Underweight';

  @override
  String get bmiStatusNormal => 'Normal weight';

  @override
  String get bmiStatusOverweight => 'Overweight';

  @override
  String get bmiStatusObese => 'Obesity range';

  @override
  String suggestedPlanForYou(String goal) {
    return 'Suggested plan from your BMI: $goal';
  }

  @override
  String get noHealthConditionsLabel => 'No health issues';

  @override
  String get aiConclusionTitle => 'AI conclusion & diet';

  @override
  String get aiAnalyzingLabel =>
      'AI is analyzing your weight, conditions, and preferences...';

  @override
  String get aiMemoryTitle => 'AI Memory';

  @override
  String get aiMemorySubtitle => 'Facts and preferences the AI remembers';

  @override
  String get aiMemoryIntro =>
      'The AI assistant stores preferences, allergies, habits, and health facts you mention during chat on this device and considers them in future answers.';

  @override
  String get aiMemoryProfileSummaryTitle => 'Profile data';

  @override
  String aiMemorySavedTitle(int count) {
    return 'Saved notes ($count)';
  }

  @override
  String get aiMemoryEmptyTitle => 'No personal notes yet';

  @override
  String get aiMemoryEmptyMessage =>
      'Add habits, preferences, or reminders. Important details mentioned in chat are saved automatically.';

  @override
  String get aiMemoryAdd => 'Add note';

  @override
  String get aiMemoryEditTitle => 'Edit memory';

  @override
  String get aiMemoryDeleteTitle => 'Delete memory';

  @override
  String get aiMemoryHint =>
      'Example: I do not eat sweets or bread after 20:00';

  @override
  String get aiMemoryCategory => 'Category';

  @override
  String get aiMemorySavedToast => 'Memory saved';

  @override
  String get aiMemoryUpdatedToast => 'Memory updated';

  @override
  String get aiMemoryDeletedToast => 'Memory deleted';

  @override
  String aiMemoryUpdatedOn(String date) {
    return 'Updated: $date';
  }

  @override
  String get aiMemoryCategoryDislike => 'Dislike';

  @override
  String get aiMemoryCategoryLike => 'Like';

  @override
  String get aiMemoryCategoryAllergy => 'Allergy';

  @override
  String get aiMemoryCategoryDietHabit => 'Diet habit';

  @override
  String get aiMemoryCategoryHealthFact => 'Health fact';

  @override
  String get aiMemoryCategoryGeneral => 'General';

  @override
  String get chatErrorOffline =>
      'No internet connection. Check your connection and try again.';

  @override
  String get chatErrorTimeout =>
      'The request took too long. Try again on a slow connection.';

  @override
  String get chatErrorRateLimit =>
      'Too many requests. Please try again shortly.';

  @override
  String get chatErrorServer =>
      'The server returned an error. Please try again later.';

  @override
  String get chatErrorEmptyResponse =>
      'AI returned an empty or blocked response. Please try again.';

  @override
  String get chatErrorParse =>
      'Could not read the AI response. Please try again.';

  @override
  String get themeLabel => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Black';

  @override
  String get themeSystem => 'System';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageRussian => 'Русский';

  @override
  String get chatClearHistory => 'Clear chat';

  @override
  String get welcomeNewYearBadge => '2027';

  @override
  String get welcomeHeroTitle => 'Eat well with national cuisine';

  @override
  String get welcomeHeroSubtitle =>
      'Uzbek dishes, clinical diet tables, and personal AI support tailored to your daily routine.';

  @override
  String get welcomeTrustPevzner => '15 Pevzner tables';

  @override
  String get welcomeTrustDishes => '48+ national dishes';

  @override
  String get welcomeTrustAi => 'AI diet guidance';

  @override
  String get welcomePrimaryCta => 'Get started';

  @override
  String get welcomeDemoQuickLabel => 'Demo accounts';

  @override
  String get welcomePlanPreviewTitle => 'Personal daily plan';

  @override
  String get welcomeKicker => 'New year — new habit';

  @override
  String get welcomeEditorialTitle => 'Eat well with national cuisine';

  @override
  String get welcomeEditorialBody =>
      'Uzbek dishes, clinical diet tables, and personal AI support tailored to your daily routine.';

  @override
  String get welcomeStartCta => 'Get started';

  @override
  String get welcomeSignInCta => 'Sign in';

  @override
  String get welcomeQuickDemoTrigger => 'Quick demo access';

  @override
  String get welcomeDemoSheetTitle => 'Demo accounts';

  @override
  String get chatNewThread => 'New chat';

  @override
  String get chatConversations => 'Conversations';

  @override
  String get chatNoConversations => 'No saved conversations yet';

  @override
  String get chatMedicineRefusal =>
      'Nutri AI does not recommend or prescribe medicines — please consult a licensed physician for medication advice.';

  @override
  String get chatSafetyPrecaution =>
      'Precaution: monitor personal tolerance and allergies; consult your doctor or dietitian for medical conditions.';

  @override
  String get unitKcal => 'kcal';

  @override
  String get unitGram => 'g';

  @override
  String get unitMilliliter => 'ml';

  @override
  String get unitKilogram => 'kg';

  @override
  String get unitLiter => 'l';

  @override
  String get ingredientCatMeatFish => 'Meat & fish';

  @override
  String get ingredientCatEggsDairy => 'Eggs & dairy';

  @override
  String get ingredientCatGrains => 'Grains & starch';

  @override
  String get ingredientCatLegumes => 'Legumes';

  @override
  String get ingredientCatVegetables => 'Vegetables';

  @override
  String get ingredientCatGreens => 'Greens & spices';

  @override
  String get ingredientCatFruits => 'Fruits';

  @override
  String get ingredientCatOilsFats => 'Oils & fats';

  @override
  String get ingredientCatNuts => 'Nuts';

  @override
  String get ingredientCatBeverages => 'Beverages';

  @override
  String get ingredientCatSpicesSweets => 'Sweets & spices';

  @override
  String get ingredientCatOther => 'Other';

  @override
  String get ingredientsSearchHint => 'Search ingredient (uz, ru, en)';

  @override
  String get ingredientsSearchEmptyTitle => 'No ingredient found';

  @override
  String get ingredientsSearchEmptyBody =>
      'Try another name or clear the search.';

  @override
  String get ingredientsResetSearch => 'Clear search';

  @override
  String get ingredientsClearSelection => 'Clear';

  @override
  String ingredientsSelectedCount(String count) {
    return 'Selected: $count';
  }

  @override
  String get ingredientsUnmatchedTitle => 'Not in catalog';

  @override
  String get ingredientsUnmatchedHint =>
      'These names are not in the catalog; choose them manually.';

  @override
  String ingredientsMixCta(String count) {
    return 'Mix them ($count)';
  }

  @override
  String get ingredientsMixEmptySelection =>
      'Select at least one ingredient first.';

  @override
  String get aiActionConfirm => 'Add to Diary';

  @override
  String get aiActionEdit => 'Edit';

  @override
  String get aiActionDismiss => 'Dismiss';

  @override
  String get aiActionLogged => 'Added to Diary';

  @override
  String get aiActionUndo => 'Undo';

  @override
  String get aiActionWaterLogged => 'Logged';

  @override
  String get aiActionEditTitle => 'Edit entry';

  @override
  String get aiActionMealSlot => 'Meal slot';

  @override
  String get aiActionAmountGrams => 'Amount (g)';

  @override
  String get aiActionAmountMl => 'Water (ml)';

  @override
  String get aiActionSave => 'Save';

  @override
  String get aiActionReady => 'Confirm adding to your diary?';

  @override
  String get aiActionLogFailed => 'Could not add to Diary. Please try again.';

  @override
  String get aiActionUndone => 'Entry removed';

  @override
  String get aiActionDismissed => 'Dismissed';

  @override
  String get aiActionLogging => 'Saving...';

  @override
  String get aiActionWaterTitle => 'Log water';

  @override
  String get aiActionMealTitle => 'Add meal to Diary';

  @override
  String get aiActionNoItems => 'Not enough data to log this.';

  @override
  String get aiIngredientBridgeTitle => 'Ingredients';

  @override
  String aiIngredientBridgeUnmatched(String terms) {
    return 'Not in catalog: $terms';
  }

  @override
  String aiIngredientBridgeOpen(String count) {
    return 'Open in Ingredients ($count)';
  }

  @override
  String get aiIngredientBridgeNoMatch => 'No matching ingredients found.';

  @override
  String get ingredientsPlanPreselected => 'Plan ingredients preselected';
}
