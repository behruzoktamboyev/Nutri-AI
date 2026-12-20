import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_uz.dart';

// ignore_for_file: type=lint

abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
    Locale('uz'),
  ];

  String get appName;

  String get tagline;

  String get retry;

  String get cancel;

  String get save;

  String get continueLabel;

  String get back;

  String get close;

  String get add;

  String get edit;

  String get delete;

  String get search;

  String get loading;

  String get saving;

  String get errorGeneric;

  String get networkError;

  String get notFound;

  String get emptyTitle;

  String get logout;

  String get login;

  String get register;

  String get premium;

  String get free;

  String get verified;

  String get viewAll;

  String get optional;

  String get requiredField;

  String get invalidEmail;

  String get invalidPhone;

  String get passwordMin;

  String get invalidCredentials;

  String get sessionExpired;

  String get forbiddenRole;

  String get inviteRequired;

  String get loginTitle;

  String get loginSubtitle;

  String get identifierLabel;

  String get passwordLabel;

  String get forgotPassword;

  String get loginButton;

  String get orDivider;

  String get otpButton;

  String get noAccount;

  String get registerLink;

  String get registerTitle;

  String get fullNameLabel;

  String get emailLabel;

  String get phoneLabel;

  String get inviteCodeLabel;

  String get consentLabel;

  String get alreadyHave;

  String get loginLink;

  String get otpTitle;

  String otpSubtitle(String identifier);

  String get otpLabel;

  String otpDevHint(String code);

  String get sendCode;

  String get verify;

  String get resend;

  String get pilotTitle;

  String get pilotBody;

  String get waitlistButton;

  String get waitlistTitle;

  String get waitlistSuccess;

  String get cityLabel;

  String get onboardingTitle;

  String get onboardingSubtitle;

  String stepProgress(int current, int total);

  String get ageLabel;

  String get genderLabel;

  String get genderMale;

  String get genderFemale;

  String get heightLabel;

  String get currentWeightLabel;

  String get targetWeightLabel;

  String get activityLabel;

  String get activitySedentary;

  String get activityLight;

  String get activityModerate;

  String get activityActive;

  String get activityVeryActive;

  String get goalLabel;

  String get goalLose;

  String get goalMaintain;

  String get goalGain;

  String get mealsPerDayLabel;

  String get restrictionsLabel;

  String get allergiesLabel;

  String get dislikedLabel;

  String get habitsTitle;

  String get homeCookingLabel;

  String get habitMostlyHome;

  String get habitBalanced;

  String get habitMostlyOrder;

  String get budgetLabel;

  String get budgetEconomy;

  String get budgetStandard;

  String get budgetFlexible;

  String get householdLabel;

  String get resultTitle;

  String get bmrLabel;

  String get tdeeLabel;

  String get dailyKcal;

  String get dailyWater;

  String get resultNote;

  String get editManually;

  String get startPlan;

  String greeting(String name);

  String todayLabel(String date);

  String get remainingKcal;

  String ofKcal(String consumed, String target);

  String get protein;

  String get fat;

  String get carbs;

  String get addMeal;

  String get homeKcalLeft;

  String get homeViewStatistics;

  String get homeEaten;

  String get homeAiCardTitle;

  String get homeAiCardSubtitle;

  String get chatTitle;

  String get chatSubtitle;

  String get chatInputHint;

  String get chatSend;

  String get chatGreeting;

  String get chatError;

  String get chatThinking;

  String get chatSuggestion1;

  String get chatSuggestion2;

  String get chatSuggestion3;

  String kundalikTableBadge(int number, String title);

  String get kundalikWhy;

  String get kundalikCanEat;

  String get kundalikLimit;

  String get kundalikAvoid;

  String get kundalikFoodChecker;

  String get kundalikFoodCheckerHint;

  String get kundalikCheck;

  String get kundalikReviewPending;

  String get kundalikReviewNeeded;

  String get kundalikIncomplete;

  String get kundalikEmptySlot;

  String get kundalikSuggestedTitle;

  String get kundalikSuggestedHint;

  String get bozor;

  String get deliveryPageTitle;

  String get water;

  String get weight;

  String get streak;

  String get waterAdd;

  String get weightAdd;

  String streakDays(int days);

  String get streakStart;

  String get streakContinue;

  String get todaysPlan;

  String get ateAsPlanned;

  String get noPlanTitle;

  String get recentMeals;

  String get relog;

  String get dailyScore;

  String get dailyScoreInfo;

  String get diaryTitle;

  String remainingShort(String kcal);

  String get breakfast;

  String get lunch;

  String get dinner;

  String get snack;

  String get addToSlot;

  String get quickAdd;

  String get photoAi;

  String get quickAddTitle;

  String get searchDishHint;

  String get favorites;

  String get recent;

  String get weightGrams;

  String rawWeightG(String grams);

  String get presetHalf;

  String get presetOne;

  String get presetOneHalf;

  String get customEntry;

  String get entryName;

  String get entryKcal;

  String get entryProtein;

  String get entryFat;

  String get entryCarbs;

  String get portionWeight;

  String get addToDiary;

  String get entrySaved;

  String get entryDeleted;

  String get undo;

  String get editEntry;

  String get deleteEntry;

  String get noEntries;

  String get orderBadge;

  String get planBadge;

  String get photoBadge;

  String get manualBadge;

  String get historyTitle;

  String get historyEmpty;

  String get dishesTitle;

  String get searchDishesHint;

  String get categoryAll;

  String get categoryMain;

  String get categorySoup;

  String get categorySalad;

  String get categoryBreakfast;

  String get categoryDrink;

  String kcalPerPortion(String kcal);

  String get portionDetails;

  String get ingredientsTitle;

  String get stepsTitle;

  String get allergensTitle;

  String get noAllergens;

  String get nutritionPer100g;

  String get nutritionPerPortion;

  String get variantsTitle;

  String get homeVariant;

  String get restaurantVariant;

  String get noDishes;

  String get photoTitle;

  String get photoCaptureTitle;

  String get photoCaptureBody;

  String get takePhoto;

  String get chooseGallery;

  String get analyzing;

  String get noteLabel;

  String get analysisFailed;

  String get manualEntry;

  String identified(String name);

  String confidence(int percent);

  String get chooseDish;

  String get additions;

  String get mealSlotLabel;

  String get estimateNotice;

  String get saveEntry;

  String get photoSaved;

  String get imageRequired;

  String get lowConfidenceTitle;

  String get candidateSelect;

  String get planTitle;

  String get weekPlan;

  String get oneDay;

  String planRange(String start, String end, String kcal);

  String dayLabel(int n);

  String get swap;

  String get swapTitle;

  String get swapRandom;

  String get homeLabel;

  String get orderLabel;

  String get orderButton;

  String get shoppingList;

  String get planGeneratorTitle;

  String get planGeneratorBody;

  String get generatePlan;

  String get generatingPlan;

  String get planLocked;

  String dayTotal(String actual, String target);

  String get withinTolerance;

  String get groceriesTitle;

  String groceriesProgress(int checked, int total);

  String familyMultiplier(int n);

  String get planUpdated;

  String get noPlan;

  String get planPremiumCta;

  String get marketTitle;

  String get marketSearchHint;

  String get filters;

  String get allKitchens;

  String get addToCart;

  String get cartTitle;

  String get emptyCart;

  String get subtotal;

  String get deliveryFee;

  String get total;

  String get checkout;

  String get addressLabel;

  String get deliveryZone;

  String get deliveryWindow;

  String get windowAsap;

  String get windowLunch;

  String get windowDinner;

  String get commentLabel;

  String get paymentMethod;

  String get payClick;

  String get payPayme;

  String get payUzcard;

  String get payHumo;

  String get payCash;

  String get confirmOrder;

  String get orderPlaced;

  String remainingStock(int count);

  String get ordersTitle;

  String get orderActive;

  String get orderDelivered;

  String get orderCancelled;

  String get orderEmpty;

  String get statusPending;

  String get statusConfirmed;

  String get statusPreparing;

  String get statusReady;

  String get statusOutForDelivery;

  String get statusDelivered;

  String get statusCancelled;

  String get statusRejected;

  String get profileTitle;

  String get profileEdit;

  String get subscriptionLabel;

  String get subscriptionPremium;

  String get subscriptionFree;

  String get upgradePremium;

  String get dishesLabel;

  String get dietitiansLabel;

  String get historyLabel;

  String get ordersLabel;

  String get languageLabel;

  String get languageUz;

  String get premiumPrice;

  String get premiumBenefits;

  String get premiumBillingNote;

  String get premiumCta;

  String get premiumMockSuccess;

  String get paywallClose;

  String get editTargetsTitle;

  String get manualKcal;

  String get manualProtein;

  String get manualFat;

  String get manualCarbs;

  String get manualWater;

  String get clearOverrides;

  String get targetsSaved;

  String get targetsInfo;

  String get portalComingSoon;

  String get roleKitchenOrders;

  String get roleKitchenMenu;

  String get roleKitchenReports;

  String get roleDietitianClients;

  String get roleDietitianConsultations;

  String get roleB2bEmployees;

  String get roleB2bOrders;

  String get roleB2bHistory;

  String get roleAdminAnalytics;

  String get roleAdminDishes;

  String get roleAdminPartners;

  String get roleAdminSettings;

  String get roleProfile;

  String get orDividerLower;

  String resendIn(int seconds);

  String get otpSent;

  String get loginWithPassword;

  String get phoneExample;

  String get consentRequired;

  String get pilotInviteHint;

  String get demoAccessTitle;

  String get demoUse;

  String get inviteHow;

  String get waitlistSubtitle;

  String get step1Title;

  String get step2Title;

  String get step3Title;

  String get step4Title;

  String get step5Title;

  String get restrictionGluten;

  String get restrictionLactose;

  String get restrictionNuts;

  String get restrictionEggs;

  String get restrictionFish;

  String get restrictionVegetarian;

  String get addDisliked;

  String get activitySedentaryDesc;

  String get activityLightDesc;

  String get activityModerateDesc;

  String get activityActiveDesc;

  String get activityVeryActiveDesc;

  String weeklyPace(String kg);

  String get invalidAge;

  String get invalidHeight;

  String get invalidWeight;

  String get householdHint;

  String get calculatedTargets;

  String get favoriteAdded;

  String get removeFavorite;

  String get favoritesEmpty;

  String get searchNoResults;

  String get filtersTitle;

  String get verifiedOnly;

  String get excludeAllergens;

  String get applyFilters;

  String get resetFilters;

  String get categoryDessert;

  String get categorySnack;

  String get portion;

  String get piece;

  String get bowl;

  String get slice;

  String get priceApprox;

  String get localAvailable;

  String get seasonality;

  String get chooseSlot;

  String get dishNotFound;

  String get searchIngredients;

  String get ingredientWeight;

  String get addIngredient;

  String get recipeName;

  String get servings;

  String get nutritionPreview;

  String get perServing;

  String get saveRecipe;

  String get recipeSaved;

  String get myRecipesTitle;

  String get noRecipes;

  String get createRecipe;

  String get deleteRecipeConfirm;

  String get recipeStepsHint;

  String get addStep;

  String get remove;

  String get unitLabel;

  String get photoTakeNew;

  String get photoNoteHint;

  String get cameraPermission;

  String get imagePickFailed;

  String get photoTrialHint;

  String get confidenceLow;

  String get dishSearchForPhoto;

  String get selected;

  String get notSelected;

  String get planPreferencesTitle;

  String get regenerate;

  String get regenerateConfirm;

  String get noAlternatives;

  String get orderSheetTitle;

  String get orderExternal;

  String get groceryEmpty;

  String get groceryRemaining;

  String get familySize;

  String get confirmTitle;

  String get confirm;

  String get yes;

  String get no;

  String get lockedFeature;

  String get cartItemAdded;

  String get cartItemRemoved;

  String get checkoutTitle;

  String get orderSuccessTitle;

  String orderSuccessBody(String id);

  String get viewOrder;

  String get backToMarket;

  String get minProtein;

  String get kcalRange;

  String get minPrice;

  String get maxPrice;

  String get sortBy;

  String get sortFit;

  String get sortPrice;

  String get sortTime;

  String get sortRating;

  String get fitToday;

  String get budgetFit;

  String get deliveryTime;

  String get minRating;

  String get kitchensTitle;

  String get menuTitle;

  String get itemDetails;

  String get qtyLabel;

  String get addressHint;

  String get orderCommentHint;

  String get orderTimeline;

  String get orderCancelConfirm;

  String get orderCancelledSuccess;

  String get orderSupportNote;

  String get supportNoteSent;

  String get autoLogged;

  String get rateOrder;

  String get portionAccuracy;

  String get reviewComment;

  String get submitReview;

  String get reviewThanks;

  String get orderItems;

  String get orderAddress;

  String get paymentLabel;

  String get orderNotFound;

  String get activeOrders;

  String get pastOrders;

  String get unavailable;

  String get outOfStock;

  String get ingredientsLabel;

  String get personalInfo;

  String get weightHistory;

  String get addWeight;

  String get weightKgLabel;

  String get weightNote;

  String get weightSaved;

  String get progressToGoal;

  String get startWeight;

  String get targetWeight;

  String get noWeights;

  String get manageSubscription;

  String get cancelSubscription;

  String get cancelSubscriptionConfirm;

  String get subscriptionCancelled;

  String renewsOn(String date);

  String get premiumActive;

  String get dietitianListTitle;

  String get dietitianBooking;

  String dietitianPrice(String price);

  String get consentLabelText;

  String get consentRequiredError;

  String get bookConsultation;

  String get consultationBooked;

  String get myConsultations;

  String get noConsultations;

  String get consentManagement;

  String get revokeConsent;

  String get revokeConsentConfirm;

  String get consentRevoked;

  String get activeConsents;

  String get noConsents;

  String get selectDate;

  String get selectTime;

  String get dietitianSpecialty;

  String get logoutConfirm;

  String get languageEnglishSoon;

  String get profileSaved;

  String get editProfileTitle;

  String get settingsTitle;

  String get autoTargets;

  String get manualTargets;

  String get minKcalWarning;

  String get invalidNumber;

  String get roleLabel;

  String memberSince(String date);

  String subscriptionUntil(String date);

  String get trialMockNote;

  String get payMethod;

  String get subscriptionSuccess;

  String get kitchenQueue;

  String get kitchenNew;

  String get kitchenPreparing;

  String get kitchenReady;

  String get kitchenDelivering;

  String get kitchenHistory;

  String get acceptOrder;

  String get rejectOrder;

  String get rejectReason;

  String get rejectReasonRequired;

  String get startPreparing;

  String get markReady;

  String get handToDelivery;

  String get markDelivered;

  String get packingLabel;

  String get printShare;

  String get customerLabel;

  String get allergensWarning;

  String get noOrders;

  String get menuItemsTitle;

  String get newDish;

  String get editDish;

  String get dishName;

  String get kcalLabel;

  String get ingredientsList;

  String get allergensList;

  String get priceUzsLabel;

  String get dailyStock;

  String get activeToggle;

  String get cloneFromDb;

  String get cloneDish;

  String get mandatoryFieldsError;

  String get dishSaved;

  String get archived;

  String get activeLabel;

  String get reportsTitle;

  String get dateRange;

  String get completedOrders;

  String get grossSales;

  String get commission;

  String get netPayout;

  String get orderBreakdown;

  String get noReportData;

  String get clientsTitle;

  String get clientsEmpty;

  String get clientDetail;

  String get adherence;

  String get diaryTab;

  String get plansTab;

  String get sendPersonalPlan;

  String get planTitleLabel;

  String get planDaysLabel;

  String get sendPlan;

  String get planSent;

  String get consultationsTitle;

  String get upcoming;

  String get completed;

  String get completeConsultation;

  String get cancelConsultation;

  String get consultationCompleted;

  String get consultationCancelled;

  String get pricing;

  String get employeesTitle;

  String seatsUsed(int used, int total);

  String budgetPerMember(String budget);

  String get addEmployee;

  String get editEmployee;

  String get employeeName;

  String get monthlyBudget;

  String get removeEmployee;

  String get removeEmployeeConfirm;

  String get employeeSaved;

  String get noEmployees;

  String get bulkOrderTitle;

  String get chooseKitchen;

  String get quantity;

  String get deliveryDate;

  String get recurrence;

  String get recurOnce;

  String get recurDaily;

  String get recurWeekly;

  String get costPreview;

  String get budgetWarning;

  String get placeBulkOrder;

  String get bulkOrderPlaced;

  String get schedulesTitle;

  String get noSchedules;

  String get downloadInvoice;

  String get invoiceReady;

  String get analyticsTitle;

  String get registeredUsers;

  String get mau;

  String get activePremium;

  String get mrr;

  String get mrrBreakdown;

  String get subscriptionsRevenue;

  String get commissionRevenue;

  String get b2bRevenue;

  String get consultationsRevenue;

  String get completedOrdersKpi;

  String get gmv;

  String get avgOrderValue;

  String get retentionTitle;

  String get planAdherence;

  String get photoCorrectionRate;

  String get portionAccuracyRate;

  String get canonicalDishes;

  String get addDishAdmin;

  String get searchDishesAdmin;

  String get addAliases;

  String get prepMinutes;

  String get categoryLabel;

  String get kcalPer100Label;

  String get proteinPer100;

  String get fatPer100;

  String get carbsPer100;

  String get portionUnitLabel;

  String get portionGramsLabel;

  String get verifiedToggle;

  String get tagsLabel;

  String get approve;

  String get archive;

  String get exportJson;

  String get exportCsv;

  String get importFile;

  String get moderationQueue;

  String get partnersTitle;

  String get suspend;

  String get suspendConfirm;

  String get statusActive;

  String get statusPendingAdmin;

  String get statusSuspended;

  String get commissionBps;

  String commissionPreview(String percent);

  String get suspiciousItems;

  String get deliveryZonesTitle;

  String get addZone;

  String get zoneName;

  String get deliveryFeeLabel;

  String get adminSettingsTitle;

  String get premiumPriceLabel;

  String get pilotGateToggle;

  String get inviteCodesTitle;

  String get createInvite;

  String get inviteCode;

  String get maxUses;

  String get usedCount;

  String get activeInvite;

  String get saveSettings;

  String get settingsSaved;

  String get overviewTitle;

  String get subscriptionsCount;

  String get consultationsCount;

  String get b2bAccounts;

  String get noData;

  String get confirmAction;

  String get deleteConfirm;

  String get savedSuccess;

  String get comingSoon;

  String get invalidCode;

  String get contactRequired;

  String get forgotPasswordInfo;

  String get showPassword;

  String get hidePassword;

  String get sending;

  String get phoneOrEmail;

  String get verifying;

  String get yourDetails;

  String get notProvided;

  String get historyDays7;

  String get historyDays14;

  String get historyDays30;

  String get historyChartKcal;

  String get historyChartWater;

  String get historyChartWeight;

  String get averageKcal;

  String get targetShort;

  String get noWaterLogs;

  String get editGrams;

  String get savedEntry;

  String get quickAddDishTab;

  String get quickAddManualTab;

  String get chooseFromRecent;

  String get noRecent;

  String get allergenFilterHint;

  String get allergenTag;

  String get fiber;

  String get recipeIngredients;

  String get recipePreview;

  String get noIngredientsYet;

  String get stepHint;

  String get optionalNote;

  String get photoAnalyze;

  String get photoRetry;

  String get photoManualFallback;

  String get photoSourceNote;

  String get goToPlan;

  String get todayPlanEmpty;

  String get mealPlanAdd;

  String get planItemSwapped;

  String get planSourceToggled;

  String get planSourceLabel;

  String get basketTitle;

  String get cartEmptyCta;

  String get addMoreItems;

  String get orderConfirmedBody;

  String deliveryFeeFrom(String price);

  String get loginDemoFill;

  String get todayButton;

  String get noDiaryForDay;

  String overKcal(String kcal);

  String get seasonAllYear;

  String get seasonSummer;

  String get seasonWinter;

  String get seasonSpring;

  String get localSeasonal;

  String get addFavorite;

  String get planDayRegenerate;

  String get kcalPer100g;

  String get cartOtherKitchen;

  String get emptyCartTitle;

  String get emptyCartBody;

  String get browseMenu;

  String get clearCart;

  String get orderDetails;

  String get orderNumber;

  String get orderDate;

  String get orderTotal;

  String get orderSupportTitle;

  String get orderSupportHint;

  String get sendNote;

  String get zoneFee;

  String get deliveryEta;

  String get reviewTitle;

  String get ratingLabel;

  String get reviewDone;

  String get orderDeliveredTitle;

  String get orderActiveTitle;

  String get orderCancelledTitle;

  String get orderRejectedTitle;

  String orderLineQty(int qty);

  String get orderMetaAddress;

  String get orderMetaWindow;

  String get orderMetaPayment;

  String get profileDishes;

  String get profileMyRecipes;

  String get profileOrders;

  String get profileWeight;

  String get profileTargets;

  String get profileDietitians;

  String get profileSubscription;

  String get subscriptionFreeDesc;

  String get subscriptionPremiumDesc;

  String get aboutAge;

  String get aboutGender;

  String get aboutHeight;

  String get aboutWeight;

  String get aboutGoal;

  String get aboutActivity;

  String get aboutHousehold;

  String yearsShort(int n);

  String cmShort(int n);

  String kgShort(String value);

  String waterTargetLabel(String value);

  String get weightLatest;

  String weightTrendDown(String value);

  String weightTrendUp(String value);

  String get weightTrendFlat;

  String get dateRangeHint;

  String get apply;

  String get invalidDate;

  String get roleNameB2c;

  String get roleNameKitchen;

  String get roleNameDietitian;

  String get roleNameB2b;

  String get roleNameAdmin;

  String get targetsSummary;

  String get accountInfo;

  String get navHome;

  String get stepHealthTitle;

  String get healthStepTitle;

  String get rolePortalUnavailable;

  String get healthStepSubtitle;

  String get healthConditionsLabel;

  String get healthConditionsHint;

  String get medicationsLabel;

  String get medicationsHint;

  String get healthNotesLabel;

  String get healthNotesHint;

  String get healthProfileTitle;

  String get healthProfileEditTitle;

  String get healthConditionsEmpty;

  String get healthSaved;

  String get healthInfoLabel;

  String get noChronicConditions;

  String get medicationsShort;

  String get notesShort;

  String get dietTableTitle;

  String get dietTableSectionTitle;

  String get dietTableRecommended;

  String get dietTableAll;

  String get dietTablePreviewTitle;

  String get dietTablePreviewSubtitle;

  String get dietTableIndications;

  String get dietTableAllowed;

  String get dietTableAvoid;

  String get dietTableSampleMenu;

  String dietTableNumber(int number);

  String get dietTableSubtitle;

  String get dietTableDisclaimer;

  String get dietTableBasedOn;

  String get dietTableFitForYou;

  String dietTableCodeLabel(int number);

  String get dietTableOpen;

  String get dietTableAssignedToYou;

  String get dietTableAllBlocks;

  String get healthConditionDiabetes;

  String get healthConditionHypertension;

  String get healthConditionUlcer;

  String get healthConditionGastritis;

  String get healthConditionLiver;

  String get healthConditionKidney;

  String get healthConditionKidneyFailure;

  String get healthConditionKidneyStones;

  String get healthConditionConstipation;

  String get healthConditionDiarrhea;

  String get healthConditionRespiratory;

  String get healthConditionNervous;

  String get healthConditionInfection;

  String get healthConditionObesity;

  String get healthConditionOther;

  String get dietTable1Title;

  String get dietTable1Desc;

  String get dietTable1Indications;

  String get dietTable1Allowed;

  String get dietTable1Avoid;

  String get dietTable1SampleMenu;

  String get dietTable2Title;

  String get dietTable2Desc;

  String get dietTable2Indications;

  String get dietTable2Allowed;

  String get dietTable2Avoid;

  String get dietTable2SampleMenu;

  String get dietTable3Title;

  String get dietTable3Desc;

  String get dietTable3Indications;

  String get dietTable3Allowed;

  String get dietTable3Avoid;

  String get dietTable3SampleMenu;

  String get dietTable4Title;

  String get dietTable4Desc;

  String get dietTable4Indications;

  String get dietTable4Allowed;

  String get dietTable4Avoid;

  String get dietTable4SampleMenu;

  String get dietTable5Title;

  String get dietTable5Desc;

  String get dietTable5Indications;

  String get dietTable5Allowed;

  String get dietTable5Avoid;

  String get dietTable5SampleMenu;

  String get dietTable6Title;

  String get dietTable6Desc;

  String get dietTable6Indications;

  String get dietTable6Allowed;

  String get dietTable6Avoid;

  String get dietTable6SampleMenu;

  String get dietTable7Title;

  String get dietTable7Desc;

  String get dietTable7Indications;

  String get dietTable7Allowed;

  String get dietTable7Avoid;

  String get dietTable7SampleMenu;

  String get dietTable8Title;

  String get dietTable8Desc;

  String get dietTable8Indications;

  String get dietTable8Allowed;

  String get dietTable8Avoid;

  String get dietTable8SampleMenu;

  String get dietTable9Title;

  String get dietTable9Desc;

  String get dietTable9Indications;

  String get dietTable9Allowed;

  String get dietTable9Avoid;

  String get dietTable9SampleMenu;

  String get dietTable10Title;

  String get dietTable10Desc;

  String get dietTable10Indications;

  String get dietTable10Allowed;

  String get dietTable10Avoid;

  String get dietTable10SampleMenu;

  String get dietTable11Title;

  String get dietTable11Desc;

  String get dietTable11Indications;

  String get dietTable11Allowed;

  String get dietTable11Avoid;

  String get dietTable11SampleMenu;

  String get dietTable12Title;

  String get dietTable12Desc;

  String get dietTable12Indications;

  String get dietTable12Allowed;

  String get dietTable12Avoid;

  String get dietTable12SampleMenu;

  String get dietTable13Title;

  String get dietTable13Desc;

  String get dietTable13Indications;

  String get dietTable13Allowed;

  String get dietTable13Avoid;

  String get dietTable13SampleMenu;

  String get dietTable14Title;

  String get dietTable14Desc;

  String get dietTable14Indications;

  String get dietTable14Allowed;

  String get dietTable14Avoid;

  String get dietTable14SampleMenu;

  String get dietTable15Title;

  String get dietTable15Desc;

  String get dietTable15Indications;

  String get dietTable15Allowed;

  String get dietTable15Avoid;

  String get dietTable15SampleMenu;

  String get restrictionDairy;

  String get targetWeightRulerLabel;

  String get bmiStatusUnderweight;

  String get bmiStatusNormal;

  String get bmiStatusOverweight;

  String get bmiStatusObese;

  String suggestedPlanForYou(String goal);

  String get noHealthConditionsLabel;

  String get aiConclusionTitle;

  String get aiAnalyzingLabel;

  String get aiMemoryTitle;

  String get aiMemorySubtitle;

  String get themeLabel;

  String get themeLight;

  String get themeDark;

  String get themeSystem;

  String get languageEnglish;

  String get languageRussian;

  String get chatClearHistory;

  String get welcomeNewYearBadge;

  String get welcomeHeroTitle;

  String get welcomeHeroSubtitle;

  String get welcomeTrustPevzner;

  String get welcomeTrustDishes;

  String get welcomeTrustAi;

  String get welcomePrimaryCta;

  String get welcomeDemoQuickLabel;

  String get chatNewThread;

  String get chatConversations;

  String get chatNoConversations;

  String get chatMedicineRefusal;

  String get chatSafetyPrecaution;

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
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
    case 'uz':
      return AppLocalizationsUz();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale".');
}
