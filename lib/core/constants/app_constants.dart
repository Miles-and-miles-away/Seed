/// App-wide constants
abstract class AppConstants {
  // Level system
  static const pointsPerLevel = 21;
  static const levelScalingFactor = 1.025;

  // Daily challenge reminder
  static const defaultReminderHour = 18;
  static const defaultReminderMinute = 0;

  // Bed time of the mascot, in minutes after midnight
  static const defaultBedTimeStart = 22 * 60;
  static const defaultBedTimeEnd = 7 * 60;

  /// Days of one-shot reminders queued ahead, at most; a lapsed user
  /// hears nothing after this many days without opening the app.
  static const reminderDaysAhead = 14;

  // Action reminders
  static const maxActionReminders = 10;
  static const defaultReminderRepeats = 5;
  static const maxReminderRepeats = 99;

  /// iOS keeps at most this many pending local notifications per app.
  static const maxPendingNotifications = 64;

  // Firebase collections
  static const collectionUsers = 'users';

  /// Cloud Functions region; matches the Firestore location.
  static const functionsRegion = 'asia-northeast1';

  /// Must match MAX_LOG_AGE_DAYS and MAX_LOGS_PER_CALL in the
  /// syncOfflineLogs function.
  static const maxOfflineLogAgeDays = 30;
  static const maxOfflineLogsPerSync = 200;

  /// Shortest time between two offline syncs, and between two action logs.
  static const syncGap = Duration(seconds: 10);
  static const actionLogGap = Duration(seconds: 5);

  static const collectionActionLog = 'actionLog';
  static const collectionCustomActions = 'customActions';
  static const collectionGarden = 'garden';
  static const collectionActionLibrary = 'actionLibrary';
  // NOTE(planned): unreferenced until the Phase 7 shop lands --
  // cosmetic items are seeded to Firestore then (PLAN_PHASE_7.md);
  // firestore.rules already has the collection block. Keep.
  static const collectionCosmeticItems = 'cosmeticItems';
  static const collectionDailySummaries = 'dailySummaries';

  // SDG bounds
  static const sdgMinGoal = 1;
  static const sdgMaxGoal = 17;

  // SDG URLs
  static const sdgGoalsUrl = 'https://sdgs.un.org/goals';
  static const sourcesPageUrl = 'https://seedahabit.com/sources';
  static const calculatorSourcesPageUrl =
      'https://seedahabit.com/calculator-sources';

  // Egg & hatching system
  static const eggHatchingStreakRequired = 7;
  // Evolution stage a mascot must reach before the next species
  // becomes available to hatch.
  static const speciesUnlockStage = 3;
  static const maxEvolutionLevel = 50;
  static const maxMascotsPerUser = 20;
  static const maxMascotNameLength = 20;

  // Matches the per-write totalCo2Grams cap in firestore.rules.
  static const maxBankCo2Grams = 100000000;

  // Matches the uniqueActionIds size cap in firestore.rules.
  static const maxUniqueActionIds = 2000;

  // Matches the customActions name size cap (UTF-16 units) in firestore.rules.
  static const maxCustomActionNameLength = 500;

  // Auth throttling
  static const authCooldownSeconds = 3;
  static const verificationResendCooldownSeconds = 60;

  // User profile limits
  static const maxDisplayNameLength = 50;
  static const maxPersonalGoalLength = 100;
  static const maxNoteLength = 200;

  // Daily challenges
  static const recentChallengeIdsLimit = 7;

