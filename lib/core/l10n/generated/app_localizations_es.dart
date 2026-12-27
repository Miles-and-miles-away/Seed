// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Seed';

  @override
  String get appTagline => 'Cultiva tus hábitos sostenibles';

  @override
  String get navHome => 'Inicio';

  @override
  String get navProgress => 'Progreso';

  @override
  String get navLogAction => 'Acción';

  @override
  String get navMascot => 'Mascota';

  @override
  String get navExplore => 'Explorar';

  @override
  String get navProfile => 'Perfil';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get authLogin => 'Iniciar sesión';

  @override
  String get authRegister => 'Registrarse';

  @override
  String get authLogout => 'Cerrar sesión';

  @override
  String get authLogoutConfirm =>
      '¿Quieres cerrar sesión en Seed? Tendrás que volver a iniciarla para usar la app.';

  @override
  String get authEmail => 'Correo electrónico';

  @override
  String get authPassword => 'Contraseña';

  @override
  String get authShowPassword => 'Mostrar contraseña';

  @override
  String get authHidePassword => 'Ocultar contraseña';

  @override
  String get authConfirmPassword => 'Confirmar contraseña';

  @override
  String get authForgotPassword => '¿Has olvidado tu contraseña?';

  @override
  String get authContinueWithGoogle => 'Continuar con Google';

  @override
  String get authContinueWithApple => 'Continuar con Apple';

  @override
  String get authOrDivider => 'o';

  @override
  String homeWelcome(String name) {
    return '¡Hola de nuevo, $name!';
  }

  @override
  String get homeLogAction => 'Registrar acción';

  @override
  String get homeRecentActions => 'Acciones recientes';

  @override
  String get homeNoActions =>
      'Aún no hay acciones registradas. ¡Empieza tu aventura!';

  @override
  String get actionLogTitle => 'Registrar acción';

  @override
  String get actionSearchHint => 'Buscar acciones...';

  @override
  String actionLogged(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '¡Acción registrada! Has ganado $pointsString puntos',
      one: '¡Acción registrada! Has ganado 1 punto',
    );
    return '$_temp0';
  }

  @override
  String get actionLogging => 'Registrando tu acción...';

  @override
  String get noActionsFound => 'No se han encontrado acciones';

  @override
  String get clearFilters => 'Borrar filtros';

  @override
  String get actionLogAllActions => 'Todas las acciones';

  @override
  String get actionHistoryTitle => 'Historial de acciones';

  @override
  String get today => 'Hoy';

  @override
  String get yesterday => 'Ayer';

  @override
  String get addNoteOptional => 'Añadir una nota (opcional)';

  @override
  String get noteHint => 'Ej.: He llevado mi propia bolsa a la tienda';

  @override
  String pointsLabel(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString puntos',
      one: '$countString punto',
    );
    return '$_temp0';
  }

  @override
  String levelLabel(int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return 'Nivel $levelString';
  }

  @override
  String levelReached(int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return '¡Has llegado al nivel $levelString!';
  }

  @override
  String stageWithLevel(String stage, int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return '$stage (Nivel $levelString)';
  }

  @override
  String co2Saved(String amount) {
    return '$amount CO2e ahorrado';
  }

  @override
  String co2LifetimeAmount(String amount) {
    return '$amount, solo en tu total histórico';
  }

  @override
  String get co2LifetimeNote =>
      'Este ahorro abarca un año o más. Cuenta en tu total histórico, no en el ahorro de hoy.';

  @override
  String mascotName(String name) {
    return '$name';
  }

  @override
  String get mascotRename => 'Cambiar nombre';

  @override
  String mascotEvolution(int stage) {
    final intl.NumberFormat stageNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String stageString = stageNumberFormat.format(stage);

    return 'Etapa de evolución $stageString';
  }

  @override
  String get mascotSelectionTitle => 'Elige a tu compañero';

  @override
  String get mascotSelectionSubtitle =>
      '¡Este pequeño amigo crecerá contigo en tu camino hacia la sostenibilidad!';

  @override
  String get mascotNameLabel => 'Dale un nombre a tu compañero';

  @override
  String get mascotNameHint => 'Ej.: Brotecito, Hojita, Capullo...';

  @override
  String get mascotNameRequired => 'Introduce un nombre';

  @override
  String get mascotNameTooLong =>
      'El nombre no puede superar los 20 caracteres';

  @override
  String get mascotSelectionConfirm => '¡Crezcamos juntos!';

  @override
  String get evolutionTitle => '¡Evolución!';

  @override
  String get evolutionSubtitle => '¡Tu compañero se ha vuelto más fuerte!';

  @override
  String evolutionLearnedGiggle(String name) {
    return '¡$name ha aprendido a reírse!';
  }

  @override
  String evolutionLearnedSpores(String name) {
    return '¡$name ha aprendido a reírse y a soltar esporas!';
  }

  @override
  String evolutionLearnedFish(String name) {
    return '¡El pez de $name ya sabe nadar a toda velocidad!';
  }

  @override
  String get evolutionContinue => '¡Increíble!';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileStats => 'Estadísticas';

  @override
  String get profileTotalActions => 'Total de acciones';

  @override
  String get profileTotalCO2 => 'Total de CO2e ahorrado';

  @override
  String get profileMemberSince => 'Miembro desde';

  @override
  String profileMemberSinceDate(String date) {
    return 'Miembro desde $date';
  }

  @override
  String get profileCurrentStreak => 'Racha actual';

  @override
  String get profileLongestStreak => 'Racha más larga';

  @override
  String profileNextLevel(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return '$pointsString pts para el siguiente nivel';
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
      other: '$daysString días',
      one: '$daysString día',
    );
    return '$_temp0';
  }

  @override
  String profileEvolutionStage(int stage) {
    final intl.NumberFormat stageNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String stageString = stageNumberFormat.format(stage);

    return 'Etapa de evolución $stageString';
  }

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsNotifications => 'Notificaciones';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsHaptics => 'Respuesta háptica';

  @override
  String get settingsHapticsSubtitle =>
      'Vibra al registrar acciones y en las celebraciones';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsAccount => 'Cuenta';

  @override
  String get settingsSubscription => 'Suscripción';

  @override
  String get settingsAbout => 'Acerca de';

  @override
  String get settingsPrivacy => 'Política de privacidad';

  @override
  String get settingsTerms => 'Términos de servicio';

  @override
  String get subscriptionFree => 'Gratis';

  @override
  String get subscriptionPremium => 'Premium';

  @override
  String get subscriptionUpgrade => 'Pasar a Premium';

  @override
  String get categoryRecycling => 'Reciclaje';

  @override
  String get categoryTransport => 'Transporte';

  @override
  String get categoryFood => 'Alimentación';

  @override
  String get categoryEnergy => 'Energía';

  @override
  String get categoryConsumption => 'Consumo';

  @override
  String get categoryWater => 'Agua';

  @override
  String get categoryCommunity => 'Comunidad';

  @override
  String get categoryAdvocacy => 'Activismo';

  @override
  String get categoryLearning => 'Aprendizaje';

  @override
  String get errorGeneric => 'Algo ha ido mal. Inténtalo de nuevo.';

  @override
  String get loadingLabel => 'Cargando';

  @override
  String get startupFailed =>
      'Seed no ha podido iniciarse. Cierra la aplicación y vuelve a abrirla.';

  @override
  String get errorNetwork => 'Sin conexión a internet.';

  @override
  String get errorAuth => 'Error de autenticación. Inténtalo de nuevo.';

  @override
  String get errorOpenLink => 'No se ha podido abrir el enlace.';

  @override
  String get errorActionTooSoon => 'Espera unos segundos entre acciones.';

  @override
  String get errorActionRejected =>
      'No se ha podido registrar la acción. Espera unos segundos y vuelve a intentarlo. Si vuelve a fallar, comprueba que la fecha y la hora del dispositivo se ajustan automáticamente.';

  @override
  String errorSavingTooLarge(String limit) {
    return 'Un ahorro de más de $limit es demasiado grande para registrarlo como una sola acción. Comprueba las distancias y las cantidades.';
  }

  @override
  String get errorLogActionOffline =>
      'No se puede registrar una acción sin conexión. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get errorAuthEmailInUse =>
      'Ya existe una cuenta con este correo electrónico.';

  @override
  String get errorAuthInvalidEmail => 'Introduce un correo electrónico válido.';

  @override
  String get errorAuthOperationNotAllowed =>
      'Este método de inicio de sesión no está activado. Ponte en contacto con el soporte.';

  @override
  String get errorAuthWeakPassword =>
      'La contraseña es demasiado débil. Usa al menos 6 caracteres.';

  @override
  String get errorAuthUserDisabled =>
      'Esta cuenta ha sido desactivada. Ponte en contacto con el soporte.';

  @override
  String get errorAuthInvalidCredentials =>
      'Correo o contraseña incorrectos. Inténtalo de nuevo.';

  @override
  String get errorAuthUserMismatch =>
      'Esa es otra cuenta. Elige la cuenta que usas en Seed.';

  @override
  String get errorAuthRecentLogin =>
      'Por seguridad, cierra sesión, vuelve a iniciarla e inténtalo de nuevo.';

  @override
  String get errorAuthTooManyRequests =>
      'Demasiados intentos. Espera un momento e inténtalo de nuevo.';

  @override
  String get errorAuthNetwork =>
      'Error de red. Comprueba tu conexión a internet.';

  @override
  String get errorAuthSignInCancelled => 'Se ha cancelado el inicio de sesión.';

  @override
  String get errorAuthSignInOffline =>
      'No se puede iniciar sesión sin conexión. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get errorAuthAccountExistsWithDifferentCredential =>
      'Ya existe una cuenta con este correo que usa otro método de inicio de sesión.';

  @override
  String get errorAuthLinkExpired =>
      'Este enlace ha caducado. Solicita uno nuevo.';

  @override
  String get errorAuthLinkInvalid =>
      'Este enlace no es válido. Solicita uno nuevo.';

  @override
  String get buttonSave => 'Guardar';

  @override
  String get buttonCancel => 'Cancelar';

  @override
  String get buttonConfirm => 'Confirmar';

  @override
  String get buttonClose => 'Cerrar';

  @override
  String get buttonRetry => 'Reintentar';

  @override
  String get buttonContinue => 'Continuar';

  @override
  String get progressTitle => 'Progreso';

  @override
  String get progressGoalsToday => 'metas hoy';

  @override
  String get progressGoalReached => '¡Meta diaria alcanzada!';

  @override
  String get progressSunEmptyHint =>
      '¡Cumple tus metas para que crezca tu sol!';

  @override
  String get progressSetDailyGoal => 'Establece tu meta diaria';

  @override
  String get progressSetDailyGoalSubtitle =>
      '¿Cuántas acciones ecológicas quieres completar cada día?';

  @override
  String get progressStartJourney => 'Empezar mi camino';

  @override
  String get progressTargetDescriptionEasy =>
      'Un comienzo tranquilo. ¡Perfecto para principiantes!';

  @override
  String get progressTargetDescriptionModerate =>
      'Un desafío equilibrado, recomendado para la mayoría.';

  @override
  String get progressTargetDescriptionChallenge =>
      '¡Ambicioso! Te has propuesto marcar la diferencia.';

  @override
  String get progressTargetDescriptionExpert =>
      'Nivel experto. ¡La sostenibilidad es lo tuyo!';

  @override
  String get languageSettingsTitle => 'Idioma';

  @override
  String get languageSettingsDescription =>
      'Elige tu idioma preferido. La app se actualizará al instante.';

  @override
  String get languageSettingsNote =>
      'Parte del contenido de la biblioteca de acciones puede seguir en su idioma original.';

  @override
  String get languageNameEnglish => 'Inglés';

  @override
  String get languageNameSpanish => 'Español';

  @override
  String get languageNameJapanese => 'Japonés';

  @override
  String get languagePickerTitle => 'Elige tu idioma';

  @override
  String get languagePickerHint =>
      'Puedes cambiarlo cuando quieras en Ajustes.';

  @override
  String languageCurrentLabel(String language) {
    return 'Idioma: $language';
  }

  @override
  String settingsLanguageSubtitle(String language) {
    return '$language';
  }

  @override
  String get settingsAccountSubtitle => 'Correo, contraseña, eliminar cuenta';

  @override
  String get settingsAboutSubtitle => 'Versión, licencias, contacto';

  @override
  String get accountSettingsTitle => 'Cuenta';

  @override
  String get accountSettingsEmail => 'Correo electrónico';

  @override
  String get accountSettingsChangeEmail => 'Cambiar correo';

  @override
  String get accountSettingsChangePassword => 'Cambiar contraseña';

  @override
  String get accountSettingsYourData => 'Tus datos';

  @override
  String get accountSettingsExportData => 'Descargar mis datos';

  @override
  String get accountSettingsExportDataSubtitle =>
      'Una copia de todo lo que Seed guarda de tu cuenta';

  @override
  String get accountSettingsDeleteAccount => 'Eliminar cuenta';

  @override
  String get accountSettingsDeleteAccountWarning =>
      'Esta acción no se puede deshacer. Todos tus datos se eliminarán de forma permanente.';

  @override
  String get accountSettingsDeleteConfirmTitle => '¿Eliminar cuenta?';

  @override
  String get accountSettingsDeleteConfirmMessage =>
      '¿Seguro que quieres eliminar tu cuenta? Se eliminarán de forma permanente todos tus datos, incluidos tu mascota, tu historial de acciones y tu progreso.';

  @override
  String get accountSettingsDeleteConfirmButton => 'Eliminar mi cuenta';

  @override
  String get accountSettingsCurrentEmail => 'Correo actual';

  @override
  String get accountSettingsNewEmail => 'Nuevo correo';

  @override
  String get accountSettingsCurrentPassword => 'Contraseña actual';

  @override
  String get accountSettingsNewPassword => 'Nueva contraseña';

  @override
  String get accountSettingsConfirmNewPassword => 'Confirmar nueva contraseña';

  @override
  String get accountSettingsPasswordMismatch => 'Las contraseñas no coinciden';

  @override
  String get accountSettingsEmailUpdated => 'Correo actualizado correctamente';

  @override
  String get accountSettingsEmailLinkSent =>
      'Hemos enviado un enlace a tu nueva dirección de correo. Ábrelo para completar el cambio.';

  @override
  String get accountSettingsPasswordUpdated =>
      'Contraseña actualizada correctamente';

  @override
  String get accountSettingsReauthRequired =>
      'Vuelve a introducir tu contraseña para continuar';

  @override
  String get accountSettingsProfile => 'Perfil';

  @override
  String get accountSettingsDisplayName => 'Nombre para mostrar';

  @override
  String get accountSettingsNotSet => 'Sin establecer';

  @override
  String get accountSettingsDisplayNameUpdated =>
      'Nombre actualizado correctamente';

  @override
  String get accountSettingsDisplayNameRequired => 'Introduce un nombre';

  @override
  String get aboutSettingsTitle => 'Acerca de';

  @override
  String get aboutSettingsVersion => 'Versión';

  @override
  String get aboutSettingsLicenses => 'Licencias de código abierto';

  @override
  String get aboutSettingsPrivacy => 'Política de privacidad';

  @override
  String get aboutSettingsTerms => 'Términos de servicio';

  @override
  String get streakMilestoneTitle => '¡Increíble!';

  @override
  String streakMilestoneWeeks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¡Racha de $countString semanas!',
      one: '¡Racha de $countString semana!',
    );
    return '$_temp0';
  }

  @override
  String streakMilestoneDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '¡Has registrado acciones durante $countString días seguidos!';
  }

  @override
  String get streakMilestoneKeepGoing =>
      '¡Sigue así, lo estás haciendo genial!';

  @override
  String get streakMilestoneContinue => 'Continuar';

  @override
  String get streakBrokenTitle => 'Racha interrumpida';

  @override
  String get streakBrokenMessage =>
      '¡No te preocupes! Empieza una nueva racha hoy.';

  @override
  String get streakBrokenStartNew => 'Empezar una nueva racha';

  @override
  String get mascotGreetingWelcome => '¡Hola de nuevo!';

  @override
  String mascotGreetingStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¡Racha de $count días! Registra una acción para mantenerla.',
      one: '¡Racha de $count día! Registra una acción para mantenerla.',
    );
    return '$_temp0';
  }

  @override
  String get mascotGreetingNoStreak =>
      'Registra una acción para empezar una nueva racha.';

  @override
  String get mascotGreetingReturn => 'Me alegro de que estés aquí.';

  @override
  String mascotRemembersGoal(String goal) {
    return 'Recuerdo tu meta: «$goal»';
  }

  @override
  String mascotCheerLongestStreak(int count) {
    return '$count días: ¡tu racha más larga hasta ahora!';
  }

  @override
  String mascotCheerStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¡Racha de $count días!',
      one: '¡Racha iniciada!',
    );
    return '$_temp0';
  }

  @override
  String get sortLabel => 'Ordenar';

  @override
  String sortButtonTooltip(String option) {
    return 'Ordenar: $option';
  }

  @override
  String get sortShuffle => 'Aleatorio';

  @override
  String get sortAlphabeticalAZ => 'Nombre (A-Z)';

  @override
  String get sortAlphabeticalZA => 'Nombre (Z-A)';

  @override
  String get sortCo2HighToLow => 'CO2e (de mayor a menor)';

  @override
  String get sortCo2LowToHigh => 'CO2e (de menor a mayor)';

  @override
  String get sortPointsHighToLow => 'Puntos (de mayor a menor)';

  @override
  String get sortPointsLowToHigh => 'Puntos (de menor a mayor)';

  @override
  String get filterBySDG => 'Filtrar por ODS';

  @override
  String get allCategories => 'Todos';

  @override
  String get sdgYourImpact => 'Tu impacto';

  @override
  String sdgActionsLogged(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones registradas',
      one: '$countString acción registrada',
    );
    return '$_temp0';
  }

  @override
  String sdgCo2SavedForGoal(String amount) {
    return '$amount CO2e ahorrado para este objetivo';
  }

  @override
  String get sdgRelatedActions => 'Acciones relacionadas';

  @override
  String get sdgViewAllActions => 'Ver todo';

  @override
  String get sdgResources => 'Recursos';

  @override
  String get sdgLearnOnlyExplanation =>
      'Este objetivo aborda problemas sistémicos que requieren acción colectiva. Aunque no puedes registrar acciones diarias directamente, aprender sobre él te ayuda a entender el panorama completo y encontrar formas de contribuir.';

  @override
  String get sdgWaysToContribute => 'Formas de contribuir';

  @override
  String get sdgNoActionsYet =>
      'Aún no hay acciones registradas para este objetivo';

  @override
  String get learnOnlyBadge => 'Aprender';

  @override
  String get learnOnlyTitle => 'Conoce esta acción';

  @override
  String get learnOnlyDescription =>
      'Esta acción apoya objetivos de sostenibilidad más amplios. Aunque no se puede registrar directamente, aprender sobre ella te ayuda a entender el panorama completo.';

  @override
  String get learnOnlyRelatedSdgs => 'Objetivos relacionados';

  @override
  String get learnOnlyDismiss => 'Entendido';

  @override
  String get settingsAnalytics => 'Compartir datos de uso';

  @override
  String get settingsPrivacySection => 'Privacidad';

  @override
  String get settingsAnalyticsSubtitle =>
      'Ayuda a mejorar Seed compartiendo datos de uso anónimos';

  @override
  String get privacyPolicyTitle => 'Política de privacidad';

  @override
  String get termsOfServiceTitle => 'Términos de servicio';

  @override
  String legalLastUpdated(String date) {
    return 'Última actualización: $date';
  }

  @override
  String get eggDiscoveryTitle => '¡Un huevo misterioso!';

  @override
  String eggDiscoveryMessage(String mascotName) {
    return '¡Esta noche ha aparecido un huevo misterioso junto a $mascotName!';
  }

  @override
  String get eggDiscoverySubtitle =>
      'Registra acciones todos los días durante 7 días para que eclosione.';

  @override
  String eggDaysLeftHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Registra acciones $count días más para que tu huevo eclosione.',
      one: 'Registra acciones $count día más para que tu huevo eclosione.',
    );
    return '$_temp0 Si te saltas un día, la cuenta empieza de nuevo.';
  }

  @override
  String eggHatchesIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tu huevo eclosionará dentro de $count días.',
      one: 'Tu huevo eclosionará dentro de $count día.',
    );
    return '$_temp0';
  }

  @override
  String get eggStreakResetMessage =>
      'Te has saltado un día, así que la cuenta de tu huevo ha vuelto a empezar.';

  @override
  String speciesUnlockHint(int level) {
    return 'Cuando un compañero llega al nivel $level, encuentras un huevo. De él eclosiona un nuevo compañero.';
  }

  @override
  String get eggDiscoveryDismiss => '¡Qué emocionante!';

  @override
  String get eggHatchingTitle => '¡Está eclosionando!';

  @override
  String get eggHatchingNamePrompt => 'Dale un nombre a tu nuevo compañero';

  @override
  String get eggHatchingConfirm => '¡Bienvenido!';

  @override
  String eggProgressLabel(int current, int total) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Día $currentString/$totalString';
  }

  @override
  String get mascotCollectionTitle => 'Mis mascotas';

  @override
  String get mascotSwitchConfirm => '¿Cambiar mascota?';

  @override
  String mascotSwitchConfirmBody(String name) {
    return '¿Cambiar a $name?';
  }

  @override
  String get switchMascotButton => 'Cambiar';

  @override
  String get actionScienceTooltip => 'Acerca de esta acción';

  @override
  String get maxEvolutionTitle => '¡Evolución máxima!';

  @override
  String get maxEvolutionSubtitle =>
      '¡Tu compañero ha alcanzado su máximo potencial!';

  @override
  String get maxEvolutionEggHint =>
      '¡Cuida tu huevo para descubrir un nuevo compañero!';

  @override
  String get maxEvolutionSwitchHint =>
      'Tu compañero ya ha crecido del todo. ¡Elige otro en Mis mascotas y ayúdale a crecer!';

  @override
  String get sdgAboutGoal => 'Acerca de este objetivo';

  @override
  String get sdgViewTargets => 'Ver metas';

  @override
  String get sdgTargetsTitle => 'Metas de la ONU';

  @override
  String get notifDailyReminder => 'Recordatorio del desafío diario';

  @override
  String get notifDailyReminderSubtitle =>
      'Un aviso si el eco-dato de hoy sigue bloqueado';

  @override
  String get notifReminderTime => 'Hora del recordatorio';

  @override
  String get notifReminderTitle => 'El eco-dato de hoy te espera';

  @override
  String get notifReminderBody =>
      'Completa el desafío de hoy para desbloquearlo.';

  @override
  String get notifActionReminders => 'Recordatorios de acciones';

  @override
  String get notifActionRemindersSubtitle =>
      'Los recordatorios que creas en las acciones';

  @override
  String get notifActionReminderBody =>
      'Tu recordatorio de hoy. Toca para registrarlo cuando lo hayas hecho.';

  @override
  String get notifStyle => 'Estilo de las notificaciones';

  @override
  String get notifStyleSubtitle =>
      'Sonido, vibración y banners, en los ajustes del teléfono';

  @override
  String get notifBlocked =>
      'Las notificaciones de Seed están desactivadas. Actívalas en los ajustes del teléfono.';

  @override
  String get notifBlockedTitle => 'Las notificaciones están bloqueadas';

  @override
  String get notifBlockedSubtitle =>
      'Toca para permitirlas en los ajustes del teléfono';

  @override
  String get notifOpenSettings => 'Abrir ajustes';

  @override
  String get reminderSheetTitle => 'Recuérdamelo';

  @override
  String get reminderSetTooltip => 'Crear recordatorio';

  @override
  String get reminderEditTooltip => 'Editar recordatorio';

  @override
  String get reminderPausedTooltip =>
      'Editar recordatorio (los recordatorios de acciones están desactivados)';

  @override
  String get reminderDays => 'Días';

  @override
  String get reminderForever => 'Siempre';

  @override
  String get reminderRepeat => 'Número de veces';

  @override
  String reminderRepeatCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString veces',
      one: '1 vez',
    );
    return '$_temp0';
  }

  @override
  String get reminderFewer => 'Menos veces';

  @override
  String get reminderMore => 'Más veces';

  @override
  String reminderLastDay(String date) {
    return 'Último recordatorio: $date';
  }

  @override
  String get reminderSaved => 'Recordatorio guardado';

  @override
  String reminderLimit(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Puedes tener hasta $maxString recordatorios de acciones.';
  }

  @override
  String reminderSummary(String days, String time, int hour) {
    final intl.NumberFormat hourNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String hourString = hourNumberFormat.format(hour);

    String _temp0 = intl.Intl.pluralLogic(
      hour,
      locale: localeName,
      other: 'a las',
      one: 'a la',
    );
    return '$days $_temp0 $time';
  }

  @override
  String reminderSummaryUntil(String days, String time, int hour, String date) {
    final intl.NumberFormat hourNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String hourString = hourNumberFormat.format(hour);

    String _temp0 = intl.Intl.pluralLogic(
      hour,
      locale: localeName,
      other: 'a las',
      one: 'a la',
    );
    return '$days $_temp0 $time, hasta el $date';
  }

  @override
  String get reminderDaySeparator => ', ';

  @override
  String get reminderManage => 'Gestionar';

  @override
  String get remindersTitle => 'Recordatorios';

  @override
  String get reminderManageTitle => 'Gestionar recordatorios';

  @override
  String get reminderManageSubtitle =>
      'Desafío diario y recordatorios de acciones';

  @override
  String reminderListIntro(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Crea un recordatorio con la campana de cualquier acción, hasta $maxString. Toca uno para cambiarlo o eliminarlo.';
  }

  @override
  String get reminderListEmpty => 'Aún no tienes recordatorios de acciones.';

  @override
  String get reminderEveryDay => 'Todos los días';

  @override
  String get settingsPreferences => 'Preferencias';

  @override
  String settingsVersionFormat(String version) {
    return 'Versión $version';
  }

  @override
  String get settingsErrorLoading => 'Error al cargar los ajustes';

  @override
  String get settingsSupport => 'Soporte';

  @override
  String get settingsFeedback => 'Enviar comentarios';

  @override
  String get settingsFeedbackSubtitle =>
      'Informa de un error o cuéntanos tu opinión';

  @override
  String get aboutLegal => 'Legal';

  @override
  String get aboutFooterSdg =>
      'Seed ayuda a registrar acciones sostenibles alineadas con los Objetivos de Desarrollo Sostenible de la ONU.';

  @override
  String get aboutFooterMade => 'Hecho con cariño para nuestro planeta.';

  @override
  String get aboutSdgIconsCredit => 'Iconos de los ODS: Naciones Unidas';

  @override
  String get aboutFactSources => 'Fuentes';

  @override
  String get aboutSubtitleTracker =>
      'Seed - Seguimiento de hábitos sostenibles';

  @override
  String get feedbackTitle => 'Enviar comentarios';

  @override
  String get feedbackCategoryLabel => 'Categoría';

  @override
  String get feedbackCategoryBug => 'Informe de error';

  @override
  String get feedbackCategoryFeature => 'Sugerencia de función';

  @override
  String get feedbackCategoryGeneral => 'Comentarios generales';

  @override
  String get feedbackDescriptionLabel => 'Escribe tu comentario';

  @override
  String get feedbackDescriptionHint => 'Cuéntanos lo que piensas...';

  @override
  String get feedbackMetadataNote =>
      'Para ayudarnos a investigar, se incluye esta información: versión de la app, dispositivo y sistema operativo, idioma y tu ID de cuenta.';

  @override
  String feedbackMetaAppVersion(String version) {
    return 'App v$version';
  }

  @override
  String get feedbackSubmit => 'Enviar comentarios';

  @override
  String get feedbackThanks => '¡Gracias por tus comentarios!';

  @override
  String get feedbackMailFailed =>
      'No se ha podido abrir tu app de correo. Inténtalo de nuevo.';

  @override
  String get mascotEvolutionTimeline => 'Etapas de evolución';

  @override
  String get mascotNextEvolution => 'Próxima evolución';

  @override
  String get mascotStatsTitle => 'Nuestra historia';

  @override
  String get mascotStatBirthday => 'Cumpleaños';

  @override
  String get mascotStatDaysTogether => 'Días juntos';

  @override
  String get mascotStatCo2Together => 'CO2e ahorrado juntos';

  @override
  String mascotLevelShort(int level) {
    final intl.NumberFormat levelNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String levelString = levelNumberFormat.format(level);

    return 'Nv $levelString';
  }

  @override
  String mascotLevelsToGo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString niveles restantes',
      one: '$countString nivel restante',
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

    return 'Nivel $currentString / $maxString';
  }

  @override
  String get homeExploreGoals => 'Descubre los ODS';

  @override
  String get homeExploreGoalsSubtitle =>
      'Toca para conocer los Objetivos de Desarrollo Sostenible de la ONU';

  @override
  String get homeLearnMore => 'Más información en UN.org';

  @override
  String get homePoints => 'Puntos';

  @override
  String get myGoalTitle => 'Mi meta';

  @override
  String get myGoalEmptyPrompt =>
      'Toca para establecer tu meta de sostenibilidad';

  @override
  String get myGoalUpdated => 'Meta actualizada correctamente';

  @override
  String get goalPickerTitle => 'Elige tu meta';

  @override
  String get goalPickerCustomOption => 'Escribe la tuya';

  @override
  String get goalPickerCustomHint => 'Mi meta es...';

  @override
  String get personalGoalReduceFlights =>
      'Reducir los vuelos de larga distancia';

  @override
  String get personalGoalPlantBased => 'Comer más platos vegetales';

  @override
  String get personalGoalLessPlastic => 'Eliminar el plástico de un solo uso';

  @override
  String get personalGoalWalkBike => 'Ir a pie o en bici en vez de en coche';

  @override
  String get personalGoalLessFoodWaste => 'Tirar menos comida';

  @override
  String get personalGoalBuyLess => 'Comprar menos y reutilizar más';

  @override
  String get personalGoalInspireOthers =>
      'Animar a amigos y familiares a actuar';

  @override
  String get personalGoalSaveWorld => 'Salvar el mundo';

  @override
  String sdgGoalNumber(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Objetivo $numberString';
  }

  @override
  String sdgGoalNumberTitle(int number, String title) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Objetivo $numberString: $title';
  }

  @override
  String get sdgProgressChart => 'Progreso mundial';

  @override
  String get sdgProgressChartHint => 'Toca para ampliar';

  @override
  String get sdgBadge => 'ODS de la ONU';

  @override
  String get buttonDelete => 'Eliminar';

  @override
  String get buttonSkip => 'Omitir';

  @override
  String get authWelcomeBack => 'Hola de nuevo';

  @override
  String get authWelcomeNew => 'Te damos la bienvenida a Seed';

  @override
  String get authSignInSubtitle =>
      'Inicia sesión para continuar tu camino sostenible';

  @override
  String get authSignIn => 'Iniciar sesión';

  @override
  String get authOrContinueWith => 'o continúa con';

  @override
  String get authNoAccount => '¿No tienes cuenta?';

  @override
  String get authCreateAccount => 'Crear cuenta';

  @override
  String get authCreateAccountSubtitle => 'Empieza hoy tu camino sostenible';

  @override
  String get authOrSignUpWith => 'o regístrate con';

  @override
  String get authHaveAccount => '¿Ya tienes cuenta?';

  @override
  String get authAgreePrefix => 'Acepto los ';

  @override
  String get authAgreeAnd => ' y la ';

  @override
  String get authAcceptTermsError =>
      'Debes aceptar los Términos de servicio y la Política de privacidad';

  @override
  String get authForgotPasswordTitle => 'Restablecer contraseña';

  @override
  String get authForgotPasswordHint => 'Introduce tu correo electrónico';

  @override
  String get authForgotPasswordSend => 'Enviar';

  @override
  String get authForgotPasswordSent =>
      'Si existe una cuenta con este correo, se ha enviado un enlace para restablecer la contraseña.';

  @override
  String get authVerifyEmailTitle => 'Verificar correo';

  @override
  String get authCheckEmail => 'Revisa tu correo';

  @override
  String get authVerificationSentTo =>
      'Hemos enviado un enlace de verificación a:';

  @override
  String get authVerifyInstructions =>
      'Abre el enlace del correo para verificar tu cuenta y, después, vuelve aquí y toca el botón de abajo. ¿No te ha llegado? Revisa la carpeta de spam.';

  @override
  String get authChecking => 'Verificando...';

  @override
  String get authVerifiedButton => 'Ya he verificado mi correo';

  @override
  String get authVerificationSent => '¡Correo de verificación enviado!';

  @override
  String get authResendEmail => 'Reenviar correo';

  @override
  String get authDifferentEmail => 'Usar otro correo';

  @override
  String get authEmailVerified =>
      '¡Correo verificado! ¡Te damos la bienvenida a Seed!';

  @override
  String get authEmailNotVerified =>
      'El correo aún no está verificado. Revisa tu bandeja de entrada y abre el enlace de verificación.';

  @override
  String get authValidationEmailRequired => 'Introduce tu correo';

  @override
  String get authValidationEmailInvalid => 'Introduce un correo válido';

  @override
  String get authValidationPasswordRequired => 'Introduce tu contraseña';

  @override
  String get authValidationPasswordShort =>
      'La contraseña debe tener al menos 6 caracteres';

  @override
  String get authValidationConfirmRequired => 'Confirma tu contraseña';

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

    return 'Etapa $stageString';
  }

  @override
  String get dayDetailActions => 'Acciones';

  @override
  String get dayDetailNoActions => 'No hay acciones registradas este día';

  @override
  String get dayDetailFactLocked => 'Ningún eco-dato desbloqueado este día';

  @override
  String get ecoFactTitle => 'Eco-dato del día';

  @override
  String get ecoFactDidYouKnow => '¿Sabías que...?';

  @override
  String get ecoFactSource => 'Fuente';

  @override
  String get sourcesPageLink => 'Ver la cita y la fuente en nuestra web';

  @override
  String get sourceNotesPageLink =>
      'Ver las notas sobre las fuentes en nuestra web';

  @override
  String get ecoFactSourceSays => 'La fuente dice';

  @override
  String quoted(String text) {
    return '«$text»';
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
      '¡Completa el desafío de hoy para desbloquear este dato!';

  @override
  String get ecoFactLockedAction => 'Ir al desafío de hoy';

  @override
  String get ecoFactInboxTitle => 'Bandeja de entrada';

  @override
  String get ecoFactInboxEmpty =>
      'Aún no hay correo. Completa el desafío de hoy para recibir tu primer eco-dato.';

  @override
  String get ecoFactInboxLockedSubject => 'Eco-dato bloqueado';

  @override
  String get ecoFactCategoryComparison => 'Comparación';

  @override
  String get ecoFactCategoryIndividual => 'Impacto individual';

  @override
  String get ecoFactCategoryMythBuster => 'Desmontando mitos';

  @override
  String get ecoFactCategoryNatureWonder => 'Maravilla natural';

  @override
  String get ecoFactCategoryPositiveNews => 'Noticia positiva';

  @override
  String get challengeDialogTitle => 'Desafío de hoy';

  @override
  String get challengeDialogLater => 'Más tarde';

  @override
  String get challengeDialogLogAction => 'Registrar acción';

  @override
  String get challengeTabLabel => 'Desafío';

  @override
  String get challengeCompleted => '¡Completado!';

  @override
  String get challengeNotCompleted => 'Aún sin completar';

  @override
  String get challengeSeeFact => 'Ver el eco-dato de hoy';

  @override
  String get challengeOverline => 'Desafío diario';

  @override
  String challengeLogAction(String action) {
    return 'Registra «$action» para desbloquear el eco-dato de hoy';
  }

  @override
  String challengeAnyActionCounts(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'recycling': 'Vale cualquier acción de reciclaje',
      'transport': 'Vale cualquier acción de transporte',
      'food': 'Vale cualquier acción de alimentación',
      'energy': 'Vale cualquier acción de energía',
      'consumption': 'Vale cualquier acción de consumo',
      'water': 'Vale cualquier acción relacionada con el agua',
      'community': 'Vale cualquier acción comunitaria',
      'advocacy': 'Vale cualquier acción de activismo',
      'other': 'Vale cualquier acción de esta categoría',
    });
    return '$_temp0';
  }

  @override
  String challengeLogAnyAction(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'recycling':
          'Registra una acción de reciclaje para desbloquear el eco-dato de hoy',
      'transport':
          'Registra una acción de transporte para desbloquear el eco-dato de hoy',
      'food':
          'Registra una acción de alimentación para desbloquear el eco-dato de hoy',
      'energy':
          'Registra una acción de energía para desbloquear el eco-dato de hoy',
      'consumption':
          'Registra una acción de consumo para desbloquear el eco-dato de hoy',
      'water':
          'Registra una acción relacionada con el agua para desbloquear el eco-dato de hoy',
      'community':
          'Registra una acción comunitaria para desbloquear el eco-dato de hoy',
      'advocacy':
          'Registra una acción de activismo para desbloquear el eco-dato de hoy',
      'other': 'Registra una acción para desbloquear el eco-dato de hoy',
    });
    return '$_temp0';
  }

  @override
  String challengeStreakDays(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Racha de desafíos: $daysString días',
      one: 'Racha de desafíos: $daysString día',
    );
    return '$_temp0';
  }

  @override
  String challengeMultiDayProgress(int current, int target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return 'Día $currentString de $targetString';
  }

  @override
  String get challengeCompletedSnackbar =>
      '¡Desafío completado! ¡Eco-dato desbloqueado!';

  @override
  String get challengesScreenTitle => 'Desafíos de varios días';

  @override
  String get challengeStart => 'Iniciar desafío';

  @override
  String get challengeStartConfirm => '¿Iniciar este desafío?';

  @override
  String get challengeActive => 'Activo';

  @override
  String get challengeCompletedBadge => 'Completado';

  @override
  String get challengeAvailable => 'Disponible';

  @override
  String get challengeAbandon => 'Abandonar';

  @override
  String get challengeAbandonConfirm =>
      '¿Abandonar este desafío? Se perderá el progreso.';

  @override
  String challengeDays(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$daysString días',
      one: '$daysString día',
    );
    return '$_temp0';
  }

  @override
  String get challengeAnyCategory => 'Cualquier categoría';

  @override
  String get challengeLocked => 'Bloqueado';

  @override
  String get progressCalendarTab => 'Calendario';

  @override
  String calendarDayLabel(String date, int count, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count acciones registradas',
      one: '1 acción registrada',
    );
    return '$date. $_temp0. Meta diaria: $target.';
  }

  @override
  String get ecoDexTab => 'Eco-Dex';

  @override
  String get impactTab => 'Impacto';

  @override
  String get periodToday => 'Hoy';

  @override
  String get periodThisWeek => 'Semana';

  @override
  String get periodThisMonth => 'Mes';

  @override
  String get periodAllTime => 'Total';

  @override
  String get co2SavedToday => 'CO2e ahorrado hoy';

  @override
  String get co2SavedThisWeek => 'CO2e ahorrado esta semana';

  @override
  String get co2SavedThisMonth => 'CO2e ahorrado este mes';

  @override
  String get co2SavedAllTime => 'CO2e ahorrado en total';

  @override
  String comparisonVsYesterday(String percent) {
    return '$percent% frente a ayer';
  }

  @override
  String comparisonVsLastWeek(String percent) {
    return '$percent% frente a la semana pasada';
  }

  @override
  String comparisonVsLastMonth(String percent) {
    return '$percent% frente al mes pasado';
  }

  @override
  String trendChartTitle(int days) {
    return 'Tendencia diaria, últimos $days días';
  }

  @override
  String get trendChartAverageLabel => 'media';

  @override
  String get trendChartTrendLabel => 'tendencia';

  @override
  String get trendChartAxisNote =>
      'kg CO2e al día. Cada escalón es 10 veces más, y los días de menos de 10 g quedan abajo.';

  @override
  String trendChartSemantics(int days, String average, String peak) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'CO2e ahorrado al día durante $days días',
      one: 'CO2e ahorrado en 1 día',
    );
    return '$_temp0. Media de $average al día; máximo, $peak.';
  }

  @override
  String categoryChartTitle(int days) {
    return 'Por categoría, últimos $days días';
  }

  @override
  String get categoryOther => 'Otros';

  @override
  String get equivalentToHeader => 'Equivale a';

  @override
  String get equivTreesLabel => 'árboles durante 10 años';

  @override
  String get equivCarKmLabel => 'km no recorridos';

  @override
  String get equivPhoneChargesLabel => 'cargas de móvil';

  @override
  String get equivBurgersLabel => 'hamburguesas de ternera';

  @override
  String get impactInfoTooltip => 'Cómo lo calculamos';

  @override
  String get impactInfoTitle => 'Cómo lo calculamos';

  @override
  String get impactInfoIntro =>
      'Convertimos el CO2e que has ahorrado en comparaciones cotidianas. Las cifras son orientativas: usamos medias mundiales, del Reino Unido y de EE. UU., y mezclamos CO2 con CO2 equivalente (metano, electricidad, ciclo de vida alimentario), así que tu impacto real depende de la red eléctrica local y la cadena de suministro. Algunas acciones se solapan: por ejemplo, un «Día 100% vegano» y un «Evitar la carne de vacuno» el mismo día pueden contar dos veces el mismo ahorro. Lo aceptamos para que registrar sea sencillo, así que tu total puede ser mayor que tu ahorro real.';

  @override
  String get impactInfoFormulaLabel => 'Fórmula';

  @override
  String get impactInfoSourceLabel => 'Fuente';

  @override
  String get equivTreesExplainer =>
      'CO2 que absorbe un plantón de árbol urbano en sus primeros 10 años tras la plantación. Es una media de EE. UU. para árboles de crecimiento medio que tiene en cuenta los plantones que no sobreviven (según US EPA).';

  @override
  String get equivCarKmExplainer =>
      'Emisiones por kilómetro de un coche de gasolina medio del Reino Unido, incluidas las de producir y transportar su combustible (DESNZ 2026).';

  @override
  String get equivPhoneChargesExplainer =>
      'CO2e de la electricidad de red necesaria para cargar por completo un móvil corriente (0,019 kWh, US EPA), según el mix eléctrico medio mundial (458 g CO2e por kWh, Ember, 2025). La misma carga emite menos en una red más limpia y más en una red dependiente del carbón.';

  @override
  String get equivBurgersExplainer =>
      'Emisiones de los 113 g de carne de ternera de una hamburguesa, desde la ganadería hasta el comercio. El mismo peso de pollo emite unas 7 veces menos. El mismo peso de alubias o lentejas secas emite unas 40 veces menos.';

  @override
  String equivFormulaTemplate(String factor) {
    return 'g ahorrados / $factor';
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

    return '$discoveredString / $totalString descubiertos';
  }

  @override
  String get ecoDexLocked => 'Por descubrir';

  @override
  String get ecoDexViewSource => 'Ver fuente';

  @override
  String ecoDexAchievement(String hint) {
    return 'Logro: $hint';
  }

  @override
  String get ecoDexNewDiscovery => '¡Nuevo descubrimiento en el Eco-Dex!';

  @override
  String get ecoDexNextUp => 'Próximos';

  @override
  String get ecoDexDiscoveryTitle => '¡Logro desbloqueado!';

  @override
  String ecoDexEntryTitle(String name) {
    return 'Eco-Dex: $name';
  }

  @override
  String get ecoDexDiscoveryAcknowledge => '¡Genial!';

  @override
  String ecoDexDiscoveryMoreQueued(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString más pendientes';
  }

  @override
  String get ecoDexEmptyHint =>
      'Registra tu primera acción para hacer tu primer descubrimiento.';

  @override
  String get ecoDexInfoTooltip => 'Acerca del Eco-Dex';

  @override
  String get ecoDexInfoTitle => 'Acerca del Eco-Dex';

  @override
  String get ecoDexInfoBody =>
      'El Eco-Dex es tu enciclopedia de datos sobre nuestro planeta. Las entradas se desbloquean automáticamente al usar Seed: registrar acciones, ahorrar CO2e, mantener rachas, completar desafíos y leer eco-datos. Toca una tarjeta bloqueada para ver una pista sobre cómo descubrirla, y toca una entrada descubierta para leer su dato completo. Los descubrimientos no dan puntos: cada uno te recompensa con conocimiento.';

  @override
  String get transportCalculatorTitle => 'Transporte';

  @override
  String get calculatorsSheetTitle => 'Calculadoras';

  @override
  String get calculatorHomeEnergy => 'Energía del hogar';

  @override
  String get exploreTitle => 'Explorar';

  @override
  String get explorePlayHeader => 'Aprende y juega';

  @override
  String get exploreTransportSubtitle =>
      'Dos rutas, cualquier combinación de medios';

  @override
  String get exploreFoodSubtitle => 'Dos platos, ingrediente por ingrediente';

  @override
  String get exploreEnergySubtitle => 'Dos rutinas, de la ducha a la secadora';

  @override
  String get exploreEnergyRankedSubtitle =>
      'Hábitos cotidianos ordenados por energía';

  @override
  String get exploreQuizSubtitle => '¿Cuál emite más CO2e?';

  @override
  String get mascotLinkTitle => 'Tu mascota';

  @override
  String get transportJourneyEmpty =>
      'Añade un tramo para crear tu trayecto y ver su huella de CO2e.';

  @override
  String get transportAddLeg => 'Añadir tramo';

  @override
  String get transportEditLeg => 'Editar tramo';

  @override
  String get transportSelectMode => 'Elige un medio de transporte';

  @override
  String get transportChangeMode => 'Cambiar';

  @override
  String get transportDistanceLabel => 'Distancia (km)';

  @override
  String get transportDistanceInvalid =>
      'Introduce una distancia superior a 0 km';

  @override
  String get transportDistanceEstimateNote =>
      'Estimación a partir de la ubicación de las ciudades. Ajústala a tu ruta.';

  @override
  String get transportDistanceUnknown => 'Desconocida';

  @override
  String transportFlightBandNote(String band) {
    return 'Esta ruta se considera «$band», para que un trayecto corto nunca se calcule como un vuelo de larga distancia.';
  }

  @override
  String get transportOccupantsLabel => 'Personas en el vehículo';

  @override
  String get transportOccupantsAdd => 'Añadir una persona';

  @override
  String get transportOccupantsRemove => 'Quitar una persona';

  @override
  String transportOccupantsSemantic(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Personas en el vehículo: $countString';
  }

  @override
  String get transportTotalLabel => 'Total';

  @override
  String get transportRemoveLeg => 'Eliminar tramo';

  @override
  String get transportFromCity => 'Ciudad de origen';

  @override
  String get transportToCity => 'Ciudad de destino';

  @override
  String get transportCityPrefillHint =>
      'Elige dos ciudades para estimar las distancias.';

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
      other: '$countString personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String transportModeFactorPerPassenger(int grams) {
    final intl.NumberFormat gramsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String gramsString = gramsNumberFormat.format(grams);

    return '$gramsString g CO2e por km';
  }

  @override
  String transportModeFactorPerVehicle(int grams) {
    final intl.NumberFormat gramsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String gramsString = gramsNumberFormat.format(grams);

    return '$gramsString g CO2e por vehículo y km';
  }

  @override
  String get transportGroupActive => 'A pie y en bici';

  @override
  String get transportGroupMicro => 'Micromovilidad';

  @override
  String get transportGroupCar => 'Coche y moto';

  @override
  String get transportGroupBus => 'Autobús y autocar';

  @override
  String get transportGroupTaxi => 'Taxi';

  @override
  String get transportGroupRail => 'Tren';

  @override
  String get transportGroupWater => 'Barco';

  @override
  String get transportGroupAir => 'Avión';

  @override
  String get transportGroupHighImpact => 'Alto impacto';

  @override
  String get transportModeScienceTooltip => 'Acerca de este factor';

  @override
  String get transportBasisEvGrid =>
      'Red eléctrica media mundial; varía según tu electricidad';

  @override
  String get transportBasisJetRf =>
      'Incluye el mismo recargo por efectos distintos del CO2 (forzamiento radiativo) que los vuelos';

  @override
  String get transportBasisHelicopter =>
      'Incluye el mismo recargo por efectos distintos del CO2 (forzamiento radiativo) que los vuelos, pero no las emisiones del suministro de combustible';

  @override
  String get transportBasisShinkansen =>
      'Shinkansen: cifra del operador, solo CO2, sin las emisiones del suministro de combustible';

  @override
  String get transportBasisZeroDirect => '0 emisiones directas';

  @override
  String get transportBasisElectricityOnly => 'Solo electricidad';

  @override
  String get transportComparisonTitle => 'Comparar trayectos';

  @override
  String get transportAddToComparison => 'Añadir como opción';

  @override
  String get calculatorStagedOptions => 'Opciones a comparar';

  @override
  String get calculatorRemoveOption => 'Quitar esta opción';

  @override
  String calculatorEntryPreview(String amount) {
    return 'Esto añade $amount CO2e';
  }

  @override
  String get co2eDefinitionTitle => '¿Qué es el CO2e?';

  @override
  String get co2eDefinitionBody =>
      'El CO2e cuenta el metano y otros gases de efecto invernadero como su equivalente en CO2, para que una hamburguesa y un vuelo se comparen en igualdad de condiciones.';

  @override
  String get calculatorOptionA => 'Opción A';

  @override
  String get calculatorOptionB => 'Opción B';

  @override
  String calculatorOptionNamed(String option, String item) {
    return '$option ($item)';
  }

  @override
  String get calculatorDropHint =>
      'Arrastra o toca un elemento de abajo para añadirlo';

  @override
  String get calculatorAddToA => 'Añadir a A';

  @override
  String get calculatorAddToB => 'Añadir a B';

  @override
  String get calculatorBrowseAll => 'Ver todo';

  @override
  String get transportColumnEmptyHint =>
      'Toca «Añadir tramo» para empezar este trayecto';

  @override
  String get calculatorNeedBothOptions =>
      'Crea ambas opciones para compararlas';

  @override
  String get calculatorSameEmissions =>
      'Ambas opciones tienen las mismas emisiones, así que no hay ahorro que registrar';

  @override
  String get calculatorNoVerdict => 'Aquí no hay ganador';

  @override
  String get calculatorRemoveEntry => 'Quitar';

  @override
  String get scienceNotesHeading => 'Cómo se calcula';

  @override
  String get scienceSourcesHeading => 'Fuentes';

  @override
  String scienceAccessed(String date) {
    return 'Consultado el $date';
  }

  @override
  String transportComparisonFull(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Comparación completa ($maxString opciones)';
  }

  @override
  String transportOptionStaged(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Opción $countString añadida';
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

    return '$label emite $amount CO2e menos que $worse ($percentString% menos)';
  }

  @override
  String transportVerdictTooClose(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'Estos trayectos están a menos del $percentString% uno de otro. Los factores son medias de cada medio, así que una diferencia tan pequeña puede desaparecer en un viaje real. Arriba tienes ambos totales, sin declarar un ganador.';
  }

  @override
  String get transportDifferentLengthsNote =>
      'Un trayecto es más del doble de largo que el otro. El resultado solo es útil si ambos van al mismo lugar.';

  @override
  String transportComparisonTreesEquiv(String count) {
    return 'Equivale a lo que absorben unos $count plantones de árbol urbano en sus primeros 10 años';
  }

  @override
  String get transportMethodologyTitle => 'Metodología y fuentes';

  @override
  String transportMethodologyBody(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'Cada cifra de esta herramienta es una estimación con fines educativos, trazable a las fuentes indicadas abajo.\n\n### Qué se cuenta\nCombustible y energía con base de ciclo de vida: el combustible que queman los motores más las emisiones de producir y transportar ese combustible (del pozo al tanque). Los coches eléctricos, las bicis y los patinetes eléctricos, el metro, el tranvía y el tren internacional cuentan su electricidad con el factor de red de ciclo de vida de esta herramienta. El tren nacional hace lo mismo con sus trenes eléctricos y cuenta sus trenes diésel con su parte del pozo al tanque. Los helicópteros y el Shinkansen cuentan solo las emisiones directas, porque las cifras en las que se basan no incluyen el suministro de combustible. Se excluyen la fabricación de vehículos y las infraestructuras. Caminar e ir en bici cuentan como cero por convención: las calorías que gastas quedan fuera, ya que no tienen por qué añadirse a una dieta normal.\n\n### Ocupación\nLos coches y taxis se miden por vehículo, así que su huella se divide entre las personas a bordo. Autobuses, trenes y vuelos ya se miden por pasajero, con una ocupación típica.\n\n### Vuelos y forzamiento radiativo\nLos aviones calientan el clima más allá de su CO2 mediante estelas y efectos de gran altitud. Según DESNZ 2026, los factores de vuelos, jets privados y helicópteros incluyen un recargo de 1,7 (estimación central) sobre el CO2 de quemar el combustible. La parte de suministro de combustible no lleva recargo. Los jets privados y los helicópteros llevan el mismo recargo. El factor del helicóptero no incluye el suministro de combustible, así que queda bajo frente al del jet privado.\n\n### Medios eléctricos y la red\nLos coches eléctricos, las bicis y los patinetes eléctricos y los trenes eléctricos no emiten nada por el tubo de escape; su huella proviene de generar la electricidad. Esta herramienta usa una red media mundial de $gridString g CO2e por kWh, que varía mucho según el país y la hora, así que tu cifra real puede ser mayor o menor.\n\n### Medias, no tu trayecto exacto\nLos factores son medias por categoría, no tu vehículo, ruta o estilo de conducción concretos. Úsalos para comparar opciones, no para una contabilidad precisa del carbono.\n\n### Diferencias mínimas\nAlgunos medios están muy cerca: el tren nacional y el metro, por ejemplo, están a menos de 2 gramos y su orden puede cambiar entre revisiones anuales de factores. Cuando dos trayectos en medios distintos están a menos del 20% uno de otro, esta herramienta no declara un ganador.\n\n### Qué factor de vuelo se usa\nDESNZ define sus factores de vuelo según la geografía del Reino Unido. Esta herramienta los aplica por distancia en todos los países. Un vuelo usa la cifra de vuelo nacional hasta 434 km y la de corta distancia a partir de 1.484 km. Son las distancias medias de DESNZ para los vuelos nacionales y los de corta distancia. Entre ambas, la cifra pasa de una a otra en línea recta. Por encima de 3.700 km, un vuelo usa la cifra de larga distancia.';
  }

  @override
  String get transportLogChoiceTitle => '¿Eliges la opción más ecológica?';

  @override
  String transportLogChoiceBody(String amount) {
    return 'Registra esto como una acción de transporte y acumula los $amount CO2e que evitas al elegir la opción de menor huella.';
  }

  @override
  String transportLogChoiceCta(String label) {
    return 'Registrar $label como mi elección de hoy';
  }

  @override
  String transportChoiceLoggedMessage(String amount, int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other:
          'Registrado. Has acumulado $amount CO2e y has ganado $pointsString puntos.',
      one: 'Registrado. Has acumulado $amount CO2e y has ganado 1 punto.',
    );
    return '$_temp0';
  }

  @override
  String transportCustomActionName(String greener, String worse) {
    return 'Elegí $greener en vez de $worse';
  }

  @override
  String get transportChoseLabel => 'Elegí';

  @override
  String get transportInsteadOfLabel => 'en lugar de';

  @override
  String get transportChoiceDistinctHint =>
      'Elige dos opciones distintas para registrar tu elección.';

  @override
  String get transportActionsEntryTitle =>
      'Registrar una acción de transporte personalizada';

  @override
  String get customActionBadge => 'Personalizada';

  @override
  String get actionReproduce => 'Repetir';

  @override
  String get actionReproducedMessage => 'Registrado de nuevo';

  @override
  String get foodCalculatorTitle => 'Alimentación';

  @override
  String get foodMethodologyTitle => 'Metodología y fuentes';

  @override
  String get foodTotalLabel => 'Total';

  @override
  String get foodMealEmpty =>
      'Añade un ingrediente para crear tu comida y ver su huella de CO2e.';

  @override
  String get foodAddIngredient => 'Añadir';

  @override
  String get foodEditIngredient => 'Editar ingrediente';

  @override
  String get foodSelectItem => 'Elige un alimento';

  @override
  String get foodChangeItem => 'Cambiar';

  @override
  String get foodQuantityLabel => 'Cantidad (g)';

  @override
  String get foodQuantityInvalid => 'Introduce una cantidad de 0 g o más';

  @override
  String get quantityTooLarge => 'Ese número es demasiado grande';

  @override
  String get quantityAmbiguousSeparator =>
      'Escribe los miles sin separador (1500). Para los decimales, sirven tanto 1,5 como 1.5.';

  @override
  String foodGramsValue(String grams) {
    return '$grams g';
  }

  @override
  String get foodRemoveIngredient => 'Eliminar ingrediente';

  @override
  String get foodItemScienceTooltip => 'Acerca de este factor';

  @override
  String get foodColumnEmptyHint => 'Toca «Añadir» para empezar esta comida';

  @override
  String get foodSearchHint => 'Buscar alimentos...';

  @override
  String get foodSearchNoResults => 'Ningún alimento coincide con la búsqueda.';

  @override
  String foodItemFactorWithServing(
    String perKg,
    String perServing,
    String serving,
  ) {
    return '$perKg kg CO2e por kg  ·  $perServing por $serving';
  }

  @override
  String foodItemFactorPerKg(String value) {
    return '$value kg CO2e por kg';
  }

  @override
  String get foodGroupMeat => 'Carne';

  @override
  String get foodGroupSeafood => 'Pescado y marisco';

  @override
  String get foodGroupDairyEggs => 'Lácteos y huevos';

  @override
  String get foodGroupPlantProtein => 'Proteína vegetal';

  @override
  String get foodGroupStaples => 'Alimentos básicos';

  @override
  String get foodGroupVegetables => 'Verduras';

  @override
  String get foodGroupFruit => 'Fruta';

  @override
  String get foodGroupDrinks => 'Bebidas';

  @override
  String get foodGroupTreats => 'Caprichos';

  @override
  String get foodGroupOils => 'Aceites';

  @override
  String get foodAddToComparison => 'Añadir como opción';

  @override
  String foodComparisonFull(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Comparación completa ($maxString opciones)';
  }

  @override
  String foodOptionStaged(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Opción $countString añadida';
  }

  @override
  String get foodComparisonTitle => 'Comparar comidas';

  @override
  String get foodGroupNutsSeeds => 'Frutos secos y semillas';

  @override
  String get foodGroupCondiments => 'Condimentos';

  @override
  String get foodGroupPrepared => 'Platos preparados';

  @override
  String get foodBasisDry =>
      'Peso en seco: pésalo antes de cocinarlo o ponerlo a remojo.';

  @override
  String get foodBasisDrained =>
      'Peso escurrido: pésalo después de escurrir la lata.';

  @override
  String get foodBasisEdible =>
      'Peso comestible: pésalo sin cáscara, hueso ni piel.';

  @override
  String get foodBasisConcentrate =>
      'Peso sin diluir: pesa el concentrado, no la bebida.';

  @override
  String get foodBoundaryNarrower =>
      'Se ha calculado con un criterio distinto al de la mayoría de los alimentos de aquí, así que no se compara en igualdad de condiciones.';

  @override
  String get foodPickerRecents => 'Recientes';

  @override
  String get foodVerdictWhyCta => '¿Por qué no hay resultado?';

  @override
  String get foodVerdictBlockedTitle =>
      'La diferencia no basta para registrarla';

  @override
  String foodVerdictTooClose(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'Estas dos comidas están a menos del $percentString% una de otra. La mayoría de los alimentos de aquí comparten una media con toda una categoría, y muchos están empatados estadísticamente, así que una diferencia tan pequeña queda por debajo de lo que la investigación de origen puede distinguir con fiabilidad. Arriba tienes ambos totales; simplemente no declaramos una ganadora.';
  }

  @override
  String foodVerdictCrossSource(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'Estas comidas se miden con criterios distintos. Parte de cualquier diferencia podría deberse a eso y no a algo real, así que necesitaríamos que una emitiera menos de la mitad que la otra (en torno al $percentString%) antes de decir cuál es mejor.';
  }

  @override
  String foodVerdictTiedBasis(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'Esta diferencia se apoya en ingredientes que comparten una misma cifra de investigación de origen. Cuando dos de ellos no coinciden, esa discrepancia es una decisión contable del estudio original y no algo medido en el campo. Si se deja eso a un lado, estas comidas quedan a menos del $percentString% una de otra, así que no declaramos una ganadora. Arriba tienes ambos totales.';
  }

  @override
  String get foodVerdictTiedBasisFlips =>
      'Cuál de estas comidas sale mejor parada depende de una decisión contable del estudio original y no de los alimentos. Algunos ingredientes de ambos lados comparten una misma cifra de investigación de origen, y al fijar esa cifra en un único valor el resultado se invierte. Una ganadora que cambia así es un dato sobre el estudio, así que no declaramos ninguna. Arriba tienes ambos totales.';

  @override
  String get foodVerdictChocolatePair =>
      'Una comida lleva chocolate con leche y la otra, chocolate negro. El chocolate con leche tiene una cifra más baja por kilogramo porque lleva menos cacao. Pero las dos cifras se basan en fuentes que discrepan entre dos y tres veces sobre el propio cacao, así que nunca declaramos una ganadora entre estos dos chocolates, sean cuales sean las cantidades. Arriba tienes ambos totales.';

  @override
  String get foodVerdictChocolatePairTitle =>
      'No declaramos una ganadora entre estos dos chocolates';

  @override
  String foodVerdictMidpointBelowZero(String item) {
    return 'El problema es $item, no tus comidas. La investigación que hay detrás no se pone de acuerdo consigo misma: su media está por encima de cero, pero su valor intermedio está por debajo de cero. Con el valor intermedio, la comida que emite más de media no emite más, así que no declararemos ninguna ganadora. Puedes registrar la comida como una acción normal.';
  }

  @override
  String foodVerdictUncertainItem(String item, String ratio, int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'El problema es $item, no tus comidas. La investigación que hay detrás no se pone de acuerdo consigo misma: una minoría de productores de alto impacto eleva su media hasta $ratio veces su valor intermedio, así que dónde acaba depende de qué granjas se cuenten. Una diferencia de en torno al $percentString% superaría esa incertidumbre; esta no llega. Puedes registrar la comida como una acción normal.';
  }

  @override
  String get foodComparisonTooClose =>
      'Estas dos opciones están demasiado igualadas. La distancia entre ambas queda por debajo de lo que la investigación de origen puede distinguir con fiabilidad, así que mostramos ambos totales sin elegir una ganadora.';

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

    return '$label emite $amount CO2e menos que $worse ($percentString% menos)';
  }

  @override
  String foodComparisonCarKmEquiv(int km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return 'Equivale a unos $kmString km no recorridos en un coche de gasolina';
  }

  @override
  String get foodChoseLabel => 'Comí';

  @override
  String get foodInsteadOfLabel => 'en lugar de';

  @override
  String foodLogChoiceBody(String amount) {
    return 'Registra esto como una acción de alimentación y acumula los $amount CO2e que evitas al elegir la comida de menor huella.';
  }

  @override
  String get foodChoiceDistinctHint =>
      'Elige dos comidas distintas para registrar tu elección.';

  @override
  String foodLogChoiceCta(String label) {
    return 'Registrar $label como mi elección de hoy';
  }

  @override
  String foodChoiceLoggedMessage(String amount, int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other:
          'Registrado. Has acumulado $amount CO2e y has ganado $pointsString puntos.',
      one: 'Registrado. Has acumulado $amount CO2e y has ganado 1 punto.',
    );
    return '$_temp0';
  }

  @override
  String foodCustomActionName(String greener, String worse) {
    return 'Elegí $greener en vez de $worse';
  }

  @override
  String get foodActionsEntryTitle =>
      'Registrar una acción de alimentación personalizada';

  @override
  String get foodMethodologyBody =>
      'Cada cifra de esta herramienta es una estimación con fines educativos, trazable hasta las fuentes que se enumeran abajo.\n\n### Qué se cuenta\nLa mayoría de los factores abarca todo el ciclo de vida del alimento, de la cuna al comercio (cambio de uso del suelo, cultivo, pienso, procesado, transporte y envasado), según el metaanálisis de Poore & Nemecek de 2018 (unas 38.000 granjas), publicado por Our World in Data. Se excluyen la energía de cocinado en casa y el desperdicio alimentario doméstico. Los alimentos medidos con otro criterio lo indican en sus propias notas. Es un alcance más amplio que el de la calculadora de transporte, que solo cuenta el combustible y la energía, así que nunca sumes cifras de las dos herramientas. Las cifras son las medias del estudio ponderadas por producción e incluyen las pérdidas de la cadena de suministro, no sus medianas, porque las medias representan mejor el impacto global total.\n\n### Una cifra, enorme dispersión\nEstas son medias globales por categoría. Un mismo alimento puede variar de 10 a 50 veces entre productores: la ternera va de unos 9 a 105 kg CO2e por 100 g de proteína, y el tomate de 0,45 kg CO2e/kg al aire libre y de temporada a 2,20 en invernadero con calefacción. Usa las cifras para comparar alimentos, no para juzgar una granja concreta.\n\n### Por qué no siempre declaramos una ganadora\nCada cifra de aquí es una media de miles de granjas, y esas granjas no se reparten de forma uniforme alrededor de ella. Una minoría de productores de impacto muy alto empuja la media por encima de lo que sería una granja típica, y por eso el estudio publica también un valor intermedio: la cifra que deja la mitad de la producción mundial a cada lado. En la mayoría de los alimentos ambos valores quedan cerca. En algunos no: el chocolate negro tiene una media de 46,65 kg CO2e/kg frente a un valor intermedio de 4,95, y el café 28,53 frente a 8,15. Ambas cifras proceden de los datos publicados por el propio estudio e incluyen las pérdidas de la cadena de suministro, igual que las medias, así que tienen la misma base.\n\nUsamos las medias, porque representan el impacto mundial total y no la granja típica. La consecuencia es que dos alimentos con cifras próximas pueden intercambiar posiciones según cuál de los dos valores se mire. Por eso esta herramienta solo afirma que una comida es mejor que otra cuando la diferencia llega al 20%; por debajo de eso muestra ambos totales y te deja la comparación a ti.\n\nEse 20% no basta por sí solo: en algunas parejas de alimentos, una diferencia de más del 20% puede invertirse con el valor intermedio. Por eso la herramienta suma también ambas comidas con los valores intermedios, cuando se han publicado, y solo declara una ganadora si sigue ganando con ellos. Los casos más extremos son nueve alimentos cuya propia media es más del doble de su propio valor intermedio: el chocolate, el café, el tomate y los productos que se elaboran con ellos. Y cuando la comparación mezcla dos criterios de medición distintos (algunos alimentos de aquí se calculan con un criterio distinto, y cada uno lo indica), exigimos que una comida emita menos de la mitad que la otra, porque una diferencia menor podría ser solo el reflejo de lo que cuenta cada cifra.\n\n### «Ecológico» y «local»\nAquí no hay descuento por ecológico ni por local, y es deliberado. El transporte suele ser menos del 10% de la huella de un alimento, así que la ternera local sigue teniendo una huella mucho mayor que las alubias importadas, y lo ecológico suele ser similar o mayor por kg. Lo que comes importa mucho más que lo lejos que haya viajado o cómo se haya producido.';

  @override
  String get energyGroupHotWater => 'Agua caliente';

  @override
  String get energyGroupDishes => 'Lavar platos';

  @override
  String get energyGroupLaundryWash => 'Lavado de ropa';

  @override
  String get energyGroupLaundryDry => 'Secado de ropa';

  @override
  String get energyGroupSpaceHeat => 'Calefacción';

  @override
  String get energyGroupSpaceCool => 'Refrigeración';

  @override
  String get energyGroupBoil => 'Hervir agua';

  @override
  String get energyGroupCook => 'Cocinar';

  @override
  String get energyGroupLighting => 'Iluminación';

  @override
  String get energyGroupDevice => 'Dispositivos';

  @override
  String get energyPickerRecents => 'Usados recientemente';

  @override
  String get energyBehaviorScienceTooltip => 'De dónde viene este número';

  @override
  String get energyLowConfidenceNote =>
      'Una de las cifras menos fiables de estos datos';

  @override
  String energyFactorPerMinute(String kwh) {
    return '$kwh kWh por minuto';
  }

  @override
  String energyFactorPerHour(String kwh) {
    return '$kwh kWh por hora';
  }

  @override
  String energyFactorPerUse(String kwh) {
    return '$kwh kWh por uso';
  }

  @override
  String energyFactorPerDay(String kwh) {
    return '$kwh kWh por día';
  }

  @override
  String get energyQuantityOneMinute => '1 minuto';

  @override
  String get energyQuantityOneHour => '1 hora';

  @override
  String get energyQuantityOneDay => '1 día';

  @override
  String energyQuantityMinutes(String units) {
    return '$units minutos';
  }

  @override
  String energyQuantityHours(String units) {
    return '$units horas';
  }

  @override
  String energyQuantityUses(String units) {
    return '$units x';
  }

  @override
  String energyQuantityDays(String units) {
    return '$units días';
  }

  @override
  String get energyScienceNoSources =>
      'Esta cifra no lleva cita, a propósito. Las notas de arriba explican por qué.';

  @override
  String get energyCalculatorTitle => 'Energía del hogar';

  @override
  String get energyAddUsage => 'Añadir';

  @override
  String get energyColumnEmptyHint =>
      'Añade algo que hagas en casa para crear esta rutina';

  @override
  String get energyNoPointsNote =>
      'Esta calculadora es para aprender. No da puntos ni registra nada.';

  @override
  String get energyPresetsLabel => 'Cantidades habituales';

  @override
  String get energyQuantityLabel => 'Cantidad';

  @override
  String get energyQuantityInvalid => 'Introduce un número mayor que cero';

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

    return '$label emite $amount CO2e menos que $worse ($percentString% menos)';
  }

  @override
  String energyComparisonRatio(String worse, String multiple, String label) {
    return '$worse emite $multiple veces más CO2e que $label';
  }

  @override
  String energyComparisonSavesEquiv(String amount, int charges) {
    final intl.NumberFormat chargesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chargesString = chargesNumberFormat.format(charges);

    String _temp0 = intl.Intl.pluralLogic(
      charges,
      locale: localeName,
      other: '$chargesString cargas de móvil',
      one: 'una carga de móvil',
    );
    return 'Son $amount menos, el equivalente en electricidad a $_temp0';
  }

  @override
  String energyComparisonSavesOnly(String amount) {
    return 'Son $amount menos';
  }

  @override
  String energyPhoneChargesEquiv(int charges) {
    final intl.NumberFormat chargesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String chargesString = chargesNumberFormat.format(charges);

    String _temp0 = intl.Intl.pluralLogic(
      charges,
      locale: localeName,
      other: 'unas $chargesString cargas de móvil',
      one: 'una carga de móvil',
    );
    return 'Equivale en electricidad a $_temp0';
  }

  @override
  String energyGridBasisNote(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'Las cifras en gramos suponen la red eléctrica media mundial, $gridString g CO2e/kWh (Ember, datos de 2025)';
  }

  @override
  String energyGridBasisNoteRatio(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'Las cifras en gramos suponen la red eléctrica media mundial, $gridString g CO2e/kWh (Ember, datos de 2025); el múltiplo se mantiene en cualquier red';
  }

  @override
  String get energyMethodologyTitle => 'Metodología y fuentes';

  @override
  String energyMethodologyBody(int grid) {
    final intl.NumberFormat gridNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String gridString = gridNumberFormat.format(grid);

    return 'Todas las cifras de esta herramienta son estimaciones para aprender, trazables hasta las fuentes del final.\n\n### Qué se cuenta\nLa electricidad o el gas que tu hogar usa mientras haces la actividad, con base de ciclo de vida: la electricidad usa un factor de red de ciclo de vida y el gas incluye el término del pozo al tanque (extraer, procesar y transportar el gas, aproximadamente un +17%). Coincide con el criterio de la calculadora de transporte. La de comida cuenta el ciclo de vida completo del propio alimento: nunca sumes resultados de las tres herramientas. Aquí no se dan puntos: los hábitos de energía suman puntos en el registro de acciones.\n\n### ¿Por qué un único número para todo el mundo?\nLa electricidad no es igual de limpia en todas partes. La misma carga de secadora cuesta unos 0,6 kg CO2e en la red británica, 2,0 kg en Japón y 3,2 kg en la India: una diferencia de cinco veces para una acción idéntica. De dónde viene tu electricidad (solar, eólica y nuclear, o carbón) puede importar tanto como lo que hagas con ella.\n\nNos planteamos publicar un factor por país y decidimos no hacerlo. La precisión real exigiría tu país, tu región o compañía eléctrica (una sola media de EE. UU. esconde 26 subregiones) e incluso la hora del día, porque una red que funciona con energía solar a mediodía es mucho más limpia que la misma red en el pico de la tarde. Y todos esos números se mueven: el factor oficial del Reino Unido cayó un 26% en una sola revisión anual. Mantener cien cifras que caducan cada una a su ritmo es la mejor manera de equivocarse con confianza en cien sitios en vez de aproximar con honestidad en uno.\n\nAsí que hicimos tres cosas.\n\n**Una cifra global con fecha clara.** Usamos $gridString g CO2e por kWh, la media mundial de 2025 publicada por Ember. Es demasiado alta para el Reino Unido o Francia y demasiado baja para la India o Polonia, y lo decimos.\n\n**Comparaciones válidas para todos.** Casi todas las comparaciones aquí son entre dos cosas que usan el mismo tipo de energía: un baño contra una ducha, una secadora contra un tendedero, un lavado caliente contra uno frío. Ahí el factor de red se cancela por completo: un baño cuesta 2,3 veces lo que una ducha de diez minutos en Glasgow, en Tokio o en Delhi. Los valores absolutos cambian con tu red; la comparación no.\n\n**Sin veredicto cuando tu red decide la respuesta.** Gas contra electricidad es la única comparación que de verdad se invierte. Por debajo de unos 280 g CO2e por kWh gana un calentador de agua eléctrico de resistencia; por encima, gana el gas. Un calentador con bomba de calor necesita aproximadamente una cuarta parte de esa electricidad, así que ya gana al gas con la media mundial que usamos aquí. El Reino Unido ya está por debajo de esa línea; Japón, muy por encima. Mostramos ambos números y no declaramos ganador, porque la respuesta honesta depende de dónde vives, no de lo que hayas hecho.\n\nPara comprobar tu propia red, compara el factor que publican tu compañía eléctrica o las estadísticas oficiales de energía con el $gridString de arriba, y sabrás hacia dónde se inclinan estos números en tu caso.\n\n### Dónde está el calor\nTodo lo que genera o mueve calor (duchas, baños, secado, calefacción y aire acondicionado) emite hasta aproximadamente 670 veces más CO2e que una hora de luz LED. La lista ordenada compara energía, así que sus múltiplos son distintos. El ventilador es la excepción del grupo de refrigeración: mueve aire, no calor, por aproximadamente una décima parte del consumo por hora de un aire acondicionado. Una nevera funciona todo el día, pero no puedes acortarla como acortas una ducha, así que no está en el selector; su etiqueta de eficiencia importa cuando la reemplazas.\n\nCuatro formas de calentar una habitación, por hora. Las cifras del aire acondicionado, el gas y el queroseno son medias de METI para una hora al día. La del calefactor eléctrico es su potencia de 1,2 kW en alto:\n\n- Aire acondicionado (bomba de calor): 97 g CO2e\n- Estufa de gas: 209 g\n- Estufa de queroseno: 300 g\n- Calefactor eléctrico portátil (resistencia): 550 g\n\nUna bomba de calor emite unas 5,7 veces menos que un calefactor de resistencia, 2,2 veces menos que el gas y 3,1 veces menos que el queroseno. El calefactor eléctrico consume menos cuando su termostato se apaga y se enciende, así que sus proporciones son un máximo. El queroseno gana a la resistencia eléctrica pero pierde con claridad frente a la bomba de calor: por eso las cuatro se muestran siempre juntas.\n\n### Uso medio, no nominal\nLas cifras del aire acondicionado son medias de METI para una hora de uso en una casa modelo de madera en Tokio (JIS C9612); el valor de catálogo es unas 2 veces mayor porque se mide a la potencia nominal en condiciones de ensayo fijas. La del kotatsu es la medición media con termostato del fabricante para un modelo en su ajuste alto: unas 7 veces menos que un calefactor portátil. La calculadora no tiene ajustes de temperatura, porque METI no indica las horas al día de su ahorro por grado. La regla práctica habitual dice un 13% (frío) / 10% (calor) por grado (Ministerio de Medio Ambiente de Japón); trata el ahorro por grado como aproximado, no lineal.\n\n### El standby, con honestidad\nEl consumo en espera por aparato cayó de 1-3 W a unos 0,5 W, pero el número de aparatos creció más deprisa: los hogares usan «aproximadamente la misma energía en espera, ahora repartida entre muchos más productos» (Lawrence Berkeley National Laboratory).\n\n### Iluminación\nLas cifras de apagar la luz parten de un LED de 8,5 W: unos 16 g por cuatro horas. Con una bombilla incandescente esas mismas cuatro horas son unos 110 g, y cambiar la bombilla ahorra mucho más que apagarla.\n\n### Emisiones evitadas\nLas acciones de segunda mano del registro de acciones (un coche usado, ropa de segunda mano, la biblioteca) premian la decisión de no comprar nuevo. Que dos personas se apunten la misma fabricación evitada es coherente; sumar esos créditos no lo es, porque la fabricación ocurrió una sola vez.';
  }

  @override
  String get energyRankedTitle => 'A dónde va tu energía';

  @override
  String get energyRankedIntro =>
      'Un uso típico de cada hábito, de mayor a menor, como múltiplo de la energía de una hora de luz LED. Cada fila indica su base (un uso, una hora o un día) debajo del nombre. Esto ordena la energía consumida, que es la parte que deciden tus hábitos.';

  @override
  String get energyRankedGasNote =>
      'Los aparatos de gas están en la misma lista, porque aquí se ordena por energía. Ojo a un detalle: un calentador de gas usa más energía que uno eléctrico para el mismo baño y, aun así, con la red media mundial de hoy emite menos. Por debajo de unos 280 g CO2e por kWh de electricidad, el resultado se invierte y gana la electricidad. Un calentador con bomba de calor ya gana al gas. La energía que usas es lo que eliges tú; lo limpia que sea la red depende de tu país y mejora cada año.';

  @override
  String energyRankedMultiple(String multiple) {
    return '${multiple}x';
  }

  @override
  String get energyVerdictDifferentGroup =>
      'Son dos cosas de distinto tipo, así que decir que una es mejor sería un error de categoría, no un resultado ajustado. Compara lo comparable: un baño con una ducha, una secadora con un tendedero.';

  @override
  String get energyVerdictDifferentCarrier =>
      'Estas dos usan gas y electricidad en proporciones distintas, y las emisiones de la electricidad varían según la red eléctrica. Por eso se muestran ambas cifras sin declarar un ganador.';

  @override
  String energyVerdictTooClose(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'La diferencia entre ambas es de menos del $percentString%, dentro de la precisión de las mediciones de origen. Declarar un ganador sería atribuir una exactitud que las fuentes no tienen.';
  }

  @override
  String get energyUnitSuffixMinute => 'min';

  @override
  String get energyUnitSuffixHour => 'h';

  @override
  String get energyUnitSuffixUse => 'usos';

  @override
  String get energyUnitSuffixDay => 'días';

  @override
  String energyExploreIntro(String anchorUnit) {
    return 'Un uso típico de cada hábito, de mayor a menor, como múltiplo de la energía de $anchorUnit. Ordena la energía consumida, y los múltiplos se mantienen en cualquier red.';
  }

  @override
  String get energyExploreBarNote =>
      'Las barras usan una escala de raíz cuadrada para que las filas más pequeñas sigan visibles. Compara los números, no las barras.';

  @override
  String get energyAnchorChipLedBulb => 'LED 1 h';

  @override
  String get energyAnchorChipPhoneCharge => 'Móvil 1 carga';

  @override
  String get energyAnchorChipKettle => 'Hervidor 1 L';

  @override
  String get energyAnchorChipFan => 'Ventilador 1 h';

  @override
  String get energyAnchorUnitLedBulb => 'una hora de luz LED';

  @override
  String get energyAnchorUnitPhoneCharge => 'una carga completa de móvil';

  @override
  String get energyAnchorUnitKettle => 'un litro hervido en el hervidor';

  @override
  String get energyAnchorUnitFan => 'una hora de ventilador';

  @override
  String energyExploreSheetMultiple(String multiple, String anchorUnit) {
    return '${multiple}x $anchorUnit';
  }

  @override
  String energyExploreWallCaptionOne(String anchorUnit) {
    return 'Cada icono es $anchorUnit';
  }

  @override
  String get quizTitle => '¿Más o menos?';

  @override
  String get quizQuestion => 'Toca o arrastra hacia arriba la que emite más';

  @override
  String get quizSubtitle => '¿Cuál emite más CO2?';

  @override
  String get quizChooseHint => 'Elegir esta';

  @override
  String quizAnnounceRight(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '¡Correcto! Racha: $countString';
  }

  @override
  String get quizAnnounceWrong => 'Esta vez no. Racha: 0';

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
    return 'Acerca de «$item»';
  }

  @override
  String get quizItemInfoType => 'Tipo';

  @override
  String get quizItemInfoAmount => 'Cantidad comparada';

  @override
  String get quizItemInfoScience => 'De dónde viene este número';

  @override
  String get quizBasisEnergy => 'Energía del hogar: un uso típico';

  @override
  String get quizBasisFood => 'Comida: una ración';

  @override
  String get quizBasisTransport => 'Transporte: un pasajero-kilómetro';

  @override
  String get quizNoteFood =>
      'La mayoría de las cifras de comida son medias de ciclo de vida de la cuna al comercio (Poore y Nemecek, 2018) por ración.';

  @override
  String get quizNoteTransport =>
      'Las cifras de transporte son por pasajero-kilómetro con ocupación media; caminar e ir en bici cuentan como cero.';

  @override
  String quizPerKm(String amount) {
    return '$amount por km';
  }

  @override
  String get quizFlightDomesticNote => 'Dentro de un mismo país, hasta 434 km';

  @override
  String get quizFlightShortHaulNote => 'De 1.484 a 3.700 km';

  @override
  String get quizFlightLongHaulNote =>
      'Intercontinental, unos 6.800 km de media';

  @override
  String get quizHigher => 'Más';

  @override
  String get quizLower => 'Menos';

  @override
  String get quizCorrect => '¡Correcto!';

  @override
  String get quizWrong => 'Esta vez no';

  @override
  String quizStreakLabel(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Racha: $countString';
  }

  @override
  String quizBestLabel(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Mejor: $countString';
  }

  @override
  String get quizContinue => 'Seguir';

  @override
  String get quizNewRun => 'Empezar de nuevo';

  @override
  String get quizLadderHeading => 'Tarjetas reveladas';

  @override
  String get quizNoPointsNote =>
      'Solo por diversión. No da puntos ni registra nada.';

  @override
  String get factPairsTitle => 'Parejas de datos';

  @override
  String get factPairsSubtitle => 'Une cada dato con su cifra';

  @override
  String get factPairsRules =>
      'Da la vuelta a dos cartas cada vez y encuentra la cifra de cada dato.';

  @override
  String factPairsFound(int found, int total) {
    final intl.NumberFormat foundNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String foundString = foundNumberFormat.format(found);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Parejas: $foundString de $totalString';
  }

  @override
  String factPairsMoves(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Movimientos: $countString';
  }

  @override
  String get factPairsMatch => '¡Pareja!';

  @override
  String get factPairsMiss => 'No es pareja';

  @override
  String factPairsFinished(int moves) {
    final intl.NumberFormat movesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String movesString = movesNumberFormat.format(moves);

    String _temp0 = intl.Intl.pluralLogic(
      moves,
      locale: localeName,
      other: 'Todas las parejas en $movesString movimientos',
      one: 'Todas las parejas en 1 movimiento',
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

    return 'Carta $indexString de $totalString, boca abajo';
  }

  @override
  String factPairsCardMatched(String text) {
    return '$text, emparejada';
  }

  @override
  String get factGamesPlayAgain => 'Jugar otra vez';

  @override
  String get factGamesLockedTitle => 'Descubre entradas del Eco-Dex para jugar';

  @override
  String factGamesLockedBody(int needed) {
    final intl.NumberFormat neededNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String neededString = neededNumberFormat.format(needed);

    return 'Este juego se abre cuando descubras $neededString entradas del Eco-Dex. Descúbrelas registrando acciones y completando desafíos; las que encuentres pueden aparecer aquí como preguntas.';
  }

  @override
  String factGamesLockedProgress(int count, int needed) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat neededNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String neededString = neededNumberFormat.format(needed);

    return '$countString de $neededString entradas del Eco-Dex descubiertas';
  }

  @override
  String get factGamesGoToEcoDex => 'Abrir el Eco-Dex';

  @override
  String get factRecallTitle => 'Recuerda la cifra';

  @override
  String get factRecallSubtitle => 'Completa la cifra de cada dato';

  @override
  String get factRecallRules => 'Elige la cifra que completa cada dato.';

  @override
  String factRecallProgress(int index, int total) {
    final intl.NumberFormat indexNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String indexString = indexNumberFormat.format(index);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Pregunta $indexString de $totalString';
  }

  @override
  String factRecallScore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Aciertos: $countString';
  }

  @override
  String get factRecallBlank => '____';

  @override
  String get factRecallBlankSpoken => 'espacio en blanco';

  @override
  String factRecallWrong(String figure) {
    return 'Esta vez no. Es $figure.';
  }

  @override
  String get factRecallExploreFact => 'Explorar este dato';

  @override
  String get factRecallNext => 'Siguiente pregunta';

  @override
  String get factRecallSeeScore => 'Ver resultado';

  @override
  String factRecallFinished(int correct, int total) {
    final intl.NumberFormat correctNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String correctString = correctNumberFormat.format(correct);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      correct,
      locale: localeName,
      other: '$correctString aciertos de $totalString',
      one: '$correctString acierto de $totalString',
    );
    return '$_temp0';
  }

  @override
  String get factRecallYourWrongAnswer => 'tu respuesta, incorrecta';

  @override
  String factRecallTimes(num count, String multiple) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$multiple veces',
      one: '$multiple vez',
    );
    return '$_temp0';
  }

  @override
  String factRecallBeefTofu(String figure) {
    return 'Por cada 100 g, la carne de vacuno genera aproximadamente $figure más CO2e que el tofu.';
  }

  @override
  String factRecallChickenBeans(String figure) {
    return 'Por cada 100 g, el pollo genera aproximadamente $figure más CO2e que las alubias y lentejas secas.';
  }

  @override
  String factRecallBeefChicken(String figure) {
    return 'Por cada 100 g, la carne de vacuno genera aproximadamente $figure más CO2e que el pollo.';
  }

  @override
  String factRecallMilkOat(String figure) {
    return 'Por cada 100 ml, la leche de vaca genera aproximadamente $figure más CO2e que la bebida de avena.';
  }

  @override
  String factRecallFlightShinkansen(String figure) {
    return 'Por pasajero y kilómetro, un vuelo nacional emite aproximadamente $figure más CO2e que el Shinkansen. La cifra del vuelo incluye también la producción del combustible y los efectos a gran altitud. La del Shinkansen solo cuenta el CO2 de la circulación del tren.';
  }

  @override
  String factRecallPrivateJet(String figure) {
    return 'Por pasajero y kilómetro, un jet privado emite aproximadamente $figure más CO2e que un vuelo de larga distancia en clase turista.';
  }

  @override
  String factRecallBulbs(String figure) {
    return 'Por hora, una bombilla incandescente emite aproximadamente $figure más CO2e que una bombilla LED.';
  }

  @override
  String factRecallShowers(String figure) {
    return 'Por minuto, una ducha con agua caliente eléctrica emite aproximadamente $figure más CO2e que una con bomba de calor.';
  }

  @override
  String factRecallWashes(String figure) {
    return 'Por colada, un lavado a 60 °C emite aproximadamente $figure más CO2e que uno a 20 °C.';
  }

  @override
  String factRecallCooling(String figure) {
    return 'Por hora, un aire acondicionado en modo refrigeración emite aproximadamente $figure más CO2e que un ventilador.';
  }

  @override
  String factRecallDishwasher(String figure) {
    return 'Por ciclo, el programa normal del lavavajillas emite aproximadamente un $figure más CO2e que el programa eco.';
  }

  @override
  String factRecallLambPork(String figure) {
    return 'Por cada 100 g, el cordero genera aproximadamente $figure más CO2e que el cerdo.';
  }

  @override
  String factRecallFerry(String figure) {
    return 'Por pasajero y kilómetro, quien viaja en ferri con coche emite aproximadamente $figure más CO2e que quien embarca a pie.';
  }

  @override
  String factRecallDryers(String figure) {
    return 'Por carga, una secadora con resistencia emite aproximadamente $figure más CO2e que una con bomba de calor.';
  }

  @override
  String factRecallCarCoach(String figure) {
    return 'Por pasajero y kilómetro, conducir sin acompañantes un coche de gasolina medio emite aproximadamente $figure más CO2e que un autocar de larga distancia.';
  }

  @override
  String factRecallCarBus(String figure) {
    return 'Por pasajero y kilómetro, conducir sin acompañantes un coche de gasolina medio emite aproximadamente un $figure más CO2e que un autobús urbano.';
  }

  @override
  String factRecallCarRail(String figure) {
    return 'Por pasajero y kilómetro, conducir sin acompañantes un coche de gasolina medio emite aproximadamente $figure más CO2e que el tren nacional o de cercanías.';
  }

  @override
  String walkthroughIntro1(String name) {
    return 'Hola, soy $name. Seed convierte las pequeñas decisiones de cada día en un hábito, y yo crezco contigo.';
  }

  @override
  String get walkthroughIntro2 =>
      'Aquí hay más de lo que parece. He hecho una lista de cosas por descubrir. Todo lo que brilla en dorado aún te espera.';

  @override
  String get walkthroughItemLogAction => 'Registra tu primera acción';

  @override
  String get walkthroughItemDailyChallenge => 'El desafío de hoy';

  @override
  String get walkthroughItemSdg => 'Descubre los ODS';

  @override
  String get walkthroughItemEcoFact => 'Tu eco-dato diario';

  @override
  String get walkthroughItemCalculators => 'Conoce las calculadoras';

  @override
  String get walkthroughItemQuiz => 'Juega a ¿Más o menos?';

  @override
  String get walkthroughItemGarden => 'Visita el jardín';

  @override
  String get walkthroughItemProgress => 'Sigue tu progreso';

  @override
  String get walkthroughLogAction1 =>
      'Este es el corazón de Seed. Elige algo que hayas hecho hoy y yo contaré el carbono que has ahorrado.';

  @override
  String get walkthroughDailyChallenge1 =>
      'Un desafío nuevo cada día. Complétalo para desbloquear el eco-dato de hoy y mantener viva tu racha de desafíos.';

  @override
  String get walkthroughSdg1 =>
      'Los 17 ODS son la lista de tareas del mundo. Cada uno muestra sus metas, los avances hasta ahora y las acciones que ayudan.';

  @override
  String get walkthroughEcoFact1 =>
      'Cada día llega aquí un eco-dato nuevo. Completa el desafío de hoy para abrirlo.';

  @override
  String get walkthroughCalculators1 =>
      'Tres calculadoras comparan dos opciones. Transporte: dos rutas, cualquier combinación de medios. ¿Has elegido la más ecológica? Regístrala como acción.';

  @override
  String get walkthroughCalculators2 =>
      'Comida: dos platos, ingrediente por ingrediente. ¿Has elegido el más ligero? Regístralo también.';

  @override
  String get walkthroughCalculators3 =>
      'Energía del hogar: dos rutinas, de la ducha a la secadora. Enseña, pero nunca puntúa.';

  @override
  String get walkthroughCalculators4 =>
      'Debajo, «A dónde va tu energía»: hábitos cotidianos ordenados, medidos en horas de LED, cargas de móvil, litros de hervidor u horas de ventilador.';

  @override
  String get walkthroughQuiz1 =>
      'Dos cosas, una pregunta: ¿cuál emite más CO2? Encadena una racha. Sin puntos, solo para presumir.';

  @override
  String get walkthroughGarden1 =>
      'Este es nuestro jardín. Siempre lo encontrarás en la parte superior de «Explorar». Desliza un dedo para mirar alrededor y pellizca para hacer zoom.';

  @override
  String get walkthroughGarden2 =>
      'Tengo un regalo para ti: una semilla de girasol. Está en tu bolsa de semillas.';

  @override
  String get walkthroughGarden3 =>
      'Toca la semilla, elige un parterre y yo la planto por ti.';

  @override
  String get walkthroughGarden4 =>
      'Una gota de agua indica que una semilla o una planta tiene sed. Tócala y yo la riego. ¡Con el primer riego, tu semilla brotará!';

  @override
  String get walkthroughGarden5 =>
      'En la tienda hay más semillas, lluvia y terreno nuevo. Pagas con los puntos que ganas con tus acciones y tu nivel nunca baja.';

  @override
  String get walkthroughProgress1 =>
      'Calendario: cada día en que has registrado algo, y tu meta diaria.';

  @override
  String get walkthroughProgress2 =>
      'Impacto: el carbono que has ahorrado, convertido en árboles, kilómetros en coche, cargas de móvil y hamburguesas.';

  @override
  String get walkthroughProgress3 =>
      'Eco-Dex: datos del planeta que descubres al usar Seed. Cada uno es un pedacito de conocimiento, nunca puntos.';

  @override
  String get walkthroughComplete =>
      'Eso es todo. Ahora conoces Seed mejor que la mayoría. Algo nuevo te espera en el Eco-Dex. A crecer.';

  @override
  String get walkthroughChecklistTitle => 'Cosas por descubrir';

  @override
  String get walkthroughNext => 'Siguiente';

  @override
  String get walkthroughSkip => 'Saltar el recorrido';

  @override
  String get walkthroughGotIt => 'Entendido';

  @override
  String get walkthroughStart => 'Vamos';

  @override
  String get settingsReplayWalkthrough => 'Repetir el recorrido';

  @override
  String get settingsReplayWalkthroughSubtitle =>
      'Deja que tu mascota te enseñe la app otra vez';

  @override
  String get settingsReplayWalkthroughConfirm =>
      '¿Repetir el recorrido? Todo volverá a brillar en dorado hasta que lo encuentres.';

  @override
  String get settingsReplayWalkthroughAction => 'Repetir';

  @override
  String get routeNotFound => 'No se ha encontrado esta página.';

  @override
  String get routeNotFoundAction => 'Ir a Inicio';

  @override
  String get actionSavedOffline =>
      'Guardada en este dispositivo. Se sincronizará automáticamente.';

  @override
  String offlineSyncRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se han podido sincronizar $count acciones.',
      one: 'No se ha podido sincronizar 1 acción.',
    );
    return '$_temp0';
  }

  @override
  String offlineSyncRejectedItem(String action, String reason) {
    return '$action: $reason';
  }

  @override
  String offlineSyncReasonExpired(int days) {
    return 'ha esperado más de $days días';
  }

  @override
  String get offlineSyncReasonMismatch =>
      'la acción ha cambiado o ya no existe';

  @override
  String get offlineSyncReasonLimit => 'supera el límite de un día';

  @override
  String get offlineSyncReasonOther => 'el servidor no la ha aceptado';

  @override
  String offlineSyncExpiry(int days, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count acciones',
      one: '1 acción',
    );
    return 'Conéctate en un plazo de $_temp0 para conservar $_temp1.';
  }

  @override
  String offlineSyncSyncing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sincronizando $count acciones',
      one: 'Sincronizando 1 acción',
    );
    return '$_temp0';
  }

  @override
  String offlineSyncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count acciones aún no se han podido sincronizar. Seed volverá a intentarlo.',
      one:
          '1 acción aún no se ha podido sincronizar. Seed volverá a intentarlo.',
    );
    return '$_temp0';
  }

  @override
  String get offlineSyncRetry =>
      'No se ha podido sincronizar. Toca para reintentar.';

  @override
  String get offlineSyncDone => 'Se han sincronizado todas las acciones.';

  @override
  String offlineSyncWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count acciones guardadas en este dispositivo. Se sincronizarán automáticamente.',
      one:
          '1 acción guardada en este dispositivo. Se sincronizará automáticamente.',
    );
    return '$_temp0';
  }

  @override
  String get gardenTitle => 'Jardín';

  @override
  String get gardenCardWelcome => '¡Entra! Te espera una semilla de girasol.';

  @override
  String get gardenOffline =>
      'Está tardando más de lo habitual. Comprueba tu conexión.';

  @override
  String get gardenFirstSeed => 'Toca tu semilla para plantarla';

  @override
  String get gardenNothingYet => 'Tus parterres están listos para una semilla';

  @override
  String get gardenBagEmpty => 'Tu bolsa de semillas está vacía';

  @override
  String get gardenBuySeed =>
      'Tienes puntos suficientes para una semilla nueva.';

  @override
  String get gardenEarnSeed =>
      'Registra acciones y gana puntos para una semilla nueva.';

  @override
  String get gardenNoFreeBed =>
      'Todos los parterres están plantados. En la tienda puedes añadir más.';

  @override
  String get gardenDormantAbout =>
      'Está descansando. Con un riego se despierta.';

  @override
  String get gardenFollow => 'Seguir a tu mascota';

  @override
  String get gardenMapTitle => 'Mapa del jardín';

  @override
  String gardenMapBed(String biome, int row, int column, String content) {
    return '$biome, fila $row, columna $column, $content';
  }

  @override
  String get gardenMapBedFree => 'vacío';

  @override
  String get gardenBiomeMeadow => 'Pradera';

  @override
  String get gardenBiomeCoast => 'Costa';

  @override
  String get gardenBiomeForest => 'Bosque';

  @override
  String get gardenGiftWaits => 'Te espera un regalo de cumpleaños. ¡Ábrelo!';

  @override
  String gardenGiftOpened(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '¡$name te regala por su cumpleaños $count semillas de lavanda dorada!',
      one: '¡$name te regala por su cumpleaños una semilla de lavanda dorada!',
    );
    return '$_temp0';
  }

  @override
  String get gardenGiftLater => 'Guardar';

  @override
  String get gardenShopHut => 'Tienda del jardín';

  @override
  String get gardenShopTitle => 'Tienda';

  @override
  String get gardenShopOpen => 'Visitar la tienda';

  @override
  String gardenShopSeedName(String plant) {
    return 'Semilla: $plant';
  }

  @override
  String get gardenShopRain => 'Lluvia';

  @override
  String get gardenShopRainAbout =>
      'Riega a la vez todas las plantas que tienen sed.';

  @override
  String gardenShopColumn(String biome) {
    return '$biome: añadir una columna';
  }

  @override
  String gardenShopRow(String biome) {
    return '$biome: añadir una fila';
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
      other: 'Cuesta $priceString puntos.',
      one: 'Cuesta 1 punto.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      balance,
      locale: localeName,
      other: 'Te quedarán $balanceString puntos.',
      one: 'Te quedará 1 punto.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String get gardenShopBuy => 'Comprar';

  @override
  String gardenShopBuyLabel(String item, int price) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'Comprar por $priceString puntos. $item',
      one: 'Comprar por 1 punto. $item',
    );
    return '$_temp0';
  }

  @override
  String get gardenShopChanged =>
      'Algo ha cambiado entretanto y no se ha comprado nada. Comprueba el precio e inténtalo de nuevo.';

  @override
  String get gardenShopOffline =>
      'La tienda necesita conexión. No se ha comprado nada.';

  @override
  String get gardenShopLate =>
      'Está tardando más de lo habitual. Terminaremos la compra cuando vuelva la conexión.';

  @override
  String gardenShopSeedBought(String plant) {
    return '¡La semilla de $plant ya está en tu bolsa!';
  }

  @override
  String get gardenShopRained =>
      'Llueve en tu jardín. Todas las plantas tienen agua.';

  @override
  String get gardenShopWaiting => 'Esperando la conexión';

  @override
  String gardenShopFreeBeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parterres libres',
      one: '1 parterre libre',
      zero: 'Todos los parterres están plantados',
    );
    return '$_temp0';
  }

  @override
  String get gardenShopNoBed =>
      'Todos los parterres están plantados, así que esta semilla esperará en tu bolsa hasta que haya sitio.';

  @override
  String get gardenShopAddBeds => 'Añadir parterres';

  @override
  String gardenThirstyAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plantas con sed en esta dirección',
      one: '1 planta con sed en esta dirección',
    );
    return '$_temp0';
  }

  @override
  String get gardenWaterNotSaved =>
      'No se ha podido guardar el riego. Comprueba que la fecha de tu dispositivo es correcta y vuelve a intentarlo.';

  @override
  String get gardenPlantGone =>
      'Esa semilla o ese parterre ya no está disponible. Vuelve a elegir.';

  @override
  String get gardenShopPlantNow => 'Plantar ahora';

  @override
  String get gardenShopStay => 'Seguir en la tienda';

  @override
  String get gardenShopLandBought => '¡Tu jardín ha crecido!';

  @override
  String get gardenShopSeeGarden => 'Ver el jardín';

  @override
  String gardenShopBalance(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$pointsString puntos para gastar',
      one: '1 punto para gastar',
    );
    return '$_temp0';
  }

  @override
  String get gardenShopLevelSafe =>
      'Gastar puntos nunca te baja de nivel. Cada punto que has ganado sigue contando.';

  @override
  String get gardenShopSeeds => 'Semillas';

  @override
  String get gardenShopLand => 'Tamaño del jardín';

  @override
  String gardenShopOnTheWay(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$pointsString puntos de tus últimas acciones están en camino.',
      one: '1 punto de tu última acción está en camino.',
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
      other: 'Te faltan $pointsString puntos',
      one: 'Te falta 1 punto',
    );
    return '$_temp0';
  }

  @override
  String get gardenShopNoThirst => 'Ahora ninguna planta tiene sed.';

  @override
  String get gardenShopLargest =>
      'Esta parte del jardín ya no puede crecer más.';

  @override
  String gardenShopProgress(int done, int goal, String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'recycling': 'de reciclaje',
      'transport': 'de transporte',
      'food': 'de alimentación',
      'energy': 'de energía',
      'consumption': 'de consumo',
      'water': 'relacionadas con el agua',
      'community': 'comunitarias',
      'advocacy': 'de activismo',
      'learning': 'de aprendizaje',
      'other': 'de esta categoría',
    });
    return '$done de $goal acciones $_temp0';
  }

  @override
  String get gardenShopGift => 'Un regalo en el cumpleaños de tu mascota';

  @override
  String gardenShopGiftDate(String date) {
    return 'Próximo: $date';
  }

  @override
  String gardenShopPlantOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Plantar ($count en tu bolsa)',
      one: 'Plantar (1 en tu bolsa)',
    );
    return '$_temp0';
  }

  @override
  String gardenShopSize(int beds) {
    String _temp0 = intl.Intl.pluralLogic(
      beds,
      locale: localeName,
      other: 'Ahora hay $beds parterres',
      one: 'Ahora hay 1 parterre',
    );
    return '$_temp0';
  }

  @override
  String gardenShopNewBeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parterres nuevos',
      one: '1 parterre nuevo',
    );
    return '$_temp0';
  }

  @override
  String gardenShopNewBiome(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parterres',
      one: '1 parterre',
    );
    return 'Un lugar nuevo con su propio suelo y $_temp0 para empezar.';
  }

  @override
  String get gardenCardSubtitle => 'Planta semillas y mira cómo crecen.';

  @override
  String gardenCardThirsty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plantas listas para regar',
      one: '1 planta lista para regar',
    );
    return '$_temp0';
  }

  @override
  String get gardenChooseSeed => 'Elige una semilla para plantar';

  @override
  String get gardenChooseSeedForBed => 'Elige una semilla para este parterre';

  @override
  String get gardenChooseBed => 'Toca un parterre para plantarla ahí';

  @override
  String gardenChooseMoveBed(String plant) {
    return 'Toca un parterre para mover ahí tu $plant. Conservará su crecimiento.';
  }

  @override
  String get gardenTapThirsty =>
      'Toca una planta con una gota de agua para regarla';

  @override
  String get gardenGoldenNews =>
      '¡Tu acción ha traído una gota dorada a tu jardín!';

  @override
  String get gardenGoldenAbout =>
      'La gota dorada le ha dado un riego extra a esta planta.';

  @override
  String get gardenAllWatered => 'Todo está regado por hoy.';

  @override
  String gardenGrowsTomorrow(String plant) {
    return '¡Tu $plant crecerá con el próximo riego!';
  }

  @override
  String get gardenInviteButterfly =>
      'Registra una acción y una mariposa visitará hoy tu jardín.';

  @override
  String gardenButterflies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count mariposas han venido a darte las gracias por tus acciones de hoy',
      one: 'Una mariposa ha venido a darte las gracias por tu acción de hoy',
    );
    return '$_temp0';
  }

  @override
  String get gardenPlantSunflower => 'Girasol';

  @override
  String get gardenPlantLavender => 'Lavanda dorada';

  @override
  String get gardenPlantMystery => 'Planta misteriosa';

  @override
  String get gardenMysteryAbout =>
      'Actualiza la aplicación para ver esta planta';

  @override
  String get gardenPlantStrawberry => 'Fresa';

  @override
  String get gardenPlantPinwheel => 'Flor molinillo';

  @override
  String get gardenPlantDandelion => 'Diente de león';

  @override
  String get gardenPlantLantern => 'Farolillo';

  @override
  String get gardenPlantGourd => 'Calabaza vinatera';

  @override
  String get gardenPlantDewdrop => 'Gota de rocío';

  @override
  String get gardenPlantTwinVine => 'Enredadera gemela';

  @override
  String get gardenPlantTrumpet => 'Flor trompeta';

  @override
  String get gardenPlantFiddlehead => 'Helecho de cayado';

  @override
  String get gardenStageSeedling => 'Brote';

  @override
  String get gardenStageYoung => 'Planta joven';

  @override
  String get gardenStageAlmost => 'Casi adulta';

  @override
  String get gardenStageFull => 'Planta adulta';

  @override
  String get gardenStageDormant => 'Dormida. Un riego la despierta.';

  @override
  String gardenStageWilting(String stage) {
    return '$stage, con sed';
  }

  @override
  String gardenStageDry(String stage) {
    return '$stage, con mucha sed';
  }

  @override
  String gardenToGrow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Crecerá tras $count riegos más',
      one: 'Crecerá tras 1 riego más',
    );
    return '$_temp0';
  }

  @override
  String get gardenWater => 'Regar';

  @override
  String get gardenWatered => 'Regada hoy';

  @override
  String get gardenMove => 'Mover';

  @override
  String gardenSeedLabel(String plant, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Semilla: $plant, $count en tu bolsa',
      one: 'Semilla: $plant',
    );
    return '$_temp0';
  }

  @override
  String get gardenSceneLabel =>
      'Tu mascota pasea por el jardín y cuida las plantas';

  @override
  String gardenBedEmpty(int number) {
    return 'Parterre vacío $number';
  }

  @override
  String gardenPlantWithState(String plant, String state) {
    return '$plant, $state';
  }

  @override
  String gardenPlantThirsty(String plant) {
    return '$plant. Se puede regar';
  }

  @override
  String gardenPlantGolden(String plant) {
    return '$plant. Gota dorada: puede crecer un paso más';
  }

  @override
  String get gardenFreshByAction =>
      'Tu acción de hoy mantiene fresco el jardín.';

  @override
  String get gardenHappy => 'Feliz y sana.';

  @override
  String get gardenNoWaterToday => 'Hoy nada necesita agua.';

  @override
  String get gardenWelcomeBack =>
      '¡Qué alegría verte! Con un riego, cada planta se reanima.';

  @override
  String get gardenDryHint =>
      'Registra una acción y reanimarás todas las plantas secas.';

  @override
  String get gardenThirstyAbout => 'Tiene un poco de sed.';

  @override
  String get gardenDryAbout => 'Está muy seca. Un riego la reanima.';

  @override
  String get gardenLostGrowthAbout =>
      'Ha perdido parte de su crecimiento por falta de agua. Con un riego lo recupera todo.';

  @override
  String gardenLoggedActions(int count, String category) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones de reciclaje',
      one: '1 acción de reciclaje',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones de transporte',
      one: '1 acción de transporte',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones de alimentación',
      one: '1 acción de alimentación',
    );
    String _temp3 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones de energía',
      one: '1 acción de energía',
    );
    String _temp4 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones de consumo',
      one: '1 acción de consumo',
    );
    String _temp5 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones relacionadas con el agua',
      one: '1 acción relacionada con el agua',
    );
    String _temp6 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones comunitarias',
      one: '1 acción comunitaria',
    );
    String _temp7 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones de activismo',
      one: '1 acción de activismo',
    );
    String _temp8 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones de aprendizaje',
      one: '1 acción de aprendizaje',
    );
    String _temp9 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString acciones de esta categoría',
      one: '1 acción de esta categoría',
    );
    String _temp10 = intl.Intl.selectLogic(category, {
      'recycling': '$_temp0',
      'transport': '$_temp1',
      'food': '$_temp2',
      'energy': '$_temp3',
      'consumption': '$_temp4',
      'water': '$_temp5',
      'community': '$_temp6',
      'advocacy': '$_temp7',
      'learning': '$_temp8',
      'other': '$_temp9',
    });
    return 'Has registrado $_temp10.';
  }

  @override
  String gardenNearestUnlock(int count, String category, String plant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te faltan $count acciones de reciclaje',
      one: 'Te falta 1 acción de reciclaje',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te faltan $count acciones de transporte',
      one: 'Te falta 1 acción de transporte',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te faltan $count acciones de alimentación',
      one: 'Te falta 1 acción de alimentación',
    );
    String _temp3 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te faltan $count acciones de energía',
      one: 'Te falta 1 acción de energía',
    );
    String _temp4 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te faltan $count acciones de consumo',
      one: 'Te falta 1 acción de consumo',
    );
    String _temp5 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te faltan $count acciones relacionadas con el agua',
      one: 'Te falta 1 acción relacionada con el agua',
    );
    String _temp6 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te faltan $count acciones comunitarias',
      one: 'Te falta 1 acción comunitaria',
    );
    String _temp7 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te faltan $count acciones de activismo',
      one: 'Te falta 1 acción de activismo',
    );
    String _temp8 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te faltan $count acciones de aprendizaje',
      one: 'Te falta 1 acción de aprendizaje',
    );
    String _temp9 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te faltan $count acciones de esta categoría',
      one: 'Te falta 1 acción de esta categoría',
    );
    String _temp10 = intl.Intl.selectLogic(category, {
      'recycling': '$_temp0',
      'transport': '$_temp1',
      'food': '$_temp2',
      'energy': '$_temp3',
      'consumption': '$_temp4',
      'water': '$_temp5',
      'community': '$_temp6',
      'advocacy': '$_temp7',
      'learning': '$_temp8',
      'other': '$_temp9',
    });
    return '$_temp10 para desbloquear en la tienda la semilla de $plant.';
  }

  @override
  String get gardenStageSeed => 'Semilla';

  @override
  String get gardenSeedAbout => 'Riégala y brotará.';

  @override
  String get gardenSproutedAbout => '¡Ha brotado! Hola, pequeña.';

  @override
  String get gardenRevivedAbout => '¡Fresca de nuevo, con todo su crecimiento!';

  @override
  String get gardenWokeAbout => '¡Se ha despertado y se alegra de verte!';

  @override
  String gardenShopBuyFor(int price) {
    final intl.NumberFormat priceNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'Comprar por $priceString puntos',
      one: 'Comprar por 1 punto',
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
      other: 'Comprar otra por $priceString puntos',
      one: 'Comprar otra por 1 punto',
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
      other: '$item por $priceString puntos',
      one: '$item por 1 punto',
    );
    return '$_temp0';
  }

  @override
  String gardenShopInBag(int count) {
    return '$count en tu bolsa';
  }

  @override
  String gardenShopLocked(String progress) {
    return 'Bloqueada. $progress';
  }

  @override
  String get gardenShopBirthday => 'Regalo de cumpleaños';

  @override
  String get gardenShopGrowth => 'Cómo crece';

  @override
  String gardenShopGrowthEffort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'La planta será adulta tras $count riegos, uno al día.',
      one: 'La planta será adulta tras 1 riego, uno al día.',
    );
    return '$_temp0';
  }

  @override
  String gardenShopGrowthBonus(String category) {
    return 'Si tu primera acción del día es de la categoría $category, puede dar una gota dorada a una planta de este tipo que esté creciendo: un riego extra.';
  }

  @override
  String gardenShopWhatCounts(String category) {
    return 'Cuenta cualquier acción de la categoría $category.';
  }

  @override
  String get gardenYourMascot => 'Tu mascota';

  @override
  String get gardenStorySunflower =>
      'Con él empieza cada jardín. Los girasoles jóvenes giran para seguir al sol.';

  @override
  String get gardenGrownSunflower =>
      'Cuando crece del todo, se abre como un gran sol dorado.';

  @override
  String get gardenStoryPinwheel =>
      'Sus pétalos giran como las flechas del reciclaje.';

  @override
  String get gardenGrownPinwheel => 'Cuando crece del todo, sus pétalos giran.';

  @override
  String get gardenStoryDandelion =>
      'Es redondo como una rueda y sus semillas viajan sin combustible.';

  @override
  String get gardenGrownDandelion =>
      'Cuando crece del todo, sus semillas vuelan con el viento.';

  @override
  String get gardenStoryStrawberry =>
      'La comida que crece cerca de casa recorre poco camino hasta tu plato.';

  @override
  String get gardenGrownStrawberry =>
      'Cuando crece del todo, sus fresas pasan de pálidas a rojas.';

  @override
  String get gardenStoryLantern =>
      'Sus farolillos de papel brillan sin electricidad.';

  @override
  String get gardenGrownLantern =>
      'Cuando crece del todo, sus farolillos se encienden.';

  @override
  String get gardenStoryGourd =>
      'Una calabaza seca es una botella que puedes rellenar una y otra vez.';

  @override
  String get gardenGrownGourd =>
      'Cuando crece del todo, su corcho salta de vez en cuando.';

  @override
  String get gardenStoryDewdrop =>
      'Cada flor guarda una sola gota, porque cada gota cuenta.';

  @override
  String get gardenGrownDewdrop =>
      'Cuando crece del todo, sus flores dejan caer gotas de agua.';

  @override
  String get gardenStoryTwinVine =>
      'Dos enredaderas se sostienen entre sí. Juntas forman un corazón.';

  @override
  String get gardenGrownTwinVine => 'Cuando crece del todo, su corazón late.';

  @override
  String get gardenStoryTrumpet =>
      'Esta flor es un megáfono. Alza la voz por la naturaleza.';

  @override
  String get gardenGrownTrumpet =>
      'Cuando crece del todo, se gira hacia tu mascota y toca una melodía.';

  @override
  String get gardenStoryFiddlehead =>
      'Se desenrolla y se convierte en un libro abierto. Siempre hay más que aprender.';

  @override
  String get gardenGrownFiddlehead =>
      'Cuando crece del todo, pasa las páginas.';

  @override
  String get gardenStoryLavender =>
      'Un regalo de cumpleaños dorado de tu mascota. No se puede comprar con puntos.';

  @override
  String get gardenGrownLavender =>
      'Cuando crece del todo, brilla y centellea.';

  @override
  String get gardenMapShort => 'Mapa';

  @override
  String get gardenFollowShort => 'Seguir';

  @override
  String gardenShopPlantOwnedLabel(String plant, int count) {
    return 'Plantar $plant. $count en tu bolsa.';
  }

  @override
  String gardenBedPlanted(int number, String content) {
    return 'Parterre $number: $content';
  }
}
