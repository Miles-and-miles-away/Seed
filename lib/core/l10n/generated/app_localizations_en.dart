// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Seed';

  @override
  String get appTagline => 'Grow your sustainability habits';

  @override
  String get navHome => 'Home';

  @override
  String get navProgress => 'Progress';

  @override
  String get navLogAction => 'Action';

  @override
  String get navMascot => 'Mascot';

  @override
  String get navExplore => 'Explore';

  @override
  String get navProfile => 'Profile';

  @override
  String get navSettings => 'Settings';

  @override
  String get authLogin => 'Log In';

  @override
  String get authRegister => 'Sign Up';

  @override
  String get authLogout => 'Log Out';

  @override
  String get authLogoutConfirm =>
      'Log out of Seed? You need to log in again to use the app.';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authConfirmPassword => 'Confirm Password';

  @override
  String get authForgotPassword => 'Forgot Password?';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authContinueWithApple => 'Continue with Apple';

  @override
  String get authOrDivider => 'or';

  @override
  String homeWelcome(String name) {
    return 'Welcome back, $name!';
  }

  @override
  String get homeLogAction => 'Log Action';

  @override
  String get homeRecentActions => 'Recent Actions';

  @override
  String get homeNoActions => 'No actions logged yet. Start your journey!';

  @override
  String get actionLogTitle => 'Log an Action';

  @override
  String get actionSearchHint => 'Search actions...';

  @override
  String actionLogged(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: 'Action logged! $pointsString points earned',
      one: 'Action logged! 1 point earned',
    );
    return '$_temp0';
  }

  @override
  String get actionLogging => 'Logging your action...';

  @override
  String get noActionsFound => 'No actions found';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get actionLogAllActions => 'All actions';

  @override
  String get actionHistoryTitle => 'Action History';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get addNoteOptional => 'Add a note (optional)';

  @override
  String get noteHint => 'e.g., Used my own bag at the store';

  @override
  String pointsLabel(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString points',
      one: '$countString point',
    );
    return '$_temp0';
  }

  @override
  String levelLabel(int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return 'Level $levelString';
  }

  @override
  String levelReached(int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return 'You reached Level $levelString!';
  }

  @override
  String stageWithLevel(String stage, int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return '$stage (Level $levelString)';
  }

  @override
  String co2Saved(String amount) {
    return '$amount CO2e saved';
  }

  @override
  String co2LifetimeAmount(String amount) {
    return '$amount, lifetime total only';
  }

  @override
  String get co2LifetimeNote =>
      'This saving covers a year or more. It counts in your lifetime total, not in today\'s saving.';

  @override
  String mascotName(String name) {
    return '$name';
  }

  @override
  String get mascotRename => 'Rename';

  @override
  String mascotEvolution(int stage) {
    final intl.NumberFormat stageNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String stageString = stageNumberFormat.format(stage);

    return 'Evolution Stage $stageString';
  }

  @override
  String get mascotSelectionTitle => 'Choose Your Companion';

  @override
  String get mascotSelectionSubtitle =>
      'This little friend will grow with you on your sustainability journey!';

  @override
  String get mascotNameLabel => 'Give your companion a name';

  @override
  String get mascotNameHint => 'e.g., Sprouty, Leafy, Bud...';

  @override
  String get mascotNameRequired => 'Please enter a name';

  @override
  String get mascotNameTooLong => 'Name must be 20 characters or less';

  @override
  String get mascotSelectionConfirm => 'Let\'s Grow Together!';

  @override
  String get evolutionTitle => 'Evolution!';

  @override
  String get evolutionSubtitle => 'Your companion has grown stronger!';

  @override
  String evolutionLearnedGiggle(String name) {
    return '$name can now giggle!';
  }

  @override
  String evolutionLearnedSpores(String name) {
    return '$name can now giggle and puff out spores!';
  }

  @override
  String evolutionLearnedFish(String name) {
    return '$name\'s fish can now dart around!';
  }

  @override
  String get evolutionContinue => 'Amazing!';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileStats => 'Statistics';

  @override
  String get profileTotalActions => 'Total Actions';

  @override
  String get profileTotalCO2 => 'Total CO2e Saved';

  @override
  String get profileMemberSince => 'Member Since';

  @override
  String profileMemberSinceDate(String date) {
    return 'Member since $date';
  }

  @override
  String get profileCurrentStreak => 'Current Streak';

  @override
  String get profileLongestStreak => 'Longest Streak';

  @override
  String profileNextLevel(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return '$pointsString pts to next level';
  }

  @override
  String profileDaysActive(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$daysString days',
      one: '$daysString day',
    );
    return '$_temp0';
  }

  @override
  String profileEvolutionStage(int stage) {
    final intl.NumberFormat stageNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String stageString = stageNumberFormat.format(stage);

    return 'Evolution Stage $stageString';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsHaptics => 'Haptic feedback';

  @override
  String get settingsHapticsSubtitle => 'Vibrate on logs and celebrations';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsSubscription => 'Subscription';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsPrivacy => 'Privacy Policy';

  @override
  String get settingsTerms => 'Terms of Service';

  @override
  String get subscriptionFree => 'Free';

  @override
  String get subscriptionPremium => 'Premium';

  @override
  String get subscriptionUpgrade => 'Upgrade to Premium';

  @override
  String get categoryRecycling => 'Recycling';

  @override
  String get categoryTransport => 'Transport';

  @override
  String get categoryFood => 'Food';

  @override
  String get categoryEnergy => 'Energy';

  @override
  String get categoryConsumption => 'Consumption';

  @override
  String get categoryWater => 'Water';

  @override
  String get categoryCommunity => 'Community';

  @override
  String get categoryAdvocacy => 'Advocacy';

  @override
  String get categoryLearning => 'Learning';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get loadingLabel => 'Loading';

  @override
  String get startupFailed =>
      'Seed could not start. Close the app and open it again.';

  @override
  String get errorNetwork => 'No internet connection.';

  @override
  String get errorAuth => 'Authentication failed. Please try again.';

  @override
  String get errorOpenLink => 'Could not open link.';

  @override
  String get errorActionTooSoon => 'Please wait a few seconds between actions.';

  @override
  String get errorActionRejected =>
      'This action could not be logged. Wait a few seconds and try again. If it fails again, check that your device\'s date and time are set automatically.';

  @override
  String errorSavingTooLarge(String limit) {
    return 'A saving above $limit is too large to log as one action. Check the distances and amounts.';
  }

  @override
  String get errorLogActionOffline =>
      'Cannot log an action while offline. Check your connection and try again.';

  @override
  String get errorAuthEmailInUse =>
      'An account already exists with this email address.';

  @override
  String get errorAuthInvalidEmail => 'Please enter a valid email address.';

  @override
  String get errorAuthOperationNotAllowed =>
      'This sign-in method is not enabled. Please contact support.';

  @override
  String get errorAuthWeakPassword =>
      'Password is too weak. Please use at least 6 characters.';

  @override
  String get errorAuthUserDisabled =>
      'This account has been disabled. Please contact support.';

  @override
  String get errorAuthInvalidCredentials =>
      'Invalid email or password. Please try again.';

  @override
  String get errorAuthUserMismatch =>
      'That is a different account. Choose the account you use for Seed.';

  @override
  String get errorAuthRecentLogin =>
      'For your security, log out, log in again, and then retry.';

  @override
  String get errorAuthTooManyRequests =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get errorAuthNetwork =>
      'Network error. Please check your internet connection.';

  @override
  String get errorAuthSignInCancelled => 'Sign-in was cancelled.';

  @override
  String get errorAuthSignInOffline =>
      'Cannot sign in while offline. Check your connection and try again.';

  @override
  String get errorAuthAccountExistsWithDifferentCredential =>
      'An account already exists with this email using a different sign-in method.';

  @override
  String get errorAuthLinkExpired =>
      'This link has expired. Please request a new one.';

  @override
  String get errorAuthLinkInvalid =>
      'This link is invalid. Please request a new one.';

  @override
  String get buttonSave => 'Save';

  @override
  String get buttonCancel => 'Cancel';

  @override
  String get buttonConfirm => 'Confirm';

  @override
  String get buttonClose => 'Close';

  @override
  String get buttonRetry => 'Retry';

  @override
  String get buttonContinue => 'Continue';

  @override
  String get progressTitle => 'Progress';

  @override
  String get progressGoalsToday => 'goals today';

  @override
  String get progressGoalReached => 'Daily goal reached!';

  @override
  String get progressSunEmptyHint => 'Complete goals to grow your sun!';

  @override
  String get progressSetDailyGoal => 'Set Your Daily Goal';

  @override
  String get progressSetDailyGoalSubtitle =>
      'How many eco-friendly actions do you want to complete each day?';

  @override
  String get progressStartJourney => 'Start My Journey';

  @override
  String get progressTargetDescriptionEasy =>
      'A gentle start, perfect for beginners!';

  @override
  String get progressTargetDescriptionModerate =>
      'A balanced challenge, recommended for most users.';

  @override
  String get progressTargetDescriptionChallenge =>
      'Ambitious! You\'re committed to making an impact.';

  @override
  String get progressTargetDescriptionExpert =>
      'Expert level: you\'re a sustainability champion!';

  @override
  String get languageSettingsTitle => 'Language';

  @override
  String get languageSettingsDescription =>
      'Choose your preferred language. The app will update immediately.';

  @override
  String get languageSettingsNote =>
      'Some content from the action library may remain in its original language.';

  @override
  String get languageNameEnglish => 'English';

  @override
  String get languageNameSpanish => 'Spanish';

  @override
  String get languageNameJapanese => 'Japanese';

  @override
  String get languagePickerTitle => 'Choose your language';

  @override
  String get languagePickerHint =>
      'You can change this at any time in Settings.';

  @override
  String languageCurrentLabel(String language) {
    return 'Language: $language';
  }

  @override
  String settingsLanguageSubtitle(String language) {
    return '$language';
  }

  @override
  String get settingsAccountSubtitle => 'Email, password, delete account';

  @override
  String get settingsAboutSubtitle => 'Version, licenses, contact';

  @override
  String get accountSettingsTitle => 'Account';

  @override
  String get accountSettingsEmail => 'Email Address';

  @override
  String get accountSettingsChangeEmail => 'Change Email';

  @override
  String get accountSettingsChangePassword => 'Change Password';

  @override
  String get accountSettingsYourData => 'Your Data';

  @override
  String get accountSettingsExportData => 'Download My Data';

  @override
  String get accountSettingsExportDataSubtitle =>
      'A copy of everything Seed stores for your account';

  @override
  String get accountSettingsDeleteAccount => 'Delete Account';

  @override
  String get accountSettingsDeleteAccountWarning =>
      'This action cannot be undone. All your data will be permanently deleted.';

  @override
  String get accountSettingsDeleteConfirmTitle => 'Delete Account?';

  @override
  String get accountSettingsDeleteConfirmMessage =>
      'Are you sure you want to delete your account? This will permanently delete all your data including your mascot, action history, and progress.';

  @override
  String get accountSettingsDeleteConfirmButton => 'Delete My Account';

  @override
  String get accountSettingsCurrentEmail => 'Current email';

  @override
  String get accountSettingsNewEmail => 'New email';

  @override
  String get accountSettingsCurrentPassword => 'Current password';

  @override
  String get accountSettingsNewPassword => 'New password';

  @override
  String get accountSettingsConfirmNewPassword => 'Confirm new password';

  @override
  String get accountSettingsPasswordMismatch => 'Passwords do not match';

  @override
  String get accountSettingsEmailUpdated => 'Email updated successfully';

  @override
  String get accountSettingsEmailLinkSent =>
      'We sent a link to your new email address. Open it to finish the change.';

  @override
  String get accountSettingsPasswordUpdated => 'Password updated successfully';

  @override
  String get accountSettingsReauthRequired =>
      'Please re-enter your password to continue';

  @override
  String get accountSettingsProfile => 'Profile';

  @override
  String get accountSettingsDisplayName => 'Display Name';

  @override
  String get accountSettingsNotSet => 'Not set';

  @override
  String get accountSettingsDisplayNameUpdated =>
      'Display name updated successfully';

  @override
  String get accountSettingsDisplayNameRequired => 'Please enter a name';

  @override
  String get aboutSettingsTitle => 'About';

  @override
  String get aboutSettingsVersion => 'Version';

  @override
  String get aboutSettingsLicenses => 'Open Source Licenses';

  @override
  String get aboutSettingsPrivacy => 'Privacy Policy';

  @override
  String get aboutSettingsTerms => 'Terms of Service';

  @override
  String get streakMilestoneTitle => 'Amazing!';

  @override
  String streakMilestoneWeeks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString Week Streak!';
  }

  @override
  String streakMilestoneDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'You\'ve logged actions for $countString days in a row!';
  }

  @override
  String get streakMilestoneKeepGoing => 'Keep up the amazing work!';

  @override
  String get streakMilestoneContinue => 'Continue';

  @override
  String get streakBrokenTitle => 'Streak Broken';

  @override
  String get streakBrokenMessage => 'Don\'t worry! Start a new streak today.';

  @override
  String get streakBrokenStartNew => 'Start New Streak';

  @override
  String get mascotGreetingWelcome => 'Welcome back!';

  @override
  String mascotGreetingStreak(int count) {
    return '$count-day streak! Log an action to keep it.';
  }

  @override
  String get mascotGreetingNoStreak => 'Log an action to start a new streak.';

  @override
  String get mascotGreetingReturn => 'I\'m glad you\'re here.';

  @override
  String mascotRemembersGoal(String goal) {
    return 'I remember your goal: “$goal”';
  }

  @override
  String mascotCheerLongestStreak(int count) {
    return '$count days: your longest streak yet!';
  }

  @override
  String mascotCheerStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-day streak!',
      one: 'Streak started!',
    );
    return '$_temp0';
  }

  @override
  String get sortLabel => 'Sort';

  @override
  String sortButtonTooltip(String option) {
    return 'Sort: $option';
  }

  @override
  String get sortShuffle => 'Shuffle';

  @override
  String get sortAlphabeticalAZ => 'Name (A-Z)';

  @override
  String get sortAlphabeticalZA => 'Name (Z-A)';

  @override
  String get sortCo2HighToLow => 'CO2e (High to Low)';

  @override
  String get sortCo2LowToHigh => 'CO2e (Low to High)';

  @override
  String get sortPointsHighToLow => 'Points (High to Low)';

  @override
  String get sortPointsLowToHigh => 'Points (Low to High)';

  @override
  String get filterBySDG => 'Filter by SDG';

  @override
  String get allCategories => 'All';

  @override
  String get sdgYourImpact => 'Your Impact';

  @override
  String sdgActionsLogged(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString actions logged',
      one: '$countString action logged',
    );
    return '$_temp0';
  }

  @override
  String sdgCo2SavedForGoal(String amount) {
    return '$amount CO2e saved for this goal';
  }

  @override
  String get sdgRelatedActions => 'Related Actions';

  @override
  String get sdgViewAllActions => 'View All';

  @override
  String get sdgResources => 'Resources';

  @override
  String get sdgLearnOnlyExplanation =>
      'This goal addresses systemic issues that require collective action. While you can\'t log daily actions for it directly, learning about it helps you understand the bigger picture and find ways to contribute.';

  @override
  String get sdgWaysToContribute => 'Ways to Contribute';

  @override
  String get sdgNoActionsYet => 'No actions logged for this goal yet';

  @override
  String get learnOnlyBadge => 'Learn';

  @override
  String get learnOnlyTitle => 'Learn About This Action';

  @override
  String get learnOnlyDescription =>
      'This action supports broader sustainability goals. While it can\'t be logged directly, learning about it helps you understand the bigger picture.';

  @override
  String get learnOnlyRelatedSdgs => 'Related Goals';

  @override
  String get learnOnlyDismiss => 'Got It';

  @override
  String get settingsAnalytics => 'Share usage data';

  @override
  String get settingsPrivacySection => 'Privacy';

  @override
  String get settingsAnalyticsSubtitle =>
      'Help improve Seed by sharing anonymous usage data';

  @override
  String get privacyPolicyTitle => 'Privacy Policy';

  @override
  String get termsOfServiceTitle => 'Terms of Service';

  @override
  String legalLastUpdated(String date) {
    return 'Last updated: $date';
  }

  @override
  String get eggDiscoveryTitle => 'A Mysterious Egg!';

  @override
  String eggDiscoveryMessage(String mascotName) {
    return 'Overnight, a mysterious egg appeared beside $mascotName!';
  }

  @override
  String get eggDiscoverySubtitle =>
      'Log actions every day for 7 days to hatch it.';

  @override
  String eggDaysLeftHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Log actions on $count more days to hatch your egg.',
      one: 'Log actions on $count more day to hatch your egg.',
    );
    return '$_temp0 Miss a day and the count starts again.';
  }

  @override
  String eggHatchesIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your egg hatches in $count more days.',
      one: 'Your egg hatches in $count more day.',
    );
    return '$_temp0';
  }

  @override
  String get eggStreakResetMessage =>
      'You missed a day, so your egg\'s count started again.';

  @override
  String speciesUnlockHint(int level) {
    return 'When a companion reaches Level $level, you find an egg. A new companion hatches from it.';
  }

  @override
  String get eggDiscoveryDismiss => 'How exciting!';

  @override
  String get eggHatchingTitle => 'It\'s Hatching!';

  @override
  String get eggHatchingNamePrompt => 'Give your new companion a name';

  @override
  String get eggHatchingConfirm => 'Welcome!';

  @override
  String eggProgressLabel(int current, int total) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Day $currentString/$totalString';
  }

  @override
  String get mascotCollectionTitle => 'My Mascots';

  @override
  String get mascotSwitchConfirm => 'Switch Mascot?';

  @override
  String mascotSwitchConfirmBody(String name) {
    return 'Switch to $name?';
  }

  @override
  String get switchMascotButton => 'Switch';

  @override
  String get actionScienceTooltip => 'About this action';

  @override
  String get maxEvolutionTitle => 'Maximum Evolution!';

  @override
  String get maxEvolutionSubtitle =>
      'Your companion has reached their full potential!';

  @override
  String get maxEvolutionEggHint =>
      'Nurture your egg to discover a new companion!';

  @override
  String get maxEvolutionSwitchHint =>
      'Your companion is fully grown. Choose another one in My Mascots and help it grow!';

  @override
  String get sdgAboutGoal => 'About this Goal';

  @override
  String get sdgViewTargets => 'View targets';

  @override
  String get sdgTargetsTitle => 'UN Targets';

  @override
  String get notifDailyReminder => 'Daily challenge reminder';

  @override
  String get notifDailyReminderSubtitle =>
      'A nudge when today\'s eco-fact is still locked';

  @override
  String get notifReminderTime => 'Reminder time';

  @override
  String get notifReminderTitle => 'Today\'s eco-fact is waiting';

  @override
  String get notifReminderBody => 'Complete today\'s challenge to unlock it.';

  @override
  String get notifActionReminders => 'Action reminders';

  @override
  String get notifActionRemindersSubtitle => 'Reminders you set on actions';

  @override
  String get notifActionReminderBody =>
      'Your reminder for today. Tap to log it once it\'s done.';

  @override
  String get notifStyle => 'Notification style';

  @override
  String get notifStyleSubtitle =>
      'Sound, vibration and banners, in your phone\'s settings';

  @override
  String get notifBlocked =>
      'Notifications are off for Seed. Turn them on in your phone\'s settings.';

  @override
  String get notifBlockedTitle => 'Notifications are blocked';

  @override
  String get notifBlockedSubtitle =>
      'Tap to allow them in your phone\'s settings';

  @override
  String get notifOpenSettings => 'Open settings';

  @override
  String get reminderSheetTitle => 'Remind me';

  @override
  String get reminderSetTooltip => 'Set a reminder';

  @override
  String get reminderEditTooltip => 'Edit reminder';

  @override
  String get reminderPausedTooltip =>
      'Edit reminder (action reminders are off)';

  @override
  String get reminderDays => 'Days';

  @override
  String get reminderForever => 'Forever';

  @override
  String get reminderRepeat => 'Number of times';

  @override
  String reminderRepeatCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString times',
      one: '1 time',
    );
    return '$_temp0';
  }

  @override
  String get reminderFewer => 'Fewer times';

  @override
  String get reminderMore => 'More times';

  @override
  String reminderLastDay(String date) {
    return 'Last reminder: $date';
  }

  @override
  String get reminderSaved => 'Reminder saved';

  @override
  String reminderLimit(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'You can have up to $maxString action reminders.';
  }

  @override
  String reminderSummary(String days, String time, int hour) {
    final intl.NumberFormat hourNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String hourString = hourNumberFormat.format(hour);

    return '$days at $time';
  }

  @override
  String reminderSummaryUntil(String days, String time, int hour, String date) {
    final intl.NumberFormat hourNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String hourString = hourNumberFormat.format(hour);

    return '$days at $time, until $date';
  }

  @override
  String get reminderDaySeparator => ', ';

  @override
  String get reminderManage => 'Manage';

  @override
  String get remindersTitle => 'Reminders';

  @override
  String get reminderManageTitle => 'Manage reminders';

  @override
  String get reminderManageSubtitle => 'Daily challenge and action reminders';

  @override
  String reminderListIntro(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Set a reminder with the bell on any action, up to $maxString. Tap one to change or delete it.';
  }

  @override
  String get reminderListEmpty => 'No action reminders yet.';

  @override
  String get reminderEveryDay => 'Every day';

  @override
  String get settingsPreferences => 'Preferences';

  @override
  String settingsVersionFormat(String version) {
    return 'Version $version';
  }

  @override
  String get settingsErrorLoading => 'Error loading settings';

  @override
  String get settingsSupport => 'Support';

  @override
  String get settingsFeedback => 'Send Feedback';

  @override
  String get settingsFeedbackSubtitle => 'Report a bug or share your thoughts';

  @override
  String get aboutLegal => 'Legal';

  @override
  String get aboutFooterSdg =>
      'Seed helps track sustainable actions aligned with the UN Sustainable Development Goals.';

  @override
  String get aboutFooterMade => 'Made with care for our planet.';

  @override
  String get aboutSdgIconsCredit => 'SDG icons: United Nations';

  @override
  String get aboutFactSources => 'Sources';

  @override
  String get aboutSubtitleTracker => 'Seed - Sustainability Habit Tracker';

  @override
  String get feedbackTitle => 'Send Feedback';

  @override
  String get feedbackCategoryLabel => 'Category';

  @override
  String get feedbackCategoryBug => 'Bug Report';

  @override
  String get feedbackCategoryFeature => 'Feature Request';

  @override
  String get feedbackCategoryGeneral => 'General Feedback';

  @override
  String get feedbackDescriptionLabel => 'Describe your feedback';

  @override
  String get feedbackDescriptionHint => 'Tell us what\'s on your mind...';

  @override
  String get feedbackMetadataNote =>
      'The following info is included to help us investigate: app version, device and OS, language, and your account ID.';

  @override
  String feedbackMetaAppVersion(String version) {
    return 'App v$version';
  }

  @override
  String get feedbackSubmit => 'Submit Feedback';

  @override
  String get feedbackThanks => 'Thanks for your feedback!';

  @override
  String get feedbackMailFailed =>
      'Couldn\'t open your mail app. Please try again.';

  @override
  String get mascotEvolutionTimeline => 'Evolution Timeline';

  @override
  String get mascotNextEvolution => 'Next Evolution';

  @override
  String get mascotStatsTitle => 'Our Journey';

  @override
  String get mascotStatBirthday => 'Birthday';

  @override
  String get mascotStatDaysTogether => 'Days together';

  @override
  String get mascotStatCo2Together => 'CO2e saved together';

  @override
  String mascotLevelShort(int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return 'Lv $levelString';
  }

  @override
  String mascotLevelsToGo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString levels to go',
      one: '$countString level to go',
    );
    return '$_temp0';
  }

  @override
  String mascotLevelProgress(int current, int max) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Level $currentString / $maxString';
  }

  @override
  String get homeExploreGoals => 'Discover the SDGs';

  @override
  String get homeExploreGoalsSubtitle =>
      'Tap to learn about the UN Sustainable Development Goals';

  @override
  String get homeLearnMore => 'Learn more at UN.org';

  @override
  String get homePoints => 'Points';

  @override
  String get myGoalTitle => 'My Goal';

  @override
  String get myGoalEmptyPrompt => 'Tap to set your sustainability goal';

  @override
  String get myGoalUpdated => 'Goal updated successfully';

  @override
  String get goalPickerTitle => 'Choose your goal';

  @override
  String get goalPickerCustomOption => 'Write your own';

  @override
  String get goalPickerCustomHint => 'My goal is...';

  @override
  String get personalGoalReduceFlights => 'Reduce long-haul flights';

  @override
  String get personalGoalPlantBased => 'Eat more plant-based meals';

  @override
  String get personalGoalLessPlastic => 'Cut out single-use plastic';

  @override
  String get personalGoalWalkBike => 'Walk or bike instead of driving';

  @override
  String get personalGoalLessFoodWaste => 'Waste less food';

  @override
  String get personalGoalBuyLess => 'Buy less, reuse more';

  @override
  String get personalGoalInspireOthers => 'Inspire friends and family to act';

  @override
  String get personalGoalSaveWorld => 'Save the world';

  @override
  String sdgGoalNumber(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Goal $numberString';
  }

  @override
  String sdgGoalNumberTitle(int number, String title) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Goal $numberString: $title';
  }

  @override
  String get sdgProgressChart => 'Global progress';

  @override
  String get sdgProgressChartHint => 'Tap to enlarge';

  @override
  String get sdgBadge => 'UN SDG';

  @override
  String get buttonDelete => 'Delete';

  @override
  String get buttonSkip => 'Skip';

  @override
  String get authWelcomeBack => 'Welcome Back';

  @override
  String get authWelcomeNew => 'Welcome to Seed';

  @override
  String get authSignInSubtitle =>
      'Sign in to continue your sustainability journey';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authOrContinueWith => 'or continue with';

  @override
  String get authNoAccount => 'Don\'t have an account?';

  @override
  String get authCreateAccount => 'Create Account';

  @override
  String get authCreateAccountSubtitle =>
      'Start your sustainability journey today';

  @override
  String get authOrSignUpWith => 'or sign up with';

  @override
  String get authHaveAccount => 'Already have an account?';

  @override
  String get authAgreePrefix => 'I agree to the ';

  @override
  String get authAgreeAnd => ' and ';

  @override
  String get authAcceptTermsError =>
      'Please accept the Terms of Service and Privacy Policy';

  @override
  String get authForgotPasswordTitle => 'Reset Password';

  @override
  String get authForgotPasswordHint => 'Enter your email address';

  @override
  String get authForgotPasswordSend => 'Send';

  @override
  String get authForgotPasswordSent =>
      'If an account exists with this email, a password reset link has been sent.';

  @override
  String get authVerifyEmailTitle => 'Verify Email';

  @override
  String get authCheckEmail => 'Check Your Email';

  @override
  String get authVerificationSentTo => 'We sent a verification link to:';

  @override
  String get authVerifyInstructions =>
      'Click the link in the email to verify your account, then return here and tap the button below. No email? Check your spam folder.';

  @override
  String get authChecking => 'Checking...';

  @override
  String get authVerifiedButton => 'I\'ve Verified My Email';

  @override
  String get authVerificationSent => 'Verification email sent!';

  @override
  String get authResendEmail => 'Resend Email';

  @override
  String get authDifferentEmail => 'Use a Different Email';

  @override
  String get authEmailVerified => 'Email verified! Welcome to Seed!';

  @override
  String get authEmailNotVerified =>
      'Email not verified yet. Please check your inbox and click the verification link.';

  @override
  String get authValidationEmailRequired => 'Please enter your email';

  @override
  String get authValidationEmailInvalid => 'Please enter a valid email';

  @override
  String get authValidationPasswordRequired => 'Please enter your password';

  @override
  String get authValidationPasswordShort =>
      'Password must be at least 6 characters';

  @override
  String get authValidationConfirmRequired => 'Please confirm your password';

  @override
  String pointsAbbreviated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pts',
      one: '$countString pt',
    );
    return '$_temp0';
  }

  @override
  String stageFallback(int stage) {
    final intl.NumberFormat stageNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String stageString = stageNumberFormat.format(stage);

    return 'Stage $stageString';
  }

  @override
  String get dayDetailActions => 'Actions';

  @override
  String get dayDetailNoActions => 'No actions logged this day';

  @override
  String get dayDetailFactLocked => 'No eco-fact unlocked this day';

  @override
  String get ecoFactTitle => 'Today\'s Eco-Fact';

  @override
  String get ecoFactDidYouKnow => 'Did you know?';

  @override
  String get ecoFactSource => 'Source';

  @override
  String get sourcesPageLink => 'See quote and source on our website';

  @override
  String get sourceNotesPageLink => 'See the source notes on our website';

  @override
  String get ecoFactSourceSays => 'The source says';

  @override
  String quoted(String text) {
    return '“$text”';
  }

  @override
  String labelPrefix(String label) {
    return '$label: ';
  }

  @override
  String sentencePair(String first, String second) {
    return '$first $second';
  }

  @override
  String get ecoFactLocked =>
      'Complete today\'s challenge to unlock this fact!';

  @override
  String get ecoFactLockedAction => 'Go to today\'s challenge';

  @override
  String get ecoFactInboxTitle => 'Inbox';

  @override
  String get ecoFactInboxEmpty =>
      'No mail yet. Complete today\'s challenge to receive your first eco-fact.';

  @override
  String get ecoFactInboxLockedSubject => 'Locked eco-fact';

  @override
  String get ecoFactCategoryComparison => 'Comparison';

  @override
  String get ecoFactCategoryIndividual => 'Individual Impact';

  @override
  String get ecoFactCategoryMythBuster => 'Myth Buster';

  @override
  String get ecoFactCategoryNatureWonder => 'Nature Wonder';

  @override
  String get ecoFactCategoryPositiveNews => 'Positive News';

  @override
  String get challengeDialogTitle => 'Today\'s Challenge';

  @override
  String get challengeDialogLater => 'Later';

  @override
  String get challengeDialogLogAction => 'Log Action';

  @override
  String get challengeTabLabel => 'Challenge';

  @override
  String get challengeCompleted => 'Complete!';

  @override
  String get challengeNotCompleted => 'Not yet completed';

  @override
  String get challengeSeeFact => 'See today\'s eco-fact';

  @override
  String get challengeOverline => 'Daily action challenge';

  @override
  String challengeLogAction(String action) {
    return 'Log \'$action\' to unlock today\'s eco-fact';
  }

  @override
  String challengeAnyActionCounts(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'recycling': 'Any recycling action counts',
      'transport': 'Any transport action counts',
      'food': 'Any food action counts',
      'energy': 'Any energy action counts',
      'consumption': 'Any consumption action counts',
      'water': 'Any water action counts',
      'community': 'Any community action counts',
      'advocacy': 'Any advocacy action counts',
      'other': 'Any action in this category counts',
    });
    return '$_temp0';
  }

  @override
  String challengeLogAnyAction(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'recycling': 'Log any recycling action to unlock today\'s eco-fact',
      'transport': 'Log any transport action to unlock today\'s eco-fact',
      'food': 'Log any food action to unlock today\'s eco-fact',
      'energy': 'Log any energy action to unlock today\'s eco-fact',
      'consumption': 'Log any consumption action to unlock today\'s eco-fact',
      'water': 'Log any water action to unlock today\'s eco-fact',
      'community': 'Log any community action to unlock today\'s eco-fact',
      'advocacy': 'Log any advocacy action to unlock today\'s eco-fact',
      'other': 'Log any action to unlock today\'s eco-fact',
    });
    return '$_temp0';
  }

  @override
  String challengeStreakDays(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    return '$daysString day challenge streak';
  }

  @override
  String challengeMultiDayProgress(int current, int target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return 'Day $currentString of $targetString';
  }

  @override
  String get challengeCompletedSnackbar =>
      'Challenge completed! Eco-fact unlocked!';

  @override
  String get challengesScreenTitle => 'Multi-Day Challenges';

  @override
  String get challengeStart => 'Start Challenge';

  @override
  String get challengeStartConfirm => 'Start this challenge?';

  @override
  String get challengeActive => 'Active';

  @override
  String get challengeCompletedBadge => 'Completed';

  @override
  String get challengeAvailable => 'Available';

  @override
  String get challengeAbandon => 'Abandon';

  @override
  String get challengeAbandonConfirm =>
      'Abandon this challenge? Progress will be lost.';

  @override
  String challengeDays(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$daysString days',
      one: '$daysString day',
    );
    return '$_temp0';
  }

  @override
  String get challengeAnyCategory => 'Any category';

  @override
  String get challengeLocked => 'Locked';

  @override
  String get progressCalendarTab => 'Calendar';

  @override
  String calendarDayLabel(String date, int count, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions',
      one: '1 action',
    );
    return '$date. $_temp0 logged. Daily goal: $target.';
  }

  @override
  String get ecoDexTab => 'Eco-Dex';

  @override
  String get impactTab => 'Impact';

  @override
  String get periodToday => 'Today';

  @override
  String get periodThisWeek => 'This Week';

  @override
  String get periodThisMonth => 'This Month';

  @override
  String get periodAllTime => 'All Time';

  @override
  String get co2SavedToday => 'CO2e saved today';

  @override
  String get co2SavedThisWeek => 'CO2e saved this week';

  @override
  String get co2SavedThisMonth => 'CO2e saved this month';

  @override
  String get co2SavedAllTime => 'CO2e saved all time';

  @override
  String comparisonVsYesterday(String percent) {
    return '$percent% vs. yesterday';
  }

  @override
  String comparisonVsLastWeek(String percent) {
    return '$percent% vs. last week';
  }

  @override
  String comparisonVsLastMonth(String percent) {
    return '$percent% vs. last month';
  }

  @override
  String trendChartTitle(int days) {
    return 'Daily trend, last $days days';
  }

  @override
  String get trendChartAverageLabel => 'average';

  @override
  String get trendChartTrendLabel => 'trend';

  @override
  String get trendChartAxisNote =>
      'kg CO2e per day. Each step up is 10 times more, and days under 10 g sit at the bottom.';

  @override
  String trendChartSemantics(int days, String average, String peak) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'CO2e saved per day over $days days',
      one: 'CO2e saved over 1 day',
    );
    return '$_temp0. Average $average a day, highest $peak.';
  }

  @override
  String categoryChartTitle(int days) {
    return 'By category, last $days days';
  }

  @override
  String get categoryOther => 'Other';

  @override
  String get equivalentToHeader => 'Equivalent to';

  @override
  String get equivTreesLabel => 'trees over 10 years';

  @override
  String get equivCarKmLabel => 'km not driven';

  @override
  String get equivPhoneChargesLabel => 'phone charges';

  @override
  String get equivBurgersLabel => 'beef burgers';

  @override
  String get impactInfoTooltip => 'How we calculate this';

  @override
  String get impactInfoTitle => 'How we calculate this';

  @override
  String get impactInfoIntro =>
      'We translate the CO2e you\'ve saved into everyday comparisons. The figures are illustrative -- we use world, UK and US averages and mix CO2 with CO2-equivalent (methane, grid electricity, food lifecycle), so your real impact will vary with local grid mix and supply chain. Some actions overlap: for example, a Full Vegan Day and a Skip a Beef Meal on the same day can count the same saving twice. We accept this to keep logging simple, so your total can be higher than your real saving.';

  @override
  String get impactInfoFormulaLabel => 'Formula';

  @override
  String get impactInfoSourceLabel => 'Source';

  @override
  String get equivTreesExplainer =>
      'CO2 absorbed by one urban tree seedling over its first 10 years after planting. It is a US average for medium-growth trees that allows for seedlings that do not survive (based on US EPA).';

  @override
  String get equivCarKmExplainer =>
      'Emissions per kilometre of an average UK petrol car, including the emissions of producing and delivering its fuel (DESNZ 2026).';

  @override
  String get equivPhoneChargesExplainer =>
      'CO2e from the grid electricity needed to fully charge a common smartphone (0.019 kWh, US EPA), at the world average grid mix (458 g CO2e per kWh, Ember, 2025). The same charge emits less on a cleaner grid and more on a coal-heavy grid.';

  @override
  String get equivBurgersExplainer =>
      'Emissions of the 113 g beef patty in one burger, from cattle farming to retail. The same weight of chicken emits roughly 7x less. The same weight of dried beans or lentils emits roughly 40x less.';

  @override
  String equivFormulaTemplate(String factor) {
    return 'g saved / $factor';
  }

  @override
  String get ecoDexTitle => 'Eco-Dex';

  @override
  String ecoDexProgress(int discovered, int total) {
    final intl.NumberFormat discoveredNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String discoveredString = discoveredNumberFormat.format(discovered);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$discoveredString / $totalString discovered';
  }

  @override
  String get ecoDexLocked => 'Undiscovered';

  @override
  String get ecoDexViewSource => 'View source';

  @override
  String ecoDexAchievement(String hint) {
    return 'Achievement: $hint';
  }

  @override
  String get ecoDexNewDiscovery => 'New Eco-Dex discovery!';

  @override
  String get ecoDexNextUp => 'Next Up';

  @override
  String get ecoDexDiscoveryTitle => 'Achievement unlocked!';

  @override
  String ecoDexEntryTitle(String name) {
    return 'Eco-Dex: $name';
  }

  @override
  String get ecoDexDiscoveryAcknowledge => 'Awesome!';

  @override
  String ecoDexDiscoveryMoreQueued(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString more queued';
  }

  @override
  String get ecoDexEmptyHint =>
      'Log your first action to make your first discovery.';

  @override
  String get ecoDexInfoTooltip => 'About the Eco-Dex';

  @override
  String get ecoDexInfoTitle => 'About the Eco-Dex';

  @override
  String get ecoDexInfoBody =>
      'The Eco-Dex is your encyclopedia of facts about our planet. Entries unlock automatically as you use Seed: logging actions, saving CO2e, keeping up streaks, completing challenges, and reading eco facts. Tap a locked card for a hint on how to discover it, and tap a discovered entry to read its full fact. Discoveries do not award points: each one rewards you with knowledge.';

  @override
  String get transportCalculatorTitle => 'Transport Calculator';

  @override
  String get calculatorsSheetTitle => 'Calculators';

  @override
  String get calculatorHomeEnergy => 'Home energy';

  @override
  String get exploreTitle => 'Explore';

  @override
  String get explorePlayHeader => 'Learn and play';

  @override
  String get exploreTransportSubtitle => 'Two routes, any mix of modes';

  @override
  String get exploreFoodSubtitle => 'Two meals, ingredient by ingredient';

  @override
  String get exploreEnergySubtitle =>
      'Two routines, from showers to tumble drying';

  @override
  String get exploreEnergyRankedSubtitle => 'Everyday habits ranked by energy';

  @override
  String get exploreQuizSubtitle => 'Which produces more carbon?';

  @override
  String get mascotLinkTitle => 'Your mascot';

  @override
  String get transportJourneyEmpty =>
      'Add a leg to build your journey and see its CO2e footprint.';

  @override
  String get transportAddLeg => 'Add leg';

  @override
  String get transportEditLeg => 'Edit leg';

  @override
  String get transportSelectMode => 'Choose a transport mode';

  @override
  String get transportChangeMode => 'Change';

  @override
  String get transportDistanceLabel => 'Distance (km)';

  @override
  String get transportDistanceInvalid => 'Enter a distance of more than 0 km';

  @override
  String get transportDistanceEstimateNote =>
      'Estimate derived from city locations. Edit it to match your route.';

  @override
  String get transportDistanceUnknown => 'Unknown';

  @override
  String transportFlightBandNote(String band) {
    return 'This route counts as $band, so a short hop is never priced as a long-haul flight.';
  }

  @override
  String get transportOccupantsLabel => 'People in the vehicle';

  @override
  String get transportOccupantsAdd => 'Add a person';

  @override
  String get transportOccupantsRemove => 'Remove a person';

  @override
  String transportOccupantsSemantic(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'People in the vehicle: $countString';
  }

  @override
  String get transportTotalLabel => 'Total';

  @override
  String get transportRemoveLeg => 'Remove leg';

  @override
  String get transportFromCity => 'From city';

  @override
  String get transportToCity => 'To city';

  @override
  String get transportCityPrefillHint =>
      'Pick two cities to estimate leg distances.';

  @override
  String transportEstimatedKm(String km) {
    return '~$km km';
  }

  @override
  String transportKmValue(String km) {
    return '$km km';
  }

  @override
  String transportOccupantsValue(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String transportModeFactorPerPassenger(int grams) {
    final intl.NumberFormat gramsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String gramsString = gramsNumberFormat.format(grams);

    return '$gramsString g CO2e per km';
  }

  @override
  String transportModeFactorPerVehicle(int grams) {
    final intl.NumberFormat gramsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String gramsString = gramsNumberFormat.format(grams);

    return '$gramsString g CO2e per vehicle km';
  }

  @override
  String get transportGroupActive => 'Walking & cycling';

  @override
  String get transportGroupMicro => 'Micromobility';

  @override
  String get transportGroupCar => 'Car & motorbike';

  @override
  String get transportGroupBus => 'Bus & coach';

  @override
  String get transportGroupTaxi => 'Taxi';

  @override
  String get transportGroupRail => 'Rail';

  @override
  String get transportGroupWater => 'Water';

  @override
  String get transportGroupAir => 'Air';

  @override
  String get transportGroupHighImpact => 'High impact';

  @override
  String get transportModeScienceTooltip => 'About this factor';

  @override
  String get transportBasisEvGrid =>
      'Global-average grid; varies with your electricity';

  @override
  String get transportBasisJetRf =>
      'Includes the same non-CO2 (radiative forcing) uplift as flights';

  @override
  String get transportBasisHelicopter =>
      'Includes the same non-CO2 (radiative forcing) uplift as flights, but no fuel-supply emissions';

  @override
  String get transportBasisShinkansen =>
      'Shinkansen: operator figure, CO2 only, with no fuel-supply emissions';

  @override
  String get transportBasisZeroDirect => '0 direct emissions';

  @override
  String get transportBasisElectricityOnly => 'Electricity only';

  @override
  String get transportComparisonTitle => 'Compare journeys';

  @override
  String get transportAddToComparison => 'Add as option';

  @override
  String get calculatorStagedOptions => 'Options to compare';

  @override
  String get calculatorRemoveOption => 'Remove this option';

  @override
  String calculatorEntryPreview(String amount) {
    return 'This adds $amount CO2e';
  }

  @override
  String get co2eDefinitionTitle => 'What is CO2e?';

  @override
  String get co2eDefinitionBody =>
      'CO2e counts methane and other greenhouse gases as their CO2 equivalent, so a burger and a flight compare fairly.';

  @override
  String get calculatorOptionA => 'Option A';

  @override
  String get calculatorOptionB => 'Option B';

  @override
  String calculatorOptionNamed(String option, String item) {
    return '$option ($item)';
  }

  @override
  String get calculatorDropHint => 'Drag or tap an item below to add it here';

  @override
  String get calculatorAddToA => 'Add to A';

  @override
  String get calculatorAddToB => 'Add to B';

  @override
  String get calculatorBrowseAll => 'Browse all';

  @override
  String get transportColumnEmptyHint => 'Tap Add leg to start this journey';

  @override
  String get calculatorNeedBothOptions => 'Build both options to compare them';

  @override
  String get calculatorSameEmissions =>
      'Both options have the same emissions, so there is no saving to log';

  @override
  String get calculatorNoVerdict => 'No winner here';

  @override
  String get calculatorRemoveEntry => 'Remove';

  @override
  String get scienceNotesHeading => 'How it\'s calculated';

  @override
  String get scienceSourcesHeading => 'Sources';

  @override
  String scienceAccessed(String date) {
    return 'Accessed $date';
  }

  @override
  String transportComparisonFull(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Comparison full ($maxString options)';
  }

  @override
  String transportOptionStaged(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Added option $countString';
  }

  @override
  String transportComparisonDelta(
    String label,
    String amount,
    String worse,
    int percent,
  ) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$label emits $amount CO2e less than $worse ($percentString% lower)';
  }

  @override
  String transportVerdictTooClose(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'These journeys are within $percentString% of each other. The factors are averages for each mode, so a gap this small can disappear on a real trip. Both totals are shown above, and neither is named the winner.';
  }

  @override
  String get transportDifferentLengthsNote =>
      'One journey is more than twice as long as the other. The result is only useful if both go to the same place.';

  @override
  String transportComparisonTreesEquiv(String count) {
    return 'That\'s about what $count urban tree seedlings absorb in their first 10 years';
  }

  @override
  String get transportMethodologyTitle => 'Methodology & sources';

  @override
  String transportMethodologyBody(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'Every figure in this tool is an estimate for learning, traceable to the sources listed below.\n\n### What\'s counted\nFuel and energy on a lifecycle basis: fuel burned by engines plus the emissions of producing and delivering that fuel (well-to-tank). Electric cars, e-bikes, e-scooters, the metro, trams and international rail count their electricity at this tool\'s lifecycle grid factor. National rail does the same for its electric trains, and counts its diesel trains with their well-to-tank term. Helicopters and the Shinkansen count direct emissions only, because the figures they are based on have no fuel-supply part. Vehicle manufacturing and infrastructure are excluded. Walking and cycling count as zero by convention -- the calories you burn are left out, as they may not add to a normal diet.\n\n### Occupancy\nCars and taxis are measured per vehicle, so their footprint is divided by the number of people aboard. Buses, trains and flights are already per passenger, at typical occupancy.\n\n### Flights and radiative forcing\nAircraft warm the climate beyond their CO2 through contrails and high-altitude effects. Following DESNZ 2026, flight, private-jet and helicopter factors include a 1.7x central-estimate uplift on the CO2 from burning the fuel. The fuel-supply part carries no uplift. Private jets and helicopters carry the same uplift. The helicopter factor has no fuel-supply part, so it is low next to a private jet.\n\n### Electric modes and the grid\nElectric cars, e-bikes, e-scooters and electric trains emit nothing from the tailpipe; their footprint comes from generating the electricity. This tool uses a global-average grid of $gridString g CO2e per kWh, which varies widely by country and time of day, so your real figure may be higher or lower.\n\n### Averages, not your exact trip\nFactors are category averages, not your specific vehicle, route or driving style. Use them to compare options, not for precise carbon accounting.\n\n### Close calls\nSome modes sit very close -- national rail and the metro, for example, are less than 2 grams apart and their order can flip between yearly factor revisions. When two journeys on different modes are within 20% of each other, this tool names no winner.\n\n### Which flight factor\nDESNZ defines its flight factors by UK geography. This tool applies them by distance in every country. A flight uses the domestic figure up to 434 km and the short-haul figure from 1,484 km. These are the DESNZ average lengths of domestic and short-haul flights. Between them, the figure moves in a straight line from one to the other. Above 3,700 km, a flight uses the long-haul figure.';
  }

  @override
  String get transportLogChoiceTitle => 'Take the greener option?';

  @override
  String transportLogChoiceBody(String amount) {
    return 'Log this as a transport action and bank the $amount CO2e you avoid by choosing the lower-carbon option.';
  }

  @override
  String transportLogChoiceCta(String label) {
    return 'Log $label as a choice I took today';
  }

  @override
  String transportChoiceLoggedMessage(String amount, int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: 'Logged. You banked $amount CO2e and earned $pointsString points.',
      one: 'Logged. You banked $amount CO2e and earned 1 point.',
    );
    return '$_temp0';
  }

  @override
  String transportCustomActionName(String greener, String worse) {
    return 'Chose $greener over $worse';
  }

  @override
  String get transportChoseLabel => 'I took';

  @override
  String get transportInsteadOfLabel => 'instead of';

  @override
  String get transportChoiceDistinctHint =>
      'Pick two different options to log the choice you made.';

  @override
  String get transportActionsEntryTitle => 'Log a Custom Transport action';

  @override
  String get customActionBadge => 'Custom';

  @override
  String get actionReproduce => 'Do this again';

  @override
  String get actionReproducedMessage => 'Logged again';

  @override
  String get foodCalculatorTitle => 'Food Calculator';

  @override
  String get foodMethodologyTitle => 'Methodology & sources';

  @override
  String get foodTotalLabel => 'Total';

  @override
  String get foodMealEmpty =>
      'Add an ingredient to build your meal and see its CO2e footprint.';

  @override
  String get foodAddIngredient => 'Add ingredient';

  @override
  String get foodEditIngredient => 'Edit ingredient';

  @override
  String get foodSelectItem => 'Choose a food';

  @override
  String get foodChangeItem => 'Change';

  @override
  String get foodQuantityLabel => 'Quantity (g)';

  @override
  String get foodQuantityInvalid => 'Enter a quantity of 0 g or more';

  @override
  String get quantityTooLarge => 'That number is too large';

  @override
  String get quantityAmbiguousSeparator =>
      'Type thousands without a separator (1500). For decimals, 1.5 and 1,5 both work.';

  @override
  String foodGramsValue(String grams) {
    return '$grams g';
  }

  @override
  String get foodRemoveIngredient => 'Remove ingredient';

  @override
  String get foodItemScienceTooltip => 'About this factor';

  @override
  String get foodColumnEmptyHint => 'Tap Add ingredient to start this meal';

  @override
  String get foodSearchHint => 'Search foods...';

  @override
  String get foodSearchNoResults => 'No foods match that search.';

  @override
  String foodItemFactorWithServing(
    String perKg,
    String perServing,
    String serving,
  ) {
    return '$perKg kg CO2e per kg  ·  $perServing per $serving';
  }

  @override
  String foodItemFactorPerKg(String value) {
    return '$value kg CO2e per kg';
  }

  @override
  String get foodGroupMeat => 'Meat';

  @override
  String get foodGroupSeafood => 'Seafood';

  @override
  String get foodGroupDairyEggs => 'Dairy & eggs';

  @override
  String get foodGroupPlantProtein => 'Plant protein';

  @override
  String get foodGroupStaples => 'Staples';

  @override
  String get foodGroupVegetables => 'Vegetables';

  @override
  String get foodGroupFruit => 'Fruit';

  @override
  String get foodGroupDrinks => 'Drinks';

  @override
  String get foodGroupTreats => 'Treats';

  @override
  String get foodGroupOils => 'Oils';

  @override
  String get foodAddToComparison => 'Add as option';

  @override
  String foodComparisonFull(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Comparison full ($maxString options)';
  }

  @override
  String foodOptionStaged(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Added option $countString';
  }

  @override
  String get foodComparisonTitle => 'Compare meals';

  @override
  String get foodGroupNutsSeeds => 'Nuts & seeds';

  @override
  String get foodGroupCondiments => 'Condiments';

  @override
  String get foodGroupPrepared => 'Prepared foods';

  @override
  String get foodBasisDry =>
      'Dry weight -- weigh it before cooking or soaking.';

  @override
  String get foodBasisDrained =>
      'Drained weight -- weigh it after draining the tin.';

  @override
  String get foodBasisEdible =>
      'Edible weight -- weigh it without shell, bone or skin.';

  @override
  String get foodBasisConcentrate =>
      'Undiluted weight -- weigh the concentrate, not the drink.';

  @override
  String get foodBoundaryNarrower =>
      'Measured on a different basis from most foods here, so it is not like-for-like with them.';

  @override
  String get foodPickerRecents => 'Recent';

  @override
  String get foodVerdictWhyCta => 'Why is there no result?';

  @override
  String get foodVerdictBlockedTitle => 'Not a big enough difference to log';

  @override
  String foodVerdictTooClose(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'These two meals are within $percentString% of each other. Most foods here share an average with a whole category, and many are statistically tied, so a gap this small is below what the underlying research can reliably tell apart. Both totals are shown above -- we just won\'t declare one the winner.';
  }

  @override
  String foodVerdictCrossSource(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'These meals are measured on different bases. Part of any gap between them could be that difference rather than a real one, so we\'d need one meal to emit less than half the other -- around $percentString% -- before saying which is better.';
  }

  @override
  String foodVerdictTiedBasis(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'The gap here rests on ingredients that share one underlying research figure. Where two of those disagree, the disagreement is an accounting choice made in the original study rather than anything measured on a farm. Set that aside and these meals land within $percentString% of each other, so we won\'t name a winner. Both totals are shown above.';
  }

  @override
  String get foodVerdictTiedBasisFlips =>
      'Which meal comes out ahead here depends on an accounting choice in the source study rather than on the food. Some ingredients on the two sides share one underlying research figure, and holding that figure to a single value reverses the result. A winner that swaps like that is a fact about the study, so we won\'t name one. Both totals are shown above.';

  @override
  String get foodVerdictChocolatePair =>
      'One meal has milk chocolate and the other has dark chocolate. Milk chocolate is lower per kg because it holds less cocoa. But the two figures rest on sources that disagree by two to three times about cocoa itself, so we never name a winner between these two chocolates, whatever the amounts. Both totals are shown above.';

  @override
  String get foodVerdictChocolatePairTitle =>
      'No winner between these two chocolates';

  @override
  String foodVerdictMidpointBelowZero(String item) {
    return '$item is the problem here, not your meals. The research behind it disagrees with itself: its average is above zero, but its midpoint is below zero. On the midpoint, the meal that emits more on average does not emit more, so we won\'t name a winner. You can still log the meal as a normal action.';
  }

  @override
  String foodVerdictUncertainItem(String item, String ratio, int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$item is the problem here, not your meals. The research behind it disagrees with itself: a minority of high-impact producers pulls its average to $ratio times its midpoint, so where it lands depends on which farms you count. A gap of about $percentString% would outrun that uncertainty; this one doesn\'t. You can still log the meal as a normal action.';
  }

  @override
  String get foodComparisonTooClose =>
      'These two are too close to call. The gap is smaller than the underlying research can reliably resolve, so we show both totals without naming a winner.';

  @override
  String foodComparisonDelta(
    String label,
    String amount,
    String worse,
    int percent,
  ) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$label emits $amount CO2e less than $worse ($percentString% lower)';
  }

  @override
  String foodComparisonCarKmEquiv(int km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'That\'s about $kmString km not driven in a petrol car';
  }

  @override
  String get foodChoseLabel => 'I ate';

  @override
  String get foodInsteadOfLabel => 'instead of';

  @override
  String foodLogChoiceBody(String amount) {
    return 'Log this as a food action and bank the $amount CO2e you avoid by choosing the lower-carbon meal.';
  }

  @override
  String get foodChoiceDistinctHint =>
      'Pick two different meals to log the choice you made.';

  @override
  String foodLogChoiceCta(String label) {
    return 'Log $label as a choice I took today';
  }

  @override
  String foodChoiceLoggedMessage(String amount, int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: 'Logged. You banked $amount CO2e and earned $pointsString points.',
      one: 'Logged. You banked $amount CO2e and earned 1 point.',
    );
    return '$_temp0';
  }

  @override
  String foodCustomActionName(String greener, String worse) {
    return 'Chose $greener over $worse';
  }

  @override
  String get foodActionsEntryTitle => 'Log a Custom Food action';

  @override
  String get foodMethodologyBody =>
      'Every figure in this tool is an estimate for learning, traceable to the sources listed below.\n\n### What\'s counted\nMost factors cover a food\'s full cradle-to-retail lifecycle -- land-use change, farming, animal feed, processing, transport and packaging -- from Poore & Nemecek\'s 2018 meta-analysis of ~38,000 farms, as published by Our World in Data. Home cooking energy and household food waste are excluded. A food measured on another basis says so in its own notes. This is a wider boundary than the transport calculator\'s fuel-and-energy scope, so never add figures from the two tools together. Figures are the study\'s production-weighted means including supply-chain losses, not its medians, because means better represent total global impact.\n\n### One number, huge spread\nThese are global category averages. The same food can vary 10-50x between producers: beef ranges from about 9 to 105 kg CO2e per 100 g of protein, and tomatoes from 0.45 kg CO2e/kg grown outdoors in season to 2.20 in a heated greenhouse. Use the figures to compare foods, not to judge a specific farm.\n\n### Why we don\'t always name a winner\nEvery figure here is an average across thousands of farms, and those farms are not spread evenly around it. A minority of high-impact producers pulls the average above what a typical farm looks like, which is why the study also publishes a midpoint -- the value with half of world production either side of it. For most foods the two sit close together. For some they do not: dark chocolate averages 46.65 kg CO2e/kg against a midpoint of 4.95, and coffee 28.53 against 8.15. Both midpoints come from the study\'s own published data and include supply-chain losses, as the averages do, so they sit on the same basis.\n\nWe use the averages, because they represent total global impact rather than the typical farm. The consequence is that two foods close together can change places depending on which of the two figures you read. So this tool only calls one meal better than another when the gap reaches 20%; below that it shows both totals and leaves the comparison to you.\n\nThat 20% is not enough on its own: for some pairs of foods, a gap above 20% can still reverse under the midpoint. So the tool also totals both meals on the midpoints, where they are published, and names a winner only if it still wins there. The widest cases are nine foods whose own average is more than twice their own midpoint: chocolate, coffee, tomatoes and the products made from them. And where a comparison mixes two different measurement boundaries -- some foods here are measured on a different basis, and each one says so -- we require one meal to emit less than half the other, because a smaller gap could be nothing more than the difference in what each figure counts.\n\n### \'Organic\' and \'local\'\nThere is no organic or local discount here, and that is deliberate. Transport is usually under 10% of a food\'s footprint, so local beef still has a far bigger footprint than imported beans, and organic is often similar or higher per kg. What you eat matters far more than how far it travelled or how it was farmed.';

  @override
  String get energyGroupHotWater => 'Hot water';

  @override
  String get energyGroupDishes => 'Dishes';

  @override
  String get energyGroupLaundryWash => 'Laundry: washing';

  @override
  String get energyGroupLaundryDry => 'Laundry: drying';

  @override
  String get energyGroupSpaceHeat => 'Heating';

  @override
  String get energyGroupSpaceCool => 'Cooling';

  @override
  String get energyGroupBoil => 'Boiling water';

  @override
  String get energyGroupCook => 'Cooking';

  @override
  String get energyGroupLighting => 'Lighting';

  @override
  String get energyGroupDevice => 'Devices';

  @override
  String get energyPickerRecents => 'Recently used';

  @override
  String get energyBehaviorScienceTooltip => 'Where this number comes from';

  @override
  String get energyLowConfidenceNote =>
      'One of the least certain figures in this dataset';

  @override
  String energyFactorPerMinute(String kwh) {
    return '$kwh kWh per minute';
  }

  @override
  String energyFactorPerHour(String kwh) {
    return '$kwh kWh per hour';
  }

  @override
  String energyFactorPerUse(String kwh) {
    return '$kwh kWh per use';
  }

  @override
  String energyFactorPerDay(String kwh) {
    return '$kwh kWh per day';
  }

  @override
  String get energyQuantityOneMinute => '1 minute';

  @override
  String get energyQuantityOneHour => '1 hour';

  @override
  String get energyQuantityOneDay => '1 day';

  @override
  String energyQuantityMinutes(String units) {
    return '$units minutes';
  }

  @override
  String energyQuantityHours(String units) {
    return '$units hours';
  }

  @override
  String energyQuantityUses(String units) {
    return '$units x';
  }

  @override
  String energyQuantityDays(String units) {
    return '$units days';
  }

  @override
  String get energyScienceNoSources =>
      'This figure has no citation, on purpose. Its own notes above explain why.';

  @override
  String get energyCalculatorTitle => 'Home energy';

  @override
  String get energyAddUsage => 'Add';

  @override
  String get energyColumnEmptyHint =>
      'Add something you do at home to build this routine';

  @override
  String get energyNoPointsNote =>
      'This calculator is for learning. It awards no points and logs nothing.';

  @override
  String get energyPresetsLabel => 'Common amounts';

  @override
  String get energyQuantityLabel => 'Amount';

  @override
  String get energyQuantityInvalid => 'Enter a number greater than zero';

  @override
  String energyComparisonDelta(
    String label,
    String amount,
    String worse,
    int percent,
  ) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$label emits $amount CO2e less than $worse ($percentString% lower)';
  }

  @override
  String energyComparisonRatio(String worse, String multiple, String label) {
    return '$worse emits ${multiple}x as much CO2e as $label';
  }

  @override
  String energyComparisonSavesEquiv(String amount, int charges) {
    final intl.NumberFormat chargesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chargesString = chargesNumberFormat.format(charges);

    String _temp0 = intl.Intl.pluralLogic(
      charges,
      locale: localeName,
      other: '$chargesString phone charges',
      one: '$chargesString phone charge',
    );
    return 'That\'s $amount less, about $_temp0 of electricity';
  }

  @override
  String energyComparisonSavesOnly(String amount) {
    return 'That\'s $amount less';
  }

  @override
  String energyPhoneChargesEquiv(int charges) {
    final intl.NumberFormat chargesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chargesString = chargesNumberFormat.format(charges);

    String _temp0 = intl.Intl.pluralLogic(
      charges,
      locale: localeName,
      other: '$chargesString phone charges',
      one: '$chargesString phone charge',
    );
    return 'That\'s about $_temp0 of electricity';
  }

  @override
  String energyGridBasisNote(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'Gram figures assume the world-average grid, $gridString g CO2e/kWh (Ember, 2025 data)';
  }

  @override
  String energyGridBasisNoteRatio(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'Gram figures assume the world-average grid, $gridString g CO2e/kWh (Ember, 2025 data); the multiple holds on any grid';
  }

  @override
  String get energyMethodologyTitle => 'Methodology & sources';

  @override
  String energyMethodologyBody(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'Every figure in this tool is an estimate for learning, traceable to the sources listed below.\n\n### What\'s counted\nThe electricity or gas your home uses while you do the thing, on a lifecycle basis: electricity uses a lifecycle grid factor, and gas includes the well-to-tank term (extracting, processing and delivering the gas, about +17%). That matches the transport calculator\'s convention. The food calculator counts the whole lifecycle of the food itself -- never add results across the three tools. Nothing here awards points: energy habits earn in the Action Log.\n\n### Why one number for the whole world?\nElectricity is not equally clean everywhere. The same tumble-dryer load costs about 0.6 kg of CO2e on the UK grid, 2.0 kg in Japan and 3.2 kg in India -- a five-fold spread for an identical action. Where your electricity comes from -- solar, wind and nuclear, or coal -- can matter as much as what you do with it.\n\nWe considered shipping a separate factor for every country, and decided not to. Real accuracy would need your country, your region or utility within it (a single US average hides a 26-subregion spread), and ideally the time of day, because a grid running on midday solar is far cleaner than the same grid at evening peak. All of those numbers move: the UK\'s official factor fell 26% in one annual release. Maintaining a hundred figures that each go stale on their own schedule is a good way to be confidently wrong in a hundred places instead of honestly approximate in one.\n\nSo we did three things instead.\n\n**One clearly-dated global figure.** We use $gridString g CO2e per kWh, the 2025 world average published by Ember. It is too high for the UK or France and too low for India or Poland, and we say so.\n\n**Comparisons that are right for everyone.** Nearly every comparison here is between two things that run on the same kind of energy -- a bath against a shower, a tumble dryer against a washing line, a hot wash against a cold one. There the grid factor cancels out entirely: a bath costs 2.3 times a ten-minute shower whether you are in Glasgow, Tokyo or Delhi. The absolute numbers shift with your grid; the comparison does not.\n\n**No verdict where your grid decides the answer.** Gas against electricity is the one comparison that genuinely flips. Below about 280 g CO2e per kWh, a resistance electric water heater beats gas; above it, gas wins. A heat pump water heater needs about a quarter of that electricity, so it already beats gas at the world average used here. The UK is already below that line; Japan is well above it. So both numbers are shown and no winner is declared, because the honest answer depends on where you live, not on what you did.\n\nTo check your own grid, compare the figure your electricity supplier or your government\'s energy statistics publish with the $gridString above, and you will know which way these numbers lean for you.\n\n### Where the heat is\nAnything that makes or moves heat -- showers, baths, drying, space heating and air conditioning -- emits up to about 670 times as much CO2e as an hour of LED light. The ranked list compares energy instead, so its multiples differ. A fan is the exception in the cooling group: it moves air rather than heat, for about a tenth of an air conditioner\'s hourly draw. A fridge runs all day, but you cannot shower-length your fridge, so it is not in the picker; its efficiency class matters when you replace it.\n\nFour ways to heat a room, per hour. The air conditioner, gas and kerosene figures are METI\'s averages for one hour a day. The electric heater figure is its 1.2 kW rating on high:\n\n- Air conditioner (heat pump): 97 g CO2e\n- Gas fan heater: 209 g\n- Kerosene fan heater: 300 g\n- Portable electric resistance heater: 550 g\n\nA heat-pump air conditioner is about 5.7x lower carbon than a resistance heater, 2.2x lower than gas and 3.1x lower than kerosene. The electric heater uses less once its thermostat cycles, so its ratios are upper bounds. Kerosene beats resistance electric but loses badly to the heat pump -- which is why all four are always shown together.\n\n### Average use, not rated\nThe air-conditioner figures are METI\'s averages for an hour of use in a model wooden house in Tokyo (JIS C9612); the catalogue rating is about 2x higher because it is measured at the rated output under fixed test conditions. The kotatsu figure is the maker\'s thermostat-averaged measurement for one model on its high setting -- roughly 7x less than a portable electric heater. The calculator has no setpoint presets, because METI gives no hours per day for its per-degree savings. The common rule of thumb says about 13% (cooling) / 10% (heating) per degree (Ministry of the Environment, Japan), so treat per-degree savings as approximate rather than linear.\n\n### Standby, honestly\nPer-device standby draw collapsed from 1-3 W to about 0.5 W while device counts rose faster, leaving households with “approximately the same amount of standby energy but now dispersed over many more products” (Lawrence Berkeley National Laboratory).\n\n### Lighting\nThe lights-off figures assume an 8.5 W LED: about 16 g for four hours. On an incandescent bulb the same four hours are about 110 g -- and swapping the bulb saves far more than switching it off.\n\n### Avoided emissions\nSecondhand actions in the Action Log (a used car, secondhand clothing, the library) credit a decision not to buy new. Two people crediting the same avoided manufacture is coherent; adding those credits together is not, because the manufacturing happened once.';
  }

  @override
  String get energyRankedTitle => 'Where your energy goes';

  @override
  String get energyRankedIntro =>
      'One typical use of each behaviour, largest first, as a multiple of the energy in an hour of LED light. Each row names its own basis (a use, an hour or a day) under the name. This ranks energy used, which is the part your habits decide.';

  @override
  String get energyRankedGasNote =>
      'Gas appliances are in the same ranking, because this ranks energy. Watch for one thing: a gas water heater uses more energy than an electric one for the same bath, yet on today\'s world-average grid it emits less. Below about 280 g CO2e per kWh of electricity that flips and electric wins. A heat pump water heater already emits less than gas. Energy use is the part you choose; how clean the grid is depends on your country, and it improves every year.';

  @override
  String energyRankedMultiple(String multiple) {
    return '${multiple}x';
  }

  @override
  String get energyVerdictDifferentGroup =>
      'These two are different kinds of thing, so saying one is better would be a category error rather than a close call. Compare like with like -- a bath against a shower, a tumble dryer against a washing line.';

  @override
  String get energyVerdictDifferentCarrier =>
      'These two use gas and electricity in different mixes, and the emissions of electricity differ from grid to grid. So both numbers are shown and no winner is declared.';

  @override
  String energyVerdictTooClose(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'These are within $percentString% of each other, which is inside the accuracy of the underlying measurements. Calling a winner would be reading precision the sources do not have.';
  }

  @override
  String get energyUnitSuffixMinute => 'min';

  @override
  String get energyUnitSuffixHour => 'h';

  @override
  String get energyUnitSuffixUse => 'uses';

  @override
  String get energyUnitSuffixDay => 'days';

  @override
  String energyExploreIntro(String anchorUnit) {
    return 'One typical use of each behaviour, largest first, as a multiple of the energy in $anchorUnit. This ranks energy used, and the multiples hold on every grid.';
  }

  @override
  String get energyExploreBarNote =>
      'Bar lengths use a square-root scale so the smallest rows stay visible. Compare the numbers, not the bars.';

  @override
  String get energyAnchorChipLedBulb => 'LED hour';

  @override
  String get energyAnchorChipPhoneCharge => 'Phone charge';

  @override
  String get energyAnchorChipKettle => 'Kettle litre';

  @override
  String get energyAnchorChipFan => 'Fan hour';

  @override
  String get energyAnchorUnitLedBulb => 'an hour of LED light';

  @override
  String get energyAnchorUnitPhoneCharge => 'a full phone charge';

  @override
  String get energyAnchorUnitKettle => 'a litre boiled in the kettle';

  @override
  String get energyAnchorUnitFan => 'an hour of a fan';

  @override
  String energyExploreSheetMultiple(String multiple, String anchorUnit) {
    return '${multiple}x $anchorUnit';
  }

  @override
  String energyExploreWallCaptionOne(String anchorUnit) {
    return 'Each icon is $anchorUnit';
  }

  @override
  String get quizTitle => 'Higher or lower?';

  @override
  String get quizQuestion => 'Tap or drag up the one that produces more';

  @override
  String get quizSubtitle => 'Which produces more carbon?';

  @override
  String get quizChooseHint => 'Choose this one';

  @override
  String quizAnnounceRight(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Right! Streak: $countString';
  }

  @override
  String get quizAnnounceWrong => 'Not this time. Streak: 0';

  @override
  String quizItemLabel(String title, String subtitle) {
    return '$title, $subtitle';
  }

  @override
  String quizItemRevealedLabel(String title, String reveal) {
    return '$title: $reveal';
  }

  @override
  String quizItemInfoTooltip(String item) {
    return 'About $item';
  }

  @override
  String get quizItemInfoType => 'Type';

  @override
  String get quizItemInfoAmount => 'Amount compared';

  @override
  String get quizItemInfoScience => 'Where this number comes from';

  @override
  String get quizBasisEnergy => 'Home energy, one typical use';

  @override
  String get quizBasisFood => 'Food, one serving';

  @override
  String get quizBasisTransport => 'Transport, one passenger-kilometre';

  @override
  String get quizNoteFood =>
      'Most food figures are cradle-to-retail lifecycle averages (Poore & Nemecek, 2018) for one serving.';

  @override
  String get quizNoteTransport =>
      'Transport figures are per passenger-kilometre at average occupancy; walking and cycling count as zero.';

  @override
  String quizPerKm(String amount) {
    return '$amount per km';
  }

  @override
  String get quizFlightDomesticNote => 'Within one country, up to 434 km';

  @override
  String get quizFlightShortHaulNote => 'From 1,484 to 3,700 km';

  @override
  String get quizFlightLongHaulNote =>
      'Intercontinental, about 6,800 km on average';

  @override
  String get quizHigher => 'Higher';

  @override
  String get quizLower => 'Lower';

  @override
  String get quizCorrect => 'Right!';

  @override
  String get quizWrong => 'Not this time';

  @override
  String quizStreakLabel(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Streak: $countString';
  }

  @override
  String quizBestLabel(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Best: $countString';
  }

  @override
  String get quizContinue => 'Keep going';

  @override
  String get quizNewRun => 'Start again';

  @override
  String get quizLadderHeading => 'Ladder so far';

  @override
  String get quizNoPointsNote =>
      'Just for fun. No points, and nothing is logged.';

  @override
  String get factPairsTitle => 'Fact pairs';

  @override
  String get factPairsSubtitle => 'Match each fact to its number';

  @override
  String get factPairsRules =>
      'Turn over two cards at a time. Find each fact\'s number.';

  @override
  String factPairsFound(int found, int total) {
    final intl.NumberFormat foundNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String foundString = foundNumberFormat.format(found);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Pairs: $foundString of $totalString';
  }

  @override
  String factPairsMoves(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Moves: $countString';
  }

  @override
  String get factPairsMatch => 'Pair found';

  @override
  String get factPairsMiss => 'Not a pair';

  @override
  String factPairsFinished(int moves) {
    final intl.NumberFormat movesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String movesString = movesNumberFormat.format(moves);

    String _temp0 = intl.Intl.pluralLogic(
      moves,
      locale: localeName,
      other: 'All pairs found in $movesString moves',
      one: 'All pairs found in 1 move',
    );
    return '$_temp0';
  }

  @override
  String factPairsCardHidden(int index, int total) {
    final intl.NumberFormat indexNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String indexString = indexNumberFormat.format(index);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Card $indexString of $totalString, face down';
  }

  @override
  String factPairsCardMatched(String text) {
    return '$text, matched';
  }

  @override
  String get factGamesPlayAgain => 'Play again';

  @override
  String get factGamesLockedTitle => 'Discover Eco-Dex entries to play';

  @override
  String factGamesLockedBody(int needed) {
    final intl.NumberFormat neededNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String neededString = neededNumberFormat.format(needed);

    return 'This game opens once you have discovered $neededString Eco-Dex entries. Log actions and complete challenges to discover them, and the ones you find can turn up here as questions.';
  }

  @override
  String factGamesLockedProgress(int count, int needed) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat neededNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String neededString = neededNumberFormat.format(needed);

    return '$countString of $neededString Eco-Dex entries discovered';
  }

  @override
  String get factGamesGoToEcoDex => 'Open the Eco-Dex';

  @override
  String get factRecallTitle => 'Fact recall';

  @override
  String get factRecallSubtitle => 'Fill in the number in each fact';

  @override
  String get factRecallRules => 'Pick the number that completes each fact.';

  @override
  String factRecallProgress(int index, int total) {
    final intl.NumberFormat indexNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String indexString = indexNumberFormat.format(index);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Question $indexString of $totalString';
  }

  @override
  String factRecallScore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Score: $countString';
  }

  @override
  String get factRecallBlank => '____';

  @override
  String get factRecallBlankSpoken => 'blank';

  @override
  String factRecallWrong(String figure) {
    return 'Not this time. It\'s $figure.';
  }

  @override
  String get factRecallExploreFact => 'Explore this fact';

  @override
  String get factRecallNext => 'Next question';

  @override
  String get factRecallSeeScore => 'See score';

  @override
  String factRecallFinished(int correct, int total) {
    final intl.NumberFormat correctNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String correctString = correctNumberFormat.format(correct);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$correctString of $totalString correct';
  }

  @override
  String get factRecallYourWrongAnswer => 'your answer, wrong';

  @override
  String factRecallTimes(num count, String multiple) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$multiple times',
      one: '$multiple time',
    );
    return '$_temp0';
  }

  @override
  String factRecallBeefTofu(String figure) {
    return 'Per 100 g, beef produces about $figure as much CO2e as tofu.';
  }

  @override
  String factRecallChickenBeans(String figure) {
    return 'Per 100 g, chicken produces about $figure as much CO2e as dried beans and lentils.';
  }

  @override
  String factRecallBeefChicken(String figure) {
    return 'Per 100 g, beef produces about $figure as much CO2e as chicken.';
  }

  @override
  String factRecallMilkOat(String figure) {
    return 'Per 100 ml, cow\'s milk produces about $figure as much CO2e as oat milk.';
  }

  @override
  String factRecallFlightShinkansen(String figure) {
    return 'Per passenger per kilometre, a domestic flight emits about $figure as much CO2e as the Shinkansen. The flight figure also counts fuel production and high-altitude effects. The Shinkansen figure counts only CO2 from running the train.';
  }

  @override
  String factRecallPrivateJet(String figure) {
    return 'Per passenger per kilometre, a private jet emits about $figure as much CO2e as a long-haul economy flight.';
  }

  @override
  String factRecallBulbs(String figure) {
    return 'Per hour, an incandescent bulb emits about $figure as much CO2e as an LED bulb.';
  }

  @override
  String factRecallShowers(String figure) {
    return 'Per minute, a shower with electric hot water emits about $figure as much CO2e as one with a heat pump.';
  }

  @override
  String factRecallWashes(String figure) {
    return 'Per load, a 60 °C wash emits about $figure as much CO2e as a 20 °C wash.';
  }

  @override
  String factRecallCooling(String figure) {
    return 'Per hour, an air conditioner on cooling emits about $figure as much CO2e as an electric fan.';
  }

  @override
  String factRecallDishwasher(String figure) {
    return 'Per cycle, a dishwasher\'s normal programme emits about $figure more CO2e than its eco programme.';
  }

  @override
  String factRecallLambPork(String figure) {
    return 'Per 100 g, lamb produces about $figure as much CO2e as pork.';
  }

  @override
  String factRecallFerry(String figure) {
    return 'Per passenger per kilometre, a ferry passenger with a car emits about $figure as much CO2e as a foot passenger.';
  }

  @override
  String factRecallDryers(String figure) {
    return 'Per load, a conventional tumble dryer emits about $figure as much CO2e as a heat-pump dryer.';
  }

  @override
  String factRecallCarCoach(String figure) {
    return 'Per passenger per kilometre, driving alone in an average petrol car emits about $figure as much CO2e as a long-distance coach.';
  }

  @override
  String factRecallCarBus(String figure) {
    return 'Per passenger per kilometre, driving alone in an average petrol car emits about $figure more CO2e than a city bus.';
  }

  @override
  String factRecallCarRail(String figure) {
    return 'Per passenger per kilometre, driving alone in an average petrol car emits about $figure as much CO2e as local or national rail.';
  }

  @override
  String walkthroughIntro1(String name) {
    return 'Hi, I\'m $name. Seed turns small everyday choices into a habit, and I grow as you go.';
  }

  @override
  String get walkthroughIntro2 =>
      'There\'s more here than meets the eye. I\'ve made a list of things to find. Anything glowing gold is still waiting for you.';

  @override
  String get walkthroughItemLogAction => 'Log your first action';

  @override
  String get walkthroughItemDailyChallenge => 'Today\'s challenge';

  @override
  String get walkthroughItemSdg => 'Discover SDGs';

  @override
  String get walkthroughItemEcoFact => 'Your daily eco-fact';

  @override
  String get walkthroughItemCalculators => 'Meet the calculators';

  @override
  String get walkthroughItemQuiz => 'Play Higher or lower';

  @override
  String get walkthroughItemGarden => 'Visit the garden';

  @override
  String get walkthroughItemProgress => 'Track your progress';

  @override
  String get walkthroughLogAction1 =>
      'This is the heart of Seed. Pick something you did today and I\'ll count the carbon it saved.';

  @override
  String get walkthroughDailyChallenge1 =>
      'One fresh challenge every day. Complete it to unlock today\'s eco-fact and keep your challenge streak alive.';

  @override
  String get walkthroughSdg1 =>
      'The 17 SDGs are the world\'s to-do list. Each one shows you the targets, the progress so far, and actions that help.';

  @override
  String get walkthroughEcoFact1 =>
      'A new eco-fact lands here every day. Complete today\'s challenge to open it.';

  @override
  String get walkthroughCalculators1 =>
      'Three calculators compare two choices side by side. Transport: two routes, any mix of modes. Took the greener one? Log it as an action.';

  @override
  String get walkthroughCalculators2 =>
      'Food: two meals, ingredient by ingredient. Chose the lighter plate? Log that too.';

  @override
  String get walkthroughCalculators3 =>
      'Home energy: two routines, from showers to tumble drying. It teaches but never scores.';

  @override
  String get walkthroughCalculators4 =>
      'Below them, Where your energy goes: everyday habits ranked, measured in LED hours, phone charges, kettle litres or fan hours.';

  @override
  String get walkthroughQuiz1 =>
      'Two things, one question: which produces more carbon? Build a streak. No points, just bragging rights.';

  @override
  String get walkthroughGarden1 =>
      'This is our garden. You\'ll always find it at the top of Explore. Slide a finger to look around, and pinch to zoom.';

  @override
  String get walkthroughGarden2 =>
      'I have a gift for you: a sunflower seed. It\'s in your seed bag.';

  @override
  String get walkthroughGarden3 =>
      'Tap the seed, choose a flowerbed, and I\'ll plant it for you.';

  @override
  String get walkthroughGarden4 =>
      'A water drop shows that a seed or plant is thirsty. Tap it and I\'ll water it. With its first water, your seed sprouts!';

  @override
  String get walkthroughGarden5 =>
      'The shop has more seeds, rain and new ground. You pay with the points your actions earn, and your level never goes down.';

  @override
  String get walkthroughProgress1 =>
      'Calendar: every day you logged something, and your daily goal.';

  @override
  String get walkthroughProgress2 =>
      'Impact: the carbon you\'ve saved, translated into trees, car kilometres, phone charges and burgers.';

  @override
  String get walkthroughProgress3 =>
      'Eco-Dex: planet facts you discover as you use Seed. Each one is a small piece of knowledge, never points.';

  @override
  String get walkthroughComplete =>
      'That\'s everything. You know Seed better than most now. Something new is waiting in the Eco-Dex. Let\'s grow.';

  @override
  String get walkthroughChecklistTitle => 'Things to find';

  @override
  String get walkthroughNext => 'Next';

  @override
  String get walkthroughSkip => 'Skip the tour';

  @override
  String get walkthroughGotIt => 'Got it';

  @override
  String get walkthroughStart => 'Let\'s go';

  @override
  String get settingsReplayWalkthrough => 'Replay walkthrough';

  @override
  String get settingsReplayWalkthroughSubtitle =>
      'Let your mascot show you around again';

  @override
  String get settingsReplayWalkthroughConfirm =>
      'Replay the walkthrough? Everything will glow gold again until you find it.';

  @override
  String get settingsReplayWalkthroughAction => 'Replay';

  @override
  String get routeNotFound => 'This page could not be found.';

  @override
  String get routeNotFoundAction => 'Go to Home';

  @override
  String get actionSavedOffline =>
      'Saved on this device. It will sync automatically.';

  @override
  String offlineSyncRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions could not be synced.',
      one: '1 action could not be synced.',
    );
    return '$_temp0';
  }

  @override
  String offlineSyncRejectedItem(String action, String reason) {
    return '$action: $reason';
  }

  @override
  String offlineSyncReasonExpired(int days) {
    return 'waited more than $days days';
  }

  @override
  String get offlineSyncReasonMismatch =>
      'the action has changed or no longer exists';

  @override
  String get offlineSyncReasonLimit => 'over the limit for one day';

  @override
  String get offlineSyncReasonOther => 'the server did not accept it';

  @override
  String offlineSyncExpiry(int days, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions',
      one: '1 action',
    );
    return 'Go online within $_temp0 to keep $_temp1.';
  }

  @override
  String offlineSyncSyncing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Syncing $count actions',
      one: 'Syncing 1 action',
    );
    return '$_temp0';
  }

  @override
  String offlineSyncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions could not sync yet. Seed will try again.',
      one: '1 action could not sync yet. Seed will try again.',
    );
    return '$_temp0';
  }

  @override
  String get offlineSyncRetry => 'Sync failed. Tap to retry.';

  @override
  String get offlineSyncDone => 'All actions synced.';

  @override
  String offlineSyncWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions saved on this device. They sync automatically.',
      one: '1 action saved on this device. It syncs automatically.',
    );
    return '$_temp0';
  }

  @override
  String get gardenTitle => 'Garden';

  @override
  String get gardenCardWelcome =>
      'Come in! A sunflower seed is waiting for you.';

  @override
  String get gardenOffline =>
      'This takes longer than usual. Check your connection.';

  @override
  String get gardenFirstSeed => 'Tap your seed to plant it';

  @override
  String get gardenNothingYet => 'Your flowerbeds are ready for a seed';

  @override
  String get gardenBagEmpty => 'Your seed bag is empty';

  @override
  String get gardenBuySeed => 'You have enough points for a new seed.';

  @override
  String get gardenEarnSeed => 'Log actions to earn points for a new seed.';

  @override
  String get gardenNoFreeBed =>
      'Every flowerbed is planted. The shop has room for more.';

  @override
  String get gardenDormantAbout =>
      'It is having a rest. One watering wakes it up.';

  @override
  String get gardenFollow => 'Follow your mascot';

  @override
  String get gardenMapTitle => 'Garden map';

  @override
  String gardenMapBed(String biome, int row, int column, String content) {
    return '$biome, row $row, column $column, $content';
  }

  @override
  String get gardenMapBedFree => 'empty';

  @override
  String get gardenBiomeMeadow => 'Meadow';

  @override
  String get gardenBiomeCoast => 'Coast';

  @override
  String get gardenBiomeForest => 'Forest';

  @override
  String get gardenGiftWaits => 'A birthday gift is waiting. Open it!';

  @override
  String gardenGiftOpened(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$name had a birthday and brought you $count golden lavender seeds!',
      one: '$name had a birthday and brought you a golden lavender seed!',
    );
    return '$_temp0';
  }

  @override
  String get gardenGiftLater => 'Keep it for later';

  @override
  String get gardenShopHut => 'Garden shop';

  @override
  String get gardenShopTitle => 'Shop';

  @override
  String get gardenShopOpen => 'Visit the shop';

  @override
  String gardenShopSeedName(String plant) {
    return '$plant seed';
  }

  @override
  String get gardenShopRain => 'Rain';

  @override
  String get gardenShopRainAbout => 'Waters every thirsty plant at once.';

  @override
  String gardenShopColumn(String biome) {
    return '$biome: add a column';
  }

  @override
  String gardenShopRow(String biome) {
    return '$biome: add a row';
  }

  @override
  String gardenShopConfirm(int price, int balance) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);
    final intl.NumberFormat balanceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String balanceString = balanceNumberFormat.format(balance);

    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'This costs $priceString points.',
      one: 'This costs 1 point.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      balance,
      locale: localeName,
      other: 'You will have $balanceString points left.',
      one: 'You will have 1 point left.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String get gardenShopBuy => 'Buy';

  @override
  String gardenShopBuyLabel(String item, int price) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'Buy $item for $priceString points',
      one: 'Buy $item for 1 point',
    );
    return '$_temp0';
  }

  @override
  String get gardenShopChanged =>
      'Something changed in the meantime, so nothing was bought. Please check the price and try again.';

  @override
  String get gardenShopOffline =>
      'The shop needs a connection. Nothing was bought.';

  @override
  String get gardenShopLate =>
      'This takes longer than usual. We\'ll finish it when the connection is back.';

  @override
  String gardenShopSeedBought(String plant) {
    return 'Your $plant seed is in your bag!';
  }

  @override
  String get gardenShopRained =>
      'It\'s raining in your garden. Every plant has water.';

  @override
  String get gardenShopWaiting => 'Waiting for a connection';

  @override
  String gardenShopFreeBeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count free flowerbeds',
      one: '1 free flowerbed',
      zero: 'Every flowerbed is planted',
    );
    return '$_temp0';
  }

  @override
  String get gardenShopNoBed =>
      'Every flowerbed is planted, so this seed waits in your bag until there is room.';

  @override
  String get gardenShopAddBeds => 'Add flowerbeds';

  @override
  String gardenThirstyAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count thirsty plants this way',
      one: '1 thirsty plant this way',
    );
    return '$_temp0';
  }

  @override
  String get gardenWaterNotSaved =>
      'Your watering could not be saved. Check that the date on your device is right, then try again.';

  @override
  String get gardenPlantGone =>
      'That seed or flowerbed is no longer available. Please choose again.';

  @override
  String get gardenShopPlantNow => 'Plant it now';

  @override
  String get gardenShopStay => 'Stay in the shop';

  @override
  String get gardenShopLandBought => 'Your garden has grown!';

  @override
  String get gardenShopSeeGarden => 'See the garden';

  @override
  String gardenShopBalance(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$pointsString points to spend',
      one: '1 point to spend',
    );
    return '$_temp0';
  }

  @override
  String get gardenShopLevelSafe =>
      'Spending never lowers your level. Every point you earned still counts.';

  @override
  String get gardenShopSeeds => 'Seeds';

  @override
  String get gardenShopLand => 'Garden size';

  @override
  String gardenShopOnTheWay(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$pointsString points from your latest actions are on their way.',
      one: '1 point from your latest action is on its way.',
    );
    return '$_temp0';
  }

  @override
  String gardenShopMissing(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$pointsString more points needed',
      one: '1 more point needed',
    );
    return '$_temp0';
  }

  @override
  String get gardenShopNoThirst => 'No plant is thirsty right now.';

  @override
  String get gardenShopLargest =>
      'This part of the garden is as large as it gets.';

  @override
  String gardenShopProgress(int done, int goal, String category) {
    return '$done of $goal $category actions';
  }

  @override
  String get gardenShopGift => 'A gift on your mascot\'s birthday';

  @override
  String gardenShopGiftDate(String date) {
    return 'Next: $date';
  }

  @override
  String gardenShopPlantOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Plant ($count in your bag)',
      one: 'Plant (1 in your bag)',
    );
    return '$_temp0';
  }

  @override
  String gardenShopSize(int beds) {
    String _temp0 = intl.Intl.pluralLogic(
      beds,
      locale: localeName,
      other: '$beds flowerbeds now',
      one: '1 flowerbed now',
    );
    return '$_temp0';
  }

  @override
  String gardenShopNewBeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new flowerbeds',
      one: '1 new flowerbed',
    );
    return '$_temp0';
  }

  @override
  String gardenShopNewBiome(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flowerbeds',
      one: '1 flowerbed',
    );
    return 'A new place with its own ground and $_temp0 to start.';
  }

  @override
  String get gardenCardSubtitle => 'Plant seeds and watch them grow.';

  @override
  String gardenCardThirsty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plants are ready for water',
      one: '1 plant is ready for water',
    );
    return '$_temp0';
  }

  @override
  String get gardenChooseSeed => 'Choose a seed to plant';

  @override
  String get gardenChooseSeedForBed => 'Choose a seed for this flowerbed';

  @override
  String get gardenChooseBed => 'Tap a flowerbed to plant it there';

  @override
  String gardenChooseMoveBed(String plant) {
    return 'Tap a flowerbed to move your $plant there. It keeps its growth.';
  }

  @override
  String get gardenTapThirsty => 'Tap a plant with a water drop to water it';

  @override
  String get gardenGoldenNews =>
      'Your action brought your garden a golden drop!';

  @override
  String get gardenGoldenAbout =>
      'The golden drop gave this plant one extra watering.';

  @override
  String get gardenAllWatered => 'Everything is watered for today.';

  @override
  String gardenGrowsTomorrow(String plant) {
    return 'Your $plant grows with the next watering!';
  }

  @override
  String get gardenInviteButterfly =>
      'Log an action and a butterfly visits your garden today.';

  @override
  String gardenButterflies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count butterflies came to thank you for today\'s actions',
      one: 'A butterfly came to thank you for today\'s action',
    );
    return '$_temp0';
  }

  @override
  String get gardenPlantSunflower => 'Sunflower';

  @override
  String get gardenPlantLavender => 'Golden lavender';

  @override
  String get gardenPlantMystery => 'Mystery plant';

  @override
  String get gardenMysteryAbout => 'Update the app to see this plant';

  @override
  String get gardenPlantStrawberry => 'Strawberry';

  @override
  String get gardenPlantPinwheel => 'Pinwheel flower';

  @override
  String get gardenPlantDandelion => 'Dandelion';

  @override
  String get gardenPlantLantern => 'Lantern plant';

  @override
  String get gardenPlantGourd => 'Bottle gourd';

  @override
  String get gardenPlantDewdrop => 'Dewdrop';

  @override
  String get gardenPlantTwinVine => 'Twin vine';

  @override
  String get gardenPlantTrumpet => 'Trumpet flower';

  @override
  String get gardenPlantFiddlehead => 'Fiddlehead fern';

  @override
  String get gardenStageSeedling => 'Sprout';

  @override
  String get gardenStageYoung => 'Young plant';

  @override
  String get gardenStageAlmost => 'Almost grown';

  @override
  String get gardenStageFull => 'Fully grown';

  @override
  String get gardenStageDormant => 'Asleep. One watering wakes it.';

  @override
  String gardenStageWilting(String stage) {
    return '$stage, thirsty';
  }

  @override
  String gardenStageDry(String stage) {
    return '$stage, very dry';
  }

  @override
  String gardenToGrow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Grows after $count more waterings',
      one: 'Grows after 1 more watering',
    );
    return '$_temp0';
  }

  @override
  String get gardenWater => 'Water';

  @override
  String get gardenWatered => 'Watered today';

  @override
  String get gardenMove => 'Move';

  @override
  String gardenSeedLabel(String plant, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$plant seed, $count in your bag',
      one: '$plant seed',
    );
    return '$_temp0';
  }

  @override
  String get gardenSceneLabel =>
      'Your mascot walks around the garden and looks after the plants';

  @override
  String gardenBedEmpty(int number) {
    return 'Empty flowerbed $number';
  }

  @override
  String gardenPlantWithState(String plant, String state) {
    return '$plant, $state';
  }

  @override
  String gardenPlantThirsty(String plant) {
    return '$plant. Ready for water';
  }

  @override
  String gardenPlantGolden(String plant) {
    return '$plant. Golden drop: a growth boost is ready';
  }

  @override
  String get gardenFreshByAction => 'Your action today keeps the garden fresh.';

  @override
  String get gardenHappy => 'Happy and well.';

  @override
  String get gardenNoWaterToday => 'Nothing needs water today.';

  @override
  String get gardenWelcomeBack =>
      'Good to see you. A watering perks each plant up.';

  @override
  String get gardenDryHint => 'Log one action to freshen every dry plant.';

  @override
  String get gardenThirstyAbout => 'It is a little thirsty.';

  @override
  String get gardenDryAbout => 'It is very dry. A watering perks it up.';

  @override
  String get gardenLostGrowthAbout =>
      'It lost some growth while dry. One watering brings it all back.';

  @override
  String gardenLoggedActions(int count, String category) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString $category actions',
      one: '1 $category action',
    );
    return 'You have logged $_temp0.';
  }

  @override
  String gardenNearestUnlock(int count, String category, String plant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count more $category actions unlock the $plant seed in the shop.',
      one: '1 more $category action unlocks the $plant seed in the shop.',
    );
    return '$_temp0';
  }

  @override
  String get gardenStageSeed => 'Seed';

  @override
  String get gardenSeedAbout => 'Water it and it sprouts.';

  @override
  String get gardenSproutedAbout => 'It sprouted! Hello, little one.';

  @override
  String get gardenRevivedAbout => 'Fresh again, with all its growth!';

  @override
  String get gardenWokeAbout => 'It woke up, happy to see you!';

  @override
  String gardenShopBuyFor(int price) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'Buy for $priceString points',
      one: 'Buy for 1 point',
    );
    return '$_temp0';
  }

  @override
  String gardenShopBuyAnother(int price) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'Buy another for $priceString points',
      one: 'Buy another for 1 point',
    );
    return '$_temp0';
  }

  @override
  String gardenShopLandLabel(String item, int price) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: '$item for $priceString points',
      one: '$item for 1 point',
    );
    return '$_temp0';
  }

  @override
  String gardenShopInBag(int count) {
    return '$count in your bag';
  }

  @override
  String gardenShopLocked(String progress) {
    return 'Locked. $progress';
  }

  @override
  String get gardenShopBirthday => 'Birthday gift';

  @override
  String get gardenShopGrowth => 'How it grows';

  @override
  String gardenShopGrowthEffort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fully grown after $count waterings, one a day.',
      one: 'Fully grown after 1 watering, one a day.',
    );
    return '$_temp0';
  }

  @override
  String gardenShopGrowthBonus(String category) {
    return 'If your first action of the day is in $category, it can bring one growing plant of this kind a golden drop: one extra watering.';
  }

  @override
  String gardenShopWhatCounts(String category) {
    return 'Any action in the $category category counts.';
  }

  @override
  String get gardenYourMascot => 'your mascot';

  @override
  String get gardenStorySunflower =>
      'Every garden starts with it. Young sunflowers turn to follow the sun.';

  @override
  String get gardenGrownSunflower =>
      'When full-grown, it opens into a big golden sun.';

  @override
  String get gardenStoryPinwheel =>
      'Its petals turn like the recycling arrows.';

  @override
  String get gardenGrownPinwheel => 'When full-grown, its petals spin.';

  @override
  String get gardenStoryDandelion =>
      'Round like a wheel, and its seeds travel without fuel.';

  @override
  String get gardenGrownDandelion =>
      'When full-grown, its seeds fly away on the wind.';

  @override
  String get gardenStoryStrawberry =>
      'Food that grows close to home has only a short way to your plate.';

  @override
  String get gardenGrownStrawberry =>
      'When full-grown, its berries turn from pale to red.';

  @override
  String get gardenStoryLantern =>
      'Its paper lanterns glow without any electricity.';

  @override
  String get gardenGrownLantern => 'When full-grown, its lanterns light up.';

  @override
  String get gardenStoryGourd =>
      'A dried gourd is a bottle that you can fill again and again.';

  @override
  String get gardenGrownGourd =>
      'When full-grown, its cork pops up now and then.';

  @override
  String get gardenStoryDewdrop =>
      'Each flower holds a single drop, because every drop counts.';

  @override
  String get gardenGrownDewdrop =>
      'When full-grown, its flowers let drops of water fall.';

  @override
  String get gardenStoryTwinVine =>
      'Two vines hold each other up. Together they make a heart.';

  @override
  String get gardenGrownTwinVine => 'When full-grown, its heart beats.';

  @override
  String get gardenStoryTrumpet =>
      'This flower is a megaphone. It speaks up for nature.';

  @override
  String get gardenGrownTrumpet =>
      'When full-grown, it turns to your mascot and plays a tune.';

  @override
  String get gardenStoryFiddlehead =>
      'It unrolls into an open book. There is always more to learn.';

  @override
  String get gardenGrownFiddlehead => 'When full-grown, it turns its pages.';

  @override
  String get gardenStoryLavender =>
      'A golden birthday gift from your mascot. No points can buy it.';

  @override
  String get gardenGrownLavender => 'When full-grown, it glows and sparkles.';

  @override
  String get gardenMapShort => 'Map';

  @override
  String get gardenFollowShort => 'Follow';

  @override
  String gardenShopPlantOwnedLabel(String plant, int count) {
    return 'Plant $plant. $count in your bag.';
  }

  @override
  String gardenBedPlanted(int number, String content) {
    return 'Flowerbed $number: $content';
  }
}
