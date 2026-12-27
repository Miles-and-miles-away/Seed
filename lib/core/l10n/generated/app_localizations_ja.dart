// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Seed';

  @override
  String get appTagline => 'サステナブルな習慣を育てよう';

  @override
  String get navHome => 'ホーム';

  @override
  String get navProgress => '進捗';

  @override
  String get navLogAction => 'アクション';

  @override
  String get navMascot => 'マスコット';

  @override
  String get navExplore => '探索';

  @override
  String get navProfile => 'プロフ';

  @override
  String get navSettings => '設定';

  @override
  String get authLogin => 'ログイン';

  @override
  String get authRegister => '新規登録';

  @override
  String get authLogout => 'ログアウト';

  @override
  String get authLogoutConfirm => 'Seedからログアウトしますか？アプリを使うには、もう一度ログインする必要があります。';

  @override
  String get authEmail => 'メールアドレス';

  @override
  String get authPassword => 'パスワード';

  @override
  String get authShowPassword => 'パスワードを表示';

  @override
  String get authHidePassword => 'パスワードを隠す';

  @override
  String get authConfirmPassword => 'パスワード確認';

  @override
  String get authForgotPassword => 'パスワードをお忘れですか？';

  @override
  String get authContinueWithGoogle => 'Googleで続ける';

  @override
  String get authContinueWithApple => 'Appleで続ける';

  @override
  String get authOrDivider => 'または';

  @override
  String homeWelcome(String name) {
    return 'おかえりなさい、$nameさん！';
  }

  @override
  String get homeLogAction => 'アクションを記録';

  @override
  String get homeRecentActions => '最近のアクション';

  @override
  String get homeNoActions => 'まだアクションがありません。始めましょう！';

  @override
  String get actionLogTitle => 'アクションを記録';

  @override
  String get actionSearchHint => 'アクションを検索…';

  @override
  String actionLogged(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return '記録しました！ $pointsStringポイント獲得';
  }

  @override
  String get actionLogging => '記録中…';

  @override
  String get noActionsFound => 'アクションが見つかりません';

  @override
  String get clearFilters => '絞り込みを解除';

  @override
  String get actionLogAllActions => 'すべてのアクション';

  @override
  String get actionHistoryTitle => 'アクション履歴';

  @override
  String get today => '今日';

  @override
  String get yesterday => '昨日';

  @override
  String get addNoteOptional => 'メモを追加（任意）';

  @override
  String get noteHint => '例：お店でマイバッグを使った';

  @override
  String pointsLabel(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countStringポイント',
    );
    return '$_temp0';
  }

  @override
  String levelLabel(int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return 'レベル$levelString';
  }

  @override
  String levelReached(int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return 'レベル$levelStringに到達しました！';
  }

  @override
  String stageWithLevel(String stage, int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return '$stage（レベル$levelString）';
  }

  @override
  String co2Saved(String amount) {
    return '$amount CO2e削減';
  }

  @override
  String co2LifetimeAmount(String amount) {
    return '$amount（累計のみ）';
  }

  @override
  String get co2LifetimeNote => 'この削減量は1年以上にわたる分です。今日の削減量ではなく、累計にだけ加算されます。';

  @override
  String mascotName(String name) {
    return '$name';
  }

  @override
  String get mascotRename => '名前を変更';

  @override
  String mascotEvolution(int stage) {
    final intl.NumberFormat stageNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String stageString = stageNumberFormat.format(stage);

    return '進化段階$stageString';
  }

  @override
  String get mascotSelectionTitle => 'あなたの相棒を選ぼう';

  @override
  String get mascotSelectionSubtitle => 'この小さな相棒は、あなたのサステナブルな旅と一緒に成長していきます！';

  @override
  String get mascotNameLabel => '相棒に名前をつけよう';

  @override
  String get mascotNameHint => '例：めばえ、はっぱ、つぼみ…';

  @override
  String get mascotNameRequired => '名前を入力してください';

  @override
  String get mascotNameTooLong => '名前は20文字以内にしてください';

  @override
  String get mascotSelectionConfirm => '一緒に成長しよう！';

  @override
  String get evolutionTitle => '進化！';

  @override
  String get evolutionSubtitle => '相棒がさらに強くなりました！';

  @override
  String evolutionLearnedGiggle(String name) {
    return '$nameはくすくす笑えるようになりました！';
  }

  @override
  String evolutionLearnedSpores(String name) {
    return '$nameはくすくす笑ったり、胞子をふわっと飛ばしたりできるようになりました！';
  }

  @override
  String evolutionLearnedFish(String name) {
    return '$nameの魚がすばやく泳ぎ回れるようになりました！';
  }

  @override
  String get evolutionContinue => 'すごい！';

  @override
  String get profileTitle => 'プロフィール';

  @override
  String get profileStats => '統計';

  @override
  String get profileTotalActions => 'アクション総数';

  @override
  String get profileTotalCO2 => 'CO2e削減量の合計';

  @override
  String get profileMemberSince => '登録日';

  @override
  String profileMemberSinceDate(String date) {
    return '$dateから利用';
  }

  @override
  String get profileCurrentStreak => '現在の連続日数';

  @override
  String get profileLongestStreak => '最長連続日数';

  @override
  String profileNextLevel(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return '次のレベルまで$pointsStringポイント';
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
      other: '$daysString日',
    );
    return '$_temp0';
  }

  @override
  String profileEvolutionStage(int stage) {
    final intl.NumberFormat stageNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String stageString = stageNumberFormat.format(stage);

    return '進化段階$stageString';
  }

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsNotifications => '通知';

  @override
  String get settingsLanguage => '言語';

  @override
  String get settingsTheme => 'テーマ';

  @override
  String get settingsHaptics => '触覚フィードバック';

  @override
  String get settingsHapticsSubtitle => '記録やお祝いのときに振動します';

  @override
  String get settingsThemeSystem => 'システム';

  @override
  String get settingsThemeLight => 'ライト';

  @override
  String get settingsThemeDark => 'ダーク';

  @override
  String get settingsAccount => 'アカウント';

  @override
  String get settingsSubscription => 'サブスクリプション';

  @override
  String get settingsAbout => 'このアプリについて';

  @override
  String get settingsPrivacy => 'プライバシーポリシー';

  @override
  String get settingsTerms => '利用規約';

  @override
  String get subscriptionFree => '無料';

  @override
  String get subscriptionPremium => 'プレミアム';

  @override
  String get subscriptionUpgrade => 'プレミアムにアップグレード';

  @override
  String get categoryRecycling => 'リサイクル';

  @override
  String get categoryTransport => '移動';

  @override
  String get categoryFood => '食事';

  @override
  String get categoryEnergy => 'エネルギー';

  @override
  String get categoryConsumption => '消費';

  @override
  String get categoryWater => '水';

  @override
  String get categoryCommunity => 'コミュニティ';

  @override
  String get categoryAdvocacy => '働きかけ';

  @override
  String get categoryLearning => '学習';

  @override
  String get errorGeneric => 'エラーが発生しました。もう一度お試しください。';

  @override
  String get loadingLabel => '読み込み中';

  @override
  String get startupFailed => 'Seedを起動できませんでした。アプリを閉じて、もう一度開いてください。';

  @override
  String get errorNetwork => 'インターネット接続がありません。';

  @override
  String get errorAuth => '認証に失敗しました。もう一度お試しください。';

  @override
  String get errorOpenLink => 'リンクを開けませんでした。';

  @override
  String get errorActionTooSoon => 'アクションの記録は数秒おいてから行ってください。';

  @override
  String get errorActionRejected =>
      'アクションを記録できませんでした。数秒待ってから、もう一度お試しください。それでも記録できない場合は、端末の日付と時刻が自動設定になっているか確認してください。';

  @override
  String errorSavingTooLarge(String limit) {
    return '$limitを超える削減量は、1つのアクションとして記録できません。距離や量を確認してください。';
  }

  @override
  String get errorLogActionOffline =>
      'オフラインではアクションを記録できません。接続を確認してもう一度お試しください。';

  @override
  String get errorAuthEmailInUse => 'このメールアドレスは既に登録されています。';

  @override
  String get errorAuthInvalidEmail => '有効なメールアドレスを入力してください。';

  @override
  String get errorAuthOperationNotAllowed =>
      'このサインイン方法は有効になっていません。サポートにお問い合わせください。';

  @override
  String get errorAuthWeakPassword => 'パスワードが弱すぎます。6文字以上で設定してください。';

  @override
  String get errorAuthUserDisabled => 'このアカウントは無効化されています。サポートにお問い合わせください。';

  @override
  String get errorAuthInvalidCredentials =>
      'メールアドレスまたはパスワードが正しくありません。もう一度お試しください。';

  @override
  String get errorAuthUserMismatch => '別のアカウントが選ばれました。Seedで使っているアカウントを選んでください。';

  @override
  String get errorAuthRecentLogin => '安全のため、一度ログアウトしてログインし直してから、もう一度お試しください。';

  @override
  String get errorAuthTooManyRequests => '試行回数が多すぎます。しばらく待ってからもう一度お試しください。';

  @override
  String get errorAuthNetwork => 'ネットワークエラーです。インターネット接続を確認してください。';

  @override
  String get errorAuthSignInCancelled => 'サインインがキャンセルされました。';

  @override
  String get errorAuthSignInOffline => 'オフラインではサインインできません。接続を確認してもう一度お試しください。';

  @override
  String get errorAuthAccountExistsWithDifferentCredential =>
      'このメールアドレスは別のサインイン方法で既に登録されています。';

  @override
  String get errorAuthLinkExpired => 'このリンクは有効期限が切れています。新しいリンクをリクエストしてください。';

  @override
  String get errorAuthLinkInvalid => 'このリンクは無効です。新しいリンクをリクエストしてください。';

  @override
  String get buttonSave => '保存';

  @override
  String get buttonCancel => 'キャンセル';

  @override
  String get buttonConfirm => '確認';

  @override
  String get buttonClose => '閉じる';

  @override
  String get buttonRetry => '再試行';

  @override
  String get buttonContinue => '続ける';

  @override
  String get progressTitle => '進捗';

  @override
  String get progressGoalsToday => '今日の目標';

  @override
  String get progressGoalReached => '今日の目標達成！';

  @override
  String get progressSunEmptyHint => '目標を達成して太陽を育てよう！';

  @override
  String get progressSetDailyGoal => '毎日の目標を設定';

  @override
  String get progressSetDailyGoalSubtitle => '毎日いくつのエコアクションを達成したいですか？';

  @override
  String get progressStartJourney => '始める';

  @override
  String get progressTargetDescriptionEasy => 'ゆるやかなスタート。初心者にぴったり！';

  @override
  String get progressTargetDescriptionModerate => 'バランスの取れたチャレンジ。ほとんどの人におすすめ。';

  @override
  String get progressTargetDescriptionChallenge => '意欲的！本気で変化を起こすつもりですね。';

  @override
  String get progressTargetDescriptionExpert => 'エキスパートレベル。あなたはサステナビリティの達人です！';

  @override
  String get languageSettingsTitle => '言語';

  @override
  String get languageSettingsDescription => '希望の言語を選択してください。アプリの表示はすぐに切り替わります。';

  @override
  String get languageSettingsNote => 'アクションライブラリの一部のコンテンツは元の言語のままになる場合があります。';

  @override
  String get languageNameEnglish => '英語';

  @override
  String get languageNameSpanish => 'スペイン語';

  @override
  String get languageNameJapanese => '日本語';

  @override
  String get languagePickerTitle => '言語を選択';

  @override
  String get languagePickerHint => '設定からいつでも変更できます。';

  @override
  String languageCurrentLabel(String language) {
    return '言語：$language';
  }

  @override
  String settingsLanguageSubtitle(String language) {
    return '$language';
  }

  @override
  String get settingsAccountSubtitle => 'メール、パスワード、アカウント削除';

  @override
  String get settingsAboutSubtitle => 'バージョン、ライセンス、お問い合わせ';

  @override
  String get accountSettingsTitle => 'アカウント';

  @override
  String get accountSettingsEmail => 'メールアドレス';

  @override
  String get accountSettingsChangeEmail => 'メールアドレスを変更';

  @override
  String get accountSettingsChangePassword => 'パスワードを変更';

  @override
  String get accountSettingsYourData => 'あなたのデータ';

  @override
  String get accountSettingsExportData => 'データをダウンロード';

  @override
  String get accountSettingsExportDataSubtitle =>
      'Seedがあなたのアカウントに保存しているすべてのデータのコピー';

  @override
  String get accountSettingsDeleteAccount => 'アカウントを削除';

  @override
  String get accountSettingsDeleteAccountWarning =>
      'この操作は取り消せません。すべてのデータが完全に削除されます。';

  @override
  String get accountSettingsDeleteConfirmTitle => 'アカウントを削除しますか？';

  @override
  String get accountSettingsDeleteConfirmMessage =>
      '本当にアカウントを削除しますか？マスコット、アクション履歴、進捗などすべてのデータが完全に削除されます。';

  @override
  String get accountSettingsDeleteConfirmButton => 'アカウントを削除';

  @override
  String get accountSettingsCurrentEmail => '現在のメールアドレス';

  @override
  String get accountSettingsNewEmail => '新しいメールアドレス';

  @override
  String get accountSettingsCurrentPassword => '現在のパスワード';

  @override
  String get accountSettingsNewPassword => '新しいパスワード';

  @override
  String get accountSettingsConfirmNewPassword => '新しいパスワードを確認';

  @override
  String get accountSettingsPasswordMismatch => 'パスワードが一致しません';

  @override
  String get accountSettingsEmailUpdated => 'メールアドレスが更新されました';

  @override
  String get accountSettingsEmailLinkSent =>
      '新しいメールアドレスにリンクを送信しました。リンクを開くと変更が完了します。';

  @override
  String get accountSettingsPasswordUpdated => 'パスワードが更新されました';

  @override
  String get accountSettingsReauthRequired => '続行するには、パスワードを再入力してください';

  @override
  String get accountSettingsProfile => 'プロフィール';

  @override
  String get accountSettingsDisplayName => '表示名';

  @override
  String get accountSettingsNotSet => '未設定';

  @override
  String get accountSettingsDisplayNameUpdated => '表示名が更新されました';

  @override
  String get accountSettingsDisplayNameRequired => '名前を入力してください';

  @override
  String get aboutSettingsTitle => 'このアプリについて';

  @override
  String get aboutSettingsVersion => 'バージョン';

  @override
  String get aboutSettingsLicenses => 'オープンソースライセンス';

  @override
  String get aboutSettingsPrivacy => 'プライバシーポリシー';

  @override
  String get aboutSettingsTerms => '利用規約';

  @override
  String get streakMilestoneTitle => 'すごい！';

  @override
  String streakMilestoneWeeks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString週間連続達成！';
  }

  @override
  String streakMilestoneDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString日連続でアクションを記録しました！';
  }

  @override
  String get streakMilestoneKeepGoing => 'この調子で続けましょう！';

  @override
  String get streakMilestoneContinue => '続ける';

  @override
  String get streakBrokenTitle => '連続記録が途切れました';

  @override
  String get streakBrokenMessage => '大丈夫！今日から新しい記録を始めましょう。';

  @override
  String get streakBrokenStartNew => '新しい記録を始める';

  @override
  String get mascotGreetingWelcome => 'おかえりなさい！';

  @override
  String mascotGreetingStreak(int count) {
    return '$count日連続！アクションを記録して続けましょう。';
  }

  @override
  String get mascotGreetingNoStreak => 'アクションを記録して、新しい連続記録を始めましょう。';

  @override
  String get mascotGreetingReturn => '来てくれてうれしいです！';

  @override
  String mascotRemembersGoal(String goal) {
    return '「$goal」という目標、覚えていますよ！';
  }

  @override
  String mascotCheerLongestStreak(int count) {
    return '$count日連続！これまでで最長の記録です！';
  }

  @override
  String mascotCheerStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count日連続！',
      one: '連続記録スタート！',
    );
    return '$_temp0';
  }

  @override
  String get sortLabel => '並べ替え';

  @override
  String sortButtonTooltip(String option) {
    return '並べ替え：$option';
  }

  @override
  String get sortShuffle => 'シャッフル';

  @override
  String get sortAlphabeticalAZ => '名前順';

  @override
  String get sortAlphabeticalZA => '名前（逆順）';

  @override
  String get sortCo2HighToLow => 'CO2e（多い順）';

  @override
  String get sortCo2LowToHigh => 'CO2e（少ない順）';

  @override
  String get sortPointsHighToLow => 'ポイント（多い順）';

  @override
  String get sortPointsLowToHigh => 'ポイント（少ない順）';

  @override
  String get filterBySDG => 'SDGsで絞り込む';

  @override
  String get allCategories => 'すべて';

  @override
  String get sdgYourImpact => 'あなたの貢献';

  @override
  String sdgActionsLogged(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString件のアクションを記録',
    );
    return '$_temp0';
  }

  @override
  String sdgCo2SavedForGoal(String amount) {
    return 'この目標で$amountのCO2eを削減';
  }

  @override
  String get sdgRelatedActions => '関連アクション';

  @override
  String get sdgViewAllActions => 'すべて表示';

  @override
  String get sdgResources => 'リソース';

  @override
  String get sdgLearnOnlyExplanation =>
      'この目標は、社会全体での取り組みが必要な構造的な問題に関わるものです。日々のアクションとして直接記録することはできませんが、学ぶことで全体像を理解し、貢献の方法を見つけることができます。';

  @override
  String get sdgWaysToContribute => '貢献する方法';

  @override
  String get sdgNoActionsYet => 'この目標に関連するアクションはまだ記録されていません';

  @override
  String get learnOnlyBadge => '学ぶ';

  @override
  String get learnOnlyTitle => 'このアクションについて学ぶ';

  @override
  String get learnOnlyDescription =>
      'このアクションは、より広いサステナビリティの目標につながるものです。直接記録はできませんが、学ぶことで全体像が見えてきます。';

  @override
  String get learnOnlyRelatedSdgs => '関連する目標';

  @override
  String get learnOnlyDismiss => '了解';

  @override
  String get settingsAnalytics => '使用データの共有';

  @override
  String get settingsPrivacySection => 'プライバシー';

  @override
  String get settingsAnalyticsSubtitle => '匿名の使用データを共有してSeedの改善にご協力ください';

  @override
  String get privacyPolicyTitle => 'プライバシーポリシー';

  @override
  String get termsOfServiceTitle => '利用規約';

  @override
  String legalLastUpdated(String date) {
    return '最終更新日：$date';
  }

  @override
  String get eggDiscoveryTitle => '不思議なタマゴ！';

  @override
  String eggDiscoveryMessage(String mascotName) {
    return '夜のあいだに、$mascotNameのそばに不思議なタマゴが現れました！';
  }

  @override
  String get eggDiscoverySubtitle => '7日間毎日アクションを記録して孵化させよう。';

  @override
  String eggDaysLeftHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'あと$count日アクションを記録するとタマゴが孵化します。',
    );
    return '${_temp0}1日でも空くと、カウントは最初からやり直しです。';
  }

  @override
  String eggHatchesIn(int count) {
    return 'あと$count日でタマゴが孵化します。';
  }

  @override
  String get eggStreakResetMessage => '1日空いたため、タマゴのカウントは最初からやり直しです。';

  @override
  String speciesUnlockHint(int level) {
    return '相棒がレベル$levelになると、タマゴが見つかります。タマゴからは新しい相棒が孵化します。';
  }

  @override
  String get eggDiscoveryDismiss => '楽しみ！';

  @override
  String get eggHatchingTitle => '孵化中！';

  @override
  String get eggHatchingNamePrompt => '新しい相棒に名前をつけよう';

  @override
  String get eggHatchingConfirm => 'ようこそ！';

  @override
  String eggProgressLabel(int current, int total) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$currentString日目/$totalString日';
  }

  @override
  String get mascotCollectionTitle => 'マイマスコット';

  @override
  String get mascotSwitchConfirm => 'マスコットを切り替えますか？';

  @override
  String mascotSwitchConfirmBody(String name) {
    return '$nameに切り替えますか？';
  }

  @override
  String get switchMascotButton => '切り替え';

  @override
  String get actionScienceTooltip => 'このアクションについて';

  @override
  String get maxEvolutionTitle => '最大進化！';

  @override
  String get maxEvolutionSubtitle => '相棒が最終形態になりました！';

  @override
  String get maxEvolutionEggHint => 'タマゴを育てて新しい相棒を見つけよう！';

  @override
  String get maxEvolutionSwitchHint => '相棒は最終形態です。「マイマスコット」から別の相棒を選んで育てよう！';

  @override
  String get sdgAboutGoal => 'この目標について';

  @override
  String get sdgViewTargets => 'ターゲットを見る';

  @override
  String get sdgTargetsTitle => '国連ターゲット';

  @override
  String get notifDailyReminder => 'アクションチャレンジのリマインダー';

  @override
  String get notifDailyReminderSubtitle => '今日のエコファクトがまだロック中ならお知らせします';

  @override
  String get notifReminderTime => 'リマインダーの時刻';

  @override
  String get notifReminderTitle => '今日のエコファクトが待っています';

  @override
  String get notifReminderBody => '今日のチャレンジを完了して解除しよう！';

  @override
  String get notifActionReminders => 'アクションのリマインダー';

  @override
  String get notifActionRemindersSubtitle => 'アクションごとに設定したリマインダー';

  @override
  String get notifActionReminderBody => '今日のリマインダーです。できたらタップして記録しよう！';

  @override
  String get notifStyle => '通知のスタイル';

  @override
  String get notifStyleSubtitle => 'サウンド、バイブ、バナーは端末の設定で変更できます';

  @override
  String get notifBlocked => 'Seedの通知がオフになっています。端末の設定でオンにしてください。';

  @override
  String get notifBlockedTitle => '通知がブロックされています';

  @override
  String get notifBlockedSubtitle => 'タップして端末の設定で許可してください';

  @override
  String get notifOpenSettings => '設定を開く';

  @override
  String get reminderSheetTitle => 'リマインド';

  @override
  String get reminderSetTooltip => 'リマインダーを設定';

  @override
  String get reminderEditTooltip => 'リマインダーを編集';

  @override
  String get reminderPausedTooltip => 'リマインダーを編集（アクションのリマインダーはオフ）';

  @override
  String get reminderDays => '曜日';

  @override
  String get reminderForever => 'ずっと';

  @override
  String get reminderRepeat => '回数を指定';

  @override
  String reminderRepeatCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString回',
    );
    return '$_temp0';
  }

  @override
  String get reminderFewer => '回数を減らす';

  @override
  String get reminderMore => '回数を増やす';

  @override
  String reminderLastDay(String date) {
    return '最後のリマインダー：$date';
  }

  @override
  String get reminderSaved => 'リマインダーを保存しました';

  @override
  String reminderLimit(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'アクションのリマインダーは$maxString件までです。';
  }

  @override
  String reminderSummary(String days, String time, int hour) {
    final intl.NumberFormat hourNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String hourString = hourNumberFormat.format(hour);

    return '$days $time';
  }

  @override
  String reminderSummaryUntil(String days, String time, int hour, String date) {
    final intl.NumberFormat hourNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String hourString = hourNumberFormat.format(hour);

    return '$days $time（$dateまで）';
  }

  @override
  String get reminderDaySeparator => '、';

  @override
  String get reminderManage => '管理';

  @override
  String get remindersTitle => 'リマインダー';

  @override
  String get reminderManageTitle => 'リマインダーを管理';

  @override
  String get reminderManageSubtitle => 'アクションチャレンジと各アクションのリマインダー';

  @override
  String reminderListIntro(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return '各アクションのベルからリマインダーを設定できます（最大$maxString件）。タップすると変更・削除できます。';
  }

  @override
  String get reminderListEmpty => 'アクションのリマインダーはまだありません。';

  @override
  String get reminderEveryDay => '毎日';

  @override
  String get settingsPreferences => '環境設定';

  @override
  String settingsVersionFormat(String version) {
    return 'バージョン $version';
  }

  @override
  String get settingsErrorLoading => '設定の読み込みエラー';

  @override
  String get settingsSupport => 'サポート';

  @override
  String get settingsFeedback => 'フィードバックを送る';

  @override
  String get settingsFeedbackSubtitle => 'バグ報告や感想をお寄せください';

  @override
  String get aboutLegal => '法的情報';

  @override
  String get aboutFooterSdg => 'Seedは国連の持続可能な開発目標に沿ったサステナブルなアクションを記録するアプリです。';

  @override
  String get aboutFooterMade => '地球への思いを込めて。';

  @override
  String get aboutSdgIconsCredit => 'SDGアイコンは国際連合と国連広報センターの提供です';

  @override
  String get aboutFactSources => '出典';

  @override
  String get aboutSubtitleTracker => 'Seed - サステナビリティ習慣トラッカー';

  @override
  String get feedbackTitle => 'フィードバックを送る';

  @override
  String get feedbackCategoryLabel => 'カテゴリ';

  @override
  String get feedbackCategoryBug => 'バグ報告';

  @override
  String get feedbackCategoryFeature => '機能の要望';

  @override
  String get feedbackCategoryGeneral => 'その他のご意見';

  @override
  String get feedbackDescriptionLabel => 'フィードバックの内容';

  @override
  String get feedbackDescriptionHint => 'ご意見をお聞かせください…';

  @override
  String get feedbackMetadataNote =>
      '調査のため、以下の情報を一緒に送信します：アプリのバージョン、端末とOS、言語、アカウントID。';

  @override
  String feedbackMetaAppVersion(String version) {
    return 'アプリ v$version';
  }

  @override
  String get feedbackSubmit => '送信する';

  @override
  String get feedbackThanks => 'フィードバックありがとうございます！';

  @override
  String get feedbackMailFailed => 'メールアプリを開けませんでした。もう一度お試しください。';

  @override
  String get mascotEvolutionTimeline => '進化タイムライン';

  @override
  String get mascotNextEvolution => '次の進化';

  @override
  String get mascotStatsTitle => 'ふたりの歩み';

  @override
  String get mascotStatBirthday => '誕生日';

  @override
  String get mascotStatDaysTogether => '一緒に過ごした日数';

  @override
  String get mascotStatCo2Together => '一緒に削減したCO2e';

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
      other: 'あと$countStringレベル',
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

    return 'レベル $currentString / $maxString';
  }

  @override
  String get homeExploreGoals => 'SDGsを知る';

  @override
  String get homeExploreGoalsSubtitle => '国連の持続可能な開発目標について学ぶ';

  @override
  String get homeLearnMore => 'UN.orgで詳しく見る';

  @override
  String get homePoints => 'ポイント';

  @override
  String get myGoalTitle => 'わたしの目標';

  @override
  String get myGoalEmptyPrompt => 'タップしてあなたの目標を設定しましょう';

  @override
  String get myGoalUpdated => '目標が更新されました';

  @override
  String get goalPickerTitle => '目標を選びましょう';

  @override
  String get goalPickerCustomOption => '自分で書く';

  @override
  String get goalPickerCustomHint => 'わたしの目標は…';

  @override
  String get personalGoalReduceFlights => '長距離フライトを減らす';

  @override
  String get personalGoalPlantBased => '植物性の食事を増やす';

  @override
  String get personalGoalLessPlastic => '使い捨てプラスチックをやめる';

  @override
  String get personalGoalWalkBike => '車の代わりに徒歩や自転車で移動する';

  @override
  String get personalGoalLessFoodWaste => '食品ロスを減らす';

  @override
  String get personalGoalBuyLess => '買う量を減らして再利用する';

  @override
  String get personalGoalInspireOthers => '友人や家族に行動を促す';

  @override
  String get personalGoalSaveWorld => '世界を救う';

  @override
  String sdgGoalNumber(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return '目標 $numberString';
  }

  @override
  String sdgGoalNumberTitle(int number, String title) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return '目標 $numberString：$title';
  }

  @override
  String get sdgProgressChart => '世界の進捗';

  @override
  String get sdgProgressChartHint => 'タップで拡大';

  @override
  String get sdgBadge => '国連SDGs';

  @override
  String get buttonDelete => '削除';

  @override
  String get buttonSkip => 'スキップ';

  @override
  String get authWelcomeBack => 'おかえりなさい';

  @override
  String get authWelcomeNew => 'Seedへようこそ';

  @override
  String get authSignInSubtitle => 'サステナビリティの旅を続けましょう';

  @override
  String get authSignIn => 'サインイン';

  @override
  String get authOrContinueWith => 'または次の方法で続ける';

  @override
  String get authNoAccount => '初めての方は';

  @override
  String get authCreateAccount => 'アカウント作成';

  @override
  String get authCreateAccountSubtitle => '今日からサステナビリティの旅を始めましょう';

  @override
  String get authOrSignUpWith => 'または次の方法で登録';

  @override
  String get authHaveAccount => 'アカウントをお持ちの方';

  @override
  String get authAgreePrefix => '以下に同意します：';

  @override
  String get authAgreeAnd => 'および';

  @override
  String get authAcceptTermsError => '利用規約とプライバシーポリシーに同意してください';

  @override
  String get authForgotPasswordTitle => 'パスワードの再設定';

  @override
  String get authForgotPasswordHint => 'メールアドレスを入力してください';

  @override
  String get authForgotPasswordSend => '送信';

  @override
  String get authForgotPasswordSent =>
      'このメールアドレスのアカウントが存在する場合、パスワード再設定用のリンクをお送りしました。';

  @override
  String get authVerifyEmailTitle => 'メール認証';

  @override
  String get authCheckEmail => 'メールを確認してください';

  @override
  String get authVerificationSentTo => '認証リンクを送信しました：';

  @override
  String get authVerifyInstructions =>
      'メール内のリンクを開いてアカウントを認証したら、ここに戻って下のボタンをタップしてください。メールが届かない場合は、迷惑メールフォルダを確認してください。';

  @override
  String get authChecking => '確認中…';

  @override
  String get authVerifiedButton => 'メールを認証しました';

  @override
  String get authVerificationSent => '認証メールを送信しました！';

  @override
  String get authResendEmail => 'メールを再送信';

  @override
  String get authDifferentEmail => '別のメールアドレスを使用';

  @override
  String get authEmailVerified => 'メール認証完了！Seedへようこそ！';

  @override
  String get authEmailNotVerified =>
      'メールがまだ認証されていません。受信トレイを確認して、認証リンクを開いてください。';

  @override
  String get authValidationEmailRequired => 'メールアドレスを入力してください';

  @override
  String get authValidationEmailInvalid => '有効なメールアドレスを入力してください';

  @override
  String get authValidationPasswordRequired => 'パスワードを入力してください';

  @override
  String get authValidationPasswordShort => 'パスワードは6文字以上にしてください';

  @override
  String get authValidationConfirmRequired => 'パスワードを確認してください';

  @override
  String pointsAbbreviated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${countString}pt',
    );
    return '$_temp0';
  }

  @override
  String stageFallback(int stage) {
    final intl.NumberFormat stageNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String stageString = stageNumberFormat.format(stage);

    return 'ステージ $stageString';
  }

  @override
  String get dayDetailActions => 'アクション';

  @override
  String get dayDetailNoActions => 'この日のアクション記録はありません';

  @override
  String get dayDetailFactLocked => 'この日のエコファクトは解除されていません';

  @override
  String get ecoFactTitle => '今日のエコファクト';

  @override
  String get ecoFactDidYouKnow => '知っていましたか？';

  @override
  String get ecoFactSource => '出典';

  @override
  String get sourcesPageLink => '引用と出典を当サイトで見る';

  @override
  String get sourceNotesPageLink => '出典についての説明を当サイトで見る';

  @override
  String get ecoFactSourceSays => '出典の記述';

  @override
  String quoted(String text) {
    return '「$text」';
  }

  @override
  String labelPrefix(String label) {
    return '$label：';
  }

  @override
  String sentencePair(String first, String second) {
    return '$first$second';
  }

  @override
  String get ecoFactLocked => '今日のチャレンジを完了してファクトを解除しよう！';

  @override
  String get ecoFactLockedAction => '今日のチャレンジへ';

  @override
  String get ecoFactInboxTitle => '受信トレイ';

  @override
  String get ecoFactInboxEmpty => 'まだメールはありません。今日のチャレンジを完了して最初のエコファクトを受け取ろう。';

  @override
  String get ecoFactInboxLockedSubject => 'ロック中のエコファクト';

  @override
  String get ecoFactCategoryComparison => '比較';

  @override
  String get ecoFactCategoryIndividual => '一人の力';

  @override
  String get ecoFactCategoryMythBuster => 'よくある誤解';

  @override
  String get ecoFactCategoryNatureWonder => '自然の驚異';

  @override
  String get ecoFactCategoryPositiveNews => 'ポジティブニュース';

  @override
  String get challengeDialogTitle => '今日のチャレンジ';

  @override
  String get challengeDialogLater => 'あとで';

  @override
  String get challengeDialogLogAction => 'アクションを記録';

  @override
  String get challengeTabLabel => 'チャレンジ';

  @override
  String get challengeCompleted => '完了！';

  @override
  String get challengeNotCompleted => '未完了';

  @override
  String get challengeSeeFact => '今日のエコファクトを見る';

  @override
  String get challengeOverline => 'アクションチャレンジ';

  @override
  String challengeLogAction(String action) {
    return '「$action」を記録して、今日のエコファクトを解除しよう';
  }

  @override
  String challengeAnyActionCounts(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'recycling': 'リサイクルのアクションならどれでもOK',
      'transport': '移動のアクションならどれでもOK',
      'food': '食事のアクションならどれでもOK',
      'energy': 'エネルギーのアクションならどれでもOK',
      'consumption': '消費のアクションならどれでもOK',
      'water': '水のアクションならどれでもOK',
      'community': 'コミュニティのアクションならどれでもOK',
      'advocacy': '働きかけのアクションならどれでもOK',
      'other': 'このカテゴリのアクションならどれでもOK',
    });
    return '$_temp0';
  }

  @override
  String challengeLogAnyAction(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'recycling': 'リサイクルのアクションを記録して、今日のエコファクトを解除しよう',
      'transport': '移動のアクションを記録して、今日のエコファクトを解除しよう',
      'food': '食事のアクションを記録して、今日のエコファクトを解除しよう',
      'energy': 'エネルギーのアクションを記録して、今日のエコファクトを解除しよう',
      'consumption': '消費のアクションを記録して、今日のエコファクトを解除しよう',
      'water': '水のアクションを記録して、今日のエコファクトを解除しよう',
      'community': 'コミュニティのアクションを記録して、今日のエコファクトを解除しよう',
      'advocacy': '働きかけのアクションを記録して、今日のエコファクトを解除しよう',
      'other': 'アクションを記録して、今日のエコファクトを解除しよう',
    });
    return '$_temp0';
  }

  @override
  String challengeStreakDays(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    return 'チャレンジ$daysString日連続';
  }

  @override
  String challengeMultiDayProgress(int current, int target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$targetString日中$currentString日目';
  }

  @override
  String get challengeCompletedSnackbar => 'チャレンジ完了！エコファクトが解除されました！';

  @override
  String get challengesScreenTitle => '複数日チャレンジ';

  @override
  String get challengeStart => 'チャレンジ開始';

  @override
  String get challengeStartConfirm => 'このチャレンジを開始しますか？';

  @override
  String get challengeActive => '進行中';

  @override
  String get challengeCompletedBadge => '完了';

  @override
  String get challengeAvailable => '挑戦可能';

  @override
  String get challengeAbandon => '中断';

  @override
  String get challengeAbandonConfirm => 'このチャレンジを中断しますか？進捗は失われます。';

  @override
  String challengeDays(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$daysString日間',
    );
    return '$_temp0';
  }

  @override
  String get challengeAnyCategory => '全カテゴリ';

  @override
  String get challengeLocked => 'ロック中';

  @override
  String get progressCalendarTab => 'カレンダー';

  @override
  String calendarDayLabel(String date, int count, int target) {
    return '$date。アクション$count件を記録。1日の目標は$target件。';
  }

  @override
  String get ecoDexTab => 'エコ図鑑';

  @override
  String get impactTab => 'インパクト';

  @override
  String get periodToday => '今日';

  @override
  String get periodThisWeek => '今週';

  @override
  String get periodThisMonth => '今月';

  @override
  String get periodAllTime => '累計';

  @override
  String get co2SavedToday => '今日のCO2e削減量';

  @override
  String get co2SavedThisWeek => '今週のCO2e削減量';

  @override
  String get co2SavedThisMonth => '今月のCO2e削減量';

  @override
  String get co2SavedAllTime => '累計のCO2e削減量';

  @override
  String comparisonVsYesterday(String percent) {
    return '昨日比 $percent%';
  }

  @override
  String comparisonVsLastWeek(String percent) {
    return '先週比 $percent%';
  }

  @override
  String comparisonVsLastMonth(String percent) {
    return '先月比 $percent%';
  }

  @override
  String trendChartTitle(int days) {
    return '日ごとの推移（直近$days日間）';
  }

  @override
  String get trendChartAverageLabel => '平均';

  @override
  String get trendChartTrendLabel => '傾向';

  @override
  String get trendChartAxisNote =>
      '1日あたりのkg CO2e。目盛りは10倍ごとに上がり、10 g未満の日は一番下に表示します。';

  @override
  String trendChartSemantics(int days, String average, String peak) {
    return '$days日間の1日ごとのCO2e削減量。1日平均$average、最大$peak。';
  }

  @override
  String categoryChartTitle(int days) {
    return 'カテゴリ別（直近$days日間）';
  }

  @override
  String get categoryOther => 'その他';

  @override
  String get equivalentToHeader => 'つまり';

  @override
  String get equivTreesLabel => '本の木（10年分）';

  @override
  String get equivCarKmLabel => 'km の運転回避';

  @override
  String get equivPhoneChargesLabel => '回のスマホ充電';

  @override
  String get equivBurgersLabel => '個の牛肉バーガー';

  @override
  String get impactInfoTooltip => '計算方法について';

  @override
  String get impactInfoTitle => '計算方法について';

  @override
  String get impactInfoIntro =>
      '削減した CO2e を身近な例に換算しています。世界・英国・米国の平均値を使い、CO2 と CO2 換算（メタン、電力、食料ライフサイクル）を併用しているため、あくまで目安です。実際の効果は地域の電源構成や供給網によって変わります。一部のアクションは重なります。たとえば、同じ日に「1日ヴィーガンで過ごす」と「牛肉料理をスキップ」を記録すると、同じ削減を2回数えることがあります。記録を簡単にするためにこれを受け入れているので、合計は実際の削減より大きくなることがあります。';

  @override
  String get impactInfoFormulaLabel => '計算式';

  @override
  String get impactInfoSourceLabel => '出典';

  @override
  String get equivTreesExplainer =>
      '都市に植えた苗木一本が、植えてから最初の10年間に吸収する CO2 量です。成長速度が中程度の木について、枯れる苗木も見込んだ米国の平均値です（US EPA に基づく）。';

  @override
  String get equivCarKmExplainer =>
      '英国の平均的なガソリン車が 1 km 走行するときの排出量で、燃料の生産と輸送による排出も含みます（DESNZ 2026）。';

  @override
  String get equivPhoneChargesExplainer =>
      '一般的なスマートフォンを一度満充電するのに必要な電力（0.019 kWh、US EPA）を、世界平均の電源構成（458 g CO2e/kWh、Ember、2025年）で CO2e 排出量に換算した値です。同じ充電でも、よりクリーンな電力網では排出量が少なく、石炭依存の高い電力網では多くなります。';

  @override
  String get equivBurgersExplainer =>
      'バーガー1個分の牛肉パティ（113g）の、牛の飼育から小売までの排出量です。同じ重さの鶏肉は約7分の1です。同じ重さの乾燥豆や乾燥レンズ豆は約40分の1です。';

  @override
  String equivFormulaTemplate(String factor) {
    return '削減量（g）÷ $factor';
  }

  @override
  String get ecoDexTitle => 'エコ図鑑';

  @override
  String ecoDexProgress(int discovered, int total) {
    final intl.NumberFormat discoveredNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String discoveredString = discoveredNumberFormat.format(discovered);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$discoveredString / $totalString 発見済み';
  }

  @override
  String get ecoDexLocked => '未発見';

  @override
  String get ecoDexViewSource => '出典を見る';

  @override
  String ecoDexAchievement(String hint) {
    return '実績：$hint';
  }

  @override
  String get ecoDexNewDiscovery => 'エコ図鑑に新しい発見！';

  @override
  String get ecoDexNextUp => 'もうすぐ発見';

  @override
  String get ecoDexDiscoveryTitle => '実績を達成しました！';

  @override
  String ecoDexEntryTitle(String name) {
    return 'エコ図鑑：$name';
  }

  @override
  String get ecoDexDiscoveryAcknowledge => 'やったね！';

  @override
  String ecoDexDiscoveryMoreQueued(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '他に$countString件';
  }

  @override
  String get ecoDexEmptyHint => '最初のアクションを記録して、初めての発見をしましょう。';

  @override
  String get ecoDexInfoTooltip => 'エコ図鑑について';

  @override
  String get ecoDexInfoTitle => 'エコ図鑑について';

  @override
  String get ecoDexInfoBody =>
      'エコ図鑑は地球に関する事実を集めた百科事典です。アクションの記録、CO2eの削減、連続記録の継続、チャレンジの達成、エコファクトを読むことなど、Seedを使ううちに自動で解放されます。ロック中のカードをタップすると発見のヒントが、発見済みのエントリーをタップすると詳しい事実が見られます。発見でポイントは増えません。発見した知識そのものがごほうびです。';

  @override
  String get transportCalculatorTitle => '移動のCO2計算';

  @override
  String get calculatorsSheetTitle => '計算ツール';

  @override
  String get calculatorHomeEnergy => '家庭のエネルギー';

  @override
  String get exploreTitle => '探索';

  @override
  String get explorePlayHeader => '学んで遊ぶ';

  @override
  String get exploreTransportSubtitle => '好きな手段を組み合わせた2つのルート';

  @override
  String get exploreFoodSubtitle => '2つの献立を材料ごとに比較';

  @override
  String get exploreEnergySubtitle => 'シャワーから乾燥機まで、2つの習慣を比較';

  @override
  String get exploreEnergyRankedSubtitle => '日々の習慣をエネルギーでランキング';

  @override
  String get exploreQuizSubtitle => 'どちらがCO2eを多く出す？';

  @override
  String get mascotLinkTitle => 'あなたのマスコット';

  @override
  String get transportJourneyEmpty => '区間を追加して行程を作ると、CO2e排出量が表示されます。';

  @override
  String get transportAddLeg => '区間を追加';

  @override
  String get transportEditLeg => '区間を編集';

  @override
  String get transportSelectMode => '移動手段を選ぶ';

  @override
  String get transportChangeMode => '変更';

  @override
  String get transportDistanceLabel => '距離（km）';

  @override
  String get transportDistanceInvalid => '0kmより大きい距離を入力してください';

  @override
  String get transportDistanceEstimateNote =>
      '都市の位置からの概算です。実際の経路に合わせて編集してください。';

  @override
  String get transportDistanceUnknown => '不明';

  @override
  String transportFlightBandNote(String band) {
    return 'この路線は「$band」として扱います。短距離を長距離便の係数で計算することはありません。';
  }

  @override
  String get transportOccupantsLabel => '乗車人数';

  @override
  String get transportOccupantsAdd => '1人増やす';

  @override
  String get transportOccupantsRemove => '1人減らす';

  @override
  String transportOccupantsSemantic(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '乗車人数：$countString人';
  }

  @override
  String get transportTotalLabel => '合計';

  @override
  String get transportRemoveLeg => '区間を削除';

  @override
  String get transportFromCity => '出発都市';

  @override
  String get transportToCity => '到着都市';

  @override
  String get transportCityPrefillHint => '都市を2つ選ぶと区間の距離を概算します。';

  @override
  String transportEstimatedKm(String km) {
    return '約$km km';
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
      other: '$countString人',
    );
    return '$_temp0';
  }

  @override
  String transportModeFactorPerPassenger(int grams) {
    final intl.NumberFormat gramsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String gramsString = gramsNumberFormat.format(grams);

    return '1kmあたり$gramsString g CO2e';
  }

  @override
  String transportModeFactorPerVehicle(int grams) {
    final intl.NumberFormat gramsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String gramsString = gramsNumberFormat.format(grams);

    return '車両1kmあたり$gramsString g CO2e';
  }

  @override
  String get transportGroupActive => '徒歩・自転車';

  @override
  String get transportGroupMicro => 'マイクロモビリティ';

  @override
  String get transportGroupCar => '車・バイク';

  @override
  String get transportGroupBus => 'バス・長距離バス';

  @override
  String get transportGroupTaxi => 'タクシー';

  @override
  String get transportGroupRail => '鉄道';

  @override
  String get transportGroupWater => '船';

  @override
  String get transportGroupAir => '飛行機';

  @override
  String get transportGroupHighImpact => '高排出';

  @override
  String get transportModeScienceTooltip => 'この係数について';

  @override
  String get transportBasisEvGrid => '世界平均の電源構成。電力事情により変動します';

  @override
  String get transportBasisJetRf => '飛行機と同じCO2以外の影響（放射強制力）の上乗せを含みます';

  @override
  String get transportBasisHelicopter =>
      '飛行機と同じCO2以外の影響（放射強制力）の上乗せを含みますが、燃料供給の排出は含みません';

  @override
  String get transportBasisShinkansen => '新幹線：運行会社の公表値。CO2のみで、燃料供給の排出は含みません';

  @override
  String get transportBasisZeroDirect => '直接排出ゼロ';

  @override
  String get transportBasisElectricityOnly => '電力のみ';

  @override
  String get transportComparisonTitle => '移動手段を比較';

  @override
  String get transportAddToComparison => '選択肢として追加';

  @override
  String get calculatorStagedOptions => '比較する選択肢';

  @override
  String get calculatorRemoveOption => 'この選択肢を削除';

  @override
  String calculatorEntryPreview(String amount) {
    return 'これで $amount CO2e 追加';
  }

  @override
  String get co2eDefinitionTitle => 'CO2e とは';

  @override
  String get co2eDefinitionBody =>
      'CO2e は、メタンなど他の温室効果ガスを CO2 に換算して合計した値です。ハンバーガーと飛行機を同じ基準で比較できます。';

  @override
  String get calculatorOptionA => '選択肢 A';

  @override
  String get calculatorOptionB => '選択肢 B';

  @override
  String calculatorOptionNamed(String option, String item) {
    return '$option（$item）';
  }

  @override
  String get calculatorDropHint => '下の項目をドラッグまたはタップして追加';

  @override
  String get calculatorAddToA => 'A に追加';

  @override
  String get calculatorAddToB => 'B に追加';

  @override
  String get calculatorBrowseAll => 'すべて見る';

  @override
  String get transportColumnEmptyHint => '「区間を追加」をタップして経路を作りましょう';

  @override
  String get calculatorNeedBothOptions => '比較するには両方の選択肢を作成してください';

  @override
  String get calculatorSameEmissions => 'どちらの選択肢も排出量が同じため、記録できる削減量はありません';

  @override
  String get calculatorNoVerdict => '優劣はつけられません';

  @override
  String get calculatorRemoveEntry => '削除';

  @override
  String get scienceNotesHeading => '計算方法';

  @override
  String get scienceSourcesHeading => '出典';

  @override
  String scienceAccessed(String date) {
    return '$dateに取得';
  }

  @override
  String transportComparisonFull(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return '比較枠がいっぱいです（最大$maxString件）';
  }

  @override
  String transportOptionStaged(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '選択肢$countStringを追加しました';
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

    return '$labelは$worseよりCO2eが$amount少なくなります（$percentString%減）';
  }

  @override
  String transportVerdictTooClose(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'この2つの移動の差は$percentString%未満です。係数は移動手段ごとの平均値なので、これほど小さな差は実際の移動では消えることがあります。合計値は上に表示していますが、優劣は判定しません。';
  }

  @override
  String get transportDifferentLengthsNote =>
      '片方の移動距離は、もう片方の2倍を超えています。両方の行き先が同じ場合にだけ、この結果は参考になります。';

  @override
  String transportComparisonTreesEquiv(String count) {
    return 'これは都市に植えた苗木約$count本が最初の10年間に吸収するCO2の量に相当します';
  }

  @override
  String get transportMethodologyTitle => '算定方法と出典';

  @override
  String transportMethodologyBody(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'このツールの数値はすべて学習用の推定値であり、下記の出典にたどれます。\n\n### 対象となる排出\n燃料とエネルギーをライフサイクルで対象とします。エンジンが燃やす燃料に、その燃料の生産と輸送による排出（Well-to-Tank）を加えます。電気自動車・電動自転車・電動キックボード・地下鉄・路面電車・国際鉄道は、使う電力を本ツールのライフサイクルの電力係数で計算します。在来線・国内鉄道も電車の分は同じ係数で計算し、ディーゼル車両の分はWell-to-Tank分も含めて計算します。ヘリコプターと新幹線は、基にした数値に燃料供給分が含まれないため、直接排出のみです。車両の製造やインフラ建設は除外します。徒歩と自転車は慣例上ゼロとします（消費カロリーは通常の食事に上乗せされない可能性があるため除外）。\n\n### 乗車人数\n自動車とタクシーは車両単位で測定し、乗車人数で割ります。バス・鉄道・飛行機は既に一般的な乗車率での旅客単位です。\n\n### 飛行機と放射強制力\n航空機は飛行機雲や高高度の影響により、CO2以外でも気候を温暖化させます。DESNZ 2026に従い、飛行機、プライベートジェット、ヘリコプターの係数には、燃料の燃焼によるCO2へ1.7倍（中央値）の上乗せを含みます。燃料供給分には上乗せしません。プライベートジェットとヘリコプターも同じ上乗せを含みます。ヘリコプターの係数には燃料供給分がないため、プライベートジェットと比べると低めです。\n\n### 電動モードと電源構成\n電気自動車・電動自転車・電動キックボード・電車は走行時の排気ガスはゼロで、排出は発電に由来します。本ツールは世界平均の電源構成として1kWhあたり${gridString}g CO2eを用います。これは国や時間帯で大きく変動するため、実際の値はこれより高くも低くもなります。\n\n### 平均値であり、あなたの旅程そのものではありません\n係数はカテゴリの平均であり、あなたの具体的な車両・経路・運転の仕方ではありません。選択肢の比較には使えますが、厳密な炭素計算には向きません。\n\n### 僅差の場合\n在来線・国内鉄道と地下鉄のように、差が2グラムもない非常に近い手段もあり、その順位は年ごとの係数改定で入れ替わることがあります。異なる移動手段どうしの差が20%未満のとき、本ツールは優劣を判定しません。\n\n### どの飛行機の係数を使うか\nDESNZは飛行機の係数を英国の地理で定義しています。本ツールは、どの国でも距離によって係数を選びます。飛行機は、434kmまでは国内線の数値、1,484kmからは短距離国際線の数値を使います。これらはDESNZによる国内線と短距離国際線の平均飛行距離です。その間は、距離に応じて2つの数値の間を直線的に変えます。3,700kmを超える便は長距離国際線の数値を使います。';
  }

  @override
  String get transportLogChoiceTitle => '環境に優しい方を選びますか？';

  @override
  String transportLogChoiceBody(String amount) {
    return 'これを移動のアクションとして記録し、低炭素な選択で避けられた$amountのCO2eを貯めましょう。';
  }

  @override
  String transportLogChoiceCta(String label) {
    return '$labelを今日の選択として記録';
  }

  @override
  String transportChoiceLoggedMessage(String amount, int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return '記録しました。$amountのCO2eを貯めて、$pointsStringポイント獲得しました。';
  }

  @override
  String transportCustomActionName(String greener, String worse) {
    return '$worseではなく$greenerを選択';
  }

  @override
  String get transportChoseLabel => '選んだ手段';

  @override
  String get transportInsteadOfLabel => '避けた手段';

  @override
  String get transportChoiceDistinctHint => '記録するには異なる2つの選択肢を選んでください。';

  @override
  String get transportActionsEntryTitle => 'カスタム移動アクションを記録';

  @override
  String get customActionBadge => 'カスタム';

  @override
  String get actionReproduce => 'もう一度記録';

  @override
  String get actionReproducedMessage => '再度記録しました';

  @override
  String get foodCalculatorTitle => '食事のCO2計算';

  @override
  String get foodMethodologyTitle => '計算方法と出典';

  @override
  String get foodTotalLabel => '合計';

  @override
  String get foodMealEmpty => '食材を追加して食事を組み立て、CO2e排出量を確認しましょう。';

  @override
  String get foodAddIngredient => '食材を追加';

  @override
  String get foodEditIngredient => '食材を編集';

  @override
  String get foodSelectItem => '食材を選ぶ';

  @override
  String get foodChangeItem => '変更';

  @override
  String get foodQuantityLabel => '分量（g）';

  @override
  String get foodQuantityInvalid => '0 g以上の分量を入力してください';

  @override
  String get quantityTooLarge => '数値が大きすぎます';

  @override
  String get quantityAmbiguousSeparator =>
      '千の位は区切らずに入力してください（例：1500）。小数は「1.5」「1,5」のどちらでも入力できます。';

  @override
  String foodGramsValue(String grams) {
    return '$grams g';
  }

  @override
  String get foodRemoveIngredient => '食材を削除';

  @override
  String get foodItemScienceTooltip => 'この係数について';

  @override
  String get foodColumnEmptyHint => '「食材を追加」をタップして献立を作りましょう';

  @override
  String get foodSearchHint => '食材を検索…';

  @override
  String get foodSearchNoResults => '一致する食材がありません。';

  @override
  String foodItemFactorWithServing(
    String perKg,
    String perServing,
    String serving,
  ) {
    return '$perKg kg CO2e／kg  ·  $servingで$perServing';
  }

  @override
  String foodItemFactorPerKg(String value) {
    return '1kgあたり$value kg CO2e';
  }

  @override
  String get foodGroupMeat => '肉';

  @override
  String get foodGroupSeafood => '魚介類';

  @override
  String get foodGroupDairyEggs => '乳製品・卵';

  @override
  String get foodGroupPlantProtein => '植物性たんぱく質';

  @override
  String get foodGroupStaples => '主食';

  @override
  String get foodGroupVegetables => '野菜';

  @override
  String get foodGroupFruit => '果物';

  @override
  String get foodGroupDrinks => '飲み物';

  @override
  String get foodGroupTreats => '嗜好品';

  @override
  String get foodGroupOils => '油';

  @override
  String get foodAddToComparison => '選択肢として追加';

  @override
  String foodComparisonFull(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return '比較枠がいっぱいです（最大$maxString件）';
  }

  @override
  String foodOptionStaged(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '選択肢$countStringを追加しました';
  }

  @override
  String get foodComparisonTitle => '食事を比較';

  @override
  String get foodGroupNutsSeeds => 'ナッツ・種実';

  @override
  String get foodGroupCondiments => '調味料';

  @override
  String get foodGroupPrepared => '調理済み食品';

  @override
  String get foodBasisDry => '乾燥重量：調理・浸水する前の重さで入力してください。';

  @override
  String get foodBasisDrained => '固形量：缶の汁を切った後の重さで入力してください。';

  @override
  String get foodBasisEdible => '食べられる部分の重さ：から・骨・皮を取ったあとの重さで入力してください。';

  @override
  String get foodBasisConcentrate => 'うすめる前の重さ：こいままの重さで入力してください。';

  @override
  String get foodBoundaryNarrower =>
      '他の多くの食品とは異なる基準で算出されているため、同じ条件での比較にはなりません。';

  @override
  String get foodPickerRecents => '最近使った食品';

  @override
  String get foodVerdictWhyCta => '結果が出ないのはなぜ？';

  @override
  String get foodVerdictBlockedTitle => '記録するには差が小さすぎます';

  @override
  String foodVerdictTooClose(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'この2つの食事の差は$percentString%以内です。ここに掲載する食品の多くはカテゴリ全体の平均値を共有しており、統計的に同等の値も少なくありません。これほど小さな差は、元になる研究で確実に区別できる精度を下回ります。合計値は上に表示していますが、どちらが優れているかの判定は行いません。';
  }

  @override
  String foodVerdictCrossSource(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'この2つの食事は異なる基準により測定されています。両者の差の一部は実際の差ではなく、その基準の違いによる可能性があります。そのため、片方が他方の半分未満（約$percentString%減）にならない限り、どちらが良いかは判定しません。';
  }

  @override
  String foodVerdictTiedBasis(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'この差は、元をたどると同じ研究値を共有する食材によって生じています。そうした食材どうしの数値の違いは、農場で測定された差ではなく、元の研究における会計上の選択によるものです。その影響を取り除くと、2つの食事の差は$percentString%以内に収まります。そのため、どちらが優れているかの判定は行いません。合計値は上に表示しています。';
  }

  @override
  String get foodVerdictTiedBasisFlips =>
      'ここでどちらの食事が優れているかは、食材そのものではなく、元の研究における会計上の選択によって決まっています。両方の食事に含まれる一部の食材は、元をたどると同じ研究値を共有しており、その値を1つにそろえると結果が逆転します。このように入れ替わる勝敗は研究の都合を映したものなので、判定は行いません。合計値は上に表示しています。';

  @override
  String get foodVerdictChocolatePair =>
      '片方の食事にはミルクチョコレート、もう片方にはダークチョコレートが入っています。ミルクチョコレートはカカオが少ないので、1 kgあたりではダークより低くなります。でも、2つの値は、カカオそのものについて2〜3倍も食いちがう出典にもとづいています。そのため、量にかかわらず、この2つのチョコレートの間では判定を行いません。合計値は上に表示しています。';

  @override
  String get foodVerdictChocolatePairTitle => 'この2つのチョコレートの間では判定を行いません';

  @override
  String foodVerdictMidpointBelowZero(String item) {
    return '原因はあなたの食事ではなく「$item」です。この食品は元の研究の中で数値が大きく割れています。平均はゼロより上ですが、中央値はゼロより下です。中央値で見ると、平均で排出が多いほうの食事が、より多く排出するわけではありません。そのため、どちらが少ないかは表示しません。通常のアクションとして食事を記録することは可能です。';
  }

  @override
  String foodVerdictUncertainItem(String item, String ratio, int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '原因はあなたの食事ではなく「$item」です。この食品は元の研究の中で数値が大きく割れています。排出量が大きい少数の生産者が平均を押し上げ、平均は中央値の$ratio倍になっています。つまり、どの農場を数えるかで結果が変わります。約$percentString%の差があればこの不確かさを上回りますが、今回は届いていません。通常のアクションとして食事を記録することは可能です。';
  }

  @override
  String get foodComparisonTooClose =>
      'この2つは差が小さすぎて判定できません。その差は元になる研究で確実に区別できる精度を下回るため、どちらが良いかは示さず、両方の合計のみを表示します。';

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

    return '$labelは$worseよりCO2eが$amount少なくなります（$percentString%減）';
  }

  @override
  String foodComparisonCarKmEquiv(int km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'これはガソリン車で約${kmString}km走らないのと同じです';
  }

  @override
  String get foodChoseLabel => '食べたもの';

  @override
  String get foodInsteadOfLabel => '避けたもの';

  @override
  String foodLogChoiceBody(String amount) {
    return 'これを食事のアクションとして記録し、低炭素な食事を選んで避けられた$amountのCO2eを貯めましょう。';
  }

  @override
  String get foodChoiceDistinctHint => '記録するには異なる2つの食事を選んでください。';

  @override
  String foodLogChoiceCta(String label) {
    return '$labelを今日の選択として記録';
  }

  @override
  String foodChoiceLoggedMessage(String amount, int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return '記録しました。$amountのCO2eを貯めて、$pointsStringポイント獲得しました。';
  }

  @override
  String foodCustomActionName(String greener, String worse) {
    return '$worseではなく$greenerを選択';
  }

  @override
  String get foodActionsEntryTitle => 'カスタム食事アクションを記録';

  @override
  String get foodMethodologyBody =>
      'このツールの数値はすべて学習用の推計値で、下記の出典をたどれます。\n\n### 対象範囲\nほとんどの係数は、Our World in Dataが公開するPoore & Nemecekの2018年メタ分析（約3万8,000農場）に基づき、土地利用の変化・農業・飼料・加工・輸送・包装を含む「ゆりかごから小売まで」の全ライフサイクルを対象とします。家庭での調理エネルギーと家庭の食品廃棄は含みません。別の基準で測られた食品は、その食品の説明にそう書いています。これは交通の計算機（燃料とエネルギーのみ）より広い範囲なので、2つのツールの数値を合算しないでください。係数は中央値ではなく、サプライチェーン損失を含む生産量加重平均です。平均値の方が世界全体の影響をよく表すためです。\n\n### 1つの数値、大きなばらつき\nこれらは世界的なカテゴリ平均です。同じ食品でも生産者によって10〜50倍変わります。牛肉はたんぱく質100gあたり約9〜105 kg CO2e、トマトは露地の旬なら0.45 kg CO2e/kg、加温温室なら2.20です。特定の農場を判断するためではなく、食品どうしの比較に使ってください。\n\n### 勝ち負けを断定しない理由\nここに掲載する数値はすべて、数千の農場の平均です。そして農場はその平均の周りに均等に分布しているわけではありません。排出量が極端に大きい少数の生産者が平均を押し上げるため、平均は「典型的な農場」より高い位置にきます。だからこそ元の研究は中央値（世界の生産量の半分がその上、半分が下にある値）も併せて公表しています。多くの食品では平均と中央値は近い値です。しかし一部ではそうではありません。ダークチョコレートは平均46.65 kg CO2e/kgに対し中央値4.95、コーヒーは28.53に対し8.15です。どちらの値も研究自体が公表したデータで、平均と同じくサプライチェーン損失をふくむ、同じ範囲の値です。\n\n本アプリは平均を採用しています。典型的な農場ではなく、世界全体への影響量を表す数値だからです。その結果として、値が近い2つの食品は、どちらの統計値を見るかで順位が入れ替わることがあります。そこで本アプリは、差が20%以上ある場合にのみ「こちらの方が少ない」と表示します。20%未満の場合は両方の合計値だけを示し、判断はお任せします。\n\nただし、20%だけでは十分ではありません。食品の組み合わせによっては、差が20%を超えていても中央値で見ると順位が逆になることがあります。そこで本アプリは、中央値が公表されている食品については両方の食事を中央値でも合計し、そこでも勝つ場合にのみ優劣を表示します。特に差が大きいのは、その食品自身の平均が、自身の中央値の2倍を超える9つの食品です。チョコレート、コーヒー、トマトと、それらから作られる製品です。また、異なる基準で測られた値どうしの比較の場合（一部の食品は異なる基準で算出されており、その食品にはそう表示しています）、片方が他方の半分未満でなければ判定しません。それより小さい差は、それぞれの値が何を計算に含めたかの違いにすぎない可能性があるからです。\n\n### 「有機」と「地産」\nここには有機・地産による割引はなく、これは意図的です。輸送は通常、食品のフットプリントの10%未満なので、「地産の牛肉」のフットプリントは「輸入した豆」よりはるかに大きいままで、有機はkgあたりで同程度かむしろ高いことも多いです。何を食べるかは、どこから来たか・どう育てられたかよりはるかに重要です。';

  @override
  String get energyGroupHotWater => 'お湯';

  @override
  String get energyGroupDishes => '食器洗い';

  @override
  String get energyGroupLaundryWash => '洗濯';

  @override
  String get energyGroupLaundryDry => '乾燥';

  @override
  String get energyGroupSpaceHeat => '暖房';

  @override
  String get energyGroupSpaceCool => '冷房';

  @override
  String get energyGroupBoil => 'お湯を沸かす';

  @override
  String get energyGroupCook => '調理';

  @override
  String get energyGroupLighting => '照明';

  @override
  String get energyGroupDevice => '電化製品';

  @override
  String get energyPickerRecents => '最近使ったもの';

  @override
  String get energyBehaviorScienceTooltip => 'この数字の出典';

  @override
  String get energyLowConfidenceNote => 'このデータで最も不確実な数値の1つ';

  @override
  String energyFactorPerMinute(String kwh) {
    return '1分あたり $kwh kWh';
  }

  @override
  String energyFactorPerHour(String kwh) {
    return '1時間あたり $kwh kWh';
  }

  @override
  String energyFactorPerUse(String kwh) {
    return '1回あたり $kwh kWh';
  }

  @override
  String energyFactorPerDay(String kwh) {
    return '1日あたり $kwh kWh';
  }

  @override
  String get energyQuantityOneMinute => '1分';

  @override
  String get energyQuantityOneHour => '1時間';

  @override
  String get energyQuantityOneDay => '1日';

  @override
  String energyQuantityMinutes(String units) {
    return '$units分';
  }

  @override
  String energyQuantityHours(String units) {
    return '$units時間';
  }

  @override
  String energyQuantityUses(String units) {
    return '$units回';
  }

  @override
  String energyQuantityDays(String units) {
    return '$units日';
  }

  @override
  String get energyScienceNoSources =>
      'この数値には意図的に出典を付けていません。理由は上の計算方法に記載しています。';

  @override
  String get energyCalculatorTitle => '家庭のエネルギー';

  @override
  String get energyAddUsage => '追加';

  @override
  String get energyColumnEmptyHint => '家でしていることを追加して、この習慣を組み立てましょう';

  @override
  String get energyNoPointsNote => 'この計算機は学ぶためのものです。ポイントは加算されず、記録もされません。';

  @override
  String get energyPresetsLabel => 'よくある量';

  @override
  String get energyQuantityLabel => '量';

  @override
  String get energyQuantityInvalid => '0より大きい数を入力してください';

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

    return '$labelは$worseよりCO2eが$amount少なくなります（$percentString%減）';
  }

  @override
  String energyComparisonRatio(String worse, String multiple, String label) {
    return '$worseのCO2eは$labelの$multiple倍です';
  }

  @override
  String energyComparisonSavesEquiv(String amount, int charges) {
    final intl.NumberFormat chargesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chargesString = chargesNumberFormat.format(charges);

    return '$amount少なくなります。スマホ充電およそ$chargesString回分の電力にあたります';
  }

  @override
  String energyComparisonSavesOnly(String amount) {
    return '$amount少なくなります';
  }

  @override
  String energyPhoneChargesEquiv(int charges) {
    final intl.NumberFormat chargesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chargesString = chargesNumberFormat.format(charges);

    return 'スマホ充電およそ$chargesString回分の電力にあたります';
  }

  @override
  String energyGridBasisNote(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'グラム表示は世界平均の電力係数 $gridString g CO2e/kWh（Ember、2025年データ）に基づきます';
  }

  @override
  String energyGridBasisNoteRatio(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'グラム表示は世界平均の電力係数 $gridString g CO2e/kWh（Ember、2025年データ）に基づきます。倍率はどの電力網でも変わりません';
  }

  @override
  String get energyMethodologyTitle => '算定方法と出典';

  @override
  String energyMethodologyBody(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'このツールの数値はすべて学びのための概算で、末尾の出典まで遡れます。\n\n### 何を数えているか\n家庭で使うときに消費する電気・ガスを、ライフサイクルで数えます。電気はライフサイクルの電力係数を使い、ガスには採掘・処理・輸送による上流分（約+17%）を含めます。移動計算機と同じ流儀です。食事計算機は食品そのもののライフサイクル全体を数えます。3つの計算機の結果を足し合わせないでください。ここではポイントは付きません。エネルギー習慣の記録はアクションログで行います。\n\n### なぜ世界共通の1つの係数なのか\n電気のクリーンさは国によって大きく違います。同じ乾燥機1回分でも、英国では約0.6 kg、日本では約2.0 kg、インドでは約3.2 kgのCO2eと、同じ行動で5倍の開きです。太陽光・風力・原子力か、石炭か。電気がどこから来るかは、何をするかと同じくらい効きます。\n\n国ごとの係数も検討しましたが、採用しませんでした。正確を期すには国、地域や電力会社（米国の平均1つの中に26地域分の幅が隠れています）、さらには時間帯まで必要になります。昼の太陽光が豊富な時間帯は、同じ電力網でも夕方のピークよりずっとクリーンだからです。しかもこれらの数値は動きます。英国の公式係数は1回の年次改定で26%下がりました。それぞれ勝手に古びる100個の数値を抱えるより、1つの数値で正直に概算する方が誠実だと考えました。\n\n代わりに、3つのことをしています。\n\n**出典と年次を明記した世界平均を1つ。** Emberが公表する2025年の世界平均、$gridString g CO2e/kWhを使います。英国やフランスには高すぎ、インドやポーランドには低すぎる値で、そのことも明記しています。\n\n**誰にとっても正しい比較。** この計算機の比較のほとんどは、同じ種類のエネルギーで動くもの同士です。湯船とシャワー、乾燥機と外干し、温水洗濯と冷水洗濯。そこでは電力係数が完全に打ち消し合います。湯船は10分のシャワーの約2.3倍。グラスゴーでも東京でもデリーでも同じです。絶対値は電力網で変わりますが、倍率は変わりません。\n\n**電力網次第で答えが変わる比較には、判定を出しません。** ガスと電気の比較だけは本当に逆転します。約280 g CO2e/kWhを下回る電力網では抵抗加熱の電気温水器が、上回る電力網ではガスが有利です。ヒートポンプ給湯機に必要な電力はその約4分の1なので、ここで使う世界平均でもすでにガスより有利です。英国はすでにこの線を下回り、日本は大きく上回っています。だから両方の数値を並べ、勝者は宣言しません。正直な答えはあなたの行動ではなく、住む場所で決まるからです。\n\n自分の電力網を確かめたい場合は、電力会社や政府のエネルギー統計が公表する係数を上の$gridStringと見比べてください。この計算機の数値がどちらに傾くか分かります。\n\n### 熱がかかわるところ\n熱を作る・運ぶ行動（シャワー、湯船、乾燥、冷暖房）は、LED照明1時間の最大で約670倍のCO2eを排出します。ランキングはエネルギーの量を比べているため、倍率は異なります。扇風機は冷房グループの例外で、熱ではなく空気を動かすため、エアコン1時間の約10分の1しか使いません。冷蔵庫は1日中動いていますが、シャワーのように「短く使う」ことができないため一覧には入れていません。効くのは買い替え時の省エネ性能です。\n\n暖房4方式の1時間あたりの排出です。エアコン、ガス、石油は資源エネルギー庁の1日1時間の平均値、電気ストーブは「強」の定格1.2 kWです：\n\n- エアコン暖房（ヒートポンプ）：97 g CO2e\n- ガスファンヒーター：209 g\n- 石油ファンヒーター：300 g\n- 電気ストーブ（抵抗加熱）：550 g\n\nエアコン暖房の排出は電気ストーブの約5.7分の1、ガスの約2.2分の1、灯油の約3.1分の1です。電気ストーブはサーモスタットで入り切りすると消費が減るため、この倍率は上限です。灯油は電気ストーブには勝ちますが、ヒートポンプには大きく負けます。だからこの4つは必ず並べて示します。\n\n### 定格ではなく平均的な使用\nエアコンの数値は、東京の木造モデル住宅（JIS C9612）での1時間の使用の平均（資源エネルギー庁）です。カタログの定格は決まった試験条件で定格能力を出したときの値のため、約2倍大きくなります。こたつは1機種の「強」設定での、メーカーによるサーモスタット平均の測定値で、電気ストーブの約7分の1です。資源エネルギー庁は1°Cあたりの省エネの1日の使用時間を示していないため、設定温度のプリセットは用意していません。一般的な目安は1°Cあたり冷房約13%・暖房約10%（環境省）です。1°Cあたりの節約は線形ではなく、概算として扱ってください。\n\n### 待機電力の本当のところ\n機器1台あたりの待機電力は1〜3Wから約0.5Wまで下がりましたが、機器の数がそれ以上に増えました。ローレンス・バークレー国立研究所によれば、家庭の待機電力は「ほぼ同じ量のまま、より多くの製品に分散した」状態です。\n\n### 照明\n消灯の数値は8.5WのLED電球（4時間で約16 g）を前提にしています。白熱電球なら同じ4時間で約110 g。そして電球の交換は、消灯よりはるかに大きな削減になります。\n\n### 回避排出について\nアクションログの中古系アクション（中古車、古着、図書館）は「新品を買わない」という選択への評価です。2人が同じ回避製造を各自の記録に付けるのは矛盾しませんが、その2つを合算することはできません。製造は1回しか起きていないからです。';
  }

  @override
  String get energyRankedTitle => 'エネルギーの行き先';

  @override
  String get energyRankedIntro =>
      '各行動の標準的な1回分を、LED電球1時間分のエネルギーを1とした倍率で大きい順に並べています。各行の名前の下に、その基準（1回・1時間・1日）を示しています。ここで並べているのは使うエネルギーの量、つまり習慣で決まる部分です。';

  @override
  String get energyRankedGasNote =>
      'ガス機器も同じ並びに入れています。ここで比べているのはエネルギーの量だからです。一つ注意点があります。同じ湯船でも、ガス給湯は電気給湯よりエネルギーを多く使いますが、現在の世界平均の電力係数では排出量はガスの方が少なくなります。電力が約280 g CO2e/kWhを下回ると逆転し、電気が有利になります。ヒートポンプ給湯機なら、すでにガスより有利です。エネルギーの量は自分で選べる部分、電力のクリーンさは国によって違い、年々改善していく部分です。';

  @override
  String energyRankedMultiple(String multiple) {
    return '$multiple倍';
  }

  @override
  String get energyVerdictDifferentGroup =>
      'この2つは種類が違うため、どちらが良いとは言えません。湯船とシャワー、乾燥機と外干しのように、同じ種類のものを比べてください。';

  @override
  String get energyVerdictDifferentCarrier =>
      'この2つはガスと電気の使い方の割合が異なり、電気の排出量は地域の電源構成によって変わります。そのため両方の数値を示し、優劣は判定しません。';

  @override
  String energyVerdictTooClose(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'この2つの差は$percentString%以内で、元の測定値の精度の範囲に収まっています。どちらが良いと判定するのは、出典にない精度を読み取ることになります。';
  }

  @override
  String get energyUnitSuffixMinute => '分';

  @override
  String get energyUnitSuffixHour => '時間';

  @override
  String get energyUnitSuffixUse => '回';

  @override
  String get energyUnitSuffixDay => '日';

  @override
  String energyExploreIntro(String anchorUnit) {
    return '各行動の標準的な1回分を、$anchorUnitのエネルギーを1とした倍率で大きい順に並べています。並べているのは使うエネルギーの量で、倍率はどの電力網でも同じです。';
  }

  @override
  String get energyExploreBarNote =>
      'バーの長さは平方根スケールです。小さい行も見えるようにするためなので、比べるのは数値のほうです。';

  @override
  String get energyAnchorChipLedBulb => 'LED 1時間';

  @override
  String get energyAnchorChipPhoneCharge => 'スマホ充電1回';

  @override
  String get energyAnchorChipKettle => 'ケトル1L';

  @override
  String get energyAnchorChipFan => '扇風機1時間';

  @override
  String get energyAnchorUnitLedBulb => 'LED電球1時間分';

  @override
  String get energyAnchorUnitPhoneCharge => 'スマホ1回のフル充電';

  @override
  String get energyAnchorUnitKettle => 'ケトルで沸かす1L';

  @override
  String get energyAnchorUnitFan => '扇風機1時間分';

  @override
  String energyExploreSheetMultiple(String multiple, String anchorUnit) {
    return '$anchorUnitの$multiple倍';
  }

  @override
  String energyExploreWallCaptionOne(String anchorUnit) {
    return 'アイコン1つが$anchorUnit';
  }

  @override
  String get quizTitle => '多い？ 少ない？';

  @override
  String get quizQuestion => '多く出す方をタップするか、上にドラッグ';

  @override
  String get quizSubtitle => 'どちらがCO2を多く出す？';

  @override
  String get quizChooseHint => 'こちらを選ぶ';

  @override
  String quizAnnounceRight(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '正解！連続$countString';
  }

  @override
  String get quizAnnounceWrong => '残念。連続0';

  @override
  String quizItemLabel(String title, String subtitle) {
    return '$title、$subtitle';
  }

  @override
  String quizItemRevealedLabel(String title, String reveal) {
    return '$title：$reveal';
  }

  @override
  String quizItemInfoTooltip(String item) {
    return '「$item」について';
  }

  @override
  String get quizItemInfoType => '種類';

  @override
  String get quizItemInfoAmount => '比べる量';

  @override
  String get quizItemInfoScience => 'この数字の出典';

  @override
  String get quizBasisEnergy => '家庭のエネルギー：標準的な1回分';

  @override
  String get quizBasisFood => '食べ物：1食分';

  @override
  String get quizBasisTransport => '移動：1人・1km';

  @override
  String get quizNoteFood =>
      '食べ物の数値のほとんどは生産から小売までのライフサイクル平均（Poore & Nemecek, 2018）の1食分です。';

  @override
  String get quizNoteTransport => '移動の数値は平均乗車率での1人・1kmあたりです。徒歩と自転車はゼロとして扱います。';

  @override
  String quizPerKm(String amount) {
    return '1kmあたり$amount';
  }

  @override
  String get quizFlightDomesticNote => '同じ国の中の便、434kmまで';

  @override
  String get quizFlightShortHaulNote => '1,484kmから3,700kmまで';

  @override
  String get quizFlightLongHaulNote => '大陸間、平均約6,800km';

  @override
  String get quizHigher => '多い';

  @override
  String get quizLower => '少ない';

  @override
  String get quizCorrect => '正解！';

  @override
  String get quizWrong => '残念';

  @override
  String quizStreakLabel(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '連続$countString';
  }

  @override
  String quizBestLabel(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '最高$countString';
  }

  @override
  String get quizContinue => '次へ';

  @override
  String get quizNewRun => 'もう一度';

  @override
  String get quizLadderHeading => 'これまでのカード';

  @override
  String get quizNoPointsNote => '遊びのためのものです。ポイントは付かず、記録もされません。';

  @override
  String get factPairsTitle => 'ファクトペア';

  @override
  String get factPairsSubtitle => 'ファクトと数字をペアにしよう';

  @override
  String get factPairsRules => 'カードを2枚ずつめくって、ファクトとその数字を見つけよう。';

  @override
  String factPairsFound(int found, int total) {
    final intl.NumberFormat foundNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String foundString = foundNumberFormat.format(found);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'ペア $foundString/$totalString';
  }

  @override
  String factPairsMoves(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '手数 $countString';
  }

  @override
  String get factPairsMatch => 'ペアがそろった！';

  @override
  String get factPairsMiss => 'ペアではありません';

  @override
  String factPairsFinished(int moves) {
    final intl.NumberFormat movesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String movesString = movesNumberFormat.format(moves);

    String _temp0 = intl.Intl.pluralLogic(
      moves,
      locale: localeName,
      other: '$movesString手ですべてのペアを見つけました',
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

    return '$totalString枚中$indexString枚目、裏向き';
  }

  @override
  String factPairsCardMatched(String text) {
    return '$text、ペア成立';
  }

  @override
  String get factGamesPlayAgain => 'もう一度遊ぶ';

  @override
  String get factGamesLockedTitle => 'エコ図鑑を集めて遊ぼう';

  @override
  String factGamesLockedBody(int needed) {
    final intl.NumberFormat neededNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String neededString = neededNumberFormat.format(needed);

    return '$neededString件のエコ図鑑エントリーを発見すると、このゲームが開きます。アクションを記録したりチャレンジを達成したりして発見しよう。見つけたエントリーは、ここで問題として出てくることがあります。';
  }

  @override
  String factGamesLockedProgress(int count, int needed) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat neededNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String neededString = neededNumberFormat.format(needed);

    return '発見したエコ図鑑エントリー $countString/$neededString';
  }

  @override
  String get factGamesGoToEcoDex => 'エコ図鑑を開く';

  @override
  String get factRecallTitle => 'ファクトクイズ';

  @override
  String get factRecallSubtitle => 'ファクトの数字を当てよう';

  @override
  String get factRecallRules => 'ファクトに入る数字を選ぼう。';

  @override
  String factRecallProgress(int index, int total) {
    final intl.NumberFormat indexNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String indexString = indexNumberFormat.format(index);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '第$indexString問（全$totalString問）';
  }

  @override
  String factRecallScore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '正解 $countString';
  }

  @override
  String get factRecallBlank => '＿＿＿＿';

  @override
  String get factRecallBlankSpoken => '空欄';

  @override
  String factRecallWrong(String figure) {
    return '残念！正解は$figureです。';
  }

  @override
  String get factRecallExploreFact => 'このファクトを見に行く';

  @override
  String get factRecallNext => '次の問題';

  @override
  String get factRecallSeeScore => '結果を見る';

  @override
  String factRecallFinished(int correct, int total) {
    final intl.NumberFormat correctNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String correctString = correctNumberFormat.format(correct);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$totalString問中$correctString問正解';
  }

  @override
  String get factRecallYourWrongAnswer => 'あなたの答え、不正解';

  @override
  String factRecallTimes(num count, String multiple) {
    return '$multiple倍';
  }

  @override
  String factRecallBeefTofu(String figure) {
    return '100gあたりで比べると、牛肉のCO2eは豆腐の約$figureです。';
  }

  @override
  String factRecallChickenBeans(String figure) {
    return '100gあたりで比べると、鶏肉のCO2eは乾燥豆・レンズ豆の約$figureです。';
  }

  @override
  String factRecallBeefChicken(String figure) {
    return '100gあたりで比べると、牛肉のCO2eは鶏肉の約$figureです。';
  }

  @override
  String factRecallMilkOat(String figure) {
    return '100mlあたりで比べると、牛乳のCO2eはオーツミルクの約$figureです。';
  }

  @override
  String factRecallFlightShinkansen(String figure) {
    return '乗客1人・1kmあたりで比べると、国内線のCO2eは新幹線の約$figureです。国内線の値には燃料の製造と高高度での影響も含みますが、新幹線の値は走行によるCO2だけです。';
  }

  @override
  String factRecallPrivateJet(String figure) {
    return '乗客1人・1kmあたりで比べると、プライベートジェットのCO2eは長距離国際線（エコノミー）の約$figureです。';
  }

  @override
  String factRecallBulbs(String figure) {
    return '1時間あたりで比べると、白熱電球のCO2eはLED電球の約$figureです。';
  }

  @override
  String factRecallShowers(String figure) {
    return '1分あたりで比べると、電気給湯のシャワーのCO2eはヒートポンプ給湯のシャワーの約$figureです。';
  }

  @override
  String factRecallWashes(String figure) {
    return '1回の洗濯あたりで比べると、60°C洗いのCO2eは20°C洗いの約$figureです。';
  }

  @override
  String factRecallCooling(String figure) {
    return '1時間あたりで比べると、エアコン冷房のCO2eは扇風機の約$figureです。';
  }

  @override
  String factRecallDishwasher(String figure) {
    return '1回あたりで比べると、食洗機の標準コースのCO2eはエココースより約$figure多いです。';
  }

  @override
  String factRecallLambPork(String figure) {
    return '100gあたりで比べると、ラム肉のCO2eは豚肉の約$figureです。';
  }

  @override
  String factRecallFerry(String figure) {
    return '乗客1人・1kmあたりで比べると、車で乗船するフェリー客のCO2eは徒歩で乗船する客の約$figureです。';
  }

  @override
  String factRecallDryers(String figure) {
    return '1回の乾燥あたりで比べると、ヒーター式乾燥機のCO2eはヒートポンプ式乾燥機の約$figureです。';
  }

  @override
  String factRecallCarCoach(String figure) {
    return '乗客1人・1kmあたりで比べると、平均的なガソリン車を1人で運転するときのCO2eは長距離バスの約$figureです。';
  }

  @override
  String factRecallCarBus(String figure) {
    return '乗客1人・1kmあたりで比べると、平均的なガソリン車を1人で運転するときのCO2eは路線バスより約$figure多いです。';
  }

  @override
  String factRecallCarRail(String figure) {
    return '乗客1人・1kmあたりで比べると、平均的なガソリン車を1人で運転するときのCO2eは在来線・国内鉄道の約$figureです。';
  }

  @override
  String walkthroughIntro1(String name) {
    return 'はじめまして、$nameです。Seedは毎日の小さな選択を習慣に変えるアプリ。あなたが続けるほど、わたしも育ちます。';
  }

  @override
  String get walkthroughIntro2 =>
      'このアプリには見た目以上のものがあります。見つけてほしいもののリストを作りました。金色に光っているものは、まだ見つけていない場所です。';

  @override
  String get walkthroughItemLogAction => '最初のアクションを記録する';

  @override
  String get walkthroughItemDailyChallenge => '今日のチャレンジ';

  @override
  String get walkthroughItemSdg => 'SDGsを知る';

  @override
  String get walkthroughItemEcoFact => '今日のエコファクト';

  @override
  String get walkthroughItemCalculators => '計算ツールを知る';

  @override
  String get walkthroughItemQuiz => '「多い？ 少ない？」で遊ぶ';

  @override
  String get walkthroughItemGarden => 'ガーデンを訪ねる';

  @override
  String get walkthroughItemProgress => '進み具合を見る';

  @override
  String get walkthroughLogAction1 =>
      'ここがSeedの中心です。今日やったことを選ぶと、減らせたCO2をわたしが数えます。';

  @override
  String get walkthroughDailyChallenge1 =>
      '毎日新しいチャレンジが一つ。達成すると今日のエコファクトが開き、チャレンジの連続記録も続きます。';

  @override
  String get walkthroughSdg1 =>
      '17の持続可能な開発目標は、世界のやることリスト。それぞれのターゲット、これまでの進み具合、役に立つアクションが見られます。';

  @override
  String get walkthroughEcoFact1 => '毎日ここに新しいエコファクトが届きます。今日のチャレンジを達成すると開けます。';

  @override
  String get walkthroughCalculators1 =>
      '3つの計算ツールで2つの選択肢を並べて比べられます。移動：好きな手段を組み合わせた2つのルート。環境に優しい方を選んだら、アクションとして記録できます。';

  @override
  String get walkthroughCalculators2 => '食事：2つの献立を材料ごとに比較。軽い方を選んだら、こちらも記録できます。';

  @override
  String get walkthroughCalculators3 =>
      '家庭のエネルギー：シャワーから乾燥機まで、2つの習慣を比較。学ぶためのツールで、ポイントはつきません。';

  @override
  String get walkthroughCalculators4 =>
      'その下の「エネルギーの行き先」では、日々の習慣を、LED 1時間、スマホ充電1回、ケトル1L、扇風機1時間のいずれかを基準にランキングで見られます。';

  @override
  String get walkthroughQuiz1 =>
      '2つのもの、1つの問い：どちらがCO2を多く出す？連続正解を伸ばしましょう。ポイントはなし、自慢できるだけです。';

  @override
  String get walkthroughGarden1 =>
      'ここはわたしたちのガーデンです。いつでも「探索」の一番上から来られます。指でなぞると見回せて、つまむと拡大・縮小できます。';

  @override
  String get walkthroughGarden2 => 'あなたへの贈り物があります。ひまわりの種です。種袋に入れておきました。';

  @override
  String get walkthroughGarden3 => '種をタップして花壇を選んでください。わたしが植えます。';

  @override
  String get walkthroughGarden4 =>
      'しずくマークは、種や植物ののどが渇いたしるしです。タップしてくれれば、わたしが水をあげます。種は、最初の水で芽を出しますよ！';

  @override
  String get walkthroughGarden5 =>
      'ショップには、他の種や雨、新しい土地があります。アクションで貯めたポイントで交換できます。交換しても、レベルは下がりません。';

  @override
  String get walkthroughProgress1 => 'カレンダー：記録した日と、1日の目標。';

  @override
  String get walkthroughProgress2 =>
      'インパクト：減らせたCO2を、木、車の走行距離、スマホの充電回数、ハンバーガーの個数に換算。';

  @override
  String get walkthroughProgress3 =>
      'エコ図鑑：Seedを使うなかで見つかる地球の豆知識。一つ一つが小さな知識で、ポイントではありません。';

  @override
  String get walkthroughComplete =>
      'これで全部です。もうSeedのことはよく分かりましたね。エコ図鑑に新しい発見が待っています。一緒に育っていきましょう。';

  @override
  String get walkthroughChecklistTitle => '見つけるもの';

  @override
  String get walkthroughNext => '次へ';

  @override
  String get walkthroughSkip => '案内をスキップ';

  @override
  String get walkthroughGotIt => 'わかった';

  @override
  String get walkthroughStart => 'はじめる';

  @override
  String get settingsReplayWalkthrough => 'アプリ案内をもう一度見る';

  @override
  String get settingsReplayWalkthroughSubtitle => 'マスコットがもう一度アプリを案内します';

  @override
  String get settingsReplayWalkthroughConfirm =>
      'アプリ案内をもう一度見ますか？見つけるまで、すべてがまた金色に光ります。';

  @override
  String get settingsReplayWalkthroughAction => 'もう一度見る';

  @override
  String get routeNotFound => 'このページは見つかりませんでした。';

  @override
  String get routeNotFoundAction => 'ホームへ';

  @override
  String get actionSavedOffline => 'この端末に保存しました。自動で同期されます。';

  @override
  String offlineSyncRejected(int count) {
    return 'アクション$count件を同期できませんでした。';
  }

  @override
  String offlineSyncRejectedItem(String action, String reason) {
    return '$action：$reason';
  }

  @override
  String offlineSyncReasonExpired(int days) {
    return '$days日を超えて待機していました';
  }

  @override
  String get offlineSyncReasonMismatch => 'アクションが変更されたか、存在しなくなりました';

  @override
  String get offlineSyncReasonLimit => '1日の上限を超えています';

  @override
  String get offlineSyncReasonOther => 'サーバーが受け付けませんでした';

  @override
  String offlineSyncExpiry(int days, int count) {
    return '$count件のアクションを残すには、$days日以内にオンラインにしてください。';
  }

  @override
  String offlineSyncSyncing(int count) {
    return '$count件のアクションを同期中';
  }

  @override
  String offlineSyncFailed(int count) {
    return '$count件のアクションをまだ同期できていません。あとでもう一度試します。';
  }

  @override
  String get offlineSyncRetry => '同期に失敗しました。タップして再試行してください。';

  @override
  String get offlineSyncDone => 'すべてのアクションを同期しました。';

  @override
  String offlineSyncWaiting(int count) {
    return '$count件のアクションをこの端末に保存しています。自動で同期されます。';
  }

  @override
  String get gardenTitle => 'ガーデン';

  @override
  String get gardenCardWelcome => 'ようこそ！ひまわりの種があなたを待っています。';

  @override
  String get gardenOffline => 'いつもより時間がかかっています。インターネット接続を確認してください。';

  @override
  String get gardenFirstSeed => '種をタップして植えましょう';

  @override
  String get gardenNothingYet => '花壇が種を待っています';

  @override
  String get gardenBagEmpty => '種袋は空です';

  @override
  String get gardenBuySeed => '新しい種と交換できるポイントがあります。';

  @override
  String get gardenEarnSeed => 'アクションを記録してポイントを貯めると、新しい種と交換できます。';

  @override
  String get gardenNoFreeBed => '花壇はいっぱいです。ショップで増やせます。';

  @override
  String get gardenDormantAbout => 'ひと休みしています。一度の水やりで目を覚まします。';

  @override
  String get gardenFollow => 'マスコットを追いかける';

  @override
  String get gardenMapTitle => 'ガーデンの地図';

  @override
  String gardenMapBed(String biome, int row, int column, String content) {
    return '$biome、$row行目、$column列目、$content';
  }

  @override
  String get gardenMapBedFree => '空き';

  @override
  String get gardenBiomeMeadow => '草原';

  @override
  String get gardenBiomeCoast => '海辺';

  @override
  String get gardenBiomeForest => '森';

  @override
  String get gardenGiftWaits => '誕生日プレゼントが届いています。開けてみましょう！';

  @override
  String gardenGiftOpened(int count, String name) {
    return '誕生日を迎えた$nameが、金色のラベンダーの種を$count⁠個くれました！';
  }

  @override
  String get gardenGiftLater => 'とっておく';

  @override
  String get gardenShopHut => 'ガーデンショップ';

  @override
  String get gardenShopTitle => 'ショップ';

  @override
  String get gardenShopOpen => 'ショップに行く';

  @override
  String gardenShopSeedName(String plant) {
    return '$plantの種';
  }

  @override
  String get gardenShopRain => '雨';

  @override
  String get gardenShopRainAbout => '水が必要な植物すべてに、まとめて水をあげます。';

  @override
  String gardenShopColumn(String biome) {
    return '$biome：列を追加';
  }

  @override
  String gardenShopRow(String biome) {
    return '$biome：行を追加';
  }

  @override
  String gardenShopConfirm(int price, int balance) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);
    final intl.NumberFormat balanceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String balanceString = balanceNumberFormat.format(balance);

    return '$priceStringポイントかかります。交換後の残りは$balanceStringポイントです。';
  }

  @override
  String get gardenShopBuy => '交換する';

  @override
  String gardenShopBuyLabel(String item, int price) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return '$itemを$priceStringポイントで交換';
  }

  @override
  String get gardenShopChanged =>
      '途中で状態が変わったため、交換されませんでした。ポイント数を確認してもう一度お試しください。';

  @override
  String get gardenShopOffline => 'ショップはオンラインのときに使えます。ポイントは減っていません。';

  @override
  String get gardenShopLate => 'いつもより時間がかかっています。つながったら、交換を済ませておきますね。';

  @override
  String gardenShopSeedBought(String plant) {
    return '$plantの種が種袋に入りました！';
  }

  @override
  String get gardenShopRained => 'ガーデンに雨が降っています。すべての植物に水が届きました。';

  @override
  String get gardenShopWaiting => 'つながるのを待っています';

  @override
  String gardenShopFreeBeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '空いている花壇：$countか所',
      zero: '花壇はいっぱいです',
    );
    return '$_temp0';
  }

  @override
  String get gardenShopNoBed => '花壇がいっぱいなので、この種は場所が空くまで種袋で待っています。';

  @override
  String get gardenShopAddBeds => '花壇を増やす';

  @override
  String gardenThirstyAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'この先に水がほしい植物が$count株',
    );
    return '$_temp0';
  }

  @override
  String get gardenWaterNotSaved =>
      '水やりを保存できませんでした。端末の日付が正しいか確認して、もう一度お試しください。';

  @override
  String get gardenPlantGone => 'その種または花壇は使えなくなりました。もう一度選んでください。';

  @override
  String get gardenShopPlantNow => '今すぐ植える';

  @override
  String get gardenShopStay => 'ショップに残る';

  @override
  String get gardenShopLandBought => 'ガーデンが広がりました！';

  @override
  String get gardenShopSeeGarden => 'ガーデンを見る';

  @override
  String gardenShopBalance(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return '$pointsStringポイント使えます';
  }

  @override
  String get gardenShopLevelSafe =>
      'ポイントを使ってもレベルは下がりません。使った分も含めて、これまでに獲得したポイントがすべてレベルに反映されます。';

  @override
  String get gardenShopSeeds => '種';

  @override
  String get gardenShopLand => 'ガーデンの広さ';

  @override
  String gardenShopOnTheWay(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return '最近のアクションの$pointsStringポイントは、これから届きます。';
  }

  @override
  String gardenShopMissing(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return 'あと$pointsStringポイント必要です';
  }

  @override
  String get gardenShopNoThirst => '今、水が必要な植物はありません。';

  @override
  String get gardenShopLargest => 'この場所はこれ以上広げられません。';

  @override
  String gardenShopProgress(int done, int goal, String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'recycling': '「リサイクル」',
      'transport': '「移動」',
      'food': '「食事」',
      'energy': '「エネルギー」',
      'consumption': '「消費」',
      'water': '「水」',
      'community': '「コミュニティ」',
      'advocacy': '「働きかけ」',
      'learning': '「学習」',
      'other': '「このカテゴリ」',
    });
    return '$_temp0のアクション $done/$goal回';
  }

  @override
  String get gardenShopGift => 'マスコットの誕生日にもらえます';

  @override
  String gardenShopGiftDate(String date) {
    return '次回：$date';
  }

  @override
  String gardenShopPlantOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '植える（種袋に$count個）',
    );
    return '$_temp0';
  }

  @override
  String gardenShopSize(int beds) {
    String _temp0 = intl.Intl.pluralLogic(
      beds,
      locale: localeName,
      other: '現在の花壇：$bedsか所',
    );
    return '$_temp0';
  }

  @override
  String gardenShopNewBeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '花壇を$countか所追加',
    );
    return '$_temp0';
  }

  @override
  String gardenShopNewBiome(int count) {
    return '独自の地面がある、新しい場所です。最初から花壇が$countか所あります。';
  }

  @override
  String get gardenCardSubtitle => '種を植えて、成長を見守ろう。';

  @override
  String gardenCardThirsty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count株の植物に水やりできます',
    );
    return '$_temp0';
  }

  @override
  String get gardenChooseSeed => '植える種を選んでください';

  @override
  String get gardenChooseSeedForBed => 'この花壇に植える種を選んでください';

  @override
  String get gardenChooseBed => '植えたい花壇をタップしてください';

  @override
  String gardenChooseMoveBed(String plant) {
    return '$plantを移したい花壇をタップしてください。成長はそのままです。';
  }

  @override
  String get gardenTapThirsty => 'しずくマークの植物をタップして水をあげましょう';

  @override
  String get gardenGoldenNews => 'アクションのおかげで、ガーデンに金のしずくが現れました！';

  @override
  String get gardenGoldenAbout => '金のしずくのおかげで、水やり1回分多く育ちました。';

  @override
  String get gardenAllWatered => '今日の水やりは全部終わりました。';

  @override
  String gardenGrowsTomorrow(String plant) {
    return '$plantは次の水やりで成長します！';
  }

  @override
  String get gardenInviteButterfly => 'アクションを記録すると、今日のガーデンに蝶が遊びに来ます。';

  @override
  String gardenButterflies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '今日のアクションのお礼に、蝶が$count匹来ました',
    );
    return '$_temp0';
  }

  @override
  String get gardenPlantSunflower => 'ひまわり';

  @override
  String get gardenPlantLavender => '金色のラベンダー';

  @override
  String get gardenPlantMystery => 'ふしぎな植物';

  @override
  String get gardenMysteryAbout => 'アプリを更新すると、この植物が見られます';

  @override
  String get gardenPlantStrawberry => 'いちご';

  @override
  String get gardenPlantPinwheel => 'かざぐるまの花';

  @override
  String get gardenPlantDandelion => 'たんぽぽ';

  @override
  String get gardenPlantLantern => 'ほおずき';

  @override
  String get gardenPlantGourd => 'ひょうたん';

  @override
  String get gardenPlantDewdrop => 'しずく草';

  @override
  String get gardenPlantTwinVine => 'ふたごのつる';

  @override
  String get gardenPlantTrumpet => 'ラッパの花';

  @override
  String get gardenPlantFiddlehead => 'ぜんまい';

  @override
  String get gardenStageSeedling => 'ふたば';

  @override
  String get gardenStageYoung => '若い株';

  @override
  String get gardenStageAlmost => 'あと少しで大人の株';

  @override
  String get gardenStageFull => '大人の株';

  @override
  String get gardenStageDormant => 'おやすみ中。一度水をあげると目を覚まします。';

  @override
  String gardenStageWilting(String stage) {
    return '$stage（のどが渇き気味）';
  }

  @override
  String gardenStageDry(String stage) {
    return '$stage（からから）';
  }

  @override
  String gardenToGrow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'あと$count回の水やりで成長します',
    );
    return '$_temp0';
  }

  @override
  String get gardenWater => '水をあげる';

  @override
  String get gardenWatered => '今日は水やり済み';

  @override
  String get gardenMove => '移す';

  @override
  String gardenSeedLabel(String plant, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$plantの種、$count個',
    );
    return '$_temp0';
  }

  @override
  String get gardenSceneLabel => 'マスコットがガーデンを歩き、植物の世話をしています';

  @override
  String gardenBedEmpty(int number) {
    return '花壇$number：空き';
  }

  @override
  String gardenPlantWithState(String plant, String state) {
    return '$plant、$state';
  }

  @override
  String gardenPlantThirsty(String plant) {
    return '$plant。水やりできます';
  }

  @override
  String gardenPlantGolden(String plant) {
    return '$plant。金のしずくで成長を早められます';
  }

  @override
  String get gardenFreshByAction => '今日のアクションのおかげで、ガーデンは元気です。';

  @override
  String get gardenHappy => '元気いっぱいです。';

  @override
  String get gardenNoWaterToday => '今日は水やりをお休みできます。';

  @override
  String get gardenWelcomeBack => 'おかえりなさい。水をあげた植物から元気になります。';

  @override
  String get gardenDryHint => 'アクションを1回記録すると、乾いた植物がみんな元気になります。';

  @override
  String get gardenThirstyAbout => '少しのどが渇いています。';

  @override
  String get gardenDryAbout => 'からからに乾いています。水をあげると元気になります。';

  @override
  String get gardenLostGrowthAbout => '水が足りず、少し小さくなりました。一度の水やりで、元の大きさに戻ります。';

  @override
  String gardenLoggedActions(int count, String category) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.selectLogic(category, {
      'recycling': '「リサイクル」',
      'transport': '「移動」',
      'food': '「食事」',
      'energy': '「エネルギー」',
      'consumption': '「消費」',
      'water': '「水」',
      'community': '「コミュニティ」',
      'advocacy': '「働きかけ」',
      'learning': '「学習」',
      'other': '「このカテゴリ」',
    });
    return '$_temp0のアクションを、これまでに$countString回記録しました。';
  }

  @override
  String gardenNearestUnlock(int count, String category, String plant) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'recycling': '「リサイクル」',
      'transport': '「移動」',
      'food': '「食事」',
      'energy': '「エネルギー」',
      'consumption': '「消費」',
      'water': '「水」',
      'community': '「コミュニティ」',
      'advocacy': '「働きかけ」',
      'learning': '「学習」',
      'other': '「このカテゴリ」',
    });
    return '$_temp0のアクションをあと$count回記録すると、$plantの種と交換できるようになります。';
  }

  @override
  String get gardenStageSeed => 'たね';

  @override
  String get gardenSeedAbout => '水をあげると芽が出ます。';

  @override
  String get gardenSproutedAbout => '芽が出ました！こんにちは、小さな芽さん。';

  @override
  String get gardenRevivedAbout => 'また元気になりました！育った分も、元どおりです。';

  @override
  String get gardenWokeAbout => '目を覚ましました！会えてうれしそうです。';

  @override
  String gardenShopBuyFor(int price) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return '$priceStringポイントで交換';
  }

  @override
  String gardenShopBuyAnother(int price) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return 'もう1つ、$priceStringポイントで交換';
  }

  @override
  String gardenShopLandLabel(String item, int price) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return '$item（$priceStringポイント）';
  }

  @override
  String gardenShopInBag(int count) {
    return '種袋に$count個';
  }

  @override
  String gardenShopLocked(String progress) {
    return 'ロック中。$progress';
  }

  @override
  String get gardenShopBirthday => '誕生日プレゼント';

  @override
  String get gardenShopGrowth => '育ち方';

  @override
  String gardenShopGrowthEffort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '水やり$count回で大人の株になります。水やりは1日1回です。',
    );
    return '$_temp0';
  }

  @override
  String gardenShopGrowthBonus(String category) {
    return 'その日最初のアクションが「$category」なら、この種類の育っている株の一つに、水やり1回分の金のしずくが現れることがあります。';
  }

  @override
  String gardenShopWhatCounts(String category) {
    return '「$category」カテゴリのアクションなら、どれでも回数に入ります。';
  }

  @override
  String get gardenYourMascot => 'マスコット';

  @override
  String get gardenStorySunflower =>
      'どのガーデンも、この花から始まります。若いひまわりは、太陽を追って向きを変えます。';

  @override
  String get gardenGrownSunflower => '大きく育つと、金色の太陽のような花が開きます。';

  @override
  String get gardenStoryPinwheel => '花びらが、リサイクルマークの矢印のように回ります。';

  @override
  String get gardenGrownPinwheel => '大きく育つと、花びらがくるくる回ります。';

  @override
  String get gardenStoryDandelion => '車輪のように丸く、種は燃料なしで旅をします。';

  @override
  String get gardenGrownDandelion => '大きく育つと、種が風に乗って飛んでいきます。';

  @override
  String get gardenStoryStrawberry => '家の近くで育つ食べ物は、お皿に届くまでの道のりが短くてすみます。';

  @override
  String get gardenGrownStrawberry => '大きく育つと、実が白から赤へと色づきます。';

  @override
  String get gardenStoryLantern => '紙のちょうちんのような実は、電気がなくても光ります。';

  @override
  String get gardenGrownLantern => '大きく育つと、ちょうちんに明かりがともります。';

  @override
  String get gardenStoryGourd => '乾かしたひょうたんは、何度でも使える水筒になります。';

  @override
  String get gardenGrownGourd => '大きく育つと、ときどき栓がぽんと跳ねます。';

  @override
  String get gardenStoryDewdrop => '花の一つ一つに、しずくが一滴。どの一滴も大切だからです。';

  @override
  String get gardenGrownDewdrop => '大きく育つと、花からしずくが落ちます。';

  @override
  String get gardenStoryTwinVine => '2本のつるが支え合い、一緒にハートを作ります。';

  @override
  String get gardenGrownTwinVine => '大きく育つと、ハートがとくとくと脈打ちます。';

  @override
  String get gardenStoryTrumpet => 'この花はメガホンです。自然のために声を上げます。';

  @override
  String get gardenGrownTrumpet => '大きく育つと、マスコットのほうを向いて音楽を奏でます。';

  @override
  String get gardenStoryFiddlehead => 'くるくるほどけて、開いた本になります。学びに終わりはありません。';

  @override
  String get gardenGrownFiddlehead => '大きく育つと、ページがめくれます。';

  @override
  String get gardenStoryLavender => 'マスコットからの、金色の誕生日プレゼントです。ポイントでは交換できません。';

  @override
  String get gardenGrownLavender => '大きく育つと、光ってきらきら輝きます。';

  @override
  String get gardenMapShort => '地図';

  @override
  String get gardenFollowShort => '追いかける';

  @override
  String gardenShopPlantOwnedLabel(String plant, int count) {
    return '$plantを植える。種袋に$count個。';
  }

  @override
  String gardenBedPlanted(int number, String content) {
    return '花壇$number：$content';
  }
}