  // Firestore user document fields
  static const fieldDisplayName = 'displayName';
  static const fieldPersonalGoal = 'personalGoal';
  static const fieldPoints = 'points';
  static const fieldPointsSpent = 'pointsSpent';
  static const fieldLevel = 'level';
  static const fieldCurrentStreak = 'currentStreak';
  static const fieldLongestStreak = 'longestStreak';
  static const fieldLastActionDate = 'lastActionDate';
  static const fieldLastActionUtcOffsetMinutes = 'lastActionUtcOffsetMinutes';
  static const fieldLastActionDay = 'lastActionDay';
  static const fieldLastCustomActionAt = 'lastCustomActionAt';
  static const fieldLastCustomActionId = 'lastCustomActionId';
  static const fieldTotalCo2Grams = 'totalCo2Grams';
  static const fieldTotalActionsCount = 'totalActionsCount';
  static const fieldCategoryActionCounts = 'categoryActionCounts';
  static const fieldUniqueActionIds = 'uniqueActionIds';
  static const fieldSdgStats = 'sdgStats';
  static const fieldActiveMascotId = 'activeMascotId';
  static const fieldMascots = 'mascots';
  static const fieldEgg = 'egg';
  static const fieldEggPendingDiscovery = 'eggPendingDiscovery';
  static const fieldEggPendingDiscoverySince = 'eggPendingDiscoverySince';
  static const fieldEmail = 'email';
  static const fieldEmailVerified = 'emailVerified';
  static const fieldSettings = 'settings';
  static const fieldLanguage = 'language';
  static const fieldNotificationsEnabled = 'notificationsEnabled';
  static const fieldDailyReminderOn = 'dailyReminderOn';
  static const fieldDailyGoalTarget = 'dailyGoalTarget';

  // Firestore eco-fact fields
  static const fieldViewedFactDates = 'viewedFactDates';
  static const fieldUnlockedFactDates = 'unlockedFactDates';

  // Firestore eco-dex fields
  static const fieldEcodexDiscovered = 'ecodexDiscovered';

  // Firestore challenge fields
  static const fieldChallengeCompletedDate = 'challengeCompletedDate';
  static const fieldChallengeStreak = 'challengeStreak';
  static const fieldChallengesCompleted = 'challengesCompleted';
  static const fieldRecentChallengeIds = 'recentChallengeIds';
  static const fieldActiveMultiDayChallenge = 'activeMultiDayChallenge';
  static const fieldCompletedMultiDayChallenges = 'completedMultiDayChallenges';

  // Firestore mascot nested fields
  static const fieldId = 'id';
  static const fieldName = 'name';
  static const fieldMascotPoints = 'mascotPoints';
  static const fieldMascotLevel = 'mascotLevel';
  static const fieldMascotCo2Grams = 'co2SavedGrams';
  static const fieldIsFullyEvolved = 'isFullyEvolved';
  static const fieldLastSeenStage = 'lastSeenStage';
  static const fieldSpeciesId = 'speciesId';

  // Firestore egg nested fields
  static const fieldHatchingStreakDays = 'hatchingStreakDays';
  static const fieldLastHatchingActivityDate = 'lastHatchingActivityDate';

  // Firestore settings nested fields
  static const fieldReminderHour = 'reminderHour';
  static const fieldReminderMinute = 'reminderMinute';
  static const fieldBedTimeStart = 'bedTimeStart';
  static const fieldBedTimeEnd = 'bedTimeEnd';
  static const fieldActionRemindersEnabled = 'actionRemindersEnabled';
  static const fieldActionReminders = 'actionReminders';
  static const fieldAnalyticsEnabled = 'analyticsEnabled';
  static const fieldThemeMode = 'themeMode';
  static const fieldHapticsEnabled = 'hapticsEnabled';
  static const fieldSeenStreakMilestones = 'seenStreakMilestones';
  static const fieldWalkthroughFound = 'walkthroughFound';
  static const fieldGreetedDate = 'greetedDate';

  // Firestore action library fields
  static const fieldIsActive = 'isActive';
  static const fieldSortOrder = 'sortOrder';
  static const fieldLoggedAt = 'loggedAt';

  // Firestore daily summary fields
  static const fieldDate = 'date';
  static const fieldGoalCount = 'goalCount';
  static const fieldCompletedSdgs = 'completedSdgs';
  static const fieldTotalPoints = 'totalPoints';
  static const fieldCategoryCo2Grams = 'categoryCo2Grams';

  // Firestore SDG stats nested fields
  static const fieldCount = 'count';
  static const fieldCo2 = 'co2';

  // Firestore multi-day challenge nested fields
  static const fieldTemplateId = 'templateId';
  static const fieldStartDate = 'startDate';
  static const fieldCurrentDay = 'currentDay';
  static const fieldTargetDays = 'targetDays';
  static const fieldLastCompletionDate = 'lastCompletionDate';
}

/// The two comparison options a Phase 8 calculator holds: A and B.
///
/// Fixed at two by the side-by-side layout -- both columns are on
/// screen at once, so there is no third to page to.
const optionCount = 2;

/// Index of the A option column.
const optionA = 0;

/// Index of the B option column.
const optionB = 1;
