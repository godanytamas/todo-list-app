// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class AppLocalizationsHu extends AppLocalizations {
  AppLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get appName => 'Alpha Plus';

  @override
  String get commonCancel => 'Mégse';

  @override
  String get commonSave => 'Mentés';

  @override
  String get commonDelete => 'Törlés';

  @override
  String get commonCreate => 'Létrehozás';

  @override
  String get commonBack => 'Vissza';

  @override
  String get commonRename => 'Átnevezés';

  @override
  String get commonRemove => 'Eltávolítás';

  @override
  String get commonEdit => 'Szerkesztés';

  @override
  String commonError(String error) {
    return 'Hiba történt: $error';
  }

  @override
  String get navHome => 'Összesítő';

  @override
  String get navProjects => 'Projektek';

  @override
  String get navSettings => 'Beállítások';

  @override
  String get navMenu => 'Menü';

  @override
  String get navNewProject => 'Új projekt';

  @override
  String get navNoProjects => 'Még nincs projekt';

  @override
  String get settingsProfile => 'Profilom';

  @override
  String get homeGreetingMorning => 'Jó reggelt';

  @override
  String get homeGreetingDay => 'Szia';

  @override
  String get homeGreetingEvening => 'Jó estét';

  @override
  String homeGreeting(String greeting) {
    return '$greeting!';
  }

  @override
  String homeGreetingNamed(String greeting, String name) {
    return '$greeting, $name!';
  }

  @override
  String get homeToday => 'Mai feladatok';

  @override
  String get homeUpcoming => 'Közelgő feladatok';

  @override
  String homeUpcomingSubtitle(int days) {
    return 'következő $days nap';
  }

  @override
  String get projectsArchivedFilter => 'Archiváltak';

  @override
  String get projectsEmptyArchived => 'Nincs archivált projekt';

  @override
  String get projectsEmpty => 'Még nincs projekted';

  @override
  String get projectsEmptyMessage =>
      'Hozz létre egy projektet, és rendezd listákba a feladataidat.';

  @override
  String get projectArchivedLabel => 'Archivált';

  @override
  String projectOpenTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nyitott feladat',
      zero: 'Nincs nyitott feladat',
    );
    return '$_temp0';
  }

  @override
  String get projectEditorNew => 'Új projekt';

  @override
  String get projectEditorEdit => 'Projekt szerkesztése';

  @override
  String get projectNameHint => 'Projekt neve';

  @override
  String get projectColor => 'Szín';

  @override
  String get projectIcon => 'Ikon';

  @override
  String get projectArchive => 'Archiválás';

  @override
  String get projectUnarchive => 'Visszaállítás';

  @override
  String get projectArchivedSnack => 'Projekt archiválva';

  @override
  String get projectRestoredSnack => 'Projekt visszaállítva';

  @override
  String get projectNotFound => 'A projekt nem található';

  @override
  String get projectArchivedBanner =>
      'Ez a projekt archivált. A feladatai nem jelennek meg a főoldalon.';

  @override
  String get listsEmpty => 'Még nincs mappa';

  @override
  String get listsEmptyMessage => 'Hozz létre egy mappát a feladatoknak.';

  @override
  String get listNew => 'Új mappa';

  @override
  String get listNameHint => 'Mappa neve';

  @override
  String get listRenameTitle => 'Mappa átnevezése';

  @override
  String get listDeleteTitle => 'Mappa törlése';

  @override
  String listDeleteMessage(String name) {
    return 'A(z) „$name” mappa és az összes feladata törlődik. Ez nem vonható vissza.';
  }

  @override
  String get listEmpty => 'Üres mappa';

  @override
  String get listEmptyMessage => 'Adj hozzá egy feladatot vagy emlékeztetőt.';

  @override
  String get listAllDone => 'Minden feladat kész! 🎉';

  @override
  String listCompletedSection(int count) {
    return 'Lezárt feladatok ($count)';
  }

  @override
  String get taskQuickAdd => 'Új feladat gyors hozzáadása…';

  @override
  String get taskNew => 'Új feladat';

  @override
  String get taskEdit => 'Feladat szerkesztése';

  @override
  String get taskTitleHint => 'Mit kell tenni?';

  @override
  String get taskNotesHint => 'Jegyzet';

  @override
  String get taskDone => 'Elvégezve';

  @override
  String get taskDue => 'Határidő / emlékeztető';

  @override
  String get taskToday => 'Ma';

  @override
  String get taskTomorrow => 'Holnap';

  @override
  String get taskDate => 'Dátum';

  @override
  String get taskTime => 'Időpont';

  @override
  String get taskTags => 'Címkék';

  @override
  String get taskTagAdd => 'Címke hozzáadása';

  @override
  String get taskSubtasks => 'Részfeladatok';

  @override
  String taskSubtasksProgress(int done, int total, int percent) {
    return 'Részfeladatok  ·  $done/$total ($percent%)';
  }

  @override
  String get taskNewSubtask => 'Új részfeladat';

  @override
  String get taskTitleRequired => 'Adj címet a feladatnak.';

  @override
  String get taskDeleteTitle => 'Feladat törlése';

  @override
  String get taskDeleteMessage => 'Biztosan törlöd ezt a feladatot?';

  @override
  String get dateToday => 'Ma';

  @override
  String get dateTomorrow => 'Holnap';

  @override
  String get dateYesterday => 'Tegnap';

  @override
  String get authEmail => 'Email-cím';

  @override
  String get authPassword => 'Jelszó';

  @override
  String get authName => 'Név';

  @override
  String get authSignInTitle => 'Bejelentkezés';

  @override
  String get authSignInSubtitle =>
      'A feladataid minden eszközödön szinkronban maradnak.';

  @override
  String get authForgotPassword => 'Elfelejtett jelszó';

  @override
  String get authSignInButton => 'Bejelentkezés';

  @override
  String get authNoAccount => 'Még nincs fiókod?';

  @override
  String get authRegisterLink => 'Regisztráció';

  @override
  String get authRegisterTitle => 'Regisztráció';

  @override
  String get authRegisterSubtitle => 'Hozd létre a fiókodat email-címmel.';

  @override
  String get authPasswordAgain => 'Jelszó még egyszer';

  @override
  String get authCreateAccount => 'Fiók létrehozása';

  @override
  String get authHaveAccount => 'Van már fiókod?';

  @override
  String get authForgotTitle => 'Elfelejtett jelszó';

  @override
  String get authForgotSubtitle =>
      'Add meg az email-címed, és küldünk egy visszaállító linket.';

  @override
  String get authSendLink => 'Link küldése';

  @override
  String get authCheckInbox => 'Nézd meg a postafiókodat';

  @override
  String authResetSent(String email) {
    return 'Ha létezik fiók a(z) $email címmel, elküldtük rá a jelszó-visszaállító linket.';
  }

  @override
  String get authBackToSignIn => 'Vissza a bejelentkezéshez';

  @override
  String get valEmailEmpty => 'Add meg az email-címed.';

  @override
  String get valEmailInvalid => 'Érvénytelen email-cím.';

  @override
  String get valPasswordEmpty => 'Add meg a jelszót.';

  @override
  String get valPasswordShort => 'Legalább 6 karakter.';

  @override
  String get valRequired => 'Kötelező mező.';

  @override
  String get valNameRequired => 'Add meg a neved.';

  @override
  String get valPasswordsMismatch => 'A két jelszó nem egyezik.';

  @override
  String get valValuesMismatch => 'A két érték nem egyezik.';

  @override
  String get valCurrentPassword => 'Add meg a jelenlegi jelszavad.';

  @override
  String get errInvalidEmail => 'Érvénytelen email-cím.';

  @override
  String get errUserDisabled => 'Ez a fiók le van tiltva.';

  @override
  String get errWrongCredentials => 'Hibás email-cím vagy jelszó.';

  @override
  String get errEmailInUse => 'Ezzel az email-címmel már regisztráltak.';

  @override
  String get errWeakPassword =>
      'A jelszó túl gyenge (legalább 6 karakter kell).';

  @override
  String get errRecentLogin =>
      'Biztonsági okból jelentkezz be újra, majd próbáld meg ismét.';

  @override
  String get errTooManyRequests =>
      'Túl sok próbálkozás. Várj egy kicsit, majd próbáld újra.';

  @override
  String get errNetwork => 'Nincs internetkapcsolat.';

  @override
  String get errNotSignedIn => 'Nem vagy bejelentkezve.';

  @override
  String get errUnknown => 'Ismeretlen hiba történt.';

  @override
  String get errUnexpected => 'Váratlan hiba történt. Próbáld újra.';

  @override
  String get profileEmailNotVerified => 'Az email-címed nincs megerősítve';

  @override
  String get profileEmailNotVerifiedHint =>
      'Nézd meg a postafiókodat, vagy kérj új megerősítő levelet.';

  @override
  String get profileResend => 'Újraküldés';

  @override
  String get profileVerificationSent => 'Megerősítő levél elküldve.';

  @override
  String get profileChangeName => 'Név módosítása';

  @override
  String get profileNameUpdated => 'Név frissítve.';

  @override
  String get profileFullNameHint => 'Teljes név';

  @override
  String get profileChangeEmail => 'Email-cím módosítása';

  @override
  String get profileChangeEmailDescription =>
      'Az új címre megerősítő levelet küldünk. A cím csak a levélben található link jóváhagyása után változik meg.';

  @override
  String get profileNewEmail => 'Új email-cím';

  @override
  String get profileSendVerification => 'Megerősítő levél küldése';

  @override
  String get profileEmailChangeSent =>
      'Megerősítő levél elküldve az új címre. Jóváhagyás után jelentkezz be újra.';

  @override
  String get profileChangePassword => 'Jelszó módosítása';

  @override
  String get profileNewPassword => 'Új jelszó';

  @override
  String get profileNewPasswordAgain => 'Új jelszó még egyszer';

  @override
  String get profilePasswordChanged => 'Jelszó módosítva.';

  @override
  String get profileCurrentPassword => 'Jelenlegi jelszó';

  @override
  String get profileSignOut => 'Kijelentkezés';

  @override
  String get profileSignOutConfirm => 'Biztosan kijelentkezel?';

  @override
  String get profileEmailVerifiedCheck => 'Már megerősítettem';

  @override
  String get settingsAppearance => 'Megjelenés';

  @override
  String get settingsAbout => 'Névjegy';

  @override
  String get themeTitle => 'Téma';

  @override
  String get themeSystem => 'Rendszer';

  @override
  String get themeSystemHint => 'Az eszköz beállítását követi';

  @override
  String get themeLight => 'Világos';

  @override
  String get themeDark => 'Sötét';

  @override
  String aboutVersion(String version) {
    return 'Verzió: $version';
  }

  @override
  String get aboutDescription =>
      'Letisztult feladatkezelő projektekkel, mappákkal, részfeladatokkal és címkékkel, minden eszközödön szinkronban.';

  @override
  String aboutCopyright(String year) {
    return '© $year Godány Tamás';
  }

  @override
  String get quickList => 'Gyors lista';

  @override
  String get taskLocation => 'Hely';

  @override
  String get taskLocationQuick => 'Gyors lista (projekt nélkül)';

  @override
  String get projectFolders => 'Mappák';

  @override
  String get projectTasks => 'Feladatok';

  @override
  String get projectTasksEmpty => 'Még nincs feladat közvetlenül a projektben.';

  @override
  String get taskHasNotes => 'Jegyzet';

  @override
  String get commonOk => 'OK';

  @override
  String get navSearch => 'Keresés';

  @override
  String get navTags => 'Címkék';

  @override
  String tagsMore(int count) {
    return 'további $count';
  }

  @override
  String get tagsAllTitle => 'Összes címke';

  @override
  String get tagsEmpty =>
      'Még nincsenek címkék. Adj címkét a feladataidhoz, és itt megjelennek.';

  @override
  String tagTaskCount(int count) {
    return '$count feladat';
  }

  @override
  String get searchHint => 'Keresés címben, címkében, leírásban…';

  @override
  String get searchStatusOpen => 'Nyitott';

  @override
  String get searchStatusDone => 'Elvégzett';

  @override
  String get searchStatusAll => 'Mind';

  @override
  String searchResults(int count) {
    return '$count találat';
  }

  @override
  String get searchNoResults => 'Nincs a feltételeknek megfelelő feladat.';

  @override
  String get searchPrompt => 'Írj be keresőszót, vagy válassz szűrőt.';

  @override
  String get searchClear => 'Szűrők törlése';

  @override
  String dailyGoalTooltip(int goal) {
    return 'Napi cél: $goal elvégzett feladat';
  }

  @override
  String dailyGoalSemantics(int done, int goal) {
    return 'Ma $done / $goal feladat elvégezve';
  }

  @override
  String get taskLocationNewFolder => 'Új mappa…';

  @override
  String taskLocationNewFolderNamed(String name) {
    return '$name (új)';
  }

  @override
  String get languageTitle => 'Nyelv';

  @override
  String get languageSystem => 'Rendszer nyelve';

  @override
  String get languageSystemHint =>
      'A készülék nyelve (ha nem magyar, akkor angol)';

  @override
  String get searchStatus => 'Állapot';

  @override
  String get searchTags => 'Címkék';

  @override
  String get searchProjects => 'Projektek';

  @override
  String get filterClear => 'Törlés';

  @override
  String get filterDone => 'Kész';

  @override
  String get homeAllClearTitle => 'Tarts egy kávészünetet!';

  @override
  String get homeAllClearMessage =>
      'Nincs egy feladat sem. Ha valami eszedbe jut, vedd fel fent.';

  @override
  String get taskUrgent => 'Sürgős';

  @override
  String get taskUrgentHint => 'Külön szegmensben látszik az összesítőn';

  @override
  String get homeUrgent => 'Sürgős';

  @override
  String get searchUrgency => 'Sürgősség';

  @override
  String get searchUrgencyAll => 'Sürgősség: mind';

  @override
  String get taskRecurrence => 'Ismétlődés';

  @override
  String get recurNone => 'Nem ismétlődik';

  @override
  String recurEveryDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n naponta',
      one: 'Naponta',
    );
    return '$_temp0';
  }

  @override
  String recurEveryWeeks(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n hetente',
      one: 'Hetente',
    );
    return '$_temp0';
  }

  @override
  String recurEveryMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n havonta',
      one: 'Havonta',
    );
    return '$_temp0';
  }

  @override
  String recurEveryYears(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n évente',
      one: 'Évente',
    );
    return '$_temp0';
  }

  @override
  String get recurLess => 'Gyakrabban';

  @override
  String get recurMore => 'Ritkábban';

  @override
  String get recurHint =>
      'Teljesítéskor automatikusan létrejön a következő alkalom.';

  @override
  String get navRecentlyDone => 'Nemrég lezárt';

  @override
  String get recentlyDoneEmpty => 'Még nincs lezárt feladat.';

  @override
  String get authFirstName => 'Keresztnév';

  @override
  String get authLastName => 'Vezetéknév';

  @override
  String syncWriteFailed(String code) {
    return 'Nem sikerült menteni a felhőbe ($code). Ez a változás lehet, hogy csak ezen az eszközön látszik.';
  }

  @override
  String get timeInvalid => 'Adj meg érvényes időpontot (00:00–23:59).';

  @override
  String get settingsGoals => 'Napi cél';

  @override
  String get goalDailyTitle => 'Napi feladatszám';

  @override
  String get goalDailyHint =>
      'A feladatok és a részfeladatok is beleszámítanak. A jobb felső sarokban látszik.';

  @override
  String get searchDue => 'Határidő';

  @override
  String get searchDueAny => 'Bármikor';

  @override
  String get searchDueToday => 'Mai és lejárt';

  @override
  String get searchDueUpcoming => 'Következő 7 nap';

  @override
  String homeMoreTasks(int count) {
    return 'További feladatok ($count)';
  }

  @override
  String get commonExpand => 'Részfeladatok megjelenítése';

  @override
  String get commonCollapse => 'Részfeladatok elrejtése';

  @override
  String get reminderTitle => 'Emlékeztető';

  @override
  String get reminderNone => 'Nincs emlékeztető';

  @override
  String get reminderAtTime => 'A határidő idejében';

  @override
  String reminderMinutesBefore(int count) {
    return '$count perccel előtte';
  }

  @override
  String reminderHoursBefore(int count) {
    return '$count órával előtte';
  }

  @override
  String reminderDaysBefore(int count) {
    return '$count nappal előtte';
  }

  @override
  String get reminderCustom => 'Egyéni…';

  @override
  String get reminderNeedsDue => 'Emlékeztetőhöz adj meg határidőt';

  @override
  String get reminderUnitMinutes => 'perccel előtte';

  @override
  String get reminderUnitHours => 'órával előtte';

  @override
  String get reminderUnitDays => 'nappal előtte';

  @override
  String get navNotifications => 'Értesítések';

  @override
  String get notificationsEmpty => 'Még nincs értesítés.';

  @override
  String get notificationsTaskMissing => 'Ez a feladat már nem létezik.';

  @override
  String get notificationsMarkAllRead => 'Mind olvasott';

  @override
  String get notificationsDisabled =>
      'Ezen az eszközön ki vannak kapcsolva az értesítések. A rendszerbeállításokban engedélyezheted.';

  @override
  String get notificationsEnable => 'Értesítések bekapcsolása';

  @override
  String pushSetupFailed(String reason) {
    return 'Ezen az eszközön nem sikerült bekapcsolni a push értesítéseket: $reason';
  }

  @override
  String get commonRetry => 'Újra';

  @override
  String get commonOpen => 'Megnyitás';

  @override
  String taskCompletedAt(String when) {
    return 'Lezárva: $when';
  }

  @override
  String get notificationsMarkUnread => 'Olvasatlannak jelölés';

  @override
  String get notificationsMarkRead => 'Olvasottnak jelölés';

  @override
  String get settingsNotifications => 'Értesítések';

  @override
  String get pushToggleTitle => 'Push értesítések ezen az eszközön';

  @override
  String get pushToggleHint =>
      'Kikapcsolva ez az eszköz nem kap push üzenetet. Az emlékeztetők az Értesítések listában ekkor is megjelennek.';

  @override
  String get homeReminders => 'Emlékeztetők';

  @override
  String get commonUndo => 'Visszavonás';

  @override
  String get taskDeletedSnack => 'Feladat törölve';

  @override
  String get notificationsDelete => 'Törlés';

  @override
  String get notificationsDeleteAll => 'Összes törlése';

  @override
  String get notificationsDeleteAllTitle => 'Törlöd az összes értesítést?';

  @override
  String get notificationsDeleteAllMessage =>
      'Az értesítések listája minden eszközön kiürül. Ez nem vonható vissza.';

  @override
  String get commonMore => 'Továbbiak';

  @override
  String get taskArchive => 'Archiválás';

  @override
  String get taskReopen => 'Visszanyitás';

  @override
  String get notificationsReadShort => 'Olvasott';

  @override
  String get notificationsUnreadShort => 'Olvasatlan';

  @override
  String get notifKindScheduled => 'Ütemezett emlékeztető';

  @override
  String get notifKindRecurring => 'Visszatérő emlékeztető';

  @override
  String get notifKindSystem => 'Rendszerüzenet';

  @override
  String get notifFilterAll => 'Mind';

  @override
  String get notifFilterScheduled => 'Ütemezett';

  @override
  String get notifFilterRecurring => 'Visszatérő';

  @override
  String get notifFilterSystem => 'Rendszer';

  @override
  String get updateRequiredTitle => 'Frissítés szükséges';

  @override
  String get updateRequiredMessage =>
      'Az app egy fontos frissítést kapott. A további használathoz frissítsd a legújabb verzióra.';

  @override
  String get updateRequiredButton => 'Frissítés';

  @override
  String get folderLocked => 'Zárolt mappa';

  @override
  String get folderLockedHint =>
      'A mappa tartalmának megtekintéséhez add meg a jelszót.';

  @override
  String get folderPassword => 'Jelszó';

  @override
  String get folderPasswordConfirm => 'Jelszó még egyszer';

  @override
  String get folderUnlock => 'Feloldás';

  @override
  String get folderWrongPassword => 'Hibás jelszó.';

  @override
  String get folderRememberPassword =>
      'Jelszó mentése a kulcskarikára ezen az eszközön';

  @override
  String get folderForgotPassword => 'Elfelejtett jelszó?';

  @override
  String get folderSetPassword => 'Jelszóvédelem beállítása';

  @override
  String get folderChangePassword => 'Jelszó módosítása';

  @override
  String get folderRemovePassword => 'Jelszóvédelem kikapcsolása';

  @override
  String get folderLockNow => 'Zárolás most';

  @override
  String get folderPasswordMismatch => 'A két jelszó nem egyezik.';

  @override
  String get folderPasswordTooShort => 'Legalább 4 karakter legyen.';

  @override
  String get folderResetTitle => 'Jelszó visszaállítása';

  @override
  String get folderResetMessage =>
      'Küldünk egy 6 jegyű kódot a fiókod e-mail címére. A kóddal új jelszót adhatsz meg a mappának.';

  @override
  String get folderResetSend => 'Kód küldése';

  @override
  String folderResetSent(String email) {
    return 'Elküldtük a kódot ide: $email';
  }

  @override
  String get folderResetCode => 'Kód az e-mailből';

  @override
  String get folderResetNewPassword => 'Új jelszó';

  @override
  String get folderResetDone => 'Új jelszó beállítva.';

  @override
  String folderResetFailed(String error) {
    return 'Nem sikerült: $error';
  }

  @override
  String get folderLockedCount => 'Zárolva';

  @override
  String get folderPasswordSaved => 'Jelszóvédelem bekapcsolva.';

  @override
  String get folderResetWrongCode => 'Hibás kód.';

  @override
  String get folderResetExpired => 'A kód lejárt. Kérj újat.';

  @override
  String get folderResetTooMany => 'Túl sok hibás próbálkozás. Kérj új kódot.';

  @override
  String get folderResetNoEmail => 'A fiókodhoz nem tartozik e-mail cím.';

  @override
  String get folderResetMailFailed =>
      'Nem sikerült elküldeni az e-mailt. Próbáld újra később.';

  @override
  String get folderUnlockBiometric => 'Feloldás Face ID / Touch ID-val';

  @override
  String get folderBiometricOption =>
      'Feloldás Face ID / Touch ID-val ezen az eszközön';

  @override
  String folderBiometricReason(String name) {
    return 'A(z) „$name” mappa feloldása';
  }

  @override
  String get folderEscrowFailed =>
      'Jelszóvédelem bekapcsolva, de a visszaállítási kulcsot nem sikerült a szerveren elhelyezni, így az elfelejtett jelszó most nem állítható vissza.';

  @override
  String get folderLockedTaskSnack =>
      'Ez a feladat egy zárolt mappában van. Előbb oldd fel a mappát.';

  @override
  String get folderSyncOption => 'Szinkronizálás iCloud-kulcskarikával';

  @override
  String get folderSyncHint =>
      'Az azonos Apple ID-s iPhone-on, iPaden és Macen is feloldható.';

  @override
  String get homeNotifications => 'Új értesítések';

  @override
  String get listArchive => 'Archiválás';

  @override
  String get listRestore => 'Visszaállítás';

  @override
  String get listArchiveTitle => 'Mappa archiválása';

  @override
  String listArchiveMessage(String name) {
    return 'A(z) „$name” mappa elrejtődik, a feladatai nem jelennek meg a főoldalon és a keresésben. Bármikor visszaállíthatod.';
  }

  @override
  String listArchiveOpenTasks(int count) {
    return 'Figyelem: a mappában még $count nyitott feladat van!';
  }

  @override
  String get listArchivedSnack => 'Mappa archiválva';

  @override
  String get listRestoredSnack => 'Mappa visszaállítva';

  @override
  String listArchivedFolders(int count) {
    return 'Archivált ($count)';
  }

  @override
  String get listArchivedBanner =>
      'Ez a mappa archivált. A feladatai nem jelennek meg a főoldalon és a keresésben.';

  @override
  String get taskType => 'Típus';

  @override
  String get taskTypeTask => 'Feladat';

  @override
  String get taskTypeBug => 'Hiba';

  @override
  String get taskTypeQuestion => 'Kérdés';

  @override
  String get taskState => 'Állapot';

  @override
  String get stateTodo => 'Teendő';

  @override
  String get stateDone => 'Kész';

  @override
  String get projectStates => 'Állapotok';

  @override
  String get projectStatesHint =>
      'Az első a kezdő, az utolsó a kész állapot. Húzással rendezheted a köztes állapotokat.';

  @override
  String get projectStateAdd => 'Új állapot';

  @override
  String get projectStateName => 'Állapot neve';

  @override
  String get viewList => 'Lista';

  @override
  String get viewBoard => 'Board';

  @override
  String get boardEmptyColumn => 'Nincs feladat';

  @override
  String projectsFolderCount(int count) {
    return '$count mappa';
  }

  @override
  String projectsTaskCount(int count) {
    return '$count feladat';
  }

  @override
  String projectsOpenCount(int count) {
    return '$count nyitott';
  }

  @override
  String projectsUpdated(String date) {
    return 'Frissítve: $date';
  }

  @override
  String get projectsColName => 'Projekt';

  @override
  String get projectsColFolders => 'Mappák';

  @override
  String get projectsColTasks => 'Feladatok';

  @override
  String get projectsColUpdated => 'Utoljára frissítve';

  @override
  String projectsArchivedSection(int count) {
    return 'Archivált projektek ($count)';
  }

  @override
  String get projectArchiveTitle => 'Projekt archiválása';

  @override
  String projectArchiveMessage(String name) {
    return 'A(z) „$name” projekt a lista aljára kerül, a feladatai nem jelennek meg a főoldalon és a keresésben. Bármikor visszaállíthatod.';
  }

  @override
  String projectArchiveOpenTasks(int count) {
    return 'Figyelem: a projektben még $count nyitott feladat van!';
  }
}
