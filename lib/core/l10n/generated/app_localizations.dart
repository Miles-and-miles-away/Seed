import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_ja.dart';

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
    Locale('es'),
    Locale('ja'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Seed'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Grow your sustainability habits'**
  String get appTagline;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get navProgress;

  /// No description provided for @navLogAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get navLogAction;

  /// No description provided for @navMascot.
  ///
  /// In en, this message translates to:
  /// **'Mascot'**
  String get navMascot;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @authLogin.
  ///
  /// In en, this message translates to:
  /// **'Log In'**
  String get authLogin;

  /// No description provided for @authRegister.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get authRegister;

  /// No description provided for @authLogout.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get authLogout;

  /// No description provided for @authLogoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Log out of Seed? You need to log in again to use the app.'**
  String get authLogoutConfirm;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get authConfirmPassword;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get authForgotPassword;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authContinueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get authContinueWithApple;

  /// No description provided for @authOrDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get authOrDivider;

  /// No description provided for @homeWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome back, {name}!'**
  String homeWelcome(String name);

  /// No description provided for @homeLogAction.
  ///
  /// In en, this message translates to:
  /// **'Log Action'**
  String get homeLogAction;

  /// No description provided for @homeRecentActions.
  ///
  /// In en, this message translates to:
  /// **'Recent Actions'**
  String get homeRecentActions;

  /// No description provided for @homeNoActions.
  ///
  /// In en, this message translates to:
  /// **'No actions logged yet. Start your journey!'**
  String get homeNoActions;

  /// No description provided for @actionLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Log an Action'**
  String get actionLogTitle;

  /// No description provided for @actionSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search actions...'**
  String get actionSearchHint;

  /// No description provided for @actionLogged.
  ///
  /// In en, this message translates to:
  /// **'{points, plural, one{Action logged! 1 point earned} other{Action logged! {points} points earned}}'**
  String actionLogged(int points);

  /// No description provided for @actionLogging.
  ///
  /// In en, this message translates to:
  /// **'Logging your action...'**
  String get actionLogging;

  /// No description provided for @noActionsFound.
  ///
  /// In en, this message translates to:
  /// **'No actions found'**
  String get noActionsFound;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @actionLogAllActions.
  ///
  /// In en, this message translates to:
  /// **'All actions'**
  String get actionLogAllActions;

  /// No description provided for @actionHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Action History'**
  String get actionHistoryTitle;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @addNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Add a note (optional)'**
  String get addNoteOptional;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Used my own bag at the store'**
  String get noteHint;

  /// No description provided for @pointsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} point} other{{count} points}}'**
  String pointsLabel(int count);

  /// No description provided for @levelLabel.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String levelLabel(int level);

  /// No description provided for @levelReached.
  ///
  /// In en, this message translates to:
  /// **'You reached Level {level}!'**
  String levelReached(int level);

  /// No description provided for @stageWithLevel.
  ///
  /// In en, this message translates to:
  /// **'{stage} (Level {level})'**
  String stageWithLevel(String stage, int level);

  /// No description provided for @co2Saved.
  ///
  /// In en, this message translates to:
  /// **'{amount} CO2e saved'**
  String co2Saved(String amount);

  /// CO2e of a logged one-time action that counts only in the all-time total
  ///
  /// In en, this message translates to:
  /// **'{amount}, lifetime total only'**
  String co2LifetimeAmount(String amount);

  /// Shown in the log dialog for one-time actions with a saving of a year or more
  ///
  /// In en, this message translates to:
  /// **'This saving covers a year or more. It counts in your lifetime total, not in today\'s saving.'**
  String get co2LifetimeNote;

  /// No description provided for @mascotName.
  ///
  /// In en, this message translates to:
  /// **'{name}'**
  String mascotName(String name);

  /// No description provided for @mascotRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get mascotRename;

  /// No description provided for @mascotEvolution.
  ///
  /// In en, this message translates to:
  /// **'Evolution Stage {stage}'**
  String mascotEvolution(int stage);

  /// No description provided for @mascotSelectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Your Companion'**
  String get mascotSelectionTitle;

  /// No description provided for @mascotSelectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This little friend will grow with you on your sustainability journey!'**
  String get mascotSelectionSubtitle;

  /// No description provided for @mascotNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Give your companion a name'**
  String get mascotNameLabel;

  /// No description provided for @mascotNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Sprouty, Leafy, Bud...'**
  String get mascotNameHint;

  /// No description provided for @mascotNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get mascotNameRequired;

  /// No description provided for @mascotNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Name must be 20 characters or less'**
  String get mascotNameTooLong;

  /// No description provided for @mascotSelectionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Let\'s Grow Together!'**
  String get mascotSelectionConfirm;

  /// No description provided for @evolutionTitle.
  ///
  /// In en, this message translates to:
  /// **'Evolution!'**
  String get evolutionTitle;

  /// No description provided for @evolutionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your companion has grown stronger!'**
  String get evolutionSubtitle;

  /// New ability of every species at the second stage
  ///
  /// In en, this message translates to:
  /// **'{name} can now giggle!'**
  String evolutionLearnedGiggle(String name);

  /// New abilities of the mushroom at the second stage
  ///
  /// In en, this message translates to:
  /// **'{name} can now giggle and puff out spores!'**
  String evolutionLearnedSpores(String name);

  /// New ability of the coral at the third stage
  ///
  /// In en, this message translates to:
  /// **'{name}\'s fish can now dart around!'**
  String evolutionLearnedFish(String name);

  /// No description provided for @evolutionContinue.
  ///
  /// In en, this message translates to:
  /// **'Amazing!'**
  String get evolutionContinue;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileStats.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get profileStats;

  /// No description provided for @profileTotalActions.
  ///
  /// In en, this message translates to:
  /// **'Total Actions'**
  String get profileTotalActions;

  /// No description provided for @profileTotalCO2.
  ///
  /// In en, this message translates to:
  /// **'Total CO2e Saved'**
  String get profileTotalCO2;

  /// No description provided for @profileMemberSince.
  ///
  /// In en, this message translates to:
  /// **'Member Since'**
  String get profileMemberSince;

  /// No description provided for @profileMemberSinceDate.
  ///
  /// In en, this message translates to:
  /// **'Member since {date}'**
  String profileMemberSinceDate(String date);

  /// No description provided for @profileCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current Streak'**
  String get profileCurrentStreak;

  /// No description provided for @profileLongestStreak.
  ///
  /// In en, this message translates to:
  /// **'Longest Streak'**
  String get profileLongestStreak;

  /// No description provided for @profileNextLevel.
  ///
  /// In en, this message translates to:
  /// **'{points} pts to next level'**
  String profileNextLevel(int points);

  /// No description provided for @profileDaysActive.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{{days} day} other{{days} days}}'**
  String profileDaysActive(int days);

  /// No description provided for @profileEvolutionStage.
  ///
  /// In en, this message translates to:
  /// **'Evolution Stage {stage}'**
  String profileEvolutionStage(int stage);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsHaptics.
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get settingsHaptics;

  /// No description provided for @settingsHapticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Vibrate on logs and celebrations'**
  String get settingsHapticsSubtitle;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsSubscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get settingsSubscription;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsPrivacy;

  /// No description provided for @settingsTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get settingsTerms;

  /// No description provided for @subscriptionFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get subscriptionFree;

  /// No description provided for @subscriptionPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get subscriptionPremium;

  /// No description provided for @subscriptionUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Premium'**
  String get subscriptionUpgrade;

  /// No description provided for @categoryRecycling.
  ///
  /// In en, this message translates to:
  /// **'Recycling'**
  String get categoryRecycling;

  /// No description provided for @categoryTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get categoryTransport;

  /// No description provided for @categoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get categoryFood;

  /// No description provided for @categoryEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get categoryEnergy;

  /// No description provided for @categoryConsumption.
  ///
  /// In en, this message translates to:
  /// **'Consumption'**
  String get categoryConsumption;

  /// No description provided for @categoryWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get categoryWater;

  /// No description provided for @categoryCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get categoryCommunity;

  /// No description provided for @categoryAdvocacy.
  ///
  /// In en, this message translates to:
  /// **'Advocacy'**
  String get categoryAdvocacy;

  /// No description provided for @categoryLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get categoryLearning;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @loadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingLabel;

  /// No description provided for @startupFailed.
  ///
  /// In en, this message translates to:
  /// **'Seed could not start. Close the app and open it again.'**
  String get startupFailed;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection.'**
  String get errorNetwork;

  /// No description provided for @errorAuth.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed. Please try again.'**
  String get errorAuth;

  /// No description provided for @errorOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Could not open link.'**
  String get errorOpenLink;

  /// No description provided for @errorActionTooSoon.
  ///
  /// In en, this message translates to:
  /// **'Please wait a few seconds between actions.'**
  String get errorActionTooSoon;

  /// No description provided for @errorActionRejected.
  ///
  /// In en, this message translates to:
  /// **'This action could not be logged. Wait a few seconds and try again. If it fails again, check that your device\'s date and time are set automatically.'**
  String get errorActionRejected;

  /// No description provided for @errorSavingTooLarge.
  ///
  /// In en, this message translates to:
  /// **'A saving above {limit} is too large to log as one action. Check the distances and amounts.'**
  String errorSavingTooLarge(String limit);

  /// No description provided for @errorLogActionOffline.
  ///
  /// In en, this message translates to:
  /// **'Cannot log an action while offline. Check your connection and try again.'**
  String get errorLogActionOffline;

  /// No description provided for @errorAuthEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account already exists with this email address.'**
  String get errorAuthEmailInUse;

  /// No description provided for @errorAuthInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get errorAuthInvalidEmail;

  /// No description provided for @errorAuthOperationNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This sign-in method is not enabled. Please contact support.'**
  String get errorAuthOperationNotAllowed;

  /// No description provided for @errorAuthWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password is too weak. Please use at least 6 characters.'**
  String get errorAuthWeakPassword;

  /// No description provided for @errorAuthUserDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled. Please contact support.'**
  String get errorAuthUserDisabled;

  /// No description provided for @errorAuthInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password. Please try again.'**
  String get errorAuthInvalidCredentials;

  /// No description provided for @errorAuthUserMismatch.
  ///
  /// In en, this message translates to:
  /// **'That is a different account. Choose the account you use for Seed.'**
  String get errorAuthUserMismatch;

  /// No description provided for @errorAuthRecentLogin.
  ///
  /// In en, this message translates to:
  /// **'For your security, log out, log in again, and then retry.'**
  String get errorAuthRecentLogin;

  /// No description provided for @errorAuthTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get errorAuthTooManyRequests;

  /// No description provided for @errorAuthNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network error. Please check your internet connection.'**
  String get errorAuthNetwork;

  /// No description provided for @errorAuthSignInCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled.'**
  String get errorAuthSignInCancelled;

  /// No description provided for @errorAuthSignInOffline.
  ///
  /// In en, this message translates to:
  /// **'Cannot sign in while offline. Check your connection and try again.'**
  String get errorAuthSignInOffline;

  /// No description provided for @errorAuthAccountExistsWithDifferentCredential.
  ///
  /// In en, this message translates to:
  /// **'An account already exists with this email using a different sign-in method.'**
  String get errorAuthAccountExistsWithDifferentCredential;

  /// No description provided for @errorAuthLinkExpired.
  ///
  /// In en, this message translates to:
  /// **'This link has expired. Please request a new one.'**
  String get errorAuthLinkExpired;

  /// No description provided for @errorAuthLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'This link is invalid. Please request a new one.'**
  String get errorAuthLinkInvalid;

  /// No description provided for @buttonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get buttonSave;

  /// No description provided for @buttonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get buttonCancel;

  /// No description provided for @buttonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get buttonConfirm;

  /// No description provided for @buttonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get buttonClose;

  /// No description provided for @buttonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get buttonRetry;

  /// No description provided for @buttonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get buttonContinue;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// No description provided for @progressGoalsToday.
  ///
  /// In en, this message translates to:
  /// **'goals today'**
  String get progressGoalsToday;

  /// No description provided for @progressGoalReached.
  ///
  /// In en, this message translates to:
  /// **'Daily goal reached!'**
  String get progressGoalReached;

  /// No description provided for @progressSunEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Complete goals to grow your sun!'**
  String get progressSunEmptyHint;

  /// No description provided for @progressSetDailyGoal.
  ///
  /// In en, this message translates to:
  /// **'Set Your Daily Goal'**
  String get progressSetDailyGoal;

  /// No description provided for @progressSetDailyGoalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How many eco-friendly actions do you want to complete each day?'**
  String get progressSetDailyGoalSubtitle;

  /// No description provided for @progressStartJourney.
  ///
  /// In en, this message translates to:
  /// **'Start My Journey'**
  String get progressStartJourney;

  /// No description provided for @progressTargetDescriptionEasy.
  ///
  /// In en, this message translates to:
  /// **'A gentle start, perfect for beginners!'**
  String get progressTargetDescriptionEasy;

  /// No description provided for @progressTargetDescriptionModerate.
  ///
  /// In en, this message translates to:
  /// **'A balanced challenge, recommended for most users.'**
  String get progressTargetDescriptionModerate;

  /// No description provided for @progressTargetDescriptionChallenge.
  ///
  /// In en, this message translates to:
  /// **'Ambitious! You\'re committed to making an impact.'**
  String get progressTargetDescriptionChallenge;

  /// No description provided for @progressTargetDescriptionExpert.
  ///
  /// In en, this message translates to:
  /// **'Expert level: you\'re a sustainability champion!'**
  String get progressTargetDescriptionExpert;

  /// No description provided for @languageSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSettingsTitle;

  /// No description provided for @languageSettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose your preferred language. The app will update immediately.'**
  String get languageSettingsDescription;

  /// No description provided for @languageSettingsNote.
  ///
  /// In en, this message translates to:
  /// **'Some content from the action library may remain in its original language.'**
  String get languageSettingsNote;

  /// No description provided for @languageNameEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageNameEnglish;

  /// No description provided for @languageNameSpanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get languageNameSpanish;

  /// No description provided for @languageNameJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get languageNameJapanese;

  /// No description provided for @languagePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languagePickerTitle;

  /// No description provided for @languagePickerHint.
  ///
  /// In en, this message translates to:
  /// **'You can change this at any time in Settings.'**
  String get languagePickerHint;

  /// No description provided for @languageCurrentLabel.
  ///
  /// In en, this message translates to:
  /// **'Language: {language}'**
  String languageCurrentLabel(String language);

  /// No description provided for @settingsLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{language}'**
  String settingsLanguageSubtitle(String language);

  /// No description provided for @settingsAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Email, password, delete account'**
  String get settingsAccountSubtitle;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Version, licenses, contact'**
  String get settingsAboutSubtitle;

  /// No description provided for @accountSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSettingsTitle;

  /// No description provided for @accountSettingsEmail.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get accountSettingsEmail;

  /// No description provided for @accountSettingsChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change Email'**
  String get accountSettingsChangeEmail;

  /// No description provided for @accountSettingsChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get accountSettingsChangePassword;

  /// No description provided for @accountSettingsYourData.
  ///
  /// In en, this message translates to:
  /// **'Your Data'**
  String get accountSettingsYourData;

  /// No description provided for @accountSettingsExportData.
  ///
  /// In en, this message translates to:
  /// **'Download My Data'**
  String get accountSettingsExportData;

  /// No description provided for @accountSettingsExportDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A copy of everything Seed stores for your account'**
  String get accountSettingsExportDataSubtitle;

  /// No description provided for @accountSettingsDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get accountSettingsDeleteAccount;

  /// No description provided for @accountSettingsDeleteAccountWarning.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone. All your data will be permanently deleted.'**
  String get accountSettingsDeleteAccountWarning;

  /// No description provided for @accountSettingsDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Account?'**
  String get accountSettingsDeleteConfirmTitle;

  /// No description provided for @accountSettingsDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete your account? This will permanently delete all your data including your mascot, action history, and progress.'**
  String get accountSettingsDeleteConfirmMessage;

  /// No description provided for @accountSettingsDeleteConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Delete My Account'**
  String get accountSettingsDeleteConfirmButton;

  /// No description provided for @accountSettingsCurrentEmail.
  ///
  /// In en, this message translates to:
  /// **'Current email'**
  String get accountSettingsCurrentEmail;

  /// No description provided for @accountSettingsNewEmail.
  ///
  /// In en, this message translates to:
  /// **'New email'**
  String get accountSettingsNewEmail;

  /// No description provided for @accountSettingsCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get accountSettingsCurrentPassword;

  /// No description provided for @accountSettingsNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get accountSettingsNewPassword;

  /// No description provided for @accountSettingsConfirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get accountSettingsConfirmNewPassword;

  /// No description provided for @accountSettingsPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get accountSettingsPasswordMismatch;

  /// No description provided for @accountSettingsEmailUpdated.
  ///
  /// In en, this message translates to:
  /// **'Email updated successfully'**
  String get accountSettingsEmailUpdated;

  /// No description provided for @accountSettingsEmailLinkSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a link to your new email address. Open it to finish the change.'**
  String get accountSettingsEmailLinkSent;

  /// No description provided for @accountSettingsPasswordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password updated successfully'**
  String get accountSettingsPasswordUpdated;

  /// No description provided for @accountSettingsReauthRequired.
  ///
  /// In en, this message translates to:
  /// **'Please re-enter your password to continue'**
  String get accountSettingsReauthRequired;

  /// No description provided for @accountSettingsProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get accountSettingsProfile;

  /// No description provided for @accountSettingsDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get accountSettingsDisplayName;

  /// No description provided for @accountSettingsNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get accountSettingsNotSet;

  /// No description provided for @accountSettingsDisplayNameUpdated.
  ///
  /// In en, this message translates to:
  /// **'Display name updated successfully'**
  String get accountSettingsDisplayNameUpdated;

  /// No description provided for @accountSettingsDisplayNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get accountSettingsDisplayNameRequired;

  /// No description provided for @aboutSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSettingsTitle;

  /// No description provided for @aboutSettingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutSettingsVersion;

  /// No description provided for @aboutSettingsLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open Source Licenses'**
  String get aboutSettingsLicenses;

  /// No description provided for @aboutSettingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get aboutSettingsPrivacy;

  /// No description provided for @aboutSettingsTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get aboutSettingsTerms;

  /// No description provided for @streakMilestoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Amazing!'**
  String get streakMilestoneTitle;

  /// No description provided for @streakMilestoneWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count} Week Streak!'**
  String streakMilestoneWeeks(int count);

  /// No description provided for @streakMilestoneDays.
  ///
  /// In en, this message translates to:
  /// **'You\'ve logged actions for {count} days in a row!'**
  String streakMilestoneDays(int count);

  /// No description provided for @streakMilestoneKeepGoing.
  ///
  /// In en, this message translates to:
  /// **'Keep up the amazing work!'**
  String get streakMilestoneKeepGoing;

  /// No description provided for @streakMilestoneContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get streakMilestoneContinue;

  /// No description provided for @streakBrokenTitle.
  ///
  /// In en, this message translates to:
  /// **'Streak Broken'**
  String get streakBrokenTitle;

  /// No description provided for @streakBrokenMessage.
  ///
  /// In en, this message translates to:
  /// **'Don\'t worry! Start a new streak today.'**
  String get streakBrokenMessage;

  /// No description provided for @streakBrokenStartNew.
  ///
  /// In en, this message translates to:
  /// **'Start New Streak'**
  String get streakBrokenStartNew;

  /// No description provided for @mascotGreetingWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome back!'**
  String get mascotGreetingWelcome;

  /// Home mascot's daily greeting when the streak is still live
  ///
  /// In en, this message translates to:
  /// **'{count}-day streak! Log an action to keep it.'**
  String mascotGreetingStreak(int count);

  /// No description provided for @mascotGreetingNoStreak.
  ///
  /// In en, this message translates to:
  /// **'Log an action to start a new streak.'**
  String get mascotGreetingNoStreak;

  /// No description provided for @mascotGreetingReturn.
  ///
  /// In en, this message translates to:
  /// **'I\'m glad you\'re here.'**
  String get mascotGreetingReturn;

  /// Home mascot's daily greeting when it recalls the personal goal
  ///
  /// In en, this message translates to:
  /// **'I remember your goal: “{goal}”'**
  String mascotRemembersGoal(String goal);

  /// Mascot's speech bubble when a streak becomes the longest so far
  ///
  /// In en, this message translates to:
  /// **'{count} days: your longest streak yet!'**
  String mascotCheerLongestStreak(int count);

  /// Mascot's speech bubble after the first log of the day
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Streak started!} other{{count}-day streak!}}'**
  String mascotCheerStreak(int count);

  /// No description provided for @sortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortLabel;

  /// Sort button tooltip and accessible name; option is the active sort
  ///
  /// In en, this message translates to:
  /// **'Sort: {option}'**
  String sortButtonTooltip(String option);

  /// Sort option that shows actions in a random order, new on each visit
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get sortShuffle;

  /// No description provided for @sortAlphabeticalAZ.
  ///
  /// In en, this message translates to:
  /// **'Name (A-Z)'**
  String get sortAlphabeticalAZ;

  /// No description provided for @sortAlphabeticalZA.
  ///
  /// In en, this message translates to:
  /// **'Name (Z-A)'**
  String get sortAlphabeticalZA;

  /// No description provided for @sortCo2HighToLow.
  ///
  /// In en, this message translates to:
  /// **'CO2e (High to Low)'**
  String get sortCo2HighToLow;

  /// No description provided for @sortCo2LowToHigh.
  ///
  /// In en, this message translates to:
  /// **'CO2e (Low to High)'**
  String get sortCo2LowToHigh;

  /// No description provided for @sortPointsHighToLow.
  ///
  /// In en, this message translates to:
  /// **'Points (High to Low)'**
  String get sortPointsHighToLow;

  /// No description provided for @sortPointsLowToHigh.
  ///
  /// In en, this message translates to:
  /// **'Points (Low to High)'**
  String get sortPointsLowToHigh;

  /// No description provided for @filterBySDG.
  ///
  /// In en, this message translates to:
  /// **'Filter by SDG'**
  String get filterBySDG;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allCategories;

  /// No description provided for @sdgYourImpact.
  ///
  /// In en, this message translates to:
  /// **'Your Impact'**
  String get sdgYourImpact;

  /// No description provided for @sdgActionsLogged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} action logged} other{{count} actions logged}}'**
  String sdgActionsLogged(int count);

  /// No description provided for @sdgCo2SavedForGoal.
  ///
  /// In en, this message translates to:
  /// **'{amount} CO2e saved for this goal'**
  String sdgCo2SavedForGoal(String amount);

  /// No description provided for @sdgRelatedActions.
  ///
  /// In en, this message translates to:
  /// **'Related Actions'**
  String get sdgRelatedActions;

  /// No description provided for @sdgViewAllActions.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get sdgViewAllActions;

  /// No description provided for @sdgResources.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get sdgResources;

  /// No description provided for @sdgLearnOnlyExplanation.
  ///
  /// In en, this message translates to:
  /// **'This goal addresses systemic issues that require collective action. While you can\'t log daily actions for it directly, learning about it helps you understand the bigger picture and find ways to contribute.'**
  String get sdgLearnOnlyExplanation;

  /// No description provided for @sdgWaysToContribute.
  ///
  /// In en, this message translates to:
  /// **'Ways to Contribute'**
  String get sdgWaysToContribute;

  /// No description provided for @sdgNoActionsYet.
  ///
  /// In en, this message translates to:
  /// **'No actions logged for this goal yet'**
  String get sdgNoActionsYet;

  /// No description provided for @learnOnlyBadge.
  ///
  /// In en, this message translates to:
  /// **'Learn'**
  String get learnOnlyBadge;

  /// No description provided for @learnOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Learn About This Action'**
  String get learnOnlyTitle;

  /// No description provided for @learnOnlyDescription.
  ///
  /// In en, this message translates to:
  /// **'This action supports broader sustainability goals. While it can\'t be logged directly, learning about it helps you understand the bigger picture.'**
  String get learnOnlyDescription;

  /// No description provided for @learnOnlyRelatedSdgs.
  ///
  /// In en, this message translates to:
  /// **'Related Goals'**
  String get learnOnlyRelatedSdgs;

  /// No description provided for @learnOnlyDismiss.
  ///
  /// In en, this message translates to:
  /// **'Got It'**
  String get learnOnlyDismiss;

  /// No description provided for @settingsAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Share usage data'**
  String get settingsAnalytics;

  /// No description provided for @settingsPrivacySection.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacySection;

  /// No description provided for @settingsAnalyticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Help improve Seed by sharing anonymous usage data'**
  String get settingsAnalyticsSubtitle;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicyTitle;

  /// No description provided for @termsOfServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfServiceTitle;

  /// No description provided for @legalLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated: {date}'**
  String legalLastUpdated(String date);

  /// No description provided for @eggDiscoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'A Mysterious Egg!'**
  String get eggDiscoveryTitle;

  /// No description provided for @eggDiscoveryMessage.
  ///
  /// In en, this message translates to:
  /// **'Overnight, a mysterious egg appeared beside {mascotName}!'**
  String eggDiscoveryMessage(String mascotName);

  /// No description provided for @eggDiscoverySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Log actions every day for 7 days to hatch it.'**
  String get eggDiscoverySubtitle;

  /// No description provided for @eggDaysLeftHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Log actions on {count} more day to hatch your egg.} other{Log actions on {count} more days to hatch your egg.}} Miss a day and the count starts again.'**
  String eggDaysLeftHint(int count);

  /// Line under the streak in the mascot's speech while the user has an egg
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Your egg hatches in {count} more day.} other{Your egg hatches in {count} more days.}}'**
  String eggHatchesIn(int count);

  /// No description provided for @eggStreakResetMessage.
  ///
  /// In en, this message translates to:
  /// **'You missed a day, so your egg\'s count started again.'**
  String get eggStreakResetMessage;

  /// No description provided for @speciesUnlockHint.
  ///
  /// In en, this message translates to:
  /// **'When a companion reaches Level {level}, you find an egg. A new companion hatches from it.'**
  String speciesUnlockHint(int level);

  /// No description provided for @eggDiscoveryDismiss.
  ///
  /// In en, this message translates to:
  /// **'How exciting!'**
  String get eggDiscoveryDismiss;

  /// No description provided for @eggHatchingTitle.
  ///
  /// In en, this message translates to:
  /// **'It\'s Hatching!'**
  String get eggHatchingTitle;

  /// No description provided for @eggHatchingNamePrompt.
  ///
  /// In en, this message translates to:
  /// **'Give your new companion a name'**
  String get eggHatchingNamePrompt;

  /// No description provided for @eggHatchingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Welcome!'**
  String get eggHatchingConfirm;

  /// No description provided for @eggProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Day {current}/{total}'**
  String eggProgressLabel(int current, int total);

  /// No description provided for @mascotCollectionTitle.
  ///
  /// In en, this message translates to:
  /// **'My Mascots'**
  String get mascotCollectionTitle;

  /// No description provided for @mascotSwitchConfirm.
  ///
  /// In en, this message translates to:
  /// **'Switch Mascot?'**
  String get mascotSwitchConfirm;

  /// No description provided for @mascotSwitchConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Switch to {name}?'**
  String mascotSwitchConfirmBody(String name);

  /// No description provided for @switchMascotButton.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get switchMascotButton;

  /// No description provided for @actionScienceTooltip.
  ///
  /// In en, this message translates to:
  /// **'About this action'**
  String get actionScienceTooltip;

  /// No description provided for @maxEvolutionTitle.
  ///
  /// In en, this message translates to:
  /// **'Maximum Evolution!'**
  String get maxEvolutionTitle;

  /// No description provided for @maxEvolutionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your companion has reached their full potential!'**
  String get maxEvolutionSubtitle;

  /// No description provided for @maxEvolutionEggHint.
  ///
  /// In en, this message translates to:
  /// **'Nurture your egg to discover a new companion!'**
  String get maxEvolutionEggHint;

  /// No description provided for @maxEvolutionSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Your companion is fully grown. Choose another one in My Mascots and help it grow!'**
  String get maxEvolutionSwitchHint;

  /// No description provided for @sdgAboutGoal.
  ///
  /// In en, this message translates to:
  /// **'About this Goal'**
  String get sdgAboutGoal;

  /// No description provided for @sdgViewTargets.
  ///
  /// In en, this message translates to:
  /// **'View targets'**
  String get sdgViewTargets;

  /// No description provided for @sdgTargetsTitle.
  ///
  /// In en, this message translates to:
  /// **'UN Targets'**
  String get sdgTargetsTitle;

  /// No description provided for @notifDailyReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily challenge reminder'**
  String get notifDailyReminder;

  /// No description provided for @notifDailyReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A nudge when today\'s eco-fact is still locked'**
  String get notifDailyReminderSubtitle;

  /// No description provided for @notifReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get notifReminderTime;

  /// No description provided for @notifReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s eco-fact is waiting'**
  String get notifReminderTitle;

  /// No description provided for @notifReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Complete today\'s challenge to unlock it.'**
  String get notifReminderBody;

  /// No description provided for @notifActionReminders.
  ///
  /// In en, this message translates to:
  /// **'Action reminders'**
  String get notifActionReminders;

  /// No description provided for @notifActionRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders you set on actions'**
  String get notifActionRemindersSubtitle;

  /// No description provided for @notifActionReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Your reminder for today. Tap to log it once it\'s done.'**
  String get notifActionReminderBody;

  /// No description provided for @notifStyle.
  ///
  /// In en, this message translates to:
  /// **'Notification style'**
  String get notifStyle;

  /// No description provided for @notifStyleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sound, vibration and banners, in your phone\'s settings'**
  String get notifStyleSubtitle;

  /// No description provided for @notifBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Seed. Turn them on in your phone\'s settings.'**
  String get notifBlocked;

  /// No description provided for @notifBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked'**
  String get notifBlockedTitle;

  /// No description provided for @notifBlockedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap to allow them in your phone\'s settings'**
  String get notifBlockedSubtitle;

  /// No description provided for @notifOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get notifOpenSettings;

  /// No description provided for @reminderSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get reminderSheetTitle;

  /// No description provided for @reminderSetTooltip.
  ///
  /// In en, this message translates to:
  /// **'Set a reminder'**
  String get reminderSetTooltip;

  /// No description provided for @reminderEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get reminderEditTooltip;

  /// No description provided for @reminderPausedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder (action reminders are off)'**
  String get reminderPausedTooltip;

  /// No description provided for @reminderDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get reminderDays;

  /// No description provided for @reminderForever.
  ///
  /// In en, this message translates to:
  /// **'Forever'**
  String get reminderForever;

  /// No description provided for @reminderRepeat.
  ///
  /// In en, this message translates to:
  /// **'Number of times'**
  String get reminderRepeat;

  /// No description provided for @reminderRepeatCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 time} other{{count} times}}'**
  String reminderRepeatCount(int count);

  /// No description provided for @reminderFewer.
  ///
  /// In en, this message translates to:
  /// **'Fewer times'**
  String get reminderFewer;

  /// No description provided for @reminderMore.
  ///
  /// In en, this message translates to:
  /// **'More times'**
  String get reminderMore;

  /// No description provided for @reminderLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last reminder: {date}'**
  String reminderLastDay(String date);

  /// No description provided for @reminderSaved.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved'**
  String get reminderSaved;

  /// No description provided for @reminderLimit.
  ///
  /// In en, this message translates to:
  /// **'You can have up to {max} action reminders.'**
  String reminderLimit(int max);

  /// No description provided for @reminderSummary.
  ///
  /// In en, this message translates to:
  /// **'{days} at {time}'**
  String reminderSummary(String days, String time, int hour);

  /// No description provided for @reminderSummaryUntil.
  ///
  /// In en, this message translates to:
  /// **'{days} at {time}, until {date}'**
  String reminderSummaryUntil(String days, String time, int hour, String date);

  /// Joins weekday names in a reminder summary.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get reminderDaySeparator;

  /// No description provided for @reminderManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get reminderManage;

  /// No description provided for @remindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersTitle;

  /// No description provided for @reminderManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage reminders'**
  String get reminderManageTitle;

  /// No description provided for @reminderManageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Daily challenge and action reminders'**
  String get reminderManageSubtitle;

  /// No description provided for @reminderListIntro.
  ///
  /// In en, this message translates to:
  /// **'Set a reminder with the bell on any action, up to {max}. Tap one to change or delete it.'**
  String reminderListIntro(int max);

  /// No description provided for @reminderListEmpty.
  ///
  /// In en, this message translates to:
  /// **'No action reminders yet.'**
  String get reminderListEmpty;

  /// No description provided for @reminderEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get reminderEveryDay;

  /// No description provided for @settingsPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsPreferences;

  /// No description provided for @settingsVersionFormat.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersionFormat(String version);

  /// No description provided for @settingsErrorLoading.
  ///
  /// In en, this message translates to:
  /// **'Error loading settings'**
  String get settingsErrorLoading;

  /// No description provided for @settingsSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get settingsSupport;

  /// No description provided for @settingsFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send Feedback'**
  String get settingsFeedback;

  /// No description provided for @settingsFeedbackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Report a bug or share your thoughts'**
  String get settingsFeedbackSubtitle;

  /// No description provided for @aboutLegal.
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get aboutLegal;

  /// No description provided for @aboutFooterSdg.
  ///
  /// In en, this message translates to:
  /// **'Seed helps track sustainable actions aligned with the UN Sustainable Development Goals.'**
  String get aboutFooterSdg;

  /// No description provided for @aboutFooterMade.
  ///
  /// In en, this message translates to:
  /// **'Made with care for our planet.'**
  String get aboutFooterMade;

  /// No description provided for @aboutSdgIconsCredit.
  ///
  /// In en, this message translates to:
  /// **'SDG icons: United Nations'**
  String get aboutSdgIconsCredit;

  /// No description provided for @aboutFactSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get aboutFactSources;

  /// No description provided for @aboutSubtitleTracker.
  ///
  /// In en, this message translates to:
  /// **'Seed - Sustainability Habit Tracker'**
  String get aboutSubtitleTracker;

  /// No description provided for @feedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Send Feedback'**
  String get feedbackTitle;

  /// No description provided for @feedbackCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get feedbackCategoryLabel;

  /// No description provided for @feedbackCategoryBug.
  ///
  /// In en, this message translates to:
  /// **'Bug Report'**
  String get feedbackCategoryBug;

  /// No description provided for @feedbackCategoryFeature.
  ///
  /// In en, this message translates to:
  /// **'Feature Request'**
  String get feedbackCategoryFeature;

  /// No description provided for @feedbackCategoryGeneral.
  ///
  /// In en, this message translates to:
  /// **'General Feedback'**
  String get feedbackCategoryGeneral;

  /// No description provided for @feedbackDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Describe your feedback'**
  String get feedbackDescriptionLabel;

  /// No description provided for @feedbackDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Tell us what\'s on your mind...'**
  String get feedbackDescriptionHint;

  /// No description provided for @feedbackMetadataNote.
  ///
  /// In en, this message translates to:
  /// **'The following info is included to help us investigate: app version, device and OS, language, and your account ID.'**
  String get feedbackMetadataNote;

  /// No description provided for @feedbackMetaAppVersion.
  ///
  /// In en, this message translates to:
  /// **'App v{version}'**
  String feedbackMetaAppVersion(String version);

  /// No description provided for @feedbackSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit Feedback'**
  String get feedbackSubmit;

  /// No description provided for @feedbackThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks for your feedback!'**
  String get feedbackThanks;

  /// No description provided for @feedbackMailFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open your mail app. Please try again.'**
  String get feedbackMailFailed;

  /// No description provided for @mascotEvolutionTimeline.
  ///
  /// In en, this message translates to:
  /// **'Evolution Timeline'**
  String get mascotEvolutionTimeline;

  /// No description provided for @mascotNextEvolution.
  ///
  /// In en, this message translates to:
  /// **'Next Evolution'**
  String get mascotNextEvolution;

  /// No description provided for @mascotStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Our Journey'**
  String get mascotStatsTitle;

  /// No description provided for @mascotStatBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get mascotStatBirthday;

  /// No description provided for @mascotStatDaysTogether.
  ///
  /// In en, this message translates to:
  /// **'Days together'**
  String get mascotStatDaysTogether;

  /// No description provided for @mascotStatCo2Together.
  ///
  /// In en, this message translates to:
  /// **'CO2e saved together'**
  String get mascotStatCo2Together;

  /// No description provided for @mascotLevelShort.
  ///
  /// In en, this message translates to:
  /// **'Lv {level}'**
  String mascotLevelShort(int level);

  /// No description provided for @mascotLevelsToGo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} level to go} other{{count} levels to go}}'**
  String mascotLevelsToGo(int count);

  /// No description provided for @mascotLevelProgress.
  ///
  /// In en, this message translates to:
  /// **'Level {current} / {max}'**
  String mascotLevelProgress(int current, int max);

  /// No description provided for @homeExploreGoals.
  ///
  /// In en, this message translates to:
  /// **'Discover the SDGs'**
  String get homeExploreGoals;

  /// No description provided for @homeExploreGoalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap to learn about the UN Sustainable Development Goals'**
  String get homeExploreGoalsSubtitle;

  /// No description provided for @homeLearnMore.
  ///
  /// In en, this message translates to:
  /// **'Learn more at UN.org'**
  String get homeLearnMore;

  /// No description provided for @homePoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get homePoints;

  /// No description provided for @myGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'My Goal'**
  String get myGoalTitle;

  /// No description provided for @myGoalEmptyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap to set your sustainability goal'**
  String get myGoalEmptyPrompt;

  /// No description provided for @myGoalUpdated.
  ///
  /// In en, this message translates to:
  /// **'Goal updated successfully'**
  String get myGoalUpdated;

  /// No description provided for @goalPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your goal'**
  String get goalPickerTitle;

  /// No description provided for @goalPickerCustomOption.
  ///
  /// In en, this message translates to:
  /// **'Write your own'**
  String get goalPickerCustomOption;

  /// No description provided for @goalPickerCustomHint.
  ///
  /// In en, this message translates to:
  /// **'My goal is...'**
  String get goalPickerCustomHint;

  /// No description provided for @personalGoalReduceFlights.
  ///
  /// In en, this message translates to:
  /// **'Reduce long-haul flights'**
  String get personalGoalReduceFlights;

  /// No description provided for @personalGoalPlantBased.
  ///
  /// In en, this message translates to:
  /// **'Eat more plant-based meals'**
  String get personalGoalPlantBased;

  /// No description provided for @personalGoalLessPlastic.
  ///
  /// In en, this message translates to:
  /// **'Cut out single-use plastic'**
  String get personalGoalLessPlastic;

  /// No description provided for @personalGoalWalkBike.
  ///
  /// In en, this message translates to:
  /// **'Walk or bike instead of driving'**
  String get personalGoalWalkBike;

  /// No description provided for @personalGoalLessFoodWaste.
  ///
  /// In en, this message translates to:
  /// **'Waste less food'**
  String get personalGoalLessFoodWaste;

  /// No description provided for @personalGoalBuyLess.
  ///
  /// In en, this message translates to:
  /// **'Buy less, reuse more'**
  String get personalGoalBuyLess;

  /// No description provided for @personalGoalInspireOthers.
  ///
  /// In en, this message translates to:
  /// **'Inspire friends and family to act'**
  String get personalGoalInspireOthers;

  /// No description provided for @personalGoalSaveWorld.
  ///
  /// In en, this message translates to:
  /// **'Save the world'**
  String get personalGoalSaveWorld;

  /// No description provided for @sdgGoalNumber.
  ///
  /// In en, this message translates to:
  /// **'Goal {number}'**
  String sdgGoalNumber(int number);

  /// No description provided for @sdgGoalNumberTitle.
  ///
  /// In en, this message translates to:
  /// **'Goal {number}: {title}'**
  String sdgGoalNumberTitle(int number, String title);

  /// No description provided for @sdgProgressChart.
  ///
  /// In en, this message translates to:
  /// **'Global progress'**
  String get sdgProgressChart;

  /// No description provided for @sdgProgressChartHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to enlarge'**
  String get sdgProgressChartHint;

  /// No description provided for @sdgBadge.
  ///
  /// In en, this message translates to:
  /// **'UN SDG'**
  String get sdgBadge;

  /// No description provided for @buttonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get buttonDelete;

  /// No description provided for @buttonSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get buttonSkip;

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get authWelcomeBack;

  /// No description provided for @authWelcomeNew.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Seed'**
  String get authWelcomeNew;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue your sustainability journey'**
  String get authSignInSubtitle;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authOrContinueWith.
  ///
  /// In en, this message translates to:
  /// **'or continue with'**
  String get authOrContinueWith;

  /// No description provided for @authNoAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get authNoAccount;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authCreateAccount;

  /// No description provided for @authCreateAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start your sustainability journey today'**
  String get authCreateAccountSubtitle;

  /// No description provided for @authOrSignUpWith.
  ///
  /// In en, this message translates to:
  /// **'or sign up with'**
  String get authOrSignUpWith;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authHaveAccount;

  /// No description provided for @authAgreePrefix.
  ///
  /// In en, this message translates to:
  /// **'I agree to the '**
  String get authAgreePrefix;

  /// No description provided for @authAgreeAnd.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get authAgreeAnd;

  /// No description provided for @authAcceptTermsError.
  ///
  /// In en, this message translates to:
  /// **'Please accept the Terms of Service and Privacy Policy'**
  String get authAcceptTermsError;

  /// No description provided for @authForgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get authForgotPasswordTitle;

  /// No description provided for @authForgotPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address'**
  String get authForgotPasswordHint;

  /// No description provided for @authForgotPasswordSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get authForgotPasswordSend;

  /// No description provided for @authForgotPasswordSent.
  ///
  /// In en, this message translates to:
  /// **'If an account exists with this email, a password reset link has been sent.'**
  String get authForgotPasswordSent;

  /// No description provided for @authVerifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify Email'**
  String get authVerifyEmailTitle;

  /// No description provided for @authCheckEmail.
  ///
  /// In en, this message translates to:
  /// **'Check Your Email'**
  String get authCheckEmail;

  /// No description provided for @authVerificationSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a verification link to:'**
  String get authVerificationSentTo;

  /// No description provided for @authVerifyInstructions.
  ///
  /// In en, this message translates to:
  /// **'Click the link in the email to verify your account, then return here and tap the button below. No email? Check your spam folder.'**
  String get authVerifyInstructions;

  /// No description provided for @authChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get authChecking;

  /// No description provided for @authVerifiedButton.
  ///
  /// In en, this message translates to:
  /// **'I\'ve Verified My Email'**
  String get authVerifiedButton;

  /// No description provided for @authVerificationSent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent!'**
  String get authVerificationSent;

  /// No description provided for @authResendEmail.
  ///
  /// In en, this message translates to:
  /// **'Resend Email'**
  String get authResendEmail;

  /// No description provided for @authDifferentEmail.
  ///
  /// In en, this message translates to:
  /// **'Use a Different Email'**
  String get authDifferentEmail;

  /// No description provided for @authEmailVerified.
  ///
  /// In en, this message translates to:
  /// **'Email verified! Welcome to Seed!'**
  String get authEmailVerified;

  /// No description provided for @authEmailNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Email not verified yet. Please check your inbox and click the verification link.'**
  String get authEmailNotVerified;

  /// No description provided for @authValidationEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get authValidationEmailRequired;

  /// No description provided for @authValidationEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get authValidationEmailInvalid;

  /// No description provided for @authValidationPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password'**
  String get authValidationPasswordRequired;

  /// No description provided for @authValidationPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get authValidationPasswordShort;

  /// No description provided for @authValidationConfirmRequired.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password'**
  String get authValidationConfirmRequired;

  /// No description provided for @pointsAbbreviated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} pt} other{{count} pts}}'**
  String pointsAbbreviated(int count);

  /// No description provided for @stageFallback.
  ///
  /// In en, this message translates to:
  /// **'Stage {stage}'**
  String stageFallback(int stage);

  /// No description provided for @dayDetailActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get dayDetailActions;

  /// No description provided for @dayDetailNoActions.
  ///
  /// In en, this message translates to:
  /// **'No actions logged this day'**
  String get dayDetailNoActions;

  /// No description provided for @dayDetailFactLocked.
  ///
  /// In en, this message translates to:
  /// **'No eco-fact unlocked this day'**
  String get dayDetailFactLocked;

  /// No description provided for @ecoFactTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Eco-Fact'**
  String get ecoFactTitle;

  /// No description provided for @ecoFactDidYouKnow.
  ///
  /// In en, this message translates to:
  /// **'Did you know?'**
  String get ecoFactDidYouKnow;

  /// No description provided for @ecoFactSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get ecoFactSource;

  /// No description provided for @sourcesPageLink.
  ///
  /// In en, this message translates to:
  /// **'See quote and source on our website'**
  String get sourcesPageLink;

  /// Link to our website for an entry that has no quote
  ///
  /// In en, this message translates to:
  /// **'See the source notes on our website'**
  String get sourceNotesPageLink;

  /// No description provided for @ecoFactSourceSays.
  ///
  /// In en, this message translates to:
  /// **'The source says'**
  String get ecoFactSourceSays;

  /// No description provided for @quoted.
  ///
  /// In en, this message translates to:
  /// **'“{text}”'**
  String quoted(String text);

  /// No description provided for @labelPrefix.
  ///
  /// In en, this message translates to:
  /// **'{label}: '**
  String labelPrefix(String label);

  /// No description provided for @sentencePair.
  ///
  /// In en, this message translates to:
  /// **'{first} {second}'**
  String sentencePair(String first, String second);

  /// No description provided for @ecoFactLocked.
  ///
  /// In en, this message translates to:
  /// **'Complete today\'s challenge to unlock this fact!'**
  String get ecoFactLocked;

  /// No description provided for @ecoFactLockedAction.
  ///
  /// In en, this message translates to:
  /// **'Go to today\'s challenge'**
  String get ecoFactLockedAction;

  /// No description provided for @ecoFactInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get ecoFactInboxTitle;

  /// No description provided for @ecoFactInboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No mail yet. Complete today\'s challenge to receive your first eco-fact.'**
  String get ecoFactInboxEmpty;

  /// No description provided for @ecoFactInboxLockedSubject.
  ///
  /// In en, this message translates to:
  /// **'Locked eco-fact'**
  String get ecoFactInboxLockedSubject;

  /// No description provided for @ecoFactCategoryComparison.
  ///
  /// In en, this message translates to:
  /// **'Comparison'**
  String get ecoFactCategoryComparison;

  /// No description provided for @ecoFactCategoryIndividual.
  ///
  /// In en, this message translates to:
  /// **'Individual Impact'**
  String get ecoFactCategoryIndividual;

  /// No description provided for @ecoFactCategoryMythBuster.
  ///
  /// In en, this message translates to:
  /// **'Myth Buster'**
  String get ecoFactCategoryMythBuster;

  /// No description provided for @ecoFactCategoryNatureWonder.
  ///
  /// In en, this message translates to:
  /// **'Nature Wonder'**
  String get ecoFactCategoryNatureWonder;

  /// No description provided for @ecoFactCategoryPositiveNews.
  ///
  /// In en, this message translates to:
  /// **'Positive News'**
  String get ecoFactCategoryPositiveNews;

  /// No description provided for @challengeDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Challenge'**
  String get challengeDialogTitle;

  /// No description provided for @challengeDialogLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get challengeDialogLater;

  /// No description provided for @challengeDialogLogAction.
  ///
  /// In en, this message translates to:
  /// **'Log Action'**
  String get challengeDialogLogAction;

  /// No description provided for @challengeTabLabel.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get challengeTabLabel;

  /// No description provided for @challengeCompleted.
  ///
  /// In en, this message translates to:
  /// **'Complete!'**
  String get challengeCompleted;

  /// No description provided for @challengeNotCompleted.
  ///
  /// In en, this message translates to:
  /// **'Not yet completed'**
  String get challengeNotCompleted;

  /// No description provided for @challengeSeeFact.
  ///
  /// In en, this message translates to:
  /// **'See today\'s eco-fact'**
  String get challengeSeeFact;

  /// No description provided for @challengeOverline.
  ///
  /// In en, this message translates to:
  /// **'Daily action challenge'**
  String get challengeOverline;

  /// Daily challenge card; action is the library action's name
  ///
  /// In en, this message translates to:
  /// **'Log \'{action}\' to unlock today\'s eco-fact'**
  String challengeLogAction(String action);

  /// Daily challenge card hint; category is an ActionCategory name
  ///
  /// In en, this message translates to:
  /// **'{category, select, recycling{Any recycling action counts} transport{Any transport action counts} food{Any food action counts} energy{Any energy action counts} consumption{Any consumption action counts} water{Any water action counts} community{Any community action counts} advocacy{Any advocacy action counts} other{Any action in this category counts}}'**
  String challengeAnyActionCounts(String category);

  /// Daily challenge card fallback; category is an ActionCategory name
  ///
  /// In en, this message translates to:
  /// **'{category, select, recycling{Log any recycling action to unlock today\'s eco-fact} transport{Log any transport action to unlock today\'s eco-fact} food{Log any food action to unlock today\'s eco-fact} energy{Log any energy action to unlock today\'s eco-fact} consumption{Log any consumption action to unlock today\'s eco-fact} water{Log any water action to unlock today\'s eco-fact} community{Log any community action to unlock today\'s eco-fact} advocacy{Log any advocacy action to unlock today\'s eco-fact} other{Log any action to unlock today\'s eco-fact}}'**
  String challengeLogAnyAction(String category);

  /// No description provided for @challengeStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{days} day challenge streak'**
  String challengeStreakDays(int days);

  /// No description provided for @challengeMultiDayProgress.
  ///
  /// In en, this message translates to:
  /// **'Day {current} of {target}'**
  String challengeMultiDayProgress(int current, int target);

  /// No description provided for @challengeCompletedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Challenge completed! Eco-fact unlocked!'**
  String get challengeCompletedSnackbar;

  /// No description provided for @challengesScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Multi-Day Challenges'**
  String get challengesScreenTitle;

  /// No description provided for @challengeStart.
  ///
  /// In en, this message translates to:
  /// **'Start Challenge'**
  String get challengeStart;

  /// No description provided for @challengeStartConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start this challenge?'**
  String get challengeStartConfirm;

  /// No description provided for @challengeActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get challengeActive;

  /// No description provided for @challengeCompletedBadge.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get challengeCompletedBadge;

  /// No description provided for @challengeAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get challengeAvailable;

  /// No description provided for @challengeAbandon.
  ///
  /// In en, this message translates to:
  /// **'Abandon'**
  String get challengeAbandon;

  /// No description provided for @challengeAbandonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Abandon this challenge? Progress will be lost.'**
  String get challengeAbandonConfirm;

  /// No description provided for @challengeDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{{days} day} other{{days} days}}'**
  String challengeDays(int days);

  /// No description provided for @challengeAnyCategory.
  ///
  /// In en, this message translates to:
  /// **'Any category'**
  String get challengeAnyCategory;

  /// No description provided for @challengeLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get challengeLocked;

  /// No description provided for @progressCalendarTab.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get progressCalendarTab;

  /// Screen reader label of a day in the progress calendar
  ///
  /// In en, this message translates to:
  /// **'{date}. {count, plural, =1{1 action} other{{count} actions}} logged. Daily goal: {target}.'**
  String calendarDayLabel(String date, int count, int target);

  /// No description provided for @ecoDexTab.
  ///
  /// In en, this message translates to:
  /// **'Eco-Dex'**
  String get ecoDexTab;

  /// No description provided for @impactTab.
  ///
  /// In en, this message translates to:
  /// **'Impact'**
  String get impactTab;

  /// No description provided for @periodToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get periodToday;

  /// No description provided for @periodThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get periodThisWeek;

  /// No description provided for @periodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get periodThisMonth;

  /// No description provided for @periodAllTime.
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get periodAllTime;

  /// No description provided for @co2SavedToday.
  ///
  /// In en, this message translates to:
  /// **'CO2e saved today'**
  String get co2SavedToday;

  /// No description provided for @co2SavedThisWeek.
  ///
  /// In en, this message translates to:
  /// **'CO2e saved this week'**
  String get co2SavedThisWeek;

  /// No description provided for @co2SavedThisMonth.
  ///
  /// In en, this message translates to:
  /// **'CO2e saved this month'**
  String get co2SavedThisMonth;

  /// No description provided for @co2SavedAllTime.
  ///
  /// In en, this message translates to:
  /// **'CO2e saved all time'**
  String get co2SavedAllTime;

  /// No description provided for @comparisonVsYesterday.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs. yesterday'**
  String comparisonVsYesterday(String percent);

  /// No description provided for @comparisonVsLastWeek.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs. last week'**
  String comparisonVsLastWeek(String percent);

  /// No description provided for @comparisonVsLastMonth.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs. last month'**
  String comparisonVsLastMonth(String percent);

  /// No description provided for @trendChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily trend, last {days} days'**
  String trendChartTitle(int days);

  /// No description provided for @trendChartAverageLabel.
  ///
  /// In en, this message translates to:
  /// **'average'**
  String get trendChartAverageLabel;

  /// No description provided for @trendChartTrendLabel.
  ///
  /// In en, this message translates to:
  /// **'trend'**
  String get trendChartTrendLabel;

  /// Explains the unit and the logarithmic axis of the trend chart
  ///
  /// In en, this message translates to:
  /// **'kg CO2e per day. Each step up is 10 times more, and days under 10 g sit at the bottom.'**
  String get trendChartAxisNote;

  /// No description provided for @trendChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{CO2e saved over 1 day} other{CO2e saved per day over {days} days}}. Average {average} a day, highest {peak}.'**
  String trendChartSemantics(int days, String average, String peak);

  /// No description provided for @categoryChartTitle.
  ///
  /// In en, this message translates to:
  /// **'By category, last {days} days'**
  String categoryChartTitle(int days);

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @equivalentToHeader.
  ///
  /// In en, this message translates to:
  /// **'Equivalent to'**
  String get equivalentToHeader;

  /// No description provided for @equivTreesLabel.
  ///
  /// In en, this message translates to:
  /// **'trees over 10 years'**
  String get equivTreesLabel;

  /// No description provided for @equivCarKmLabel.
  ///
  /// In en, this message translates to:
  /// **'km not driven'**
  String get equivCarKmLabel;

  /// No description provided for @equivPhoneChargesLabel.
  ///
  /// In en, this message translates to:
  /// **'phone charges'**
  String get equivPhoneChargesLabel;

  /// No description provided for @equivBurgersLabel.
  ///
  /// In en, this message translates to:
  /// **'beef burgers'**
  String get equivBurgersLabel;

  /// No description provided for @impactInfoTooltip.
  ///
  /// In en, this message translates to:
  /// **'How we calculate this'**
  String get impactInfoTooltip;

  /// No description provided for @impactInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'How we calculate this'**
  String get impactInfoTitle;

  /// No description provided for @impactInfoIntro.
  ///
  /// In en, this message translates to:
  /// **'We translate the CO2e you\'ve saved into everyday comparisons. The figures are illustrative -- we use world, UK and US averages and mix CO2 with CO2-equivalent (methane, grid electricity, food lifecycle), so your real impact will vary with local grid mix and supply chain. Some actions overlap: for example, a Full Vegan Day and a Skip a Beef Meal on the same day can count the same saving twice. We accept this to keep logging simple, so your total can be higher than your real saving.'**
  String get impactInfoIntro;

  /// No description provided for @impactInfoFormulaLabel.
  ///
  /// In en, this message translates to:
  /// **'Formula'**
  String get impactInfoFormulaLabel;

  /// No description provided for @impactInfoSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get impactInfoSourceLabel;

  /// No description provided for @equivTreesExplainer.
  ///
  /// In en, this message translates to:
  /// **'CO2 absorbed by one urban tree seedling over its first 10 years after planting. It is a US average for medium-growth trees that allows for seedlings that do not survive (based on US EPA).'**
  String get equivTreesExplainer;

  /// No description provided for @equivCarKmExplainer.
  ///
  /// In en, this message translates to:
  /// **'Emissions per kilometre of an average UK petrol car, including the emissions of producing and delivering its fuel (DESNZ 2026).'**
  String get equivCarKmExplainer;

  /// No description provided for @equivPhoneChargesExplainer.
  ///
  /// In en, this message translates to:
  /// **'CO2e from the grid electricity needed to fully charge a common smartphone (0.019 kWh, US EPA), at the world average grid mix (458 g CO2e per kWh, Ember, 2025). The same charge emits less on a cleaner grid and more on a coal-heavy grid.'**
  String get equivPhoneChargesExplainer;

  /// No description provided for @equivBurgersExplainer.
  ///
  /// In en, this message translates to:
  /// **'Emissions of the 113 g beef patty in one burger, from cattle farming to retail. The same weight of chicken emits roughly 7x less. The same weight of dried beans or lentils emits roughly 40x less.'**
  String get equivBurgersExplainer;

  /// No description provided for @equivFormulaTemplate.
  ///
  /// In en, this message translates to:
  /// **'g saved / {factor}'**
  String equivFormulaTemplate(String factor);

  /// No description provided for @ecoDexTitle.
  ///
  /// In en, this message translates to:
  /// **'Eco-Dex'**
  String get ecoDexTitle;

  /// No description provided for @ecoDexProgress.
  ///
  /// In en, this message translates to:
  /// **'{discovered} / {total} discovered'**
  String ecoDexProgress(int discovered, int total);

  /// No description provided for @ecoDexLocked.
  ///
  /// In en, this message translates to:
  /// **'Undiscovered'**
  String get ecoDexLocked;

  /// No description provided for @ecoDexViewSource.
  ///
  /// In en, this message translates to:
  /// **'View source'**
  String get ecoDexViewSource;

  /// No description provided for @ecoDexAchievement.
  ///
  /// In en, this message translates to:
  /// **'Achievement: {hint}'**
  String ecoDexAchievement(String hint);

  /// No description provided for @ecoDexNewDiscovery.
  ///
  /// In en, this message translates to:
  /// **'New Eco-Dex discovery!'**
  String get ecoDexNewDiscovery;

  /// No description provided for @ecoDexNextUp.
  ///
  /// In en, this message translates to:
  /// **'Next Up'**
  String get ecoDexNextUp;

  /// No description provided for @ecoDexDiscoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Achievement unlocked!'**
  String get ecoDexDiscoveryTitle;

  /// No description provided for @ecoDexEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Eco-Dex: {name}'**
  String ecoDexEntryTitle(String name);

  /// No description provided for @ecoDexDiscoveryAcknowledge.
  ///
  /// In en, this message translates to:
  /// **'Awesome!'**
  String get ecoDexDiscoveryAcknowledge;

  /// No description provided for @ecoDexDiscoveryMoreQueued.
  ///
  /// In en, this message translates to:
  /// **'+{count} more queued'**
  String ecoDexDiscoveryMoreQueued(int count);

  /// No description provided for @ecoDexEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Log your first action to make your first discovery.'**
  String get ecoDexEmptyHint;

  /// No description provided for @ecoDexInfoTooltip.
  ///
  /// In en, this message translates to:
  /// **'About the Eco-Dex'**
  String get ecoDexInfoTooltip;

  /// No description provided for @ecoDexInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'About the Eco-Dex'**
  String get ecoDexInfoTitle;

  /// No description provided for @ecoDexInfoBody.
  ///
  /// In en, this message translates to:
  /// **'The Eco-Dex is your encyclopedia of facts about our planet. Entries unlock automatically as you use Seed: logging actions, saving CO2e, keeping up streaks, completing challenges, and reading eco facts. Tap a locked card for a hint on how to discover it, and tap a discovered entry to read its full fact. Discoveries do not award points: each one rewards you with knowledge.'**
  String get ecoDexInfoBody;

  /// No description provided for @transportCalculatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Transport Calculator'**
  String get transportCalculatorTitle;

  /// No description provided for @calculatorsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Calculators'**
  String get calculatorsSheetTitle;

  /// No description provided for @calculatorHomeEnergy.
  ///
  /// In en, this message translates to:
  /// **'Home energy'**
  String get calculatorHomeEnergy;

  /// No description provided for @exploreTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get exploreTitle;

  /// No description provided for @explorePlayHeader.
  ///
  /// In en, this message translates to:
  /// **'Learn and play'**
  String get explorePlayHeader;

  /// No description provided for @exploreTransportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Two routes, any mix of modes'**
  String get exploreTransportSubtitle;

  /// No description provided for @exploreFoodSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Two meals, ingredient by ingredient'**
  String get exploreFoodSubtitle;

  /// No description provided for @exploreEnergySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Two routines, from showers to tumble drying'**
  String get exploreEnergySubtitle;

  /// No description provided for @exploreEnergyRankedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Everyday habits ranked by energy'**
  String get exploreEnergyRankedSubtitle;

  /// No description provided for @exploreQuizSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which produces more carbon?'**
  String get exploreQuizSubtitle;

  /// No description provided for @mascotLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Your mascot'**
  String get mascotLinkTitle;

  /// No description provided for @transportJourneyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add a leg to build your journey and see its CO2e footprint.'**
  String get transportJourneyEmpty;

  /// Button under each journey column that opens the mode picker for that column
  ///
  /// In en, this message translates to:
  /// **'Add leg'**
  String get transportAddLeg;

  /// No description provided for @transportEditLeg.
  ///
  /// In en, this message translates to:
  /// **'Edit leg'**
  String get transportEditLeg;

  /// No description provided for @transportSelectMode.
  ///
  /// In en, this message translates to:
  /// **'Choose a transport mode'**
  String get transportSelectMode;

  /// No description provided for @transportChangeMode.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get transportChangeMode;

  /// No description provided for @transportDistanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Distance (km)'**
  String get transportDistanceLabel;

  /// No description provided for @transportDistanceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a distance of more than 0 km'**
  String get transportDistanceInvalid;

  /// No description provided for @transportDistanceEstimateNote.
  ///
  /// In en, this message translates to:
  /// **'Estimate derived from city locations. Edit it to match your route.'**
  String get transportDistanceEstimateNote;

  /// Placeholder in the leg editor's distance field when the chosen city pair has no estimate for this mode (water-blocked or out of range); clears on focus so the user can type
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get transportDistanceUnknown;

  /// Shown in the leg editor when the leg's cities imply a different flight band than the air mode picked
  ///
  /// In en, this message translates to:
  /// **'This route counts as {band}, so a short hop is never priced as a long-haul flight.'**
  String transportFlightBandNote(String band);

  /// No description provided for @transportOccupantsLabel.
  ///
  /// In en, this message translates to:
  /// **'People in the vehicle'**
  String get transportOccupantsLabel;

  /// No description provided for @transportOccupantsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a person'**
  String get transportOccupantsAdd;

  /// No description provided for @transportOccupantsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove a person'**
  String get transportOccupantsRemove;

  /// No description provided for @transportOccupantsSemantic.
  ///
  /// In en, this message translates to:
  /// **'People in the vehicle: {count}'**
  String transportOccupantsSemantic(int count);

  /// No description provided for @transportTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get transportTotalLabel;

  /// No description provided for @transportRemoveLeg.
  ///
  /// In en, this message translates to:
  /// **'Remove leg'**
  String get transportRemoveLeg;

  /// No description provided for @transportFromCity.
  ///
  /// In en, this message translates to:
  /// **'From city'**
  String get transportFromCity;

  /// No description provided for @transportToCity.
  ///
  /// In en, this message translates to:
  /// **'To city'**
  String get transportToCity;

  /// No description provided for @transportCityPrefillHint.
  ///
  /// In en, this message translates to:
  /// **'Pick two cities to estimate leg distances.'**
  String get transportCityPrefillHint;

  /// No description provided for @transportEstimatedKm.
  ///
  /// In en, this message translates to:
  /// **'~{km} km'**
  String transportEstimatedKm(String km);

  /// No description provided for @transportKmValue.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String transportKmValue(String km);

  /// No description provided for @transportOccupantsValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 person} other{{count} people}}'**
  String transportOccupantsValue(int count);

  /// No description provided for @transportModeFactorPerPassenger.
  ///
  /// In en, this message translates to:
  /// **'{grams} g CO2e per km'**
  String transportModeFactorPerPassenger(int grams);

  /// No description provided for @transportModeFactorPerVehicle.
  ///
  /// In en, this message translates to:
  /// **'{grams} g CO2e per vehicle km'**
  String transportModeFactorPerVehicle(int grams);

  /// No description provided for @transportGroupActive.
  ///
  /// In en, this message translates to:
  /// **'Walking & cycling'**
  String get transportGroupActive;

  /// No description provided for @transportGroupMicro.
  ///
  /// In en, this message translates to:
  /// **'Micromobility'**
  String get transportGroupMicro;

  /// No description provided for @transportGroupCar.
  ///
  /// In en, this message translates to:
  /// **'Car & motorbike'**
  String get transportGroupCar;

  /// No description provided for @transportGroupBus.
  ///
  /// In en, this message translates to:
  /// **'Bus & coach'**
  String get transportGroupBus;

  /// No description provided for @transportGroupTaxi.
  ///
  /// In en, this message translates to:
  /// **'Taxi'**
  String get transportGroupTaxi;

  /// No description provided for @transportGroupRail.
  ///
  /// In en, this message translates to:
  /// **'Rail'**
  String get transportGroupRail;

  /// No description provided for @transportGroupWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get transportGroupWater;

  /// No description provided for @transportGroupAir.
  ///
  /// In en, this message translates to:
  /// **'Air'**
  String get transportGroupAir;

  /// No description provided for @transportGroupHighImpact.
  ///
  /// In en, this message translates to:
  /// **'High impact'**
  String get transportGroupHighImpact;

  /// No description provided for @transportModeScienceTooltip.
  ///
  /// In en, this message translates to:
  /// **'About this factor'**
  String get transportModeScienceTooltip;

  /// No description provided for @transportBasisEvGrid.
  ///
  /// In en, this message translates to:
  /// **'Global-average grid; varies with your electricity'**
  String get transportBasisEvGrid;

  /// No description provided for @transportBasisJetRf.
  ///
  /// In en, this message translates to:
  /// **'Includes the same non-CO2 (radiative forcing) uplift as flights'**
  String get transportBasisJetRf;

  /// Basis note for the helicopter
  ///
  /// In en, this message translates to:
  /// **'Includes the same non-CO2 (radiative forcing) uplift as flights, but no fuel-supply emissions'**
  String get transportBasisHelicopter;

  /// Basis note for the Shinkansen
  ///
  /// In en, this message translates to:
  /// **'Shinkansen: operator figure, CO2 only, with no fuel-supply emissions'**
  String get transportBasisShinkansen;

  /// No description provided for @transportBasisZeroDirect.
  ///
  /// In en, this message translates to:
  /// **'0 direct emissions'**
  String get transportBasisZeroDirect;

  /// No description provided for @transportBasisElectricityOnly.
  ///
  /// In en, this message translates to:
  /// **'Electricity only'**
  String get transportBasisElectricityOnly;

  /// No description provided for @transportComparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare journeys'**
  String get transportComparisonTitle;

  /// No description provided for @transportAddToComparison.
  ///
  /// In en, this message translates to:
  /// **'Add as option'**
  String get transportAddToComparison;

  /// Heading above the staged comparison option chips in the transport and food calculator builders
  ///
  /// In en, this message translates to:
  /// **'Options to compare'**
  String get calculatorStagedOptions;

  /// Tooltip on the delete button of a staged comparison option chip
  ///
  /// In en, this message translates to:
  /// **'Remove this option'**
  String get calculatorRemoveOption;

  /// Live CO2e preview in the leg/ingredient editor, recomputed as distance, quantity or occupancy changes
  ///
  /// In en, this message translates to:
  /// **'This adds {amount} CO2e'**
  String calculatorEntryPreview(String amount);

  /// Title of the dialog explaining the CO2e unit, opened from the tappable CO2e amount
  ///
  /// In en, this message translates to:
  /// **'What is CO2e?'**
  String get co2eDefinitionTitle;

  /// Plain-language definition of CO2e shown in that dialog
  ///
  /// In en, this message translates to:
  /// **'CO2e counts methane and other greenhouse gases as their CO2 equivalent, so a burger and a flight compare fairly.'**
  String get co2eDefinitionBody;

  /// Header of the first comparison column
  ///
  /// In en, this message translates to:
  /// **'Option A'**
  String get calculatorOptionA;

  /// Header of the second comparison column
  ///
  /// In en, this message translates to:
  /// **'Option B'**
  String get calculatorOptionB;

  /// Column name plus its only item, for example Option B (Train)
  ///
  /// In en, this message translates to:
  /// **'{option} ({item})'**
  String calculatorOptionNamed(String option, String item);

  /// Empty-state hint inside a comparison column
  ///
  /// In en, this message translates to:
  /// **'Drag or tap an item below to add it here'**
  String get calculatorDropHint;

  /// Button adding the selected item to column A
  ///
  /// In en, this message translates to:
  /// **'Add to A'**
  String get calculatorAddToA;

  /// Button adding the selected item to column B
  ///
  /// In en, this message translates to:
  /// **'Add to B'**
  String get calculatorAddToB;

  /// Opens the full grouped picker from the item pool
  ///
  /// In en, this message translates to:
  /// **'Browse all'**
  String get calculatorBrowseAll;

  /// Placeholder shown in an empty journey column
  ///
  /// In en, this message translates to:
  /// **'Tap Add leg to start this journey'**
  String get transportColumnEmptyHint;

  /// Shown in place of the result when one column is empty
  ///
  /// In en, this message translates to:
  /// **'Build both options to compare them'**
  String get calculatorNeedBothOptions;

  /// Shown in place of the result when both journeys round to the same emissions
  ///
  /// In en, this message translates to:
  /// **'Both options have the same emissions, so there is no saving to log'**
  String get calculatorSameEmissions;

  /// Title of the result panel when a calculator does not name a winner
  ///
  /// In en, this message translates to:
  /// **'No winner here'**
  String get calculatorNoVerdict;

  /// Tooltip on the remove button of a card inside a comparison column
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get calculatorRemoveEntry;

  /// Heading above a dataset entry's calculation notes
  ///
  /// In en, this message translates to:
  /// **'How it\'s calculated'**
  String get scienceNotesHeading;

  /// Heading above a dataset entry's source list
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get scienceSourcesHeading;

  /// No description provided for @scienceAccessed.
  ///
  /// In en, this message translates to:
  /// **'Accessed {date}'**
  String scienceAccessed(String date);

  /// No description provided for @transportComparisonFull.
  ///
  /// In en, this message translates to:
  /// **'Comparison full ({max} options)'**
  String transportComparisonFull(int max);

  /// No description provided for @transportOptionStaged.
  ///
  /// In en, this message translates to:
  /// **'Added option {count}'**
  String transportOptionStaged(int count);

  /// No description provided for @transportComparisonDelta.
  ///
  /// In en, this message translates to:
  /// **'{label} emits {amount} CO2e less than {worse} ({percent}% lower)'**
  String transportComparisonDelta(
    String label,
    String amount,
    String worse,
    int percent,
  );

  /// No description provided for @transportVerdictTooClose.
  ///
  /// In en, this message translates to:
  /// **'These journeys are within {percent}% of each other. The factors are averages for each mode, so a gap this small can disappear on a real trip. Both totals are shown above, and neither is named the winner.'**
  String transportVerdictTooClose(int percent);

  /// Note under a transport result when the two journeys have very different lengths
  ///
  /// In en, this message translates to:
  /// **'One journey is more than twice as long as the other. The result is only useful if both go to the same place.'**
  String get transportDifferentLengthsNote;

  /// No description provided for @transportComparisonTreesEquiv.
  ///
  /// In en, this message translates to:
  /// **'That\'s about what {count} urban tree seedlings absorb in their first 10 years'**
  String transportComparisonTreesEquiv(String count);

  /// No description provided for @transportMethodologyTitle.
  ///
  /// In en, this message translates to:
  /// **'Methodology & sources'**
  String get transportMethodologyTitle;

  /// No description provided for @transportMethodologyBody.
  ///
  /// In en, this message translates to:
  /// **'Every figure in this tool is an estimate for learning, traceable to the sources listed below.\n\n### What\'s counted\nFuel and energy on a lifecycle basis: fuel burned by engines plus the emissions of producing and delivering that fuel (well-to-tank). Electric cars, e-bikes, e-scooters, the metro, trams and international rail count their electricity at this tool\'s lifecycle grid factor. National rail does the same for its electric trains, and counts its diesel trains with their well-to-tank term. Helicopters and the Shinkansen count direct emissions only, because the figures they are based on have no fuel-supply part. Vehicle manufacturing and infrastructure are excluded. Walking and cycling count as zero by convention -- the calories you burn are left out, as they may not add to a normal diet.\n\n### Occupancy\nCars and taxis are measured per vehicle, so their footprint is divided by the number of people aboard. Buses, trains and flights are already per passenger, at typical occupancy.\n\n### Flights and radiative forcing\nAircraft warm the climate beyond their CO2 through contrails and high-altitude effects. Following DESNZ 2026, flight, private-jet and helicopter factors include a 1.7x central-estimate uplift on the CO2 from burning the fuel. The fuel-supply part carries no uplift. Private jets and helicopters carry the same uplift. The helicopter factor has no fuel-supply part, so it is low next to a private jet.\n\n### Electric modes and the grid\nElectric cars, e-bikes, e-scooters and electric trains emit nothing from the tailpipe; their footprint comes from generating the electricity. This tool uses a global-average grid of {grid} g CO2e per kWh, which varies widely by country and time of day, so your real figure may be higher or lower.\n\n### Averages, not your exact trip\nFactors are category averages, not your specific vehicle, route or driving style. Use them to compare options, not for precise carbon accounting.\n\n### Close calls\nSome modes sit very close -- national rail and the metro, for example, are less than 2 grams apart and their order can flip between yearly factor revisions. When two journeys on different modes are within 20% of each other, this tool names no winner.\n\n### Which flight factor\nDESNZ defines its flight factors by UK geography. This tool applies them by distance in every country. A flight uses the domestic figure up to 434 km and the short-haul figure from 1,484 km. These are the DESNZ average lengths of domestic and short-haul flights. Between them, the figure moves in a straight line from one to the other. Above 3,700 km, a flight uses the long-haul figure.'**
  String transportMethodologyBody(int grid);

  /// No description provided for @transportLogChoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Take the greener option?'**
  String get transportLogChoiceTitle;

  /// No description provided for @transportLogChoiceBody.
  ///
  /// In en, this message translates to:
  /// **'Log this as a transport action and bank the {amount} CO2e you avoid by choosing the lower-carbon option.'**
  String transportLogChoiceBody(String amount);

  /// No description provided for @transportLogChoiceCta.
  ///
  /// In en, this message translates to:
  /// **'Log {label} as a choice I took today'**
  String transportLogChoiceCta(String label);

  /// No description provided for @transportChoiceLoggedMessage.
  ///
  /// In en, this message translates to:
  /// **'{points, plural, one{Logged. You banked {amount} CO2e and earned 1 point.} other{Logged. You banked {amount} CO2e and earned {points} points.}}'**
  String transportChoiceLoggedMessage(String amount, int points);

  /// No description provided for @transportCustomActionName.
  ///
  /// In en, this message translates to:
  /// **'Chose {greener} over {worse}'**
  String transportCustomActionName(String greener, String worse);

  /// No description provided for @transportChoseLabel.
  ///
  /// In en, this message translates to:
  /// **'I took'**
  String get transportChoseLabel;

  /// No description provided for @transportInsteadOfLabel.
  ///
  /// In en, this message translates to:
  /// **'instead of'**
  String get transportInsteadOfLabel;

  /// No description provided for @transportChoiceDistinctHint.
  ///
  /// In en, this message translates to:
  /// **'Pick two different options to log the choice you made.'**
  String get transportChoiceDistinctHint;

  /// No description provided for @transportActionsEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Log a Custom Transport action'**
  String get transportActionsEntryTitle;

  /// No description provided for @customActionBadge.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customActionBadge;

  /// No description provided for @actionReproduce.
  ///
  /// In en, this message translates to:
  /// **'Do this again'**
  String get actionReproduce;

  /// No description provided for @actionReproducedMessage.
  ///
  /// In en, this message translates to:
  /// **'Logged again'**
  String get actionReproducedMessage;

  /// No description provided for @foodCalculatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Food Calculator'**
  String get foodCalculatorTitle;

  /// No description provided for @foodMethodologyTitle.
  ///
  /// In en, this message translates to:
  /// **'Methodology & sources'**
  String get foodMethodologyTitle;

  /// No description provided for @foodTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get foodTotalLabel;

  /// No description provided for @foodMealEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add an ingredient to build your meal and see its CO2e footprint.'**
  String get foodMealEmpty;

  /// Button under each meal column that opens the food picker for that column
  ///
  /// In en, this message translates to:
  /// **'Add ingredient'**
  String get foodAddIngredient;

  /// No description provided for @foodEditIngredient.
  ///
  /// In en, this message translates to:
  /// **'Edit ingredient'**
  String get foodEditIngredient;

  /// No description provided for @foodSelectItem.
  ///
  /// In en, this message translates to:
  /// **'Choose a food'**
  String get foodSelectItem;

  /// No description provided for @foodChangeItem.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get foodChangeItem;

  /// No description provided for @foodQuantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity (g)'**
  String get foodQuantityLabel;

  /// No description provided for @foodQuantityInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a quantity of 0 g or more'**
  String get foodQuantityInvalid;

  /// No description provided for @quantityTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That number is too large'**
  String get quantityTooLarge;

  /// No description provided for @quantityAmbiguousSeparator.
  ///
  /// In en, this message translates to:
  /// **'Type thousands without a separator (1500). For decimals, 1.5 and 1,5 both work.'**
  String get quantityAmbiguousSeparator;

  /// No description provided for @foodGramsValue.
  ///
  /// In en, this message translates to:
  /// **'{grams} g'**
  String foodGramsValue(String grams);

  /// No description provided for @foodRemoveIngredient.
  ///
  /// In en, this message translates to:
  /// **'Remove ingredient'**
  String get foodRemoveIngredient;

  /// No description provided for @foodItemScienceTooltip.
  ///
  /// In en, this message translates to:
  /// **'About this factor'**
  String get foodItemScienceTooltip;

  /// Placeholder shown in an empty meal column
  ///
  /// In en, this message translates to:
  /// **'Tap Add ingredient to start this meal'**
  String get foodColumnEmptyHint;

  /// Hint text in the food picker search field
  ///
  /// In en, this message translates to:
  /// **'Search foods...'**
  String get foodSearchHint;

  /// Shown when a food picker search returns nothing
  ///
  /// In en, this message translates to:
  /// **'No foods match that search.'**
  String get foodSearchNoResults;

  /// Picker row: the per-kg factor and the same item per realistic serving, since per-kg alone misleads for foods eaten in very different quantities
  ///
  /// In en, this message translates to:
  /// **'{perKg} kg CO2e per kg  ·  {perServing} per {serving}'**
  String foodItemFactorWithServing(
    String perKg,
    String perServing,
    String serving,
  );

  /// No description provided for @foodItemFactorPerKg.
  ///
  /// In en, this message translates to:
  /// **'{value} kg CO2e per kg'**
  String foodItemFactorPerKg(String value);

  /// No description provided for @foodGroupMeat.
  ///
  /// In en, this message translates to:
  /// **'Meat'**
  String get foodGroupMeat;

  /// No description provided for @foodGroupSeafood.
  ///
  /// In en, this message translates to:
  /// **'Seafood'**
  String get foodGroupSeafood;

  /// No description provided for @foodGroupDairyEggs.
  ///
  /// In en, this message translates to:
  /// **'Dairy & eggs'**
  String get foodGroupDairyEggs;

  /// No description provided for @foodGroupPlantProtein.
  ///
  /// In en, this message translates to:
  /// **'Plant protein'**
  String get foodGroupPlantProtein;

  /// No description provided for @foodGroupStaples.
  ///
  /// In en, this message translates to:
  /// **'Staples'**
  String get foodGroupStaples;

  /// No description provided for @foodGroupVegetables.
  ///
  /// In en, this message translates to:
  /// **'Vegetables'**
  String get foodGroupVegetables;

  /// No description provided for @foodGroupFruit.
  ///
  /// In en, this message translates to:
  /// **'Fruit'**
  String get foodGroupFruit;

  /// No description provided for @foodGroupDrinks.
  ///
  /// In en, this message translates to:
  /// **'Drinks'**
  String get foodGroupDrinks;

  /// No description provided for @foodGroupTreats.
  ///
  /// In en, this message translates to:
  /// **'Treats'**
  String get foodGroupTreats;

  /// No description provided for @foodGroupOils.
  ///
  /// In en, this message translates to:
  /// **'Oils'**
  String get foodGroupOils;

  /// No description provided for @foodAddToComparison.
  ///
  /// In en, this message translates to:
  /// **'Add as option'**
  String get foodAddToComparison;

  /// No description provided for @foodComparisonFull.
  ///
  /// In en, this message translates to:
  /// **'Comparison full ({max} options)'**
  String foodComparisonFull(int max);

  /// No description provided for @foodOptionStaged.
  ///
  /// In en, this message translates to:
  /// **'Added option {count}'**
  String foodOptionStaged(int count);

  /// No description provided for @foodComparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare meals'**
  String get foodComparisonTitle;

  /// Food group heading
  ///
  /// In en, this message translates to:
  /// **'Nuts & seeds'**
  String get foodGroupNutsSeeds;

  /// Food group heading
  ///
  /// In en, this message translates to:
  /// **'Condiments'**
  String get foodGroupCondiments;

  /// Food group heading
  ///
  /// In en, this message translates to:
  /// **'Prepared foods'**
  String get foodGroupPrepared;

  /// What to weigh, for items measured on a dry basis
  ///
  /// In en, this message translates to:
  /// **'Dry weight -- weigh it before cooking or soaking.'**
  String get foodBasisDry;

  /// What to weigh, for items measured drained
  ///
  /// In en, this message translates to:
  /// **'Drained weight -- weigh it after draining the tin.'**
  String get foodBasisDrained;

  /// What to weigh, for items measured as edible portion
  ///
  /// In en, this message translates to:
  /// **'Edible weight -- weigh it without shell, bone or skin.'**
  String get foodBasisEdible;

  /// What to weigh, for concentrates
  ///
  /// In en, this message translates to:
  /// **'Undiluted weight -- weigh the concentrate, not the drink.'**
  String get foodBasisConcentrate;

  /// Caveat for rows from a narrower-boundary source
  ///
  /// In en, this message translates to:
  /// **'Measured on a different basis from most foods here, so it is not like-for-like with them.'**
  String get foodBoundaryNarrower;

  /// Header above recently picked items in the food picker
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get foodPickerRecents;

  /// Button opening the explanation of why no winner is named
  ///
  /// In en, this message translates to:
  /// **'Why is there no result?'**
  String get foodVerdictWhyCta;

  /// Title of the dialog explaining the logging minimum
  ///
  /// In en, this message translates to:
  /// **'Not a big enough difference to log'**
  String get foodVerdictBlockedTitle;

  /// Body: the two meals are inside the data resolution
  ///
  /// In en, this message translates to:
  /// **'These two meals are within {percent}% of each other. Most foods here share an average with a whole category, and many are statistically tied, so a gap this small is below what the underlying research can reliably tell apart. Both totals are shown above -- we just won\'t declare one the winner.'**
  String foodVerdictTooClose(int percent);

  /// Body: the meals come from different studies
  ///
  /// In en, this message translates to:
  /// **'These meals are measured on different bases. Part of any gap between them could be that difference rather than a real one, so we\'d need one meal to emit less than half the other -- around {percent}% -- before saying which is better.'**
  String foodVerdictCrossSource(int percent);

  /// Body: the delta rests on items sharing one derivation basis
  ///
  /// In en, this message translates to:
  /// **'The gap here rests on ingredients that share one underlying research figure. Where two of those disagree, the disagreement is an accounting choice made in the original study rather than anything measured on a farm. Set that aside and these meals land within {percent}% of each other, so we won\'t name a winner. Both totals are shown above.'**
  String foodVerdictTiedBasis(int percent);

  /// Body: flattening the shared derivation basis swaps the winner
  ///
  /// In en, this message translates to:
  /// **'Which meal comes out ahead here depends on an accounting choice in the source study rather than on the food. Some ingredients on the two sides share one underlying research figure, and holding that figure to a single value reverses the result. A winner that swaps like that is a fact about the study, so we won\'t name one. Both totals are shown above.'**
  String get foodVerdictTiedBasisFlips;

  /// Body: milk chocolate in one meal and dark chocolate in the other
  ///
  /// In en, this message translates to:
  /// **'One meal has milk chocolate and the other has dark chocolate. Milk chocolate is lower per kg because it holds less cocoa. But the two figures rest on sources that disagree by two to three times about cocoa itself, so we never name a winner between these two chocolates, whatever the amounts. Both totals are shown above.'**
  String get foodVerdictChocolatePair;

  /// Title: milk chocolate in one meal and dark chocolate in the other
  ///
  /// In en, this message translates to:
  /// **'No winner between these two chocolates'**
  String get foodVerdictChocolatePairTitle;

  /// Body: one ingredient has an average above zero and a midpoint below zero
  ///
  /// In en, this message translates to:
  /// **'{item} is the problem here, not your meals. The research behind it disagrees with itself: its average is above zero, but its midpoint is below zero. On the midpoint, the meal that emits more on average does not emit more, so we won\'t name a winner. You can still log the meal as a normal action.'**
  String foodVerdictMidpointBelowZero(String item);

  /// Body: one ingredient has a wide mean/median spread
  ///
  /// In en, this message translates to:
  /// **'{item} is the problem here, not your meals. The research behind it disagrees with itself: a minority of high-impact producers pulls its average to {ratio} times its midpoint, so where it lands depends on which farms you count. A gap of about {percent}% would outrun that uncertainty; this one doesn\'t. You can still log the meal as a normal action.'**
  String foodVerdictUncertainItem(String item, String ratio, int percent);

  /// Shown instead of a verdict when two meals are within the comparison gate
  ///
  /// In en, this message translates to:
  /// **'These two are too close to call. The gap is smaller than the underlying research can reliably resolve, so we show both totals without naming a winner.'**
  String get foodComparisonTooClose;

  /// No description provided for @foodComparisonDelta.
  ///
  /// In en, this message translates to:
  /// **'{label} emits {amount} CO2e less than {worse} ({percent}% lower)'**
  String foodComparisonDelta(
    String label,
    String amount,
    String worse,
    int percent,
  );

  /// No description provided for @foodComparisonCarKmEquiv.
  ///
  /// In en, this message translates to:
  /// **'That\'s about {km} km not driven in a petrol car'**
  String foodComparisonCarKmEquiv(int km);

  /// No description provided for @foodChoseLabel.
  ///
  /// In en, this message translates to:
  /// **'I ate'**
  String get foodChoseLabel;

  /// No description provided for @foodInsteadOfLabel.
  ///
  /// In en, this message translates to:
  /// **'instead of'**
  String get foodInsteadOfLabel;

  /// No description provided for @foodLogChoiceBody.
  ///
  /// In en, this message translates to:
  /// **'Log this as a food action and bank the {amount} CO2e you avoid by choosing the lower-carbon meal.'**
  String foodLogChoiceBody(String amount);

  /// No description provided for @foodChoiceDistinctHint.
  ///
  /// In en, this message translates to:
  /// **'Pick two different meals to log the choice you made.'**
  String get foodChoiceDistinctHint;

  /// No description provided for @foodLogChoiceCta.
  ///
  /// In en, this message translates to:
  /// **'Log {label} as a choice I took today'**
  String foodLogChoiceCta(String label);

  /// No description provided for @foodChoiceLoggedMessage.
  ///
  /// In en, this message translates to:
  /// **'{points, plural, one{Logged. You banked {amount} CO2e and earned 1 point.} other{Logged. You banked {amount} CO2e and earned {points} points.}}'**
  String foodChoiceLoggedMessage(String amount, int points);

  /// No description provided for @foodCustomActionName.
  ///
  /// In en, this message translates to:
  /// **'Chose {greener} over {worse}'**
  String foodCustomActionName(String greener, String worse);

  /// No description provided for @foodActionsEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Log a Custom Food action'**
  String get foodActionsEntryTitle;

  /// No description provided for @foodMethodologyBody.
  ///
  /// In en, this message translates to:
  /// **'Every figure in this tool is an estimate for learning, traceable to the sources listed below.\n\n### What\'s counted\nMost factors cover a food\'s full cradle-to-retail lifecycle -- land-use change, farming, animal feed, processing, transport and packaging -- from Poore & Nemecek\'s 2018 meta-analysis of ~38,000 farms, as published by Our World in Data. Home cooking energy and household food waste are excluded. A food measured on another basis says so in its own notes. This is a wider boundary than the transport calculator\'s fuel-and-energy scope, so never add figures from the two tools together. Figures are the study\'s production-weighted means including supply-chain losses, not its medians, because means better represent total global impact.\n\n### One number, huge spread\nThese are global category averages. The same food can vary 10-50x between producers: beef ranges from about 9 to 105 kg CO2e per 100 g of protein, and tomatoes from 0.45 kg CO2e/kg grown outdoors in season to 2.20 in a heated greenhouse. Use the figures to compare foods, not to judge a specific farm.\n\n### Why we don\'t always name a winner\nEvery figure here is an average across thousands of farms, and those farms are not spread evenly around it. A minority of high-impact producers pulls the average above what a typical farm looks like, which is why the study also publishes a midpoint -- the value with half of world production either side of it. For most foods the two sit close together. For some they do not: dark chocolate averages 46.65 kg CO2e/kg against a midpoint of 4.95, and coffee 28.53 against 8.15. Both midpoints come from the study\'s own published data and include supply-chain losses, as the averages do, so they sit on the same basis.\n\nWe use the averages, because they represent total global impact rather than the typical farm. The consequence is that two foods close together can change places depending on which of the two figures you read. So this tool only calls one meal better than another when the gap reaches 20%; below that it shows both totals and leaves the comparison to you.\n\nThat 20% is not enough on its own: for some pairs of foods, a gap above 20% can still reverse under the midpoint. So the tool also totals both meals on the midpoints, where they are published, and names a winner only if it still wins there. The widest cases are nine foods whose own average is more than twice their own midpoint: chocolate, coffee, tomatoes and the products made from them. And where a comparison mixes two different measurement boundaries -- some foods here are measured on a different basis, and each one says so -- we require one meal to emit less than half the other, because a smaller gap could be nothing more than the difference in what each figure counts.\n\n### \'Organic\' and \'local\'\nThere is no organic or local discount here, and that is deliberate. Transport is usually under 10% of a food\'s footprint, so local beef still has a far bigger footprint than imported beans, and organic is often similar or higher per kg. What you eat matters far more than how far it travelled or how it was farmed.'**
  String get foodMethodologyBody;

  /// No description provided for @energyGroupHotWater.
  ///
  /// In en, this message translates to:
  /// **'Hot water'**
  String get energyGroupHotWater;

  /// No description provided for @energyGroupDishes.
  ///
  /// In en, this message translates to:
  /// **'Dishes'**
  String get energyGroupDishes;

  /// No description provided for @energyGroupLaundryWash.
  ///
  /// In en, this message translates to:
  /// **'Laundry: washing'**
  String get energyGroupLaundryWash;

  /// No description provided for @energyGroupLaundryDry.
  ///
  /// In en, this message translates to:
  /// **'Laundry: drying'**
  String get energyGroupLaundryDry;

  /// No description provided for @energyGroupSpaceHeat.
  ///
  /// In en, this message translates to:
  /// **'Heating'**
  String get energyGroupSpaceHeat;

  /// No description provided for @energyGroupSpaceCool.
  ///
  /// In en, this message translates to:
  /// **'Cooling'**
  String get energyGroupSpaceCool;

  /// No description provided for @energyGroupBoil.
  ///
  /// In en, this message translates to:
  /// **'Boiling water'**
  String get energyGroupBoil;

  /// No description provided for @energyGroupCook.
  ///
  /// In en, this message translates to:
  /// **'Cooking'**
  String get energyGroupCook;

  /// No description provided for @energyGroupLighting.
  ///
  /// In en, this message translates to:
  /// **'Lighting'**
  String get energyGroupLighting;

  /// No description provided for @energyGroupDevice.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get energyGroupDevice;

  /// No description provided for @energyPickerRecents.
  ///
  /// In en, this message translates to:
  /// **'Recently used'**
  String get energyPickerRecents;

  /// No description provided for @energyBehaviorScienceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Where this number comes from'**
  String get energyBehaviorScienceTooltip;

  /// No description provided for @energyLowConfidenceNote.
  ///
  /// In en, this message translates to:
  /// **'One of the least certain figures in this dataset'**
  String get energyLowConfidenceNote;

  /// No description provided for @energyFactorPerMinute.
  ///
  /// In en, this message translates to:
  /// **'{kwh} kWh per minute'**
  String energyFactorPerMinute(String kwh);

  /// No description provided for @energyFactorPerHour.
  ///
  /// In en, this message translates to:
  /// **'{kwh} kWh per hour'**
  String energyFactorPerHour(String kwh);

  /// No description provided for @energyFactorPerUse.
  ///
  /// In en, this message translates to:
  /// **'{kwh} kWh per use'**
  String energyFactorPerUse(String kwh);

  /// No description provided for @energyFactorPerDay.
  ///
  /// In en, this message translates to:
  /// **'{kwh} kWh per day'**
  String energyFactorPerDay(String kwh);

  /// No description provided for @energyQuantityOneMinute.
  ///
  /// In en, this message translates to:
  /// **'1 minute'**
  String get energyQuantityOneMinute;

  /// No description provided for @energyQuantityOneHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get energyQuantityOneHour;

  /// No description provided for @energyQuantityOneDay.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get energyQuantityOneDay;

  /// No description provided for @energyQuantityMinutes.
  ///
  /// In en, this message translates to:
  /// **'{units} minutes'**
  String energyQuantityMinutes(String units);

  /// No description provided for @energyQuantityHours.
  ///
  /// In en, this message translates to:
  /// **'{units} hours'**
  String energyQuantityHours(String units);

  /// No description provided for @energyQuantityUses.
  ///
  /// In en, this message translates to:
  /// **'{units} x'**
  String energyQuantityUses(String units);

  /// No description provided for @energyQuantityDays.
  ///
  /// In en, this message translates to:
  /// **'{units} days'**
  String energyQuantityDays(String units);

  /// No description provided for @energyScienceNoSources.
  ///
  /// In en, this message translates to:
  /// **'This figure has no citation, on purpose. Its own notes above explain why.'**
  String get energyScienceNoSources;

  /// No description provided for @energyCalculatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Home energy'**
  String get energyCalculatorTitle;

  /// No description provided for @energyAddUsage.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get energyAddUsage;

  /// No description provided for @energyColumnEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add something you do at home to build this routine'**
  String get energyColumnEmptyHint;

  /// No description provided for @energyNoPointsNote.
  ///
  /// In en, this message translates to:
  /// **'This calculator is for learning. It awards no points and logs nothing.'**
  String get energyNoPointsNote;

  /// No description provided for @energyPresetsLabel.
  ///
  /// In en, this message translates to:
  /// **'Common amounts'**
  String get energyPresetsLabel;

  /// No description provided for @energyQuantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get energyQuantityLabel;

  /// No description provided for @energyQuantityInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number greater than zero'**
  String get energyQuantityInvalid;

  /// No description provided for @energyComparisonDelta.
  ///
  /// In en, this message translates to:
  /// **'{label} emits {amount} CO2e less than {worse} ({percent}% lower)'**
  String energyComparisonDelta(
    String label,
    String amount,
    String worse,
    int percent,
  );

  /// No description provided for @energyComparisonRatio.
  ///
  /// In en, this message translates to:
  /// **'{worse} emits {multiple}x as much CO2e as {label}'**
  String energyComparisonRatio(String worse, String multiple, String label);

  /// No description provided for @energyComparisonSavesEquiv.
  ///
  /// In en, this message translates to:
  /// **'That\'s {amount} less, about {charges, plural, one{{charges} phone charge} other{{charges} phone charges}} of electricity'**
  String energyComparisonSavesEquiv(String amount, int charges);

  /// No description provided for @energyComparisonSavesOnly.
  ///
  /// In en, this message translates to:
  /// **'That\'s {amount} less'**
  String energyComparisonSavesOnly(String amount);

  /// No description provided for @energyPhoneChargesEquiv.
  ///
  /// In en, this message translates to:
  /// **'That\'s about {charges, plural, one{{charges} phone charge} other{{charges} phone charges}} of electricity'**
  String energyPhoneChargesEquiv(int charges);

  /// No description provided for @energyGridBasisNote.
  ///
  /// In en, this message translates to:
  /// **'Gram figures assume the world-average grid, {grid} g CO2e/kWh (Ember, 2025 data)'**
  String energyGridBasisNote(int grid);

  /// No description provided for @energyGridBasisNoteRatio.
  ///
  /// In en, this message translates to:
  /// **'Gram figures assume the world-average grid, {grid} g CO2e/kWh (Ember, 2025 data); the multiple holds on any grid'**
  String energyGridBasisNoteRatio(int grid);

  /// No description provided for @energyMethodologyTitle.
  ///
  /// In en, this message translates to:
  /// **'Methodology & sources'**
  String get energyMethodologyTitle;

  /// No description provided for @energyMethodologyBody.
  ///
  /// In en, this message translates to:
  /// **'Every figure in this tool is an estimate for learning, traceable to the sources listed below.\n\n### What\'s counted\nThe electricity or gas your home uses while you do the thing, on a lifecycle basis: electricity uses a lifecycle grid factor, and gas includes the well-to-tank term (extracting, processing and delivering the gas, about +17%). That matches the transport calculator\'s convention. The food calculator counts the whole lifecycle of the food itself -- never add results across the three tools. Nothing here awards points: energy habits earn in the Action Log.\n\n### Why one number for the whole world?\nElectricity is not equally clean everywhere. The same tumble-dryer load costs about 0.6 kg of CO2e on the UK grid, 2.0 kg in Japan and 3.2 kg in India -- a five-fold spread for an identical action. Where your electricity comes from -- solar, wind and nuclear, or coal -- can matter as much as what you do with it.\n\nWe considered shipping a separate factor for every country, and decided not to. Real accuracy would need your country, your region or utility within it (a single US average hides a 26-subregion spread), and ideally the time of day, because a grid running on midday solar is far cleaner than the same grid at evening peak. All of those numbers move: the UK\'s official factor fell 26% in one annual release. Maintaining a hundred figures that each go stale on their own schedule is a good way to be confidently wrong in a hundred places instead of honestly approximate in one.\n\nSo we did three things instead.\n\n**One clearly-dated global figure.** We use {grid} g CO2e per kWh, the 2025 world average published by Ember. It is too high for the UK or France and too low for India or Poland, and we say so.\n\n**Comparisons that are right for everyone.** Nearly every comparison here is between two things that run on the same kind of energy -- a bath against a shower, a tumble dryer against a washing line, a hot wash against a cold one. There the grid factor cancels out entirely: a bath costs 2.3 times a ten-minute shower whether you are in Glasgow, Tokyo or Delhi. The absolute numbers shift with your grid; the comparison does not.\n\n**No verdict where your grid decides the answer.** Gas against electricity is the one comparison that genuinely flips. Below about 280 g CO2e per kWh, a resistance electric water heater beats gas; above it, gas wins. A heat pump water heater needs about a quarter of that electricity, so it already beats gas at the world average used here. The UK is already below that line; Japan is well above it. So both numbers are shown and no winner is declared, because the honest answer depends on where you live, not on what you did.\n\nTo check your own grid, compare the figure your electricity supplier or your government\'s energy statistics publish with the {grid} above, and you will know which way these numbers lean for you.\n\n### Where the heat is\nAnything that makes or moves heat -- showers, baths, drying, space heating and air conditioning -- emits up to about 670 times as much CO2e as an hour of LED light. The ranked list compares energy instead, so its multiples differ. A fan is the exception in the cooling group: it moves air rather than heat, for about a tenth of an air conditioner\'s hourly draw. A fridge runs all day, but you cannot shower-length your fridge, so it is not in the picker; its efficiency class matters when you replace it.\n\nFour ways to heat a room, per hour. The air conditioner, gas and kerosene figures are METI\'s averages for one hour a day. The electric heater figure is its 1.2 kW rating on high:\n\n- Air conditioner (heat pump): 97 g CO2e\n- Gas fan heater: 209 g\n- Kerosene fan heater: 300 g\n- Portable electric resistance heater: 550 g\n\nA heat-pump air conditioner is about 5.7x lower carbon than a resistance heater, 2.2x lower than gas and 3.1x lower than kerosene. The electric heater uses less once its thermostat cycles, so its ratios are upper bounds. Kerosene beats resistance electric but loses badly to the heat pump -- which is why all four are always shown together.\n\n### Average use, not rated\nThe air-conditioner figures are METI\'s averages for an hour of use in a model wooden house in Tokyo (JIS C9612); the catalogue rating is about 2x higher because it is measured at the rated output under fixed test conditions. The kotatsu figure is the maker\'s thermostat-averaged measurement for one model on its high setting -- roughly 7x less than a portable electric heater. The calculator has no setpoint presets, because METI gives no hours per day for its per-degree savings. The common rule of thumb says about 13% (cooling) / 10% (heating) per degree (Ministry of the Environment, Japan), so treat per-degree savings as approximate rather than linear.\n\n### Standby, honestly\nPer-device standby draw collapsed from 1-3 W to about 0.5 W while device counts rose faster, leaving households with “approximately the same amount of standby energy but now dispersed over many more products” (Lawrence Berkeley National Laboratory).\n\n### Lighting\nThe lights-off figures assume an 8.5 W LED: about 16 g for four hours. On an incandescent bulb the same four hours are about 110 g -- and swapping the bulb saves far more than switching it off.\n\n### Avoided emissions\nSecondhand actions in the Action Log (a used car, secondhand clothing, the library) credit a decision not to buy new. Two people crediting the same avoided manufacture is coherent; adding those credits together is not, because the manufacturing happened once.'**
  String energyMethodologyBody(int grid);

  /// No description provided for @energyRankedTitle.
  ///
  /// In en, this message translates to:
  /// **'Where your energy goes'**
  String get energyRankedTitle;

  /// No description provided for @energyRankedIntro.
  ///
  /// In en, this message translates to:
  /// **'One typical use of each behaviour, largest first, as a multiple of the energy in an hour of LED light. Each row names its own basis (a use, an hour or a day) under the name. This ranks energy used, which is the part your habits decide.'**
  String get energyRankedIntro;

  /// No description provided for @energyRankedGasNote.
  ///
  /// In en, this message translates to:
  /// **'Gas appliances are in the same ranking, because this ranks energy. Watch for one thing: a gas water heater uses more energy than an electric one for the same bath, yet on today\'s world-average grid it emits less. Below about 280 g CO2e per kWh of electricity that flips and electric wins. A heat pump water heater already emits less than gas. Energy use is the part you choose; how clean the grid is depends on your country, and it improves every year.'**
  String get energyRankedGasNote;

  /// No description provided for @energyRankedMultiple.
  ///
  /// In en, this message translates to:
  /// **'{multiple}x'**
  String energyRankedMultiple(String multiple);

  /// No description provided for @energyVerdictDifferentGroup.
  ///
  /// In en, this message translates to:
  /// **'These two are different kinds of thing, so saying one is better would be a category error rather than a close call. Compare like with like -- a bath against a shower, a tumble dryer against a washing line.'**
  String get energyVerdictDifferentGroup;

  /// No description provided for @energyVerdictDifferentCarrier.
  ///
  /// In en, this message translates to:
  /// **'These two use gas and electricity in different mixes, and the emissions of electricity differ from grid to grid. So both numbers are shown and no winner is declared.'**
  String get energyVerdictDifferentCarrier;

  /// No description provided for @energyVerdictTooClose.
  ///
  /// In en, this message translates to:
  /// **'These are within {percent}% of each other, which is inside the accuracy of the underlying measurements. Calling a winner would be reading precision the sources do not have.'**
  String energyVerdictTooClose(int percent);

  /// No description provided for @energyUnitSuffixMinute.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get energyUnitSuffixMinute;

  /// No description provided for @energyUnitSuffixHour.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get energyUnitSuffixHour;

  /// No description provided for @energyUnitSuffixUse.
  ///
  /// In en, this message translates to:
  /// **'uses'**
  String get energyUnitSuffixUse;

  /// No description provided for @energyUnitSuffixDay.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get energyUnitSuffixDay;

  /// No description provided for @energyExploreIntro.
  ///
  /// In en, this message translates to:
  /// **'One typical use of each behaviour, largest first, as a multiple of the energy in {anchorUnit}. This ranks energy used, and the multiples hold on every grid.'**
  String energyExploreIntro(String anchorUnit);

  /// No description provided for @energyExploreBarNote.
  ///
  /// In en, this message translates to:
  /// **'Bar lengths use a square-root scale so the smallest rows stay visible. Compare the numbers, not the bars.'**
  String get energyExploreBarNote;

  /// No description provided for @energyAnchorChipLedBulb.
  ///
  /// In en, this message translates to:
  /// **'LED hour'**
  String get energyAnchorChipLedBulb;

  /// No description provided for @energyAnchorChipPhoneCharge.
  ///
  /// In en, this message translates to:
  /// **'Phone charge'**
  String get energyAnchorChipPhoneCharge;

  /// No description provided for @energyAnchorChipKettle.
  ///
  /// In en, this message translates to:
  /// **'Kettle litre'**
  String get energyAnchorChipKettle;

  /// No description provided for @energyAnchorChipFan.
  ///
  /// In en, this message translates to:
  /// **'Fan hour'**
  String get energyAnchorChipFan;

  /// No description provided for @energyAnchorUnitLedBulb.
  ///
  /// In en, this message translates to:
  /// **'an hour of LED light'**
  String get energyAnchorUnitLedBulb;

  /// No description provided for @energyAnchorUnitPhoneCharge.
  ///
  /// In en, this message translates to:
  /// **'a full phone charge'**
  String get energyAnchorUnitPhoneCharge;

  /// No description provided for @energyAnchorUnitKettle.
  ///
  /// In en, this message translates to:
  /// **'a litre boiled in the kettle'**
  String get energyAnchorUnitKettle;

  /// No description provided for @energyAnchorUnitFan.
  ///
  /// In en, this message translates to:
  /// **'an hour of a fan'**
  String get energyAnchorUnitFan;

  /// No description provided for @energyExploreSheetMultiple.
  ///
  /// In en, this message translates to:
  /// **'{multiple}x {anchorUnit}'**
  String energyExploreSheetMultiple(String multiple, String anchorUnit);

  /// No description provided for @energyExploreWallCaptionOne.
  ///
  /// In en, this message translates to:
  /// **'Each icon is {anchorUnit}'**
  String energyExploreWallCaptionOne(String anchorUnit);

  /// No description provided for @quizTitle.
  ///
  /// In en, this message translates to:
  /// **'Higher or lower?'**
  String get quizTitle;

  /// No description provided for @quizQuestion.
  ///
  /// In en, this message translates to:
  /// **'Tap or drag up the one that produces more'**
  String get quizQuestion;

  /// No description provided for @quizSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which produces more carbon?'**
  String get quizSubtitle;

  /// No description provided for @quizChooseHint.
  ///
  /// In en, this message translates to:
  /// **'Choose this one'**
  String get quizChooseHint;

  /// No description provided for @quizAnnounceRight.
  ///
  /// In en, this message translates to:
  /// **'Right! Streak: {count}'**
  String quizAnnounceRight(int count);

  /// No description provided for @quizAnnounceWrong.
  ///
  /// In en, this message translates to:
  /// **'Not this time. Streak: 0'**
  String get quizAnnounceWrong;

  /// No description provided for @quizItemLabel.
  ///
  /// In en, this message translates to:
  /// **'{title}, {subtitle}'**
  String quizItemLabel(String title, String subtitle);

  /// No description provided for @quizItemRevealedLabel.
  ///
  /// In en, this message translates to:
  /// **'{title}: {reveal}'**
  String quizItemRevealedLabel(String title, String reveal);

  /// No description provided for @quizItemInfoTooltip.
  ///
  /// In en, this message translates to:
  /// **'About {item}'**
  String quizItemInfoTooltip(String item);

  /// No description provided for @quizItemInfoType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get quizItemInfoType;

  /// No description provided for @quizItemInfoAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount compared'**
  String get quizItemInfoAmount;

  /// No description provided for @quizItemInfoScience.
  ///
  /// In en, this message translates to:
  /// **'Where this number comes from'**
  String get quizItemInfoScience;

  /// No description provided for @quizBasisEnergy.
  ///
  /// In en, this message translates to:
  /// **'Home energy, one typical use'**
  String get quizBasisEnergy;

  /// No description provided for @quizBasisFood.
  ///
  /// In en, this message translates to:
  /// **'Food, one serving'**
  String get quizBasisFood;

  /// No description provided for @quizBasisTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport, one passenger-kilometre'**
  String get quizBasisTransport;

  /// No description provided for @quizNoteFood.
  ///
  /// In en, this message translates to:
  /// **'Most food figures are cradle-to-retail lifecycle averages (Poore & Nemecek, 2018) for one serving.'**
  String get quizNoteFood;

  /// No description provided for @quizNoteTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport figures are per passenger-kilometre at average occupancy; walking and cycling count as zero.'**
  String get quizNoteTransport;

  /// No description provided for @quizPerKm.
  ///
  /// In en, this message translates to:
  /// **'{amount} per km'**
  String quizPerKm(String amount);

  /// No description provided for @quizFlightDomesticNote.
  ///
  /// In en, this message translates to:
  /// **'Within one country, up to 434 km'**
  String get quizFlightDomesticNote;

  /// No description provided for @quizFlightShortHaulNote.
  ///
  /// In en, this message translates to:
  /// **'From 1,484 to 3,700 km'**
  String get quizFlightShortHaulNote;

  /// No description provided for @quizFlightLongHaulNote.
  ///
  /// In en, this message translates to:
  /// **'Intercontinental, about 6,800 km on average'**
  String get quizFlightLongHaulNote;

  /// No description provided for @quizHigher.
  ///
  /// In en, this message translates to:
  /// **'Higher'**
  String get quizHigher;

  /// No description provided for @quizLower.
  ///
  /// In en, this message translates to:
  /// **'Lower'**
  String get quizLower;

  /// No description provided for @quizCorrect.
  ///
  /// In en, this message translates to:
  /// **'Right!'**
  String get quizCorrect;

  /// No description provided for @quizWrong.
  ///
  /// In en, this message translates to:
  /// **'Not this time'**
  String get quizWrong;

  /// No description provided for @quizStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Streak: {count}'**
  String quizStreakLabel(int count);

  /// No description provided for @quizBestLabel.
  ///
  /// In en, this message translates to:
  /// **'Best: {count}'**
  String quizBestLabel(int count);

  /// No description provided for @quizContinue.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get quizContinue;

  /// No description provided for @quizNewRun.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get quizNewRun;

  /// No description provided for @quizLadderHeading.
  ///
  /// In en, this message translates to:
  /// **'Ladder so far'**
  String get quizLadderHeading;

  /// No description provided for @quizNoPointsNote.
  ///
  /// In en, this message translates to:
  /// **'Just for fun. No points, and nothing is logged.'**
  String get quizNoPointsNote;

  /// No description provided for @factPairsTitle.
  ///
  /// In en, this message translates to:
  /// **'Fact pairs'**
  String get factPairsTitle;

  /// No description provided for @factPairsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match each fact to its number'**
  String get factPairsSubtitle;

  /// No description provided for @factPairsRules.
  ///
  /// In en, this message translates to:
  /// **'Turn over two cards at a time. Find each fact\'s number.'**
  String get factPairsRules;

  /// No description provided for @factPairsFound.
  ///
  /// In en, this message translates to:
  /// **'Pairs: {found} of {total}'**
  String factPairsFound(int found, int total);

  /// No description provided for @factPairsMoves.
  ///
  /// In en, this message translates to:
  /// **'Moves: {count}'**
  String factPairsMoves(int count);

  /// No description provided for @factPairsMatch.
  ///
  /// In en, this message translates to:
  /// **'Pair found'**
  String get factPairsMatch;

  /// No description provided for @factPairsMiss.
  ///
  /// In en, this message translates to:
  /// **'Not a pair'**
  String get factPairsMiss;

  /// No description provided for @factPairsFinished.
  ///
  /// In en, this message translates to:
  /// **'{moves, plural, one{All pairs found in 1 move} other{All pairs found in {moves} moves}}'**
  String factPairsFinished(int moves);

  /// No description provided for @factPairsCardHidden.
  ///
  /// In en, this message translates to:
  /// **'Card {index} of {total}, face down'**
  String factPairsCardHidden(int index, int total);

  /// No description provided for @factPairsCardMatched.
  ///
  /// In en, this message translates to:
  /// **'{text}, matched'**
  String factPairsCardMatched(String text);

  /// No description provided for @factGamesPlayAgain.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get factGamesPlayAgain;

  /// No description provided for @factGamesLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover Eco-Dex entries to play'**
  String get factGamesLockedTitle;

  /// No description provided for @factGamesLockedBody.
  ///
  /// In en, this message translates to:
  /// **'This game opens once you have discovered {needed} Eco-Dex entries. Log actions and complete challenges to discover them, and the ones you find can turn up here as questions.'**
  String factGamesLockedBody(int needed);

  /// No description provided for @factGamesLockedProgress.
  ///
  /// In en, this message translates to:
  /// **'{count} of {needed} Eco-Dex entries discovered'**
  String factGamesLockedProgress(int count, int needed);

  /// No description provided for @factGamesGoToEcoDex.
  ///
  /// In en, this message translates to:
  /// **'Open the Eco-Dex'**
  String get factGamesGoToEcoDex;

  /// No description provided for @factRecallTitle.
  ///
  /// In en, this message translates to:
  /// **'Fact recall'**
  String get factRecallTitle;

  /// No description provided for @factRecallSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Fill in the number in each fact'**
  String get factRecallSubtitle;

  /// No description provided for @factRecallRules.
  ///
  /// In en, this message translates to:
  /// **'Pick the number that completes each fact.'**
  String get factRecallRules;

  /// No description provided for @factRecallProgress.
  ///
  /// In en, this message translates to:
  /// **'Question {index} of {total}'**
  String factRecallProgress(int index, int total);

  /// No description provided for @factRecallScore.
  ///
  /// In en, this message translates to:
  /// **'Score: {count}'**
  String factRecallScore(int count);

  /// Stands in the eco-fact text where the missing number goes.
  ///
  /// In en, this message translates to:
  /// **'____'**
  String get factRecallBlank;

  /// Read by screen readers in place of the blank.
  ///
  /// In en, this message translates to:
  /// **'blank'**
  String get factRecallBlankSpoken;

  /// No description provided for @factRecallWrong.
  ///
  /// In en, this message translates to:
  /// **'Not this time. It\'s {figure}.'**
  String factRecallWrong(String figure);

  /// After a wrong answer: opens the screen the fact comes from.
  ///
  /// In en, this message translates to:
  /// **'Explore this fact'**
  String get factRecallExploreFact;

  /// No description provided for @factRecallNext.
  ///
  /// In en, this message translates to:
  /// **'Next question'**
  String get factRecallNext;

  /// No description provided for @factRecallSeeScore.
  ///
  /// In en, this message translates to:
  /// **'See score'**
  String get factRecallSeeScore;

  /// No description provided for @factRecallFinished.
  ///
  /// In en, this message translates to:
  /// **'{correct} of {total} correct'**
  String factRecallFinished(int correct, int total);

  /// No description provided for @factRecallYourWrongAnswer.
  ///
  /// In en, this message translates to:
  /// **'your answer, wrong'**
  String get factRecallYourWrongAnswer;

  /// A multiple in a calculator comparison: the figure Fact recall blanks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{multiple} time} other{{multiple} times}}'**
  String factRecallTimes(num count, String multiple);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per 100 g, beef produces about {figure} as much CO2e as tofu.'**
  String factRecallBeefTofu(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per 100 g, chicken produces about {figure} as much CO2e as dried beans and lentils.'**
  String factRecallChickenBeans(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per 100 g, beef produces about {figure} as much CO2e as chicken.'**
  String factRecallBeefChicken(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per 100 ml, cow\'s milk produces about {figure} as much CO2e as oat milk.'**
  String factRecallMilkOat(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per passenger per kilometre, a domestic flight emits about {figure} as much CO2e as the Shinkansen. The flight figure also counts fuel production and high-altitude effects. The Shinkansen figure counts only CO2 from running the train.'**
  String factRecallFlightShinkansen(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per passenger per kilometre, a private jet emits about {figure} as much CO2e as a long-haul economy flight.'**
  String factRecallPrivateJet(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per hour, an incandescent bulb emits about {figure} as much CO2e as an LED bulb.'**
  String factRecallBulbs(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per minute, a shower with electric hot water emits about {figure} as much CO2e as one with a heat pump.'**
  String factRecallShowers(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per load, a 60 °C wash emits about {figure} as much CO2e as a 20 °C wash.'**
  String factRecallWashes(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per hour, an air conditioner on cooling emits about {figure} as much CO2e as an electric fan.'**
  String factRecallCooling(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per cycle, a dishwasher\'s normal programme emits about {figure} more CO2e than its eco programme.'**
  String factRecallDishwasher(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per 100 g, lamb produces about {figure} as much CO2e as pork.'**
  String factRecallLambPork(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per passenger per kilometre, a ferry passenger with a car emits about {figure} as much CO2e as a foot passenger.'**
  String factRecallFerry(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per load, a conventional tumble dryer emits about {figure} as much CO2e as a heat-pump dryer.'**
  String factRecallDryers(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per passenger per kilometre, driving alone in an average petrol car emits about {figure} as much CO2e as a long-distance coach.'**
  String factRecallCarCoach(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per passenger per kilometre, driving alone in an average petrol car emits about {figure} more CO2e than a city bus.'**
  String factRecallCarBus(String figure);

  /// A calculator comparison in Fact recall; the figure is a multiple or a percentage computed from the calculator data.
  ///
  /// In en, this message translates to:
  /// **'Per passenger per kilometre, driving alone in an average petrol car emits about {figure} as much CO2e as local or national rail.'**
  String factRecallCarRail(String figure);

  /// No description provided for @walkthroughIntro1.
  ///
  /// In en, this message translates to:
  /// **'Hi, I\'m {name}. Seed turns small everyday choices into a habit, and I grow as you go.'**
  String walkthroughIntro1(String name);

  /// No description provided for @walkthroughIntro2.
  ///
  /// In en, this message translates to:
  /// **'There\'s more here than meets the eye. I\'ve made a list of things to find. Anything glowing gold is still waiting for you.'**
  String get walkthroughIntro2;

  /// No description provided for @walkthroughItemLogAction.
  ///
  /// In en, this message translates to:
  /// **'Log your first action'**
  String get walkthroughItemLogAction;

  /// No description provided for @walkthroughItemDailyChallenge.
  ///
  /// In en, this message translates to:
  /// **'Today\'s challenge'**
  String get walkthroughItemDailyChallenge;

  /// No description provided for @walkthroughItemSdg.
  ///
  /// In en, this message translates to:
  /// **'Discover SDGs'**
  String get walkthroughItemSdg;

  /// No description provided for @walkthroughItemEcoFact.
  ///
  /// In en, this message translates to:
  /// **'Your daily eco-fact'**
  String get walkthroughItemEcoFact;

  /// No description provided for @walkthroughItemCalculators.
  ///
  /// In en, this message translates to:
  /// **'Meet the calculators'**
  String get walkthroughItemCalculators;

  /// No description provided for @walkthroughItemQuiz.
  ///
  /// In en, this message translates to:
  /// **'Play Higher or lower'**
  String get walkthroughItemQuiz;

  /// No description provided for @walkthroughItemGarden.
  ///
  /// In en, this message translates to:
  /// **'Visit the garden'**
  String get walkthroughItemGarden;

  /// No description provided for @walkthroughItemProgress.
  ///
  /// In en, this message translates to:
  /// **'Track your progress'**
  String get walkthroughItemProgress;

  /// No description provided for @walkthroughLogAction1.
  ///
  /// In en, this message translates to:
  /// **'This is the heart of Seed. Pick something you did today and I\'ll count the carbon it saved.'**
  String get walkthroughLogAction1;

  /// No description provided for @walkthroughDailyChallenge1.
  ///
  /// In en, this message translates to:
  /// **'One fresh challenge every day. Complete it to unlock today\'s eco-fact and keep your challenge streak alive.'**
  String get walkthroughDailyChallenge1;

  /// No description provided for @walkthroughSdg1.
  ///
  /// In en, this message translates to:
  /// **'The 17 SDGs are the world\'s to-do list. Each one shows you the targets, the progress so far, and actions that help.'**
  String get walkthroughSdg1;

  /// No description provided for @walkthroughEcoFact1.
  ///
  /// In en, this message translates to:
  /// **'A new eco-fact lands here every day. Complete today\'s challenge to open it.'**
  String get walkthroughEcoFact1;

  /// No description provided for @walkthroughCalculators1.
  ///
  /// In en, this message translates to:
  /// **'Three calculators compare two choices side by side. Transport: two routes, any mix of modes. Took the greener one? Log it as an action.'**
  String get walkthroughCalculators1;

  /// No description provided for @walkthroughCalculators2.
  ///
  /// In en, this message translates to:
  /// **'Food: two meals, ingredient by ingredient. Chose the lighter plate? Log that too.'**
  String get walkthroughCalculators2;

  /// No description provided for @walkthroughCalculators3.
  ///
  /// In en, this message translates to:
  /// **'Home energy: two routines, from showers to tumble drying. It teaches but never scores.'**
  String get walkthroughCalculators3;

  /// No description provided for @walkthroughCalculators4.
  ///
  /// In en, this message translates to:
  /// **'Below them, Where your energy goes: everyday habits ranked, measured in LED hours, phone charges, kettle litres or fan hours.'**
  String get walkthroughCalculators4;

  /// No description provided for @walkthroughQuiz1.
  ///
  /// In en, this message translates to:
  /// **'Two things, one question: which produces more carbon? Build a streak. No points, just bragging rights.'**
  String get walkthroughQuiz1;

  /// No description provided for @walkthroughGarden1.
  ///
  /// In en, this message translates to:
  /// **'This is our garden. You\'ll always find it at the top of Explore. Slide a finger to look around, and pinch to zoom.'**
  String get walkthroughGarden1;

  /// No description provided for @walkthroughGarden2.
  ///
  /// In en, this message translates to:
  /// **'I have a gift for you: a sunflower seed. It\'s in your seed bag.'**
  String get walkthroughGarden2;

  /// No description provided for @walkthroughGarden3.
  ///
  /// In en, this message translates to:
  /// **'Tap the seed, choose a flowerbed, and I\'ll plant it for you.'**
  String get walkthroughGarden3;

  /// No description provided for @walkthroughGarden4.
  ///
  /// In en, this message translates to:
  /// **'A water drop shows that a seed or plant is thirsty. Tap it and I\'ll water it. With its first water, your seed sprouts!'**
  String get walkthroughGarden4;

  /// No description provided for @walkthroughGarden5.
  ///
  /// In en, this message translates to:
  /// **'The shop has more seeds, rain and new ground. You pay with the points your actions earn, and your level never goes down.'**
  String get walkthroughGarden5;

  /// No description provided for @walkthroughProgress1.
  ///
  /// In en, this message translates to:
  /// **'Calendar: every day you logged something, and your daily goal.'**
  String get walkthroughProgress1;

  /// No description provided for @walkthroughProgress2.
  ///
  /// In en, this message translates to:
  /// **'Impact: the carbon you\'ve saved, translated into trees, car kilometres, phone charges and burgers.'**
  String get walkthroughProgress2;

  /// No description provided for @walkthroughProgress3.
  ///
  /// In en, this message translates to:
  /// **'Eco-Dex: planet facts you discover as you use Seed. Each one is a small piece of knowledge, never points.'**
  String get walkthroughProgress3;

  /// No description provided for @walkthroughComplete.
  ///
  /// In en, this message translates to:
  /// **'That\'s everything. You know Seed better than most now. Something new is waiting in the Eco-Dex. Let\'s grow.'**
  String get walkthroughComplete;

  /// No description provided for @walkthroughChecklistTitle.
  ///
  /// In en, this message translates to:
  /// **'Things to find'**
  String get walkthroughChecklistTitle;

  /// No description provided for @walkthroughNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get walkthroughNext;

  /// No description provided for @walkthroughSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip the tour'**
  String get walkthroughSkip;

  /// No description provided for @walkthroughGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get walkthroughGotIt;

  /// No description provided for @walkthroughStart.
  ///
  /// In en, this message translates to:
  /// **'Let\'s go'**
  String get walkthroughStart;

  /// No description provided for @settingsReplayWalkthrough.
  ///
  /// In en, this message translates to:
  /// **'Replay walkthrough'**
  String get settingsReplayWalkthrough;

  /// No description provided for @settingsReplayWalkthroughSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let your mascot show you around again'**
  String get settingsReplayWalkthroughSubtitle;

  /// No description provided for @settingsReplayWalkthroughConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replay the walkthrough? Everything will glow gold again until you find it.'**
  String get settingsReplayWalkthroughConfirm;

  /// No description provided for @settingsReplayWalkthroughAction.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get settingsReplayWalkthroughAction;

  /// No description provided for @routeNotFound.
  ///
  /// In en, this message translates to:
  /// **'This page could not be found.'**
  String get routeNotFound;

  /// No description provided for @routeNotFoundAction.
  ///
  /// In en, this message translates to:
  /// **'Go to Home'**
  String get routeNotFoundAction;

  /// No description provided for @actionSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device. It will sync automatically.'**
  String get actionSavedOffline;

  /// No description provided for @offlineSyncRejected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 action could not be synced.} other{{count} actions could not be synced.}}'**
  String offlineSyncRejected(int count);

  /// No description provided for @offlineSyncRejectedItem.
  ///
  /// In en, this message translates to:
  /// **'{action}: {reason}'**
  String offlineSyncRejectedItem(String action, String reason);

  /// No description provided for @offlineSyncReasonExpired.
  ///
  /// In en, this message translates to:
  /// **'waited more than {days} days'**
  String offlineSyncReasonExpired(int days);

  /// No description provided for @offlineSyncReasonMismatch.
  ///
  /// In en, this message translates to:
  /// **'the action has changed or no longer exists'**
  String get offlineSyncReasonMismatch;

  /// No description provided for @offlineSyncReasonLimit.
  ///
  /// In en, this message translates to:
  /// **'over the limit for one day'**
  String get offlineSyncReasonLimit;

  /// No description provided for @offlineSyncReasonOther.
  ///
  /// In en, this message translates to:
  /// **'the server did not accept it'**
  String get offlineSyncReasonOther;

  /// No description provided for @offlineSyncExpiry.
  ///
  /// In en, this message translates to:
  /// **'Go online within {days, plural, one{1 day} other{{days} days}} to keep {count, plural, one{1 action} other{{count} actions}}.'**
  String offlineSyncExpiry(int days, int count);

  /// No description provided for @offlineSyncSyncing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Syncing 1 action} other{Syncing {count} actions}}'**
  String offlineSyncSyncing(int count);

  /// No description provided for @offlineSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 action could not sync yet. Seed will try again.} other{{count} actions could not sync yet. Seed will try again.}}'**
  String offlineSyncFailed(int count);

  /// No description provided for @offlineSyncRetry.
  ///
  /// In en, this message translates to:
  /// **'Sync failed. Tap to retry.'**
  String get offlineSyncRetry;

  /// No description provided for @offlineSyncDone.
  ///
  /// In en, this message translates to:
  /// **'All actions synced.'**
  String get offlineSyncDone;

  /// No description provided for @offlineSyncWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 action saved on this device. It syncs automatically.} other{{count} actions saved on this device. They sync automatically.}}'**
  String offlineSyncWaiting(int count);

  /// No description provided for @gardenTitle.
  ///
  /// In en, this message translates to:
  /// **'Garden'**
  String get gardenTitle;

  /// No description provided for @gardenCardWelcome.
  ///
  /// In en, this message translates to:
  /// **'Come in! A sunflower seed is waiting for you.'**
  String get gardenCardWelcome;

  /// No description provided for @gardenOffline.
  ///
  /// In en, this message translates to:
  /// **'This takes longer than usual. Check your connection.'**
  String get gardenOffline;

  /// No description provided for @gardenFirstSeed.
  ///
  /// In en, this message translates to:
  /// **'Tap your seed to plant it'**
  String get gardenFirstSeed;

  /// No description provided for @gardenNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Your flowerbeds are ready for a seed'**
  String get gardenNothingYet;

  /// No description provided for @gardenBagEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your seed bag is empty'**
  String get gardenBagEmpty;

  /// No description provided for @gardenBuySeed.
  ///
  /// In en, this message translates to:
  /// **'You have enough points for a new seed.'**
  String get gardenBuySeed;

  /// No description provided for @gardenEarnSeed.
  ///
  /// In en, this message translates to:
  /// **'Log actions to earn points for a new seed.'**
  String get gardenEarnSeed;

  /// No description provided for @gardenNoFreeBed.
  ///
  /// In en, this message translates to:
  /// **'Every flowerbed is planted. The shop has room for more.'**
  String get gardenNoFreeBed;

  /// No description provided for @gardenDormantAbout.
  ///
  /// In en, this message translates to:
  /// **'It is having a rest. One watering wakes it up.'**
  String get gardenDormantAbout;

  /// No description provided for @gardenFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow your mascot'**
  String get gardenFollow;

  /// No description provided for @gardenMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Garden map'**
  String get gardenMapTitle;

  /// No description provided for @gardenMapBed.
  ///
  /// In en, this message translates to:
  /// **'{biome}, row {row}, column {column}, {content}'**
  String gardenMapBed(String biome, int row, int column, String content);

  /// No description provided for @gardenMapBedFree.
  ///
  /// In en, this message translates to:
  /// **'empty'**
  String get gardenMapBedFree;

  /// No description provided for @gardenBiomeMeadow.
  ///
  /// In en, this message translates to:
  /// **'Meadow'**
  String get gardenBiomeMeadow;

  /// No description provided for @gardenBiomeCoast.
  ///
  /// In en, this message translates to:
  /// **'Coast'**
  String get gardenBiomeCoast;

  /// No description provided for @gardenBiomeForest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get gardenBiomeForest;

  /// No description provided for @gardenGiftWaits.
  ///
  /// In en, this message translates to:
  /// **'A birthday gift is waiting. Open it!'**
  String get gardenGiftWaits;

  /// No description provided for @gardenGiftOpened.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{name} had a birthday and brought you a golden lavender seed!} other{{name} had a birthday and brought you {count} golden lavender seeds!}}'**
  String gardenGiftOpened(int count, String name);

  /// No description provided for @gardenGiftLater.
  ///
  /// In en, this message translates to:
  /// **'Keep it for later'**
  String get gardenGiftLater;

  /// No description provided for @gardenShopHut.
  ///
  /// In en, this message translates to:
  /// **'Garden shop'**
  String get gardenShopHut;

  /// No description provided for @gardenShopTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get gardenShopTitle;

  /// No description provided for @gardenShopOpen.
  ///
  /// In en, this message translates to:
  /// **'Visit the shop'**
  String get gardenShopOpen;

  /// No description provided for @gardenShopSeedName.
  ///
  /// In en, this message translates to:
  /// **'{plant} seed'**
  String gardenShopSeedName(String plant);

  /// No description provided for @gardenShopRain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get gardenShopRain;

  /// No description provided for @gardenShopRainAbout.
  ///
  /// In en, this message translates to:
  /// **'Waters every thirsty plant at once.'**
  String get gardenShopRainAbout;

  /// No description provided for @gardenShopColumn.
  ///
  /// In en, this message translates to:
  /// **'{biome}: add a column'**
  String gardenShopColumn(String biome);

  /// No description provided for @gardenShopRow.
  ///
  /// In en, this message translates to:
  /// **'{biome}: add a row'**
  String gardenShopRow(String biome);

  /// No description provided for @gardenShopConfirm.
  ///
  /// In en, this message translates to:
  /// **'{price, plural, one{This costs 1 point.} other{This costs {price} points.}} {balance, plural, one{You will have 1 point left.} other{You will have {balance} points left.}}'**
  String gardenShopConfirm(int price, int balance);

  /// No description provided for @gardenShopBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get gardenShopBuy;

  /// No description provided for @gardenShopBuyLabel.
  ///
  /// In en, this message translates to:
  /// **'{price, plural, one{Buy {item} for 1 point} other{Buy {item} for {price} points}}'**
  String gardenShopBuyLabel(String item, int price);

  /// No description provided for @gardenShopChanged.
  ///
  /// In en, this message translates to:
  /// **'Something changed in the meantime, so nothing was bought. Please check the price and try again.'**
  String get gardenShopChanged;

  /// No description provided for @gardenShopOffline.
  ///
  /// In en, this message translates to:
  /// **'The shop needs a connection. Nothing was bought.'**
  String get gardenShopOffline;

  /// No description provided for @gardenShopLate.
  ///
  /// In en, this message translates to:
  /// **'This takes longer than usual. We\'ll finish it when the connection is back.'**
  String get gardenShopLate;

  /// No description provided for @gardenShopSeedBought.
  ///
  /// In en, this message translates to:
  /// **'Your {plant} seed is in your bag!'**
  String gardenShopSeedBought(String plant);

  /// No description provided for @gardenShopRained.
  ///
  /// In en, this message translates to:
  /// **'It\'s raining in your garden. Every plant has water.'**
  String get gardenShopRained;

  /// No description provided for @gardenShopWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a connection'**
  String get gardenShopWaiting;

  /// No description provided for @gardenShopFreeBeds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Every flowerbed is planted} one{1 free flowerbed} other{{count} free flowerbeds}}'**
  String gardenShopFreeBeds(int count);

  /// No description provided for @gardenShopNoBed.
  ///
  /// In en, this message translates to:
  /// **'Every flowerbed is planted, so this seed waits in your bag until there is room.'**
  String get gardenShopNoBed;

  /// No description provided for @gardenShopAddBeds.
  ///
  /// In en, this message translates to:
  /// **'Add flowerbeds'**
  String get gardenShopAddBeds;

  /// No description provided for @gardenThirstyAway.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 thirsty plant this way} other{{count} thirsty plants this way}}'**
  String gardenThirstyAway(int count);

  /// No description provided for @gardenWaterNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Your watering could not be saved. Check that the date on your device is right, then try again.'**
  String get gardenWaterNotSaved;

  /// No description provided for @gardenPlantGone.
  ///
  /// In en, this message translates to:
  /// **'That seed or flowerbed is no longer available. Please choose again.'**
  String get gardenPlantGone;

  /// No description provided for @gardenShopPlantNow.
  ///
  /// In en, this message translates to:
  /// **'Plant it now'**
  String get gardenShopPlantNow;

  /// No description provided for @gardenShopStay.
  ///
  /// In en, this message translates to:
  /// **'Stay in the shop'**
  String get gardenShopStay;

  /// No description provided for @gardenShopLandBought.
  ///
  /// In en, this message translates to:
  /// **'Your garden has grown!'**
  String get gardenShopLandBought;

  /// No description provided for @gardenShopSeeGarden.
  ///
  /// In en, this message translates to:
  /// **'See the garden'**
  String get gardenShopSeeGarden;

  /// No description provided for @gardenShopBalance.
  ///
  /// In en, this message translates to:
  /// **'{points, plural, one{1 point to spend} other{{points} points to spend}}'**
  String gardenShopBalance(int points);

  /// No description provided for @gardenShopLevelSafe.
  ///
  /// In en, this message translates to:
  /// **'Spending never lowers your level. Every point you earned still counts.'**
  String get gardenShopLevelSafe;

  /// No description provided for @gardenShopSeeds.
  ///
  /// In en, this message translates to:
  /// **'Seeds'**
  String get gardenShopSeeds;

  /// No description provided for @gardenShopLand.
  ///
  /// In en, this message translates to:
  /// **'Garden size'**
  String get gardenShopLand;

  /// No description provided for @gardenShopOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'{points, plural, one{1 point from your latest action is on its way.} other{{points} points from your latest actions are on their way.}}'**
  String gardenShopOnTheWay(int points);

  /// No description provided for @gardenShopMissing.
  ///
  /// In en, this message translates to:
  /// **'{points, plural, one{1 more point needed} other{{points} more points needed}}'**
  String gardenShopMissing(int points);

  /// No description provided for @gardenShopNoThirst.
  ///
  /// In en, this message translates to:
  /// **'No plant is thirsty right now.'**
  String get gardenShopNoThirst;

  /// No description provided for @gardenShopLargest.
  ///
  /// In en, this message translates to:
  /// **'This part of the garden is as large as it gets.'**
  String get gardenShopLargest;

  /// No description provided for @gardenShopProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {goal} {category} actions'**
  String gardenShopProgress(int done, int goal, String category);

  /// No description provided for @gardenShopGift.
  ///
  /// In en, this message translates to:
  /// **'A gift on your mascot\'s birthday'**
  String get gardenShopGift;

  /// No description provided for @gardenShopGiftDate.
  ///
  /// In en, this message translates to:
  /// **'Next: {date}'**
  String gardenShopGiftDate(String date);

  /// No description provided for @gardenShopPlantOwned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Plant (1 in your bag)} other{Plant ({count} in your bag)}}'**
  String gardenShopPlantOwned(int count);

  /// No description provided for @gardenShopSize.
  ///
  /// In en, this message translates to:
  /// **'{beds, plural, one{1 flowerbed now} other{{beds} flowerbeds now}}'**
  String gardenShopSize(int beds);

  /// No description provided for @gardenShopNewBeds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 new flowerbed} other{{count} new flowerbeds}}'**
  String gardenShopNewBeds(int count);

  /// No description provided for @gardenShopNewBiome.
  ///
  /// In en, this message translates to:
  /// **'A new place with its own ground and {count, plural, one{1 flowerbed} other{{count} flowerbeds}} to start.'**
  String gardenShopNewBiome(int count);

  /// No description provided for @gardenCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plant seeds and watch them grow.'**
  String get gardenCardSubtitle;

  /// No description provided for @gardenCardThirsty.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 plant is ready for water} other{{count} plants are ready for water}}'**
  String gardenCardThirsty(int count);

  /// No description provided for @gardenChooseSeed.
  ///
  /// In en, this message translates to:
  /// **'Choose a seed to plant'**
  String get gardenChooseSeed;

  /// No description provided for @gardenChooseSeedForBed.
  ///
  /// In en, this message translates to:
  /// **'Choose a seed for this flowerbed'**
  String get gardenChooseSeedForBed;

  /// No description provided for @gardenChooseBed.
  ///
  /// In en, this message translates to:
  /// **'Tap a flowerbed to plant it there'**
  String get gardenChooseBed;

  /// No description provided for @gardenChooseMoveBed.
  ///
  /// In en, this message translates to:
  /// **'Tap a flowerbed to move your {plant} there. It keeps its growth.'**
  String gardenChooseMoveBed(String plant);

  /// No description provided for @gardenTapThirsty.
  ///
  /// In en, this message translates to:
  /// **'Tap a plant with a water drop to water it'**
  String get gardenTapThirsty;

  /// No description provided for @gardenGoldenNews.
  ///
  /// In en, this message translates to:
  /// **'Your action brought your garden a golden drop!'**
  String get gardenGoldenNews;

  /// No description provided for @gardenGoldenAbout.
  ///
  /// In en, this message translates to:
  /// **'The golden drop gave this plant one extra watering.'**
  String get gardenGoldenAbout;

  /// No description provided for @gardenAllWatered.
  ///
  /// In en, this message translates to:
  /// **'Everything is watered for today.'**
  String get gardenAllWatered;

  /// No description provided for @gardenGrowsTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Your {plant} grows with the next watering!'**
  String gardenGrowsTomorrow(String plant);

  /// No description provided for @gardenInviteButterfly.
  ///
  /// In en, this message translates to:
  /// **'Log an action and a butterfly visits your garden today.'**
  String get gardenInviteButterfly;

  /// No description provided for @gardenButterflies.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{A butterfly came to thank you for today\'s action} other{{count} butterflies came to thank you for today\'s actions}}'**
  String gardenButterflies(int count);

  /// No description provided for @gardenPlantSunflower.
  ///
  /// In en, this message translates to:
  /// **'Sunflower'**
  String get gardenPlantSunflower;

  /// No description provided for @gardenPlantLavender.
  ///
  /// In en, this message translates to:
  /// **'Golden lavender'**
  String get gardenPlantLavender;

  /// No description provided for @gardenPlantMystery.
  ///
  /// In en, this message translates to:
  /// **'Mystery plant'**
  String get gardenPlantMystery;

  /// No description provided for @gardenMysteryAbout.
  ///
  /// In en, this message translates to:
  /// **'Update the app to see this plant'**
  String get gardenMysteryAbout;

  /// No description provided for @gardenPlantStrawberry.
  ///
  /// In en, this message translates to:
  /// **'Strawberry'**
  String get gardenPlantStrawberry;

  /// No description provided for @gardenPlantPinwheel.
  ///
  /// In en, this message translates to:
  /// **'Pinwheel flower'**
  String get gardenPlantPinwheel;

  /// No description provided for @gardenPlantDandelion.
  ///
  /// In en, this message translates to:
  /// **'Dandelion'**
  String get gardenPlantDandelion;

  /// No description provided for @gardenPlantLantern.
  ///
  /// In en, this message translates to:
  /// **'Lantern plant'**
  String get gardenPlantLantern;

  /// No description provided for @gardenPlantGourd.
  ///
  /// In en, this message translates to:
  /// **'Bottle gourd'**
  String get gardenPlantGourd;

  /// No description provided for @gardenPlantDewdrop.
  ///
  /// In en, this message translates to:
  /// **'Dewdrop'**
  String get gardenPlantDewdrop;

  /// No description provided for @gardenPlantTwinVine.
  ///
  /// In en, this message translates to:
  /// **'Twin vine'**
  String get gardenPlantTwinVine;

  /// No description provided for @gardenPlantTrumpet.
  ///
  /// In en, this message translates to:
  /// **'Trumpet flower'**
  String get gardenPlantTrumpet;

  /// No description provided for @gardenPlantFiddlehead.
  ///
  /// In en, this message translates to:
  /// **'Fiddlehead fern'**
  String get gardenPlantFiddlehead;

  /// No description provided for @gardenStageSeedling.
  ///
  /// In en, this message translates to:
  /// **'Sprout'**
  String get gardenStageSeedling;

  /// No description provided for @gardenStageYoung.
  ///
  /// In en, this message translates to:
  /// **'Young plant'**
  String get gardenStageYoung;

  /// No description provided for @gardenStageAlmost.
  ///
  /// In en, this message translates to:
  /// **'Almost grown'**
  String get gardenStageAlmost;

  /// No description provided for @gardenStageFull.
  ///
  /// In en, this message translates to:
  /// **'Fully grown'**
  String get gardenStageFull;

  /// No description provided for @gardenStageDormant.
  ///
  /// In en, this message translates to:
  /// **'Asleep. One watering wakes it.'**
  String get gardenStageDormant;

  /// No description provided for @gardenStageWilting.
  ///
  /// In en, this message translates to:
  /// **'{stage}, thirsty'**
  String gardenStageWilting(String stage);

  /// No description provided for @gardenStageDry.
  ///
  /// In en, this message translates to:
  /// **'{stage}, very dry'**
  String gardenStageDry(String stage);

  /// No description provided for @gardenToGrow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Grows after 1 more watering} other{Grows after {count} more waterings}}'**
  String gardenToGrow(int count);

  /// No description provided for @gardenWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get gardenWater;

  /// No description provided for @gardenWatered.
  ///
  /// In en, this message translates to:
  /// **'Watered today'**
  String get gardenWatered;

  /// No description provided for @gardenMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get gardenMove;

  /// No description provided for @gardenSeedLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{plant} seed} other{{plant} seed, {count} in your bag}}'**
  String gardenSeedLabel(String plant, int count);

  /// No description provided for @gardenSceneLabel.
  ///
  /// In en, this message translates to:
  /// **'Your mascot walks around the garden and looks after the plants'**
  String get gardenSceneLabel;

  /// No description provided for @gardenBedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty flowerbed {number}'**
  String gardenBedEmpty(int number);

  /// No description provided for @gardenPlantWithState.
  ///
  /// In en, this message translates to:
  /// **'{plant}, {state}'**
  String gardenPlantWithState(String plant, String state);

  /// No description provided for @gardenPlantThirsty.
  ///
  /// In en, this message translates to:
  /// **'{plant}. Ready for water'**
  String gardenPlantThirsty(String plant);

  /// No description provided for @gardenPlantGolden.
  ///
  /// In en, this message translates to:
  /// **'{plant}. Golden drop: a growth boost is ready'**
  String gardenPlantGolden(String plant);

  /// No description provided for @gardenFreshByAction.
  ///
  /// In en, this message translates to:
  /// **'Your action today keeps the garden fresh.'**
  String get gardenFreshByAction;

  /// No description provided for @gardenHappy.
  ///
  /// In en, this message translates to:
  /// **'Happy and well.'**
  String get gardenHappy;

  /// No description provided for @gardenNoWaterToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs water today.'**
  String get gardenNoWaterToday;

  /// No description provided for @gardenWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Good to see you. A watering perks each plant up.'**
  String get gardenWelcomeBack;

  /// No description provided for @gardenDryHint.
  ///
  /// In en, this message translates to:
  /// **'Log one action to freshen every dry plant.'**
  String get gardenDryHint;

  /// No description provided for @gardenThirstyAbout.
  ///
  /// In en, this message translates to:
  /// **'It is a little thirsty.'**
  String get gardenThirstyAbout;

  /// No description provided for @gardenDryAbout.
  ///
  /// In en, this message translates to:
  /// **'It is very dry. A watering perks it up.'**
  String get gardenDryAbout;

  /// No description provided for @gardenLostGrowthAbout.
  ///
  /// In en, this message translates to:
  /// **'It lost some growth while dry. One watering brings it all back.'**
  String get gardenLostGrowthAbout;

  /// No description provided for @gardenLoggedActions.
  ///
  /// In en, this message translates to:
  /// **'You have logged {count, plural, one{1 {category} action} other{{count} {category} actions}}.'**
  String gardenLoggedActions(int count, String category);

  /// No description provided for @gardenNearestUnlock.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 more {category} action unlocks the {plant} seed in the shop.} other{{count} more {category} actions unlock the {plant} seed in the shop.}}'**
  String gardenNearestUnlock(int count, String category, String plant);

  /// No description provided for @gardenStageSeed.
  ///
  /// In en, this message translates to:
  /// **'Seed'**
  String get gardenStageSeed;

  /// No description provided for @gardenSeedAbout.
  ///
  /// In en, this message translates to:
  /// **'Water it and it sprouts.'**
  String get gardenSeedAbout;

  /// No description provided for @gardenSproutedAbout.
  ///
  /// In en, this message translates to:
  /// **'It sprouted! Hello, little one.'**
  String get gardenSproutedAbout;

  /// No description provided for @gardenRevivedAbout.
  ///
  /// In en, this message translates to:
  /// **'Fresh again, with all its growth!'**
  String get gardenRevivedAbout;

  /// No description provided for @gardenWokeAbout.
  ///
  /// In en, this message translates to:
  /// **'It woke up, happy to see you!'**
  String get gardenWokeAbout;

  /// No description provided for @gardenShopBuyFor.
  ///
  /// In en, this message translates to:
  /// **'{price, plural, one{Buy for 1 point} other{Buy for {price} points}}'**
  String gardenShopBuyFor(int price);

  /// No description provided for @gardenShopBuyAnother.
  ///
  /// In en, this message translates to:
  /// **'{price, plural, one{Buy another for 1 point} other{Buy another for {price} points}}'**
  String gardenShopBuyAnother(int price);

  /// No description provided for @gardenShopLandLabel.
  ///
  /// In en, this message translates to:
  /// **'{price, plural, one{{item} for 1 point} other{{item} for {price} points}}'**
  String gardenShopLandLabel(String item, int price);

  /// No description provided for @gardenShopInBag.
  ///
  /// In en, this message translates to:
  /// **'{count} in your bag'**
  String gardenShopInBag(int count);

  /// No description provided for @gardenShopLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked. {progress}'**
  String gardenShopLocked(String progress);

  /// No description provided for @gardenShopBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday gift'**
  String get gardenShopBirthday;

  /// No description provided for @gardenShopGrowth.
  ///
  /// In en, this message translates to:
  /// **'How it grows'**
  String get gardenShopGrowth;

  /// No description provided for @gardenShopGrowthEffort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Fully grown after 1 watering, one a day.} other{Fully grown after {count} waterings, one a day.}}'**
  String gardenShopGrowthEffort(int count);

  /// No description provided for @gardenShopGrowthBonus.
  ///
  /// In en, this message translates to:
  /// **'If your first action of the day is in {category}, it can bring one growing plant of this kind a golden drop: one extra watering.'**
  String gardenShopGrowthBonus(String category);

  /// No description provided for @gardenShopWhatCounts.
  ///
  /// In en, this message translates to:
  /// **'Any action in the {category} category counts.'**
  String gardenShopWhatCounts(String category);

  /// No description provided for @gardenYourMascot.
  ///
  /// In en, this message translates to:
  /// **'your mascot'**
  String get gardenYourMascot;

  /// No description provided for @gardenStorySunflower.
  ///
  /// In en, this message translates to:
  /// **'Every garden starts with it. Young sunflowers turn to follow the sun.'**
  String get gardenStorySunflower;

  /// No description provided for @gardenGrownSunflower.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, it opens into a big golden sun.'**
  String get gardenGrownSunflower;

  /// No description provided for @gardenStoryPinwheel.
  ///
  /// In en, this message translates to:
  /// **'Its petals turn like the recycling arrows.'**
  String get gardenStoryPinwheel;

  /// No description provided for @gardenGrownPinwheel.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, its petals spin.'**
  String get gardenGrownPinwheel;

  /// No description provided for @gardenStoryDandelion.
  ///
  /// In en, this message translates to:
  /// **'Round like a wheel, and its seeds travel without fuel.'**
  String get gardenStoryDandelion;

  /// No description provided for @gardenGrownDandelion.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, its seeds fly away on the wind.'**
  String get gardenGrownDandelion;

  /// No description provided for @gardenStoryStrawberry.
  ///
  /// In en, this message translates to:
  /// **'Food that grows close to home has only a short way to your plate.'**
  String get gardenStoryStrawberry;

  /// No description provided for @gardenGrownStrawberry.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, its berries turn from pale to red.'**
  String get gardenGrownStrawberry;

  /// No description provided for @gardenStoryLantern.
  ///
  /// In en, this message translates to:
  /// **'Its paper lanterns glow without any electricity.'**
  String get gardenStoryLantern;

  /// No description provided for @gardenGrownLantern.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, its lanterns light up.'**
  String get gardenGrownLantern;

  /// No description provided for @gardenStoryGourd.
  ///
  /// In en, this message translates to:
  /// **'A dried gourd is a bottle that you can fill again and again.'**
  String get gardenStoryGourd;

  /// No description provided for @gardenGrownGourd.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, its cork pops up now and then.'**
  String get gardenGrownGourd;

  /// No description provided for @gardenStoryDewdrop.
  ///
  /// In en, this message translates to:
  /// **'Each flower holds a single drop, because every drop counts.'**
  String get gardenStoryDewdrop;

  /// No description provided for @gardenGrownDewdrop.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, its flowers let drops of water fall.'**
  String get gardenGrownDewdrop;

  /// No description provided for @gardenStoryTwinVine.
  ///
  /// In en, this message translates to:
  /// **'Two vines hold each other up. Together they make a heart.'**
  String get gardenStoryTwinVine;

  /// No description provided for @gardenGrownTwinVine.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, its heart beats.'**
  String get gardenGrownTwinVine;

  /// No description provided for @gardenStoryTrumpet.
  ///
  /// In en, this message translates to:
  /// **'This flower is a megaphone. It speaks up for nature.'**
  String get gardenStoryTrumpet;

  /// No description provided for @gardenGrownTrumpet.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, it turns to your mascot and plays a tune.'**
  String get gardenGrownTrumpet;

  /// No description provided for @gardenStoryFiddlehead.
  ///
  /// In en, this message translates to:
  /// **'It unrolls into an open book. There is always more to learn.'**
  String get gardenStoryFiddlehead;

  /// No description provided for @gardenGrownFiddlehead.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, it turns its pages.'**
  String get gardenGrownFiddlehead;

  /// No description provided for @gardenStoryLavender.
  ///
  /// In en, this message translates to:
  /// **'A golden birthday gift from your mascot. No points can buy it.'**
  String get gardenStoryLavender;

  /// No description provided for @gardenGrownLavender.
  ///
  /// In en, this message translates to:
  /// **'When full-grown, it glows and sparkles.'**
  String get gardenGrownLavender;

  /// No description provided for @gardenMapShort.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get gardenMapShort;

  /// No description provided for @gardenFollowShort.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get gardenFollowShort;

  /// No description provided for @gardenShopPlantOwnedLabel.
  ///
  /// In en, this message translates to:
  /// **'Plant {plant}. {count} in your bag.'**
  String gardenShopPlantOwnedLabel(String plant, int count);

  /// No description provided for @gardenBedPlanted.
  ///
  /// In en, this message translates to:
  /// **'Flowerbed {number}: {content}'**
  String gardenBedPlanted(int number, String content);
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
      <String>['en', 'es', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'ja':
      return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
