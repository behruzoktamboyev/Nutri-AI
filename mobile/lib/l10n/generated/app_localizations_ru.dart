// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'Nutri AI';

  @override
  String get tagline => 'Здоровая жизнь — с умным выбором!';

  @override
  String get retry => 'Повторить';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get continueLabel => 'Продолжить';

  @override
  String get back => 'Назад';

  @override
  String get close => 'Закрыть';

  @override
  String get add => 'Добавить';

  @override
  String get edit => 'Изменить';

  @override
  String get delete => 'Удалить';

  @override
  String get search => 'Поиск';

  @override
  String get loading => 'Загрузка...';

  @override
  String get saving => 'Сохранение...';

  @override
  String get errorGeneric => 'Произошла ошибка. Попробуйте ещё раз.';

  @override
  String get networkError => 'Нет подключения к интернету. Попробуйте ещё раз.';

  @override
  String get notFound => 'Данные не найдены';

  @override
  String get emptyTitle => 'Пока пусто';

  @override
  String get logout => 'Выйти';

  @override
  String get login => 'Войти';

  @override
  String get register => 'Регистрация';

  @override
  String get premium => 'Premium';

  @override
  String get free => 'Бесплатно';

  @override
  String get verified => 'Проверено';

  @override
  String get viewAll => 'Все';

  @override
  String get optional => 'необязательно';

  @override
  String get requiredField => 'Обязательное поле';

  @override
  String get invalidEmail => 'Неверный формат email';

  @override
  String get invalidPhone => 'Неверный номер телефона';

  @override
  String get passwordMin => 'Пароль должен содержать минимум 6 символов';

  @override
  String get invalidCredentials => 'Неверный email/телефон или пароль.';

  @override
  String get loginTimeout =>
      'Время запроса истекло. Проверьте соединение и повторите попытку.';

  @override
  String loginServerError(String status) {
    return 'Ошибка сервера ($status). Повторите попытку позже.';
  }

  @override
  String get loginAccountInactive =>
      'Ваш аккаунт неактивен или не подтверждён.';

  @override
  String get loginParseError =>
      'Сервер вернул некорректный ответ. Повторите попытку.';

  @override
  String get sessionExpired => 'Сессия истекла. Войдите снова.';

  @override
  String get forbiddenRole => 'Нет доступа';

  @override
  String get inviteRequired => 'Для закрытой беты требуется инвайт-код.';

  @override
  String get loginTitle => 'Вход в аккаунт';

  @override
  String get loginSubtitle => 'Продолжите с email или номером телефона';

  @override
  String get identifierLabel => 'Email или телефон';

  @override
  String get passwordLabel => 'Пароль';

  @override
  String get forgotPassword => 'Забыли пароль?';

  @override
  String get loginButton => 'Войти';

  @override
  String get orDivider => 'или';

  @override
  String get otpButton => 'Получить код по SMS';

  @override
  String get noAccount => 'Нет аккаунта?';

  @override
  String get registerLink => 'Регистрация';

  @override
  String get registerTitle => 'Создать аккаунт';

  @override
  String get fullNameLabel => 'Полное имя';

  @override
  String get firstNameLabel => 'Имя';

  @override
  String get lastNameLabel => 'Фамилия';

  @override
  String get emailLabel => 'Email';

  @override
  String get phoneLabel => 'Номер телефона';

  @override
  String get inviteCodeLabel => 'Инвайт-код';

  @override
  String get consentLabel => 'Я согласен с Условиями использования';

  @override
  String get termsConsentPrefix => 'Я согласен с ';

  @override
  String get termsLinkLabel => 'Условиями использования';

  @override
  String get termsConsentSuffix => '';

  @override
  String get termsPrivacyTitle => 'Условия использования и конфиденциальность';

  @override
  String get termsPrivacyIntro =>
      'Пожалуйста, ознакомьтесь с условиями использования и правилами конфиденциальности перед использованием Nutri AI.';

  @override
  String get termsPrivacyUseTitle => 'Условия использования';

  @override
  String get termsPrivacyUseBody =>
      'Nutri AI предоставляется для поддержки здорового питания и ежедневного учёта калорий. Ответственность за точность введённых данных несёт пользователь.\n\nРекомендации в приложении носят общий информационный характер. При наличии заболеваний, беременности или хронических состояний проконсультируйтесь с врачом или диетологом перед изменением рациона.';

  @override
  String get termsPrivacyPrivacyTitle => 'Политика конфиденциальности';

  @override
  String get termsPrivacyPrivacyBody =>
      'Мы обрабатываем данные вашего профиля, записи о питании и настройки приложения для предоставления сервиса, персонализации расчётов и устранения технических проблем.\n\nВаши данные не продаются третьим лицам. Необходимая для работы сервиса информация передаётся по защищённому соединению и управляется через настройки приложения.';

  @override
  String get termsPrivacyHealthTitle => 'Данные о здоровье';

  @override
  String get termsPrivacyHealthBody =>
      'Информация о заболеваниях, аллергиях и лекарствах используется для подбора подходящего лечебного стола. Поддержание этих данных в актуальном состоянии является ответственностью пользователя.\n\nРекомендации AI не заменяют медицинскую диагностику или план лечения.';

  @override
  String get termsPrivacyAiTitle => 'Рекомендации AI';

  @override
  String get termsPrivacyAiBody =>
      'Ответы AI-помощника предназначены для общей информации и не являются индивидуальной медицинской консультацией. При вопросах об аллергиях или здоровье обратитесь к специалисту.';

  @override
  String get termsPrivacyFooter =>
      'Последнее обновление: декабрь 2026. Страница будет обновлена после утверждения окончательного юридического текста.';

  @override
  String get alreadyHave => 'Уже есть аккаунт?';

  @override
  String get loginLink => 'Войти';

  @override
  String get otpTitle => 'Введите код';

  @override
  String otpSubtitle(String identifier) {
    return '6-значный код отправлен на $identifier';
  }

  @override
  String get otpLabel => 'Код подтверждения';

  @override
  String otpDevHint(String code) {
    return 'Тестовый код: $code';
  }

  @override
  String get sendCode => 'Отправить код';

  @override
  String get verify => 'Подтвердить';

  @override
  String get resend => 'Отправить снова';

  @override
  String get pilotTitle => 'Закрытая бета';

  @override
  String get pilotBody =>
      'Закрытая бета для Ургенча. Присоединяйтесь по инвайт-коду или через лист ожидания.';

  @override
  String get waitlistButton => 'Записаться в лист ожидания';

  @override
  String get waitlistTitle => 'Лист ожидания';

  @override
  String get waitlistSuccess => 'Вы добавлены в лист ожидания.';

  @override
  String get cityLabel => 'Город';

  @override
  String get onboardingTitle => 'О вас';

  @override
  String get onboardingSubtitle =>
      'Несколько вопросов для расчёта вашего плана';

  @override
  String stepProgress(int current, int total) {
    return '$current/$total';
  }

  @override
  String get ageLabel => 'Возраст';

  @override
  String get genderLabel => 'Пол';

  @override
  String get genderMale => 'Мужской';

  @override
  String get genderFemale => 'Женский';

  @override
  String get heightLabel => 'Рост (см)';

  @override
  String get currentWeightLabel => 'Текущий вес (кг)';

  @override
  String get targetWeightLabel => 'Целевой вес (кг)';

  @override
  String get activityLabel => 'Дневная активность';

  @override
  String get activitySedentary => 'Сидячий';

  @override
  String get activityLight => 'Лёгкая';

  @override
  String get activityModerate => 'Умеренная';

  @override
  String get activityActive => 'Активная';

  @override
  String get activityVeryActive => 'Очень активная';

  @override
  String get goalLabel => 'Цель';

  @override
  String get goalLose => 'Похудение';

  @override
  String get goalMaintain => 'Поддержание веса';

  @override
  String get goalGain => 'Набор веса';

  @override
  String get mealsPerDayLabel => 'Приёмов пищи в день';

  @override
  String get restrictionsLabel => 'Пищевые предпочтения';

  @override
  String get allergiesLabel => 'Аллергии';

  @override
  String get dislikedLabel => 'Нелюбимые продукты';

  @override
  String get habitsTitle => 'Привычки и бюджет';

  @override
  String get homeCookingLabel => 'Готовка дома';

  @override
  String get habitMostlyHome => 'В основном дома';

  @override
  String get habitBalanced => 'Смешанный';

  @override
  String get habitMostlyOrder => 'В основном заказы';

  @override
  String get budgetLabel => 'Бюджет';

  @override
  String get budgetEconomy => 'Эконом';

  @override
  String get budgetStandard => 'Средний';

  @override
  String get budgetFlexible => 'Комфорт';

  @override
  String get householdLabel => 'Членов семьи';

  @override
  String get resultTitle => 'Ваша дневная норма';

  @override
  String get bmrLabel => 'BMR';

  @override
  String get tdeeLabel => 'TDEE';

  @override
  String get bmrSubtitle => 'Калории в состоянии покоя';

  @override
  String get tdeeSubtitle => 'Общий расход калорий за день';

  @override
  String get dailyKcal => 'Калории в день';

  @override
  String get dailyWater => 'Вода в день';

  @override
  String get resultNote =>
      'Ориентировочный расчёт; можно изменить в любое время.';

  @override
  String get safetyConsentLabel => 'Я согласен с условиями безопасности';

  @override
  String get safetyDisclaimer =>
      'Выводы AI и рекомендации по питанию носят общий информационный характер и не заменяют медицинскую диагностику или консультацию врача.';

  @override
  String get safetyConsentRequired =>
      'Примите условия безопасности, чтобы продолжить';

  @override
  String get editManually => 'Изменить вручную';

  @override
  String get startPlan => 'Начать план';

  @override
  String greeting(String name) {
    return 'Привет, $name';
  }

  @override
  String todayLabel(String date) {
    return 'Сегодня, $date';
  }

  @override
  String get remainingKcal => 'Осталось калорий';

  @override
  String ofKcal(String consumed, String target) {
    return '$consumed/$target ккал';
  }

  @override
  String get protein => 'Белки';

  @override
  String get fat => 'Жиры';

  @override
  String get carbs => 'Углеводы';

  @override
  String get addMeal => 'Добавить еду';

  @override
  String get homeKcalLeft => 'ккал осталось';

  @override
  String get homeViewStatistics => 'Статистика';

  @override
  String get homeEaten => 'Съедено';

  @override
  String get homeAiCardTitle => 'AI-консультант';

  @override
  String get homeAiCardSubtitle => 'Задайте вопрос о диете и питании';

  @override
  String get chatTitle => 'AI-консультант';

  @override
  String get chatSubtitle => 'Спрашивайте о диете и питании';

  @override
  String get chatInputHint => 'Напишите ваш вопрос...';

  @override
  String get chatSend => 'Отправить';

  @override
  String get chatGreeting =>
      'Здравствуйте! Я ваш консультант Nutri AI. Спросите меня о вашем лечебном столе, калориях или выборе блюд.';

  @override
  String get chatError => 'AI не смог ответить. Попробуйте ещё раз.';

  @override
  String get chatThinking => 'AI печатает...';

  @override
  String get chatSuggestion1 => 'Что мне съесть на ужин?';

  @override
  String get chatSuggestion2 => 'Помогите безопасно похудеть';

  @override
  String get chatSuggestion3 => 'Как мои калории сегодня?';

  @override
  String kundalikTableBadge(int number, String title) {
    return 'Диетический стол №$number — $title';
  }

  @override
  String get kundalikWhy => 'Почему назначен этот стол?';

  @override
  String get kundalikCanEat => 'Можно';

  @override
  String get kundalikLimit => 'Ограничить';

  @override
  String get kundalikAvoid => 'Исключить';

  @override
  String get kundalikFoodChecker => 'Проверить продукт';

  @override
  String get kundalikFoodCheckerHint => 'Название блюда или продукта...';

  @override
  String get kundalikCheck => 'Проверить';

  @override
  String get kundalikReviewPending => 'Ожидает клинической проверки';

  @override
  String get kundalikReviewNeeded => 'Рекомендуется консультация диетолога';

  @override
  String get kundalikIncomplete => 'Сначала завершите настройку';

  @override
  String get kundalikEmptySlot => 'Рекомендации для этого раздела готовятся';

  @override
  String get kundalikSuggestedTitle => 'Рекомендуемые блюда для вас';

  @override
  String get kundalikSuggestedHint =>
      'Смахните вверх, чтобы увидеть больше вариантов';

  @override
  String get bozor => 'Заказы';

  @override
  String get deliveryPageTitle => 'Доставка';

  @override
  String get water => 'Вода';

  @override
  String get weight => 'Вес';

  @override
  String get streak => 'Серия';

  @override
  String get waterAdd => '+250 мл';

  @override
  String get weightAdd => 'Записать вес';

  @override
  String streakDays(int days) {
    return '$days дн.';
  }

  @override
  String get streakStart => 'Начните серию сегодня';

  @override
  String get streakContinue => 'Продолжайте сегодня';

  @override
  String get todaysPlan => 'План на сегодня';

  @override
  String get ateAsPlanned => 'Съедено по плану';

  @override
  String get noPlanTitle => 'Создайте AI-план на 7 дней';

  @override
  String get recentMeals => 'Недавние';

  @override
  String get relog => 'Повторить +';

  @override
  String get dailyScore => 'Дневной балл';

  @override
  String get dailyScoreInfo =>
      'Рассчитывается по соблюдению плана, балансу макросов и воде.';

  @override
  String get diaryTitle => 'Дневник';

  @override
  String remainingShort(String kcal) {
    return 'Осталось $kcal';
  }

  @override
  String get breakfast => 'Завтрак';

  @override
  String get lunch => 'Обед';

  @override
  String get dinner => 'Ужин';

  @override
  String get snack => 'Перекус';

  @override
  String get addToSlot => 'Добавить блюдо';

  @override
  String get quickAdd => 'Быстро добавить';

  @override
  String get photoAi => 'Фото AI';

  @override
  String get quickAddTitle => 'Добавить блюдо';

  @override
  String get searchDishHint => 'плов, шурпа, салат...';

  @override
  String get favorites => 'Избранное';

  @override
  String get recent => 'Недавние';

  @override
  String get weightGrams => 'Вес (г)';

  @override
  String rawWeightG(String grams) {
    return '$grams г';
  }

  @override
  String get presetHalf => '0.5x';

  @override
  String get presetOne => '1x';

  @override
  String get presetOneHalf => '1.5x';

  @override
  String get customEntry => 'Вручную';

  @override
  String get entryName => 'Название блюда';

  @override
  String get entryKcal => 'Калории (ккал)';

  @override
  String get entryProtein => 'Белки (г)';

  @override
  String get entryFat => 'Жиры (г)';

  @override
  String get entryCarbs => 'Углеводы (г)';

  @override
  String get portionWeight => 'Порция (г)';

  @override
  String get addToDiary => 'Добавить в дневник';

  @override
  String get entrySaved => 'Добавлено в дневник';

  @override
  String get entryDeleted => 'Запись удалена';

  @override
  String get undo => 'Отменить';

  @override
  String get editEntry => 'Изменить';

  @override
  String get deleteEntry => 'Удалить';

  @override
  String get noEntries => 'В этом приёме пищи пока нет записей';

  @override
  String get orderBadge => 'Заказ';

  @override
  String get planBadge => 'План';

  @override
  String get photoBadge => 'Фото';

  @override
  String get manualBadge => 'Вручную';

  @override
  String get historyTitle => 'История';

  @override
  String get historyEmpty => 'История пуста';

  @override
  String get dishesTitle => 'База блюд';

  @override
  String get searchDishesHint => 'плов, шурпа, салат...';

  @override
  String get categoryAll => 'Все';

  @override
  String get categoryMain => 'Основные';

  @override
  String get categorySoup => 'Супы';

  @override
  String get categorySalad => 'Салаты';

  @override
  String get categoryBreakfast => 'Завтраки';

  @override
  String get categoryDrink => 'Напитки';

  @override
  String kcalPerPortion(String kcal) {
    return '$kcal ккал';
  }

  @override
  String get portionDetails => 'О порции';

  @override
  String get ingredientsTitle => 'Ингредиенты';

  @override
  String get stepsTitle => 'Приготовление';

  @override
  String get allergensTitle => 'Аллергены';

  @override
  String get noAllergens => 'Без аллергенов';

  @override
  String get nutritionPer100g => 'На 100 г';

  @override
  String get nutritionPerPortion => 'На порцию';

  @override
  String get variantsTitle => 'Варианты';

  @override
  String get homeVariant => 'Домашний';

  @override
  String get restaurantVariant => 'Ресторан';

  @override
  String get noDishes => 'Блюда не найдены';

  @override
  String get photoTitle => 'Анализ по фото';

  @override
  String get photoCaptureTitle => 'Сфотографируйте блюдо';

  @override
  String get photoCaptureBody => 'Выберите снимок с камеры или из галереи';

  @override
  String get takePhoto => 'Камера';

  @override
  String get chooseGallery => 'Галерея';

  @override
  String get analyzing => 'Анализ фото...';

  @override
  String get noteLabel => 'Примечание (необязательно)';

  @override
  String get analysisFailed => 'Не удалось распознать фото';

  @override
  String get manualEntry => 'Ввести вручную';

  @override
  String identified(String name) {
    return 'Распознано: $name';
  }

  @override
  String confidence(int percent) {
    return 'Точность $percent%';
  }

  @override
  String get chooseDish => 'Выбрать блюдо';

  @override
  String get additions => 'Добавки';

  @override
  String get mealSlotLabel => 'Приём пищи';

  @override
  String get estimateNotice =>
      'Оценка AI — можно скорректировать перед сохранением.';

  @override
  String get saveEntry => 'Сохранить';

  @override
  String get photoSaved => 'Анализ фото сохранён в дневник';

  @override
  String get imageRequired => 'Сначала выберите фото';

  @override
  String get lowConfidenceTitle => 'Другие варианты';

  @override
  String get candidateSelect => 'Выбрать блюдо';

  @override
  String get planTitle => 'План питания';

  @override
  String get weekPlan => '7 дней';

  @override
  String get oneDay => '1 день';

  @override
  String planRange(String start, String end, String kcal) {
    return '$start–$end · $kcal ккал/день';
  }

  @override
  String dayLabel(int n) {
    return 'День $n';
  }

  @override
  String get swap => 'Заменить';

  @override
  String get swapTitle => 'Заменить блюдо';

  @override
  String get swapRandom => 'Случайная замена';

  @override
  String get homeLabel => 'Дома';

  @override
  String get orderLabel => 'Заказ';

  @override
  String get orderButton => 'Заказать';

  @override
  String get shoppingList => 'Ингредиенты';

  @override
  String get planIngredientsHint => 'Создайте блюдо из того, что есть';

  @override
  String get orderStatusTitle => 'Статус заказа';

  @override
  String get orderStatusPreparing => 'Готовится';

  @override
  String get orderStatusOnTheWay => 'В пути';

  @override
  String get orderStatusDelivered => 'Доставлен';

  @override
  String orderStatusEta(String window) {
    return 'Доставка: $window';
  }

  @override
  String get orderStatusEmptyTitle => 'Нет активного заказа';

  @override
  String get orderStatusEmptyAction => 'Заказать';

  @override
  String get appointmentTitle => 'Приём врача';

  @override
  String get appointmentModeOnline => 'Онлайн';

  @override
  String get appointmentModeClinic => 'В клинике';

  @override
  String get appointmentStatusConfirmed => 'Подтверждён';

  @override
  String get appointmentStatusPending => 'Ожидает';

  @override
  String get appointmentEmptyTitle => 'Нет запланированного приёма';

  @override
  String get appointmentEmptyAction => 'Записаться на приём';

  @override
  String get homeStatusError => 'Не удалось загрузить данные';

  @override
  String get viewDetails => 'Подробнее';

  @override
  String get planGeneratorTitle => 'Тип плана';

  @override
  String get planGeneratorBody => 'Выберите длительность и предпочтения';

  @override
  String get generatePlan => 'Составить план';

  @override
  String get generatingPlan => 'Составляем план...';

  @override
  String get planLocked =>
      '7-дневный план, безлимитные замены и ингредиенты доступны с Premium.';

  @override
  String dayTotal(String actual, String target) {
    return 'За день: $actual / $target ккал';
  }

  @override
  String get withinTolerance => 'В пределах ±5%';

  @override
  String get groceriesTitle => 'Ингредиенты';

  @override
  String get planUpdated => 'План обновлён';

  @override
  String get noPlan => 'Нет активного плана';

  @override
  String get planPremiumCta => 'Открыть Premium';

  @override
  String get marketTitle => 'Доставка · Ургенч';

  @override
  String get marketSearchHint => 'Блюдо или кухня...';

  @override
  String get filters => 'Фильтры';

  @override
  String get allKitchens => 'Все кухни';

  @override
  String get addToCart => 'В корзину';

  @override
  String get cartTitle => 'Корзина';

  @override
  String get emptyCart => 'Корзина пуста';

  @override
  String get subtotal => 'Блюда';

  @override
  String get deliveryFee => 'Доставка';

  @override
  String get total => 'Итого';

  @override
  String get checkout => 'Оформить';

  @override
  String get addressLabel => 'Адрес';

  @override
  String get deliveryZone => 'Зона доставки';

  @override
  String get deliveryWindow => 'Время доставки';

  @override
  String get windowAsap => 'Как можно скорее';

  @override
  String get windowLunch => 'Обед';

  @override
  String get windowDinner => 'Ужин';

  @override
  String get commentLabel => 'Комментарий';

  @override
  String get paymentMethod => 'Способ оплаты';

  @override
  String get payClick => 'Click';

  @override
  String get payPayme => 'Payme';

  @override
  String get payUzcard => 'Uzcard';

  @override
  String get payHumo => 'Humo';

  @override
  String get payCash => 'Оплата при получении';

  @override
  String get confirmOrder => 'Подтвердить заказ';

  @override
  String get orderPlaced => 'Заказ принят';

  @override
  String remainingStock(int count) {
    return 'Осталось: $count';
  }

  @override
  String get ordersTitle => 'Заказы';

  @override
  String get orderActive => 'Активные';

  @override
  String get orderDelivered => 'Доставленные';

  @override
  String get orderCancelled => 'Отменённые';

  @override
  String get orderEmpty => 'Заказы не найдены';

  @override
  String get statusPending => 'Ожидает';

  @override
  String get statusConfirmed => 'Подтверждён';

  @override
  String get statusPreparing => 'Готовится';

  @override
  String get statusReady => 'Готов';

  @override
  String get statusOutForDelivery => 'В пути';

  @override
  String get statusDelivered => 'Доставлен';

  @override
  String get statusCancelled => 'Отменён';

  @override
  String get statusRejected => 'Отклонён';

  @override
  String get profileTitle => 'Профиль';

  @override
  String get profileEdit => 'Редактировать профиль';

  @override
  String get subscriptionLabel => 'Подписка';

  @override
  String get subscriptionPremium => 'Premium активен';

  @override
  String get subscriptionFree => 'Бесплатный тариф';

  @override
  String get upgradePremium => 'Перейти на Premium';

  @override
  String get dishesLabel => 'База блюд';

  @override
  String get dietitiansLabel => 'Диетологи';

  @override
  String get historyLabel => 'История';

  @override
  String get ordersLabel => 'Заказы';

  @override
  String get languageLabel => 'Язык';

  @override
  String get languageUz => 'O\'zbekcha';

  @override
  String get premiumPrice => '39 000 сум/мес';

  @override
  String get premiumBenefits =>
      'AI-план на 7 дней, безлимитные замены, умный подбор ингредиентов и семейный режим.';

  @override
  String get premiumBillingNote =>
      'Продлевается ежемесячно. Отмена в любой момент.';

  @override
  String get premiumCta => 'Подключить Premium';

  @override
  String get premiumMockSuccess => 'Premium активирован в тестовом режиме';

  @override
  String get paywallClose => 'Позже';

  @override
  String get editTargetsTitle => 'Дневная норма';

  @override
  String get manualKcal => 'Калории (ккал)';

  @override
  String get manualProtein => 'Белки (г)';

  @override
  String get manualFat => 'Жиры (г)';

  @override
  String get manualCarbs => 'Углеводы (г)';

  @override
  String get manualWater => 'Вода (мл)';

  @override
  String get clearOverrides => 'Вернуть авто-расчёт';

  @override
  String get targetsSaved => 'Норма сохранена';

  @override
  String get targetsInfo =>
      'Значения, введённые вручную, имеют приоритет над авто-расчётом.';

  @override
  String get portalComingSoon =>
      'Этот раздел станет доступен в следующем обновлении.';

  @override
  String get roleKitchenOrders => 'Заказы';

  @override
  String get roleKitchenMenu => 'Меню';

  @override
  String get roleKitchenReports => 'Отчёты';

  @override
  String get roleDietitianClients => 'Клиенты';

  @override
  String get roleDietitianConsultations => 'Консультации';

  @override
  String get roleB2bEmployees => 'Сотрудники';

  @override
  String get roleB2bOrders => 'Массовый заказ';

  @override
  String get roleB2bHistory => 'История';

  @override
  String get roleAdminAnalytics => 'Аналитика';

  @override
  String get roleAdminDishes => 'Блюда';

  @override
  String get roleAdminPartners => 'Партнёры';

  @override
  String get roleAdminSettings => 'Настройки';

  @override
  String get roleProfile => 'Профиль';

  @override
  String get orDividerLower => 'или';

  @override
  String resendIn(int seconds) {
    return 'Повторно через $secondsс';
  }

  @override
  String get otpSent => 'Код отправлен';

  @override
  String get loginWithPassword => 'Войти по паролю';

  @override
  String get phoneExample => '+998 90-123-45-67';

  @override
  String get consentRequired => 'Примите Условия использования';

  @override
  String get pilotInviteHint => 'Во время беты требуется инвайт-код.';

  @override
  String get demoAccessTitle => 'Демо-аккаунт';

  @override
  String get demoUse => 'Использовать демо-аккаунт';

  @override
  String get inviteHow => 'Нет инвайт-кода?';

  @override
  String get waitlistSubtitle =>
      'Мы сообщим вам, когда откроется доступ в Ургенче.';

  @override
  String get step1Title => 'Профиль и целевой вес';

  @override
  String get step2Title => 'Цель';

  @override
  String get step3Title => 'Предпочтения в еде';

  @override
  String get step4Title => 'Привычки и бюджет';

  @override
  String get step5Title => 'Семья';

  @override
  String get restrictionGluten => 'Глютен';

  @override
  String get restrictionLactose => 'Лактоза';

  @override
  String get restrictionNuts => 'Орехи';

  @override
  String get restrictionEggs => 'Яйца';

  @override
  String get restrictionFish => 'Рыба';

  @override
  String get restrictionVegetarian => 'Вегетарианство';

  @override
  String get addDisliked => 'Добавить продукт';

  @override
  String get activitySedentaryDesc => 'Сидячая работа, минимум движения';

  @override
  String get activityLightDesc => 'Лёгкая активность, офисная работа';

  @override
  String get activityModerateDesc => 'Умеренная ежедневная активность';

  @override
  String get activityActiveDesc => 'Физически активный распорядок дня';

  @override
  String get activityVeryActiveDesc => 'Высокая ежедневная нагрузка';

  @override
  String weeklyPace(String kg) {
    return 'Около $kg кг/нед';
  }

  @override
  String get invalidAge => 'Возраст должен быть 14 лет или старше';

  @override
  String get invalidHeight => 'Рост должен быть от 100 до 250 см';

  @override
  String get invalidWeight => 'Вес должен быть от 30 до 300 кг';

  @override
  String get householdHint =>
      'Рецепты и ингредиенты масштабируются под размер семьи.';

  @override
  String get calculatedTargets => 'Рассчитано автоматически';

  @override
  String get favoriteAdded => 'Добавлено в избранное';

  @override
  String get removeFavorite => 'Удалить из избранного';

  @override
  String get favoritesEmpty => 'Избранных блюд пока нет';

  @override
  String get searchNoResults => 'Ничего не найдено';

  @override
  String get filtersTitle => 'Фильтры';

  @override
  String get verifiedOnly => 'Только проверенные';

  @override
  String get excludeAllergens => 'Исключить аллергены';

  @override
  String get applyFilters => 'Применить';

  @override
  String get resetFilters => 'Сбросить';

  @override
  String get categoryDessert => 'Выпечка / Десерт';

  @override
  String get categorySnack => 'Перекус';

  @override
  String get portion => 'Порция';

  @override
  String get piece => 'шт';

  @override
  String get bowl => 'пиала';

  @override
  String get slice => 'ломтик';

  @override
  String get priceApprox => 'Примерная цена';

  @override
  String get localAvailable => 'Есть в наличии';

  @override
  String get seasonality => 'Сезонность';

  @override
  String get chooseSlot => 'Куда добавить?';

  @override
  String get dishNotFound => 'Блюдо не найдено';

  @override
  String get searchIngredients => 'Поиск ингредиентов';

  @override
  String get ingredientWeight => 'Количество (г)';

  @override
  String get addIngredient => 'Добавить ингредиент';

  @override
  String get recipeName => 'Название рецепта';

  @override
  String get servings => 'Порций';

  @override
  String get nutritionPreview => 'Пищевая ценность';

  @override
  String get perServing => 'На 1 порцию';

  @override
  String get saveRecipe => 'Сохранить рецепт';

  @override
  String get recipeSaved => 'Рецепт сохранён';

  @override
  String get myRecipesTitle => 'Мои рецепты';

  @override
  String get noRecipes => 'Личных рецептов пока нет';

  @override
  String get createRecipe => 'Создать рецепт';

  @override
  String get deleteRecipeConfirm => 'Удалить этот рецепт?';

  @override
  String get recipeStepsHint => 'Опишите каждый шаг отдельно';

  @override
  String get addStep => 'Добавить шаг';

  @override
  String get remove => 'Удалить';

  @override
  String get unitLabel => 'Единица';

  @override
  String get photoTakeNew => 'Переснять фото';

  @override
  String get photoNoteHint => 'Например: мало масла, 2 порции';

  @override
  String get cameraPermission => 'Нужен доступ к камере или галерее';

  @override
  String get imagePickFailed => 'Не удалось выбрать изображение';

  @override
  String get photoTrialHint => 'Premium открывает безлимитный анализ фото';

  @override
  String get confidenceLow => 'Низкая точность — проверьте блюдо';

  @override
  String get dishSearchForPhoto => 'Найти блюдо';

  @override
  String get selected => 'Выбрано';

  @override
  String get notSelected => 'Не выбрано';

  @override
  String get planPreferencesTitle => 'Настройки плана';

  @override
  String get regenerate => 'Пересобрать';

  @override
  String get regenerateConfirm => 'Пересобрать план на этот день?';

  @override
  String get noAlternatives => 'Нет подходящих альтернатив';

  @override
  String get orderSheetTitle => 'Выбрать из меню кухни';

  @override
  String get orderExternal => 'Перейти к заказам';

  @override
  String get groceryEmpty => 'Ингредиентов нет';

  @override
  String get mixThem => 'Смешать';

  @override
  String get mixThemTitle => 'Идеи блюд от AI';

  @override
  String get mixThemLoading => 'Подбираем идеи блюд...';

  @override
  String mixThemPrompt(String ingredients) {
    return 'Предложи 3 идеи полезных блюд из этих ингредиентов: $ingredients. Обязательно учитывай мои заболевания, аллергии и нелюбимые продукты.';
  }

  @override
  String get mixThemConditionsLabel => 'Заболевания';

  @override
  String get groceryRemaining => 'Осталось';

  @override
  String get familySize => 'Размер семьи';

  @override
  String get confirmTitle => 'Подтверждение';

  @override
  String get confirm => 'Подтвердить';

  @override
  String get yes => 'Да';

  @override
  String get no => 'Нет';

  @override
  String get lockedFeature => 'Доступно на Premium';

  @override
  String get cartItemAdded => 'Добавлено в корзину';

  @override
  String get cartItemRemoved => 'Удалено из корзины';

  @override
  String get checkoutTitle => 'Оформление';

  @override
  String get orderSuccessTitle => 'Заказ подтверждён';

  @override
  String orderSuccessBody(String id) {
    return 'Номер заказа: $id';
  }

  @override
  String get viewOrder => 'Посмотреть заказ';

  @override
  String get backToMarket => 'Вернуться к заказам';

  @override
  String get minProtein => 'Мин. белка (г)';

  @override
  String get kcalRange => 'Калории (порция)';

  @override
  String get minPrice => 'Мин. цена (сум)';

  @override
  String get maxPrice => 'Макс. цена (сум)';

  @override
  String get sortBy => 'Сортировка';

  @override
  String get sortFit => 'Лучшее совпадение макросов';

  @override
  String get sortPrice => 'Цена';

  @override
  String get sortTime => 'Время';

  @override
  String get sortRating => 'Рейтинг';

  @override
  String get fitToday => 'Подходит к моим остаткам макросов';

  @override
  String get budgetFit => 'В рамках бюджета';

  @override
  String get deliveryTime => 'Время доставки';

  @override
  String get minRating => 'Мин. рейтинг';

  @override
  String get kitchensTitle => 'Кухни-партнёры';

  @override
  String get menuTitle => 'Меню';

  @override
  String get itemDetails => 'О блюде';

  @override
  String get qtyLabel => 'Количество';

  @override
  String get addressHint => 'Улица, дом, квартира';

  @override
  String get orderCommentHint => 'Например: без лука';

  @override
  String get orderTimeline => 'Статус заказа';

  @override
  String get orderCancelConfirm => 'Отменить этот заказ?';

  @override
  String get orderCancelledSuccess => 'Заказ отменён';

  @override
  String get orderSupportNote => 'Сообщить о проблеме';

  @override
  String get supportNoteSent => 'Сообщение отправлено';

  @override
  String get autoLogged => 'Автоматически записано в дневник';

  @override
  String get rateOrder => 'Оценить заказ';

  @override
  String get portionAccuracy =>
      'Точность порции и белков, жиров и углеводов соответствует описанию';

  @override
  String get reviewComment => 'Отзыв (необязательно)';

  @override
  String get submitReview => 'Отправить отзыв';

  @override
  String get reviewThanks => 'Спасибо за ваш отзыв';

  @override
  String get orderItems => 'Блюда';

  @override
  String get orderAddress => 'Адрес';

  @override
  String get paymentLabel => 'Оплата';

  @override
  String get orderNotFound => 'Заказ не найден';

  @override
  String get activeOrders => 'Активные';

  @override
  String get pastOrders => 'История';

  @override
  String get unavailable => 'Недоступно';

  @override
  String get outOfStock => 'Закончилось';

  @override
  String get ingredientsLabel => 'Состав';

  @override
  String get personalInfo => 'Биометрия';

  @override
  String get weightHistory => 'История веса';

  @override
  String get addWeight => 'Записать вес';

  @override
  String get weightKgLabel => 'Вес (кг)';

  @override
  String get weightNote => 'Заметка (необязательно)';

  @override
  String get weightSaved => 'Вес записан';

  @override
  String get progressToGoal => 'До цели';

  @override
  String get startWeight => 'Начальный вес';

  @override
  String get targetWeight => 'Целевой вес';

  @override
  String get noWeights => 'Записей веса пока нет';

  @override
  String get manageSubscription => 'Управление подпиской';

  @override
  String get cancelSubscription => 'Отменить подписку';

  @override
  String get cancelSubscriptionConfirm => 'Отменить подписку Premium?';

  @override
  String get subscriptionCancelled => 'Подписка отменена';

  @override
  String renewsOn(String date) {
    return 'Следующее списание: $date';
  }

  @override
  String get premiumActive => 'Premium активен';

  @override
  String get dietitianListTitle => 'Диетологи';

  @override
  String get dietitianBooking => 'Запись на консультацию';

  @override
  String dietitianPrice(String price) {
    return 'Стоимость: $price';
  }

  @override
  String get consentLabelText =>
      'Я согласен делиться биометрией и дневником питания с этим диетологом';

  @override
  String get consentRequiredError => 'Сначала подтвердите согласие';

  @override
  String get bookConsultation => 'Записаться';

  @override
  String get consultationBooked => 'Консультация забронирована';

  @override
  String get myConsultations => 'Мои консультации';

  @override
  String get noConsultations => 'Консультаций нет';

  @override
  String get consentManagement => 'Согласия';

  @override
  String get revokeConsent => 'Отозвать';

  @override
  String get revokeConsentConfirm => 'Отозвать согласие?';

  @override
  String get consentRevoked => 'Согласие отозвано';

  @override
  String get activeConsents => 'Активные согласия';

  @override
  String get noConsents => 'Нет активных согласий';

  @override
  String get selectDate => 'Выберите дату';

  @override
  String get selectTime => 'Выберите время';

  @override
  String get dietitianSpecialty => 'Специализация';

  @override
  String get logoutConfirm => 'Выйти из аккаунта?';

  @override
  String get languageEnglishSoon => 'English (Скоро)';

  @override
  String get profileSaved => 'Профиль обновлён';

  @override
  String get editProfileTitle => 'Редактировать профиль';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get autoTargets => 'Авто-норма';

  @override
  String get manualTargets => 'Вручную';

  @override
  String get minKcalWarning => 'Рекомендуется не опускаться ниже 1 200 ккал';

  @override
  String get invalidNumber => 'Введите корректное число';

  @override
  String get roleLabel => 'Роль';

  @override
  String memberSince(String date) {
    return 'С нами с $date';
  }

  @override
  String subscriptionUntil(String date) {
    return 'Действует до: $date';
  }

  @override
  String get trialMockNote => 'В тестовом режиме оплата симулируется.';

  @override
  String get payMethod => 'Способ оплаты';

  @override
  String get subscriptionSuccess => 'Premium активирован';

  @override
  String get kitchenQueue => 'Очередь';

  @override
  String get kitchenNew => 'Новые';

  @override
  String get kitchenPreparing => 'Готовятся';

  @override
  String get kitchenReady => 'Готовые';

  @override
  String get kitchenDelivering => 'Доставляются';

  @override
  String get kitchenHistory => 'История';

  @override
  String get acceptOrder => 'Принять';

  @override
  String get rejectOrder => 'Отклонить';

  @override
  String get rejectReason => 'Причина отказа';

  @override
  String get rejectReasonRequired => 'Укажите причину';

  @override
  String get startPreparing => 'Начать готовку';

  @override
  String get markReady => 'Готово';

  @override
  String get handToDelivery => 'Передать курьеру';

  @override
  String get markDelivered => 'Доставлено';

  @override
  String get packingLabel => 'Этикетка упаковки';

  @override
  String get printShare => 'Поделиться / Печать';

  @override
  String get customerLabel => 'Клиент';

  @override
  String get allergensWarning => 'Аллергены';

  @override
  String get noOrders => 'Заказов нет';

  @override
  String get menuItemsTitle => 'Позиции меню';

  @override
  String get newDish => 'Новое блюдо';

  @override
  String get editDish => 'Изменить блюдо';

  @override
  String get dishName => 'Название блюда';

  @override
  String get kcalLabel => 'Калории';

  @override
  String get ingredientsList => 'Ингредиенты (через запятую)';

  @override
  String get allergensList => 'Аллергены (через запятую)';

  @override
  String get priceUzsLabel => 'Цена (сум)';

  @override
  String get dailyStock => 'Дневной запас';

  @override
  String get activeToggle => 'Активно';

  @override
  String get cloneFromDb => 'Копировать из базы';

  @override
  String get cloneDish => 'Выбрать блюдо';

  @override
  String get mandatoryFieldsError => 'Заполните все обязательные поля';

  @override
  String get dishSaved => 'Блюдо сохранено';

  @override
  String get archived => 'В архиве';

  @override
  String get activeLabel => 'Активно';

  @override
  String get reportsTitle => 'Отчёты';

  @override
  String get dateRange => 'Период';

  @override
  String get completedOrders => 'Выполненные заказы';

  @override
  String get grossSales => 'Общая выручка';

  @override
  String get commission => 'Комиссия платформы';

  @override
  String get netPayout => 'Чистая выплата';

  @override
  String get orderBreakdown => 'Разбивка заказов';

  @override
  String get noReportData => 'Нет данных за этот период';

  @override
  String get clientsTitle => 'Клиенты';

  @override
  String get clientsEmpty => 'Нет клиентов с активным согласием';

  @override
  String get clientDetail => 'Клиент';

  @override
  String get adherence => 'Соблюдение';

  @override
  String get diaryTab => 'Дневник';

  @override
  String get plansTab => 'Планы';

  @override
  String get sendPersonalPlan => 'Отправить личный план';

  @override
  String get planTitleLabel => 'Название плана';

  @override
  String get planDaysLabel => 'Дни / блюда';

  @override
  String get sendPlan => 'Отправить план';

  @override
  String get planSent => 'План отправлен клиенту';

  @override
  String get consultationsTitle => 'Консультации';

  @override
  String get upcoming => 'Предстоящие';

  @override
  String get completed => 'Завершённые';

  @override
  String get completeConsultation => 'Завершить';

  @override
  String get cancelConsultation => 'Отменить';

  @override
  String get consultationCompleted => 'Консультация завершена';

  @override
  String get consultationCancelled => 'Консультация отменена';

  @override
  String get pricing => 'Стоимость и о себе';

  @override
  String get employeesTitle => 'Сотрудники';

  @override
  String seatsUsed(int used, int total) {
    return 'Занято $used/$total мест';
  }

  @override
  String budgetPerMember(String budget) {
    return '$budget/мес на сотрудника';
  }

  @override
  String get addEmployee => 'Добавить сотрудника';

  @override
  String get editEmployee => 'Изменить сотрудника';

  @override
  String get employeeName => 'Имя сотрудника';

  @override
  String get monthlyBudget => 'Месячный бюджет (сум)';

  @override
  String get removeEmployee => 'Удалить сотрудника';

  @override
  String get removeEmployeeConfirm => 'Удалить этого сотрудника?';

  @override
  String get employeeSaved => 'Сотрудник сохранён';

  @override
  String get noEmployees => 'Сотрудников пока нет';

  @override
  String get bulkOrderTitle => 'Массовый заказ';

  @override
  String get chooseKitchen => 'Выберите кухню';

  @override
  String get quantity => 'Количество';

  @override
  String get deliveryDate => 'Дата доставки';

  @override
  String get recurrence => 'Повторение';

  @override
  String get recurOnce => 'Один раз';

  @override
  String get recurDaily => 'Ежедневно';

  @override
  String get recurWeekly => 'Еженедельно';

  @override
  String get costPreview => 'Ориентировочная стоимость';

  @override
  String get budgetWarning => 'Превышает бюджет';

  @override
  String get placeBulkOrder => 'Оформить заказ';

  @override
  String get bulkOrderPlaced => 'Массовый заказ запланирован';

  @override
  String get schedulesTitle => 'Расписания';

  @override
  String get noSchedules => 'Расписаний нет';

  @override
  String get downloadInvoice => 'Скачать CSV-счёт';

  @override
  String get invoiceReady => 'Счёт готов';

  @override
  String get analyticsTitle => 'Аналитика';

  @override
  String get registeredUsers => 'Зарегистрировано';

  @override
  String get mau => 'Активные за месяц (MAU)';

  @override
  String get activePremium => 'Активный Premium';

  @override
  String get mrr => 'MRR';

  @override
  String get mrrBreakdown => 'Структура MRR';

  @override
  String get subscriptionsRevenue => 'Подписки';

  @override
  String get commissionRevenue => 'Комиссии';

  @override
  String get b2bRevenue => 'B2B';

  @override
  String get consultationsRevenue => 'Консультации';

  @override
  String get completedOrdersKpi => 'Завершённые заказы';

  @override
  String get gmv => 'GMV';

  @override
  String get avgOrderValue => 'Средний чек';

  @override
  String get retentionTitle => 'Когорты удержания';

  @override
  String get planAdherence => 'Соблюдение плана';

  @override
  String get photoCorrectionRate => 'Частота правок фото AI';

  @override
  String get portionAccuracyRate => 'Точность порций';

  @override
  String get canonicalDishes => 'Базовые блюда';

  @override
  String get addDishAdmin => 'Добавить блюдо';

  @override
  String get searchDishesAdmin => 'Поиск блюд';

  @override
  String get addAliases => 'Синонимы (через запятую)';

  @override
  String get prepMinutes => 'Время готовки (мин)';

  @override
  String get categoryLabel => 'Категория';

  @override
  String get kcalPer100Label => 'Ккал на 100 г';

  @override
  String get proteinPer100 => 'Белки на 100 г';

  @override
  String get fatPer100 => 'Жиры на 100 г';

  @override
  String get carbsPer100 => 'Углеводы на 100 г';

  @override
  String get portionUnitLabel => 'Единица порции';

  @override
  String get portionGramsLabel => 'Вес порции (г)';

  @override
  String get verifiedToggle => 'Проверено диетологом';

  @override
  String get tagsLabel => 'Теги';

  @override
  String get approve => 'Одобрить';

  @override
  String get archive => 'В архив';

  @override
  String get exportJson => 'Экспорт JSON';

  @override
  String get exportCsv => 'Экспорт CSV';

  @override
  String get importFile => 'Импорт';

  @override
  String get moderationQueue => 'Очередь модерации';

  @override
  String get partnersTitle => 'Партнёры';

  @override
  String get suspend => 'Приостановить';

  @override
  String get suspendConfirm => 'Приостановить этого партнёра?';

  @override
  String get statusActive => 'Активен';

  @override
  String get statusPendingAdmin => 'Ожидает';

  @override
  String get statusSuspended => 'Приостановлен';

  @override
  String get commissionBps => 'Комиссия (б.п.)';

  @override
  String commissionPreview(String percent) {
    return 'Ставка: $percent%';
  }

  @override
  String get suspiciousItems => 'Подозрительные позиции меню';

  @override
  String get deliveryZonesTitle => 'Зоны доставки';

  @override
  String get addZone => 'Добавить зону';

  @override
  String get zoneName => 'Название зоны';

  @override
  String get deliveryFeeLabel => 'Стоимость доставки (сум)';

  @override
  String get adminSettingsTitle => 'Настройки платформы';

  @override
  String get premiumPriceLabel => 'Цена Premium (сум)';

  @override
  String get pilotGateToggle => 'Режим закрытой беты';

  @override
  String get inviteCodesTitle => 'Инвайт-коды';

  @override
  String get createInvite => 'Создать инвайт-код';

  @override
  String get inviteCode => 'Код';

  @override
  String get maxUses => 'Макс. использований';

  @override
  String get usedCount => 'Использовано';

  @override
  String get activeInvite => 'Активен';

  @override
  String get saveSettings => 'Сохранить настройки';

  @override
  String get settingsSaved => 'Настройки сохранены';

  @override
  String get overviewTitle => 'Обзор';

  @override
  String get subscriptionsCount => 'Подписки';

  @override
  String get consultationsCount => 'Консультации';

  @override
  String get b2bAccounts => 'B2B-аккаунты';

  @override
  String get noData => 'Нет данных';

  @override
  String get confirmAction => 'Подтвердить действие?';

  @override
  String get deleteConfirm => 'Удалить эту запись?';

  @override
  String get savedSuccess => 'Сохранено';

  @override
  String get comingSoon => 'Скоро';

  @override
  String get invalidCode => 'Неверный код';

  @override
  String get contactRequired => 'Введите email или номер телефона';

  @override
  String get forgotPasswordInfo => 'Сброс пароля скоро появится.';

  @override
  String get showPassword => 'Показать пароль';

  @override
  String get hidePassword => 'Скрыть пароль';

  @override
  String get sending => 'Отправка...';

  @override
  String get phoneOrEmail => 'Телефон или email';

  @override
  String get verifying => 'Проверка...';

  @override
  String get yourDetails => 'Ваши данные';

  @override
  String get notProvided => 'Не указано';

  @override
  String get historyDays7 => '7 дней';

  @override
  String get historyDays14 => '14 дней';

  @override
  String get historyDays30 => '30 дней';

  @override
  String get historyChartKcal => 'Калории';

  @override
  String get historyChartWater => 'Вода';

  @override
  String get historyChartWeight => 'Вес';

  @override
  String get averageKcal => 'Среднее';

  @override
  String get targetShort => 'Норма';

  @override
  String get noWaterLogs => 'Записей о воде нет';

  @override
  String get editGrams => 'Изменить количество';

  @override
  String get savedEntry => 'Запись обновлена';

  @override
  String get quickAddDishTab => 'Блюда';

  @override
  String get quickAddManualTab => 'Вручную';

  @override
  String get chooseFromRecent => 'Выбрать из недавних';

  @override
  String get noRecent => 'Нет недавних записей';

  @override
  String get allergenFilterHint => 'Напр.: Орехи, Молоко, Яйца';

  @override
  String get allergenTag => 'Аллерген';

  @override
  String get fiber => 'Клетчатка';

  @override
  String get recipeIngredients => 'Ингредиенты';

  @override
  String get recipePreview => 'Пищевая ценность';

  @override
  String get noIngredientsYet => 'Ингредиенты ещё не добавлены';

  @override
  String get stepHint => 'Описание шага';

  @override
  String get optionalNote => 'Примечание (необязательно)';

  @override
  String get photoAnalyze => 'Анализировать';

  @override
  String get photoRetry => 'Повторить';

  @override
  String get photoManualFallback => 'Ввести вручную';

  @override
  String get photoSourceNote => 'Добавлено через Фото AI';

  @override
  String get goToPlan => 'К плану';

  @override
  String get todayPlanEmpty => 'На сегодня нет запланированных блюд';

  @override
  String get mealPlanAdd => 'Добавить в план';

  @override
  String get planItemSwapped => 'Блюдо заменено';

  @override
  String get planSourceToggled => 'Источник обновлён';

  @override
  String get planSourceLabel => 'Источник';

  @override
  String get basketTitle => 'Корзина';

  @override
  String get cartEmptyCta => 'К заказам';

  @override
  String get addMoreItems => 'Добавить ещё';

  @override
  String get orderConfirmedBody => 'Ваш заказ получен и передан на кухню.';

  @override
  String deliveryFeeFrom(String price) {
    return 'Доставка: $price';
  }

  @override
  String get loginDemoFill => 'Заполнить демо-данными';

  @override
  String get todayButton => 'Сегодня';

  @override
  String get noDiaryForDay => 'Нет записей за этот день';

  @override
  String overKcal(String kcal) {
    return 'Превышение на $kcal';
  }

  @override
  String get seasonAllYear => 'Круглый год';

  @override
  String get seasonSummer => 'Летний';

  @override
  String get seasonWinter => 'Зимний';

  @override
  String get seasonSpring => 'Весенний';

  @override
  String get localSeasonal => 'Сезонный продукт';

  @override
  String get addFavorite => 'В избранное';

  @override
  String get planDayRegenerate => 'Пересобрать день';

  @override
  String get kcalPer100g => 'На 100 г';

  @override
  String get cartOtherKitchen =>
      'В корзине есть блюда из другой кухни. Заменить?';

  @override
  String get emptyCartTitle => 'Корзина пуста';

  @override
  String get emptyCartBody =>
      'Откройте для себя полезные блюда от кухонь-партнёров.';

  @override
  String get browseMenu => 'Открыть меню';

  @override
  String get clearCart => 'Очистить корзину';

  @override
  String get orderDetails => 'Детали заказа';

  @override
  String get orderNumber => 'Номер заказа';

  @override
  String get orderDate => 'Дата';

  @override
  String get orderTotal => 'Итого оплачено';

  @override
  String get orderSupportTitle => 'Связаться с кухней';

  @override
  String get orderSupportHint => 'Опишите ваш вопрос или проблему';

  @override
  String get sendNote => 'Отправить';

  @override
  String get zoneFee => 'Стоимость доставки';

  @override
  String get deliveryEta => 'Время доставки';

  @override
  String get reviewTitle => 'Оценить заказ';

  @override
  String get ratingLabel => 'Оценка';

  @override
  String get reviewDone => 'Отзыв отправлен';

  @override
  String get orderDeliveredTitle => 'Заказ доставлен';

  @override
  String get orderActiveTitle => 'Заказ в пути';

  @override
  String get orderCancelledTitle => 'Заказ отменён';

  @override
  String get orderRejectedTitle => 'Кухня отклонила заказ';

  @override
  String orderLineQty(int qty) {
    return '$qty шт';
  }

  @override
  String get orderMetaAddress => 'Адрес';

  @override
  String get orderMetaWindow => 'Время доставки';

  @override
  String get orderMetaPayment => 'Способ оплаты';

  @override
  String get profileDishes => 'База блюд';

  @override
  String get profileMyRecipes => 'Мои рецепты';

  @override
  String get profileOrders => 'Мои заказы';

  @override
  String get profileWeight => 'История веса';

  @override
  String get profileTargets => 'Дневная норма';

  @override
  String get profileDietitians => 'Диетологи';

  @override
  String get appearanceScaleTitle => 'Вид и размер';

  @override
  String get appearanceScaleSubtitle => 'Настройте размер текста и элементов';

  @override
  String get fontScaleLabel => 'Размер текста';

  @override
  String get uiScaleLabel => 'Размер элементов';

  @override
  String get followSystemFont => 'Следовать системному размеру шрифта';

  @override
  String get followSystemFontCaption =>
      'Системная настройка объединяется с масштабом приложения и безопасно ограничивается.';

  @override
  String get scalePresetSmall => 'Маленький';

  @override
  String get scalePresetStandard => 'Стандарт';

  @override
  String get scalePresetLarge => 'Крупный';

  @override
  String get scalePresetXLarge => 'Очень крупный';

  @override
  String get scalePresetCompact => 'Компактный';

  @override
  String get scalePresetWide => 'Широкий';

  @override
  String get resetScaleSettings => 'Сбросить настройки';

  @override
  String get scalePreviewTitle => 'Лёгкий куриный плов';

  @override
  String get scalePreviewMacros => 'Белки 28 г · Жиры 11 г · Углеводы 45 г';

  @override
  String get scalePreviewEaten => 'Съедено';

  @override
  String get profileSubscription => 'Подписка';

  @override
  String get subscriptionFreeDesc =>
      'План на 1 день и базовый дневник питания.';

  @override
  String get subscriptionPremiumDesc => 'Все функции Premium активны.';

  @override
  String get aboutAge => 'Возраст';

  @override
  String get aboutGender => 'Пол';

  @override
  String get aboutHeight => 'Рост';

  @override
  String get aboutWeight => 'Вес';

  @override
  String get aboutGoal => 'Цель';

  @override
  String get aboutActivity => 'Активность';

  @override
  String get aboutHousehold => 'Семья';

  @override
  String yearsShort(int n) {
    return '$n лет';
  }

  @override
  String cmShort(int n) {
    return '$n см';
  }

  @override
  String kgShort(String value) {
    return '$value кг';
  }

  @override
  String waterTargetLabel(String value) {
    return 'Норма: $value';
  }

  @override
  String get weightLatest => 'Последний вес';

  @override
  String weightTrendDown(String value) {
    return 'Минус $value кг';
  }

  @override
  String weightTrendUp(String value) {
    return 'Плюс $value кг';
  }

  @override
  String get weightTrendFlat => 'Стабильно';

  @override
  String get dateRangeHint => 'Период';

  @override
  String get apply => 'Применить';

  @override
  String get invalidDate => 'Нельзя выбрать прошедшую дату';

  @override
  String get roleNameB2c => 'Пользователь';

  @override
  String get roleNameKitchen => 'Кухня';

  @override
  String get roleNameDietitian => 'Диетолог';

  @override
  String get roleNameB2b => 'B2B-организация';

  @override
  String get roleNameAdmin => 'Администратор';

  @override
  String get targetsSummary => 'Дневная норма';

  @override
  String get accountInfo => 'Данные аккаунта';

  @override
  String get navHome => 'Главная';

  @override
  String get stepHealthTitle => 'Показатели здоровья';

  @override
  String get healthStepTitle => 'Показатели здоровья';

  @override
  String get rolePortalUnavailable =>
      'Портал для этой роли пока недоступен в мобильном приложении.';

  @override
  String get healthStepSubtitle =>
      'Выберите состояния ниже для подбора лечебного стола.';

  @override
  String get healthConditionsLabel => 'Выберите имеющиеся состояния';

  @override
  String get healthConditionsHint => 'Можно выбрать несколько или пропустить.';

  @override
  String get healthNotesLabel => 'Дополнительно';

  @override
  String get healthNotesHint => 'Необязательно: операции или важные заметки';

  @override
  String get healthProfileTitle => 'Профиль здоровья';

  @override
  String get healthProfileEditTitle => 'Редактировать здоровье';

  @override
  String get healthConditionsEmpty => 'Хронических состояний не указано';

  @override
  String get healthSaved => 'Данные о здоровье сохранены';

  @override
  String get healthInfoLabel => 'Профиль здоровья и тела';

  @override
  String get noChronicConditions => 'Хронических заболеваний нет';

  @override
  String get medicationsShort => 'Лекарства';

  @override
  String get notesShort => 'Заметки';

  @override
  String get dietTableTitle => 'Диетические столы';

  @override
  String get dietTableSectionTitle => 'Ваш рекомендуемый стол';

  @override
  String get dietTableRecommended => 'Рекомендуется';

  @override
  String get dietTableAll => 'Все диетические столы';

  @override
  String get dietTablePreviewTitle => '15 столов Певзнера';

  @override
  String get dietTablePreviewSubtitle =>
      'Нажмите на блок, чтобы посмотреть разрешённые и запрещённые продукты.';

  @override
  String get dietTableIndications => 'Показания к применению';

  @override
  String get dietTableAllowed => 'Разрешённые продукты';

  @override
  String get dietTableAvoid => 'Исключить / ограничить';

  @override
  String get dietTableSampleMenu => 'Пример меню на день';

  @override
  String dietTableNumber(int number) {
    return 'Диетический стол №$number';
  }

  @override
  String get dietTableSubtitle => '15 клинических лечебных столов по Певзнеру';

  @override
  String get dietTableDisclaimer =>
      'Только для общей информации; лечебную диету согласуйте с врачом или диетологом.';

  @override
  String get dietTableBasedOn => 'На основе вашего профиля';

  @override
  String get dietTableFitForYou => 'Оптимальный выбор для вас';

  @override
  String dietTableCodeLabel(int number) {
    return '№$number';
  }

  @override
  String get dietTableOpen => 'Подробнее';

  @override
  String get dietTableAssignedToYou => 'Назначен вам';

  @override
  String get dietTableAllBlocks => 'Все столы';

  @override
  String get healthConditionDiabetes => 'Сахарный диабет';

  @override
  String get healthConditionHypertension => 'Гипертония / Сердце и сосуды';

  @override
  String get healthConditionUlcer => 'Язва желудка / 12-перстной кишки';

  @override
  String get healthConditionGastritis => 'Гастрит (сниженная кислотность)';

  @override
  String get healthConditionLiver => 'Болезни печени или желчного пузыря';

  @override
  String get healthConditionKidney => 'Хроническая болезнь почек';

  @override
  String get healthConditionKidneyFailure => 'Почечная недостаточность';

  @override
  String get healthConditionKidneyStones => 'Мочекаменная болезнь';

  @override
  String get healthConditionConstipation => 'Запоры';

  @override
  String get healthConditionDiarrhea =>
      'Диарея / острое расстройство кишечника';

  @override
  String get healthConditionRespiratory => 'Астма / болезни лёгких';

  @override
  String get healthConditionNervous => 'Нервная система / стресс';

  @override
  String get healthConditionInfection => 'Острая инфекция / температура';

  @override
  String get healthConditionObesity => 'Ожирение / избыточный вес';

  @override
  String get healthConditionOther => 'Другое состояние';

  @override
  String get healthConditionOtherHint => 'Опишите состояние';

  @override
  String get dietTable1Title => 'Язвенная болезнь и гиперацидный гастрит';

  @override
  String get dietTable1Desc =>
      'Щадящее питание без раздражителей для защиты слизистой желудка.';

  @override
  String get dietTable1Indications =>
      'Язва желудка или 12-перстной кишки, острый и гиперацидный гастрит.';

  @override
  String get dietTable1Allowed =>
      'Протёртые каши, курица и рыба на пару, яичный белок, овощные пюре, нежирные молочные продукты, подсушенный белый хлеб.';

  @override
  String get dietTable1Avoid =>
      'Острое, жареное, копчёное, крепкий чай, кофе, газированные напитки, сырые овощи, цитрусовые.';

  @override
  String get dietTable1SampleMenu =>
      'Завтрак: молочная рисовая каша. Обед: курица на пару и овощное пюре. Ужин: рыбные котлеты и картофельное пюре.';

  @override
  String get dietTable2Title => 'Гастрит (пониженная кислотность)';

  @override
  String get dietTable2Desc =>
      'Питание для мягкой стимуляции желудочной секреции и лёгкого пищеварения.';

  @override
  String get dietTable2Indications =>
      'Хронический гастрит с пониженной кислотностью, вялое пищеварение.';

  @override
  String get dietTable2Allowed =>
      'Отварное нежирное мясо и рыба, овощные супы, творог, кефир, яйца, мягкий сыр, фруктовые пюре.';

  @override
  String get dietTable2Avoid =>
      'Очень жирные и жареные блюда, копчёности, острые специи, свежая сдоба, алкоголь.';

  @override
  String get dietTable2SampleMenu =>
      'Завтрак: творог с бананом. Обед: овощной суп и отварная курица. Ужин: рыба на пару и гречка.';

  @override
  String get dietTable3Title => 'Запоры и атония кишечника';

  @override
  String get dietTable3Desc =>
      'Рацион с высоким содержанием клетчатки и жидкости для перистальтики кишечника.';

  @override
  String get dietTable3Indications =>
      'Хронические запоры, замедленный транзит кишечника.';

  @override
  String get dietTable3Allowed =>
      'Цельнозерновой хлеб, гречка, овсянка, овощи и фрукты, курага, чернослив, кефир, растительные масла.';

  @override
  String get dietTable3Avoid =>
      'Белый хлеб, сладости, избыток крепкого чая и кофе, жареная и жирная пища.';

  @override
  String get dietTable3SampleMenu =>
      'Завтрак: овсянка с яблоком. Обед: гречка, овощной салат и отварное мясо. Ужин: кефир и зелень.';

  @override
  String get dietTable4Title => 'Диарея / покой кишечника';

  @override
  String get dietTable4Desc =>
      'Краткосрочный мягкий рацион с низким содержанием клетчатки при раздражении кишечника.';

  @override
  String get dietTable4Indications =>
      'Острый энтероколит, диарея, расстройство пищеварения.';

  @override
  String get dietTable4Allowed =>
      'Рисовая каша на воде, отварная курица, яйца, подсушенный белый хлеб, печёное яблоко, нежирный йогурт.';

  @override
  String get dietTable4Avoid =>
      'Жирное, острое, жареное, цельное молоко, сырые овощи, соки, копчёности.';

  @override
  String get dietTable4SampleMenu =>
      'Завтрак: рисовая каша на воде. Обед: отварная курица и тост. Ужин: печёное яблоко и нежирный йогурт.';

  @override
  String get dietTable5Title => 'Заболевания печени и желчного пузыря';

  @override
  String get dietTable5Desc =>
      'Маложирные щадящие блюда, снижающие нагрузку на печень и желчевыводящие пути.';

  @override
  String get dietTable5Indications =>
      'Хронический гепатит, холецистит, дискинезия желчных путей.';

  @override
  String get dietTable5Allowed =>
      'Овощные супы, постное мясо и рыба, творог, лёгкие каши, тушёные и запечённые овощи, фрукты.';

  @override
  String get dietTable5Avoid =>
      'Жареное, жирное, острое, субпродукты, избыток желтков, газированные напитки.';

  @override
  String get dietTable5SampleMenu =>
      'Завтрак: гречка на молоке. Обед: овощной суп и курица на пару. Ужин: творог и печёное яблоко.';

  @override
  String get dietTable6Title => 'Почечная недостаточность';

  @override
  String get dietTable6Desc =>
      'Питание с контролем белка и натрия для снижения нагрузки на почки.';

  @override
  String get dietTable6Indications =>
      'Хроническая почечная недостаточность, тяжёлый нефрит.';

  @override
  String get dietTable6Allowed =>
      'Низкобелковые овощи, фрукты, рис, картофель, дозированное растительное масло, молочные продукты по согласованию с врачом.';

  @override
  String get dietTable6Avoid =>
      'Соль, копчёности, консервы, избыток мяса и рыбы, большое количество сухофруктов.';

  @override
  String get dietTable6SampleMenu =>
      'Завтрак: яблоко и малосольная каша. Обед: овощной суп и рис. Ужин: запечённый картофель с овощами.';

  @override
  String get dietTable7Title => 'Хроническая болезнь почек';

  @override
  String get dietTable7Desc =>
      'Сбалансированный рацион с ограничением соли для поддержки функции почек.';

  @override
  String get dietTable7Indications =>
      'Хронический нефрит, пиелонефрит без почечной недостаточности.';

  @override
  String get dietTable7Allowed =>
      'Постное мясо и рыба, творог, овощи и фрукты, рис, гречка, бессолевой хлеб.';

  @override
  String get dietTable7Avoid =>
      'Солёная, копчёная, консервированная и острая пища, жирное красное мясо, газировка.';

  @override
  String get dietTable7SampleMenu =>
      'Завтрак: творог и печёное яблоко. Обед: гречка и отварная курица. Ужин: овощной салат и рыба.';

  @override
  String get dietTable8Title => 'Снижение веса и коррекция ожирения';

  @override
  String get dietTable8Desc =>
      'Контролируемая калорийность с достаточным белком и высокой долей клетчатки.';

  @override
  String get dietTable8Indications =>
      'Избыточный вес, ожирение, безопасное снижение жировой массы.';

  @override
  String get dietTable8Allowed =>
      'Постное мясо и рыба, яйца, некрахмалистые овощи, ягоды, цельнозерновые продукты, нежирная молочка.';

  @override
  String get dietTable8Avoid =>
      'Сладости, сладкая газировка, жареное, фастфуд, белый хлеб и сдоба.';

  @override
  String get dietTable8SampleMenu =>
      'Завтрак: яйца и свежий салат. Обед: курица на пару и гречка. Ужин: рыба и овощи на пару.';

  @override
  String get dietTable9Title => 'Сахарный диабет и контроль глюкозы';

  @override
  String get dietTable9Desc =>
      'Низкогликемический рацион со сложными углеводами для стабильного уровня сахара.';

  @override
  String get dietTable9Indications =>
      'Сахарный диабет 2 типа, инсулинорезистентность, преддиабет.';

  @override
  String get dietTable9Allowed =>
      'Овощи, цельные крупы, постное мясо и рыба, яйца, орехи в меру, несладкие фрукты.';

  @override
  String get dietTable9Avoid =>
      'Сахар, кондитерские изделия, сладкие напитки, белый хлеб, выпечка, жареная пища, алкоголь.';

  @override
  String get dietTable9SampleMenu =>
      'Завтрак: творог и ягоды. Обед: курица на пару, гречка и салат. Ужин: рыба и овощи.';

  @override
  String get dietTable10Title => 'Сердце, сосуды и давление';

  @override
  String get dietTable10Desc =>
      'Кардиопротективный рацион с уменьшением соли, насыщенных жиров и холестерина.';

  @override
  String get dietTable10Indications =>
      'Гипертония, ишемическая болезнь сердца, атеросклероз.';

  @override
  String get dietTable10Allowed =>
      'Фрукты и овощи, морская и нежирная рыба, птица, бобовые, оливковое масло, цельнозерновые крупы.';

  @override
  String get dietTable10Avoid =>
      'Поваренная соль, копчёное и жирное мясо, сливочное масло, жареные блюда, сладости, газировка.';

  @override
  String get dietTable10SampleMenu =>
      'Завтрак: овсянка и яблоко. Обед: рыба на пару и салат. Ужин: чечевичный суп и цельнозерновой хлеб.';

  @override
  String get dietTable11Title => 'Дыхательная система и астма';

  @override
  String get dietTable11Desc =>
      'Противоаллергенный рацион для укрепления иммунитета без гистаминовых триггеров.';

  @override
  String get dietTable11Indications =>
      'Бронхиальная астма, хронические болезни лёгких, респираторная аллергия.';

  @override
  String get dietTable11Allowed =>
      'Нежирные молочные продукты, птица, рыба, овощи, гречка, овсянка, запечённые фрукты.';

  @override
  String get dietTable11Avoid =>
      'Мёд, орехи, цитрусовые триггеры, острые специи, копчёности, консервы, газировка.';

  @override
  String get dietTable11SampleMenu =>
      'Завтрак: овсяная каша. Обед: курица на пару и гречка. Ужин: запечённые овощи и рыба.';

  @override
  String get dietTable12Title => 'Нервная система и восстановление';

  @override
  String get dietTable12Desc =>
      'Богатый магнием и успокаивающий рацион для сна и устойчивости к стрессу.';

  @override
  String get dietTable12Indications =>
      'Хронический стресс, нервное истощение, нарушения сна.';

  @override
  String get dietTable12Allowed =>
      'Гречка, овсянка, орехи (в меру), банан, зелень, нежирные молочные продукты, рыба.';

  @override
  String get dietTable12Avoid =>
      'Крепкий чай и кофе, энергетики, алкоголь, острые и жареные блюда, сладости.';

  @override
  String get dietTable12SampleMenu =>
      'Завтрак: овсянка и банан. Обед: гречка и рыба на пару. Ужин: творог и запечённые овощи.';

  @override
  String get dietTable13Title => 'Острые инфекции и восстановление';

  @override
  String get dietTable13Desc =>
      'Лёгкое усвояемое питание и обильное питьё в период повышенной температуры.';

  @override
  String get dietTable13Indications =>
      'Острые инфекционные заболевания, лихорадка, восстановление после болезни.';

  @override
  String get dietTable13Allowed =>
      'Жидкие каши, лёгкие бульоны и овощные супы, отварная курица, компот, фруктовое пюре, обильное питьё.';

  @override
  String get dietTable13Avoid =>
      'Жирное, жареное, копчёное, острые специи, газированные напитки, алкоголь.';

  @override
  String get dietTable13SampleMenu =>
      'Завтрак: рисовая каша. Обед: курино-овощной суп. Ужин: овощное пюре и фруктовый компот.';

  @override
  String get dietTable14Title => 'Мочекаменная болезнь';

  @override
  String get dietTable14Desc =>
      'Водный режим и баланс рациона, ограничивающий продукты, формирующие камни.';

  @override
  String get dietTable14Indications =>
      'Мочекаменная болезнь, уролитиаз, повышенная мочевая кислота.';

  @override
  String get dietTable14Allowed =>
      'Обильная вода (2–2,5 л), овощи, фрукты, рис, гречка, нежирные молочные продукты.';

  @override
  String get dietTable14Avoid =>
      'Продукты с высоким содержанием оксалатов (шпинат, шоколад), солёное, копчёное, крепкий чай, субпродукты.';

  @override
  String get dietTable14SampleMenu =>
      'Завтрак: овсянка и яблоко. Обед: овощной суп и отварная курица. Ужин: рис и овощи на пару.';

  @override
  String get dietTable15Title => 'Сбалансированное питание';

  @override
  String get dietTable15Desc =>
      'Полноценный повседневный рацион для здоровых взрослых без строгих ограничений.';

  @override
  String get dietTable15Indications =>
      'Поддержание здоровья, здоровый образ жизни, баланс веса.';

  @override
  String get dietTable15Allowed =>
      'Овощи, фрукты, цельнозерновые крупы, нежирные источники белка, молочные продукты, полезные растительные масла.';

  @override
  String get dietTable15Avoid =>
      'Избыток сахара, сладкая газировка, блюда во фритюре, алкоголь.';

  @override
  String get dietTable15SampleMenu =>
      'Завтрак: творог и фрукты. Обед: курица, гречка и салат. Ужин: рыба и овощи на пару.';

  @override
  String get restrictionDairy => 'Молочные продукты';

  @override
  String get targetWeightRulerLabel => 'Целевой вес (кг)';

  @override
  String get bmiStatusUnderweight => 'Дефицит веса';

  @override
  String get bmiStatusNormal => 'Нормальный вес';

  @override
  String get bmiStatusOverweight => 'Избыточный вес';

  @override
  String get bmiStatusObese => 'Ожирение';

  @override
  String suggestedPlanForYou(String goal) {
    return 'План по вашему ИМТ: $goal';
  }

  @override
  String get noHealthConditionsLabel => 'Проблем со здоровьем нет';

  @override
  String get aiConclusionTitle => 'AI-вывод и диета';

  @override
  String get aiAnalyzingLabel =>
      'AI анализирует ваш вес, состояние и предпочтения...';

  @override
  String get aiMemoryTitle => 'Память AI';

  @override
  String get aiMemorySubtitle => 'Факты и предпочтения, которые помнит AI';

  @override
  String get aiMemoryIntro =>
      'AI-помощник сохраняет на этом устройстве предпочтения, аллергии, привычки и факты о здоровье, упомянутые в чате, и учитывает их в следующих ответах.';

  @override
  String get aiMemoryProfileSummaryTitle => 'Данные профиля';

  @override
  String aiMemorySavedTitle(int count) {
    return 'Сохранённые заметки ($count)';
  }

  @override
  String get aiMemoryEmptyTitle => 'Личных заметок пока нет';

  @override
  String get aiMemoryEmptyMessage =>
      'Добавьте привычки, предпочтения или напоминания. Важные детали из чата сохраняются автоматически.';

  @override
  String get aiMemoryAdd => 'Добавить заметку';

  @override
  String get aiMemoryEditTitle => 'Редактировать память';

  @override
  String get aiMemoryDeleteTitle => 'Удалить память';

  @override
  String get aiMemoryHint => 'Например: после 20:00 не ем сладкое и хлеб';

  @override
  String get aiMemoryCategory => 'Категория';

  @override
  String get aiMemorySavedToast => 'Заметка сохранена';

  @override
  String get aiMemoryUpdatedToast => 'Заметка обновлена';

  @override
  String get aiMemoryDeletedToast => 'Заметка удалена';

  @override
  String aiMemoryUpdatedOn(String date) {
    return 'Обновлено: $date';
  }

  @override
  String get aiMemoryCategoryDislike => 'Не нравится';

  @override
  String get aiMemoryCategoryLike => 'Нравится';

  @override
  String get aiMemoryCategoryAllergy => 'Аллергия';

  @override
  String get aiMemoryCategoryDietHabit => 'Пищевая привычка';

  @override
  String get aiMemoryCategoryHealthFact => 'Факт о здоровье';

  @override
  String get aiMemoryCategoryGeneral => 'Общее';

  @override
  String get chatErrorOffline =>
      'Нет подключения к интернету. Проверьте соединение и попробуйте снова.';

  @override
  String get chatErrorTimeout =>
      'Запрос занял слишком много времени. Попробуйте снова при медленном соединении.';

  @override
  String get chatErrorRateLimit =>
      'Слишком много запросов. Попробуйте снова чуть позже.';

  @override
  String get chatErrorServer => 'Ошибка сервера. Попробуйте снова позже.';

  @override
  String get chatErrorEmptyResponse =>
      'AI вернул пустой или заблокированный ответ. Попробуйте снова.';

  @override
  String get chatErrorParse =>
      'Не удалось прочитать ответ AI. Попробуйте снова.';

  @override
  String get themeLabel => 'Тема';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Чёрная';

  @override
  String get themeSystem => 'Системная';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageRussian => 'Русский';

  @override
  String get chatClearHistory => 'Очистить чат';

  @override
  String get welcomeNewYearBadge => '2027';

  @override
  String get welcomeHeroTitle => 'Питайтесь с пользой для здоровья';

  @override
  String get welcomeHeroSubtitle =>
      'Узбекские блюда, врачебные столы и личный AI-помощник — всё подстроено под ваш ритм.';

  @override
  String get welcomeTrustPevzner => '15 столов Певзнера';

  @override
  String get welcomeTrustDishes => '48+ национальных блюд';

  @override
  String get welcomeTrustAi => 'AI-контроль питания';

  @override
  String get welcomePrimaryCta => 'Начать';

  @override
  String get welcomeDemoQuickLabel => 'Демо-аккаунты';

  @override
  String get welcomePlanPreviewTitle => 'Личный план на день';

  @override
  String get welcomeKicker => 'Новый год — новая привычка';

  @override
  String get welcomeEditorialTitle => 'Питайтесь с пользой для здоровья';

  @override
  String get welcomeEditorialBody =>
      'Узбекские блюда, врачебные столы и личный AI-помощник — всё подстроено под ваш ритм.';

  @override
  String get welcomeStartCta => 'Начать';

  @override
  String get welcomeSignInCta => 'Войти в аккаунт';

  @override
  String get welcomeQuickDemoTrigger => 'Быстрый демо-вход';

  @override
  String get welcomeDemoSheetTitle => 'Демо-аккаунты';

  @override
  String get chatNewThread => 'Новый чат';

  @override
  String get chatConversations => 'Диалоги';

  @override
  String get chatNoConversations => 'Сохранённых диалогов пока нет';

  @override
  String get chatMedicineRefusal =>
      'Nutri AI не назначает и не рекомендует лекарства — по вопросам препаратов обратитесь к врачу.';

  @override
  String get chatSafetyPrecaution =>
      'Предосторожность: учитывайте индивидуальную переносимость и аллергии; при заболеваниях проконсультируйтесь с врачом.';

  @override
  String get unitKcal => 'ккал';

  @override
  String get unitGram => 'г';

  @override
  String get unitMilliliter => 'мл';

  @override
  String get unitKilogram => 'кг';

  @override
  String get unitLiter => 'л';

  @override
  String get ingredientCatMeatFish => 'Мясо и рыба';

  @override
  String get ingredientCatEggsDairy => 'Яйца и молочные продукты';

  @override
  String get ingredientCatGrains => 'Крупы и крахмал';

  @override
  String get ingredientCatLegumes => 'Бобовые';

  @override
  String get ingredientCatVegetables => 'Овощи';

  @override
  String get ingredientCatGreens => 'Зелень и специи';

  @override
  String get ingredientCatFruits => 'Фрукты';

  @override
  String get ingredientCatOilsFats => 'Масла и жиры';

  @override
  String get ingredientCatNuts => 'Орехи';

  @override
  String get ingredientCatBeverages => 'Напитки';

  @override
  String get ingredientCatSpicesSweets => 'Сладости и специи';

  @override
  String get ingredientCatOther => 'Другое';

  @override
  String get ingredientsSearchHint => 'Поиск ингредиента (uz, ru, en)';

  @override
  String get ingredientsSearchEmptyTitle => 'Ингредиент не найден';

  @override
  String get ingredientsSearchEmptyBody =>
      'Попробуйте другое название или очистите поиск.';

  @override
  String get ingredientsResetSearch => 'Очистить поиск';

  @override
  String get ingredientsClearSelection => 'Очистить';

  @override
  String ingredientsSelectedCount(String count) {
    return 'Выбрано: $count';
  }

  @override
  String get ingredientsUnmatchedTitle => 'Нет в каталоге';

  @override
  String get ingredientsUnmatchedHint =>
      'Этих названий нет в каталоге, выберите их вручную.';

  @override
  String ingredientsMixCta(String count) {
    return 'Смешать ($count)';
  }

  @override
  String get ingredientsMixEmptySelection =>
      'Сначала выберите хотя бы один ингредиент.';

  @override
  String get aiActionConfirm => 'Добавить в дневник';

  @override
  String get aiActionEdit => 'Редактировать';

  @override
  String get aiActionDismiss => 'Отклонить';

  @override
  String get aiActionLogged => 'Добавлено в дневник';

  @override
  String get aiActionUndo => 'Отменить';

  @override
  String get aiActionWaterLogged => 'Записано';

  @override
  String get aiActionEditTitle => 'Редактировать запись';

  @override
  String get aiActionMealSlot => 'Приём пищи';

  @override
  String get aiActionAmountGrams => 'Количество (г)';

  @override
  String get aiActionAmountMl => 'Вода (мл)';

  @override
  String get aiActionSave => 'Сохранить';

  @override
  String get aiActionReady => 'Подтвердить добавление в дневник?';

  @override
  String get aiActionLogFailed =>
      'Не удалось добавить в дневник. Попробуйте снова.';

  @override
  String get aiActionUndone => 'Запись удалена';

  @override
  String get aiActionDismissed => 'Отклонено';

  @override
  String get aiActionLogging => 'Сохранение...';

  @override
  String get aiActionWaterTitle => 'Записать воду';

  @override
  String get aiActionMealTitle => 'Добавить блюдо в дневник';

  @override
  String get aiActionNoItems => 'Недостаточно данных для записи.';

  @override
  String get aiIngredientBridgeTitle => 'Ингредиенты';

  @override
  String aiIngredientBridgeUnmatched(String terms) {
    return 'Нет в каталоге: $terms';
  }

  @override
  String aiIngredientBridgeOpen(String count) {
    return 'Открыть в ингредиентах ($count)';
  }

  @override
  String get aiIngredientBridgeNoMatch => 'Подходящие ингредиенты не найдены.';

  @override
  String get ingredientsPlanPreselected => 'Ингредиенты из плана выбраны';
}
