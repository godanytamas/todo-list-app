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
  String get projectsEmptyArchived => 'Nincs archivált projekt';

  @override
  String get projectsEmpty => 'Még nincs projekted';

  @override
  String get projectsEmptyMessage =>
      'Hozz létre egy projektet, és rendezd listákba a feladataidat.';

  @override
  String get projectArchivedLabel => 'Archivált';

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
  String get projectArchive => 'Project archiválása';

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
  String get listAllDone => 'Minden feladat kész!';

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
      'Letisztult feladatkezelő projektekkel, jegyzetekkel, részfeladatokkal és címkékkel, minden eszközödön szinkronban.';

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
  String get projectNotes => 'Jegyzetek';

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
  String get settingsGoals => 'Alkalmazás';

  @override
  String get settingsDailyGoalSection => 'Napi cél';

  @override
  String get projectSettingsGeneral => 'Projekt';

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
  String get taskReopen => 'Újranyitás';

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
  String get noteLocked => 'Zárolt jegyzet';

  @override
  String get noteLockedHint =>
      'A jegyzet tartalmának megtekintéséhez add meg a jelszót.';

  @override
  String get notePassword => 'Jelszó';

  @override
  String get notePasswordConfirm => 'Jelszó még egyszer';

  @override
  String get noteUnlock => 'Feloldás';

  @override
  String get noteWrongPassword => 'Hibás jelszó.';

  @override
  String get noteForgotPassword => 'Elfelejtett jelszó?';

  @override
  String get noteSetPassword => 'Jelszóvédelem beállítása';

  @override
  String get noteChangePassword => 'Jelszó módosítása';

  @override
  String get noteRemovePassword => 'Jelszóvédelem kikapcsolása';

  @override
  String get noteLockNow => 'Zárolás most';

  @override
  String get notePasswordMismatch => 'A két jelszó nem egyezik.';

  @override
  String get notePasswordTooShort => 'Legalább 4 karakter legyen.';

  @override
  String get noteResetTitle => 'Jelszó visszaállítása';

  @override
  String get noteResetMessage =>
      'Küldünk egy 6 jegyű kódot a fiókod e-mail címére. A kóddal új jelszót adhatsz meg a jegyzetnek.';

  @override
  String get noteResetSend => 'Kód küldése';

  @override
  String noteResetSent(String email) {
    return 'Elküldtük a kódot ide: $email';
  }

  @override
  String get noteResetCode => 'Kód az e-mailből';

  @override
  String get noteResetNewPassword => 'Új jelszó';

  @override
  String get noteResetDone => 'Új jelszó beállítva.';

  @override
  String noteResetFailed(String error) {
    return 'Nem sikerült: $error';
  }

  @override
  String get notePasswordSaved => 'Jelszóvédelem bekapcsolva.';

  @override
  String get noteResetWrongCode => 'Hibás kód.';

  @override
  String get noteResetExpired => 'A kód lejárt. Kérj újat.';

  @override
  String get noteResetTooMany => 'Túl sok hibás próbálkozás. Kérj új kódot.';

  @override
  String get noteResetNoEmail => 'A fiókodhoz nem tartozik e-mail cím.';

  @override
  String get noteResetMailFailed =>
      'Nem sikerült elküldeni az e-mailt. Próbáld újra később.';

  @override
  String get noteUnlockBiometric => 'Feloldás Face ID / Touch ID-val';

  @override
  String get noteBiometricOption =>
      'Feloldás Face ID / Touch ID-val ezen az eszközön';

  @override
  String noteBiometricReason(String name) {
    return 'A(z) „$name” jegyzet feloldása';
  }

  @override
  String get noteEscrowFailed =>
      'Jelszóvédelem bekapcsolva, de a visszaállítási kulcsot nem sikerült a szerveren elhelyezni, így az elfelejtett jelszó most nem állítható vissza.';

  @override
  String get noteSyncOption => 'Szinkronizálás iCloud-kulcskarikával';

  @override
  String get noteSyncHint =>
      'Az azonos Apple ID-s iPhone-on, iPaden és Macen is feloldható.';

  @override
  String get homeNotifications => 'Új értesítések';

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
  String get stateTodo => 'Backlog';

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
  String projectsNoteCount(int count) {
    return '$count jegyzet';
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
  String get projectsColNotes => 'Jegyzetek';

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

  @override
  String projectArchiveTypeName(String name) {
    return 'A megerősítéshez írd be a projekt nevét: $name';
  }

  @override
  String get projectDangerZone => 'Veszélyes zóna';

  @override
  String get noteNew => 'Új jegyzet';

  @override
  String get noteTitleHint => 'Jegyzet címe';

  @override
  String get noteRenameTitle => 'Jegyzet átnevezése';

  @override
  String get noteDeleteTitle => 'Jegyzet törlése';

  @override
  String noteDeleteMessage(String name) {
    return 'A(z) „$name” jegyzet törlődik. Ez nem vonható vissza.';
  }

  @override
  String get noteUntitled => 'Névtelen jegyzet';

  @override
  String noteLiveEditing(String names) {
    return 'Itt szerkeszt: $names';
  }

  @override
  String noteEditLockedBy(String name) {
    return '$name szerkeszti ezt a jegyzetet. Amíg be nem fejezi, csak olvasható; a mentett változásai itt is megjelennek.';
  }

  @override
  String get noteLiveOffline =>
      'Nincs élő kapcsolat, ezért a közös szerkesztés most nem működik. A változásaid a szokásos módon mentődnek.';

  @override
  String get noteContentHint => 'Írj ide…';

  @override
  String get noteSaving => 'Mentés…';

  @override
  String get noteSaved => 'Mentve';

  @override
  String get taskAttachments => 'Csatolmányok';

  @override
  String get taskAttach => 'Tallózás';

  @override
  String taskAttachHint(int mb) {
    return 'Fájlonként legfeljebb $mb MB, feladatonként 10 fájl.';
  }

  @override
  String get taskAttachUploading => 'Feltöltés…';

  @override
  String taskAttachTooLarge(String name, int mb) {
    return 'A(z) „$name” túl nagy (legfeljebb $mb MB).';
  }

  @override
  String get taskAttachLimit => 'Legfeljebb 10 fájl csatolható.';

  @override
  String taskAttachFailed(String name) {
    return 'Nem sikerült feltölteni: $name';
  }

  @override
  String get taskAttachWait => 'Várd meg, amíg a feltöltés befejeződik.';

  @override
  String get taskAttachOpenFailed => 'A fájlt nem sikerült megnyitni.';

  @override
  String get taskAttachDrop => 'Húzd ide a fájlokat';

  @override
  String get taskAttachDropOr => 'vagy';

  @override
  String taskAttachPickFailed(String error) {
    return 'Nem sikerült megnyitni a fájlválasztót: $error';
  }

  @override
  String get notifKindInvite => 'Projekt meghívó';

  @override
  String get notifFilterInvite => 'Meghívók';

  @override
  String get projectSettings => 'Beállítások';

  @override
  String get projectSettingsTooltip => 'Projektbeállítások';

  @override
  String get shareCollaborators => 'Közreműködők';

  @override
  String get shareOwnerHint =>
      'Hívj meg másokat e-mail címmel. Az elfogadás után szerkeszthetik a projekt feladatait és jegyzeteit.';

  @override
  String get shareMemberHint =>
      'Ezt a projektet megosztották veled. Közreműködőt csak a tulajdonos hívhat meg vagy távolíthat el.';

  @override
  String get shareInviteHint => 'E-mail cím';

  @override
  String get shareInvite => 'Meghívás';

  @override
  String shareInviteSent(String email) {
    return 'Meghívó elküldve: $email.';
  }

  @override
  String shareInviteSentNoMail(String email) {
    return 'Meghívó létrehozva ($email), de az e-mailt nem sikerült elküldeni. Később küldd újra.';
  }

  @override
  String get shareInvitePending => 'Függő meghívó';

  @override
  String get shareInviteResend => 'Meghívó újraküldése';

  @override
  String get shareInviteRevoke => 'Meghívó visszavonása';

  @override
  String shareInviteRevoked(String email) {
    return 'A meghívó visszavonva: $email.';
  }

  @override
  String get shareOwner => 'Tulajdonos';

  @override
  String get shareYou => 'te';

  @override
  String get shareUnknownMember => 'Közreműködő';

  @override
  String get shareRemove => 'Eltávolítás';

  @override
  String get shareRemoveTitle => 'Közreműködő eltávolítása';

  @override
  String shareRemoveMessage(String name, String project) {
    return '$name többé nem látja a(z) „$project” projektet.';
  }

  @override
  String get shareLeave => 'Kilépés a projektből';

  @override
  String get shareLeaveTitle => 'Kilépés a projektből';

  @override
  String shareLeaveMessage(String project) {
    return 'Többé nem látod a(z) „$project” projektet. A tulajdonos újra meghívhat.';
  }

  @override
  String shareLeft(String project) {
    return 'Kiléptél: „$project”.';
  }

  @override
  String get shareSharedWithMe => 'Megosztva velem';

  @override
  String get shareMyProjects => 'Saját projektek';

  @override
  String get shareInvitesSection => 'Meghívók';

  @override
  String get shareSharedProject => 'Megosztott projekt';

  @override
  String shareInvitedBy(String name) {
    return 'Meghívott: $name';
  }

  @override
  String get shareErrorAlreadyMember => 'Már közreműködő a projektben.';

  @override
  String get shareErrorWrongEmail =>
      'Ez a meghívó egy másik e-mail címre szól.';

  @override
  String get shareErrorGeneric => 'Valami hiba történt. Próbáld újra.';

  @override
  String get inviteTitle => 'Projekt meghívó';

  @override
  String get inviteSomeone => 'Valaki';

  @override
  String inviteMessage(String name, String project) {
    return '$name meghívott, hogy dolgozz vele a(z) „$project” projekten.';
  }

  @override
  String inviteRecipient(String email) {
    return 'Címzett: $email';
  }

  @override
  String get inviteSignInHint =>
      'A meghívó elfogadásához jelentkezz be ezzel az e-mail címmel.';

  @override
  String get inviteRegisterHint =>
      'A meghívó elfogadásához regisztrálj ezzel az e-mail címmel.';

  @override
  String get inviteAccept => 'Elfogadás';

  @override
  String get inviteDecline => 'Elutasítás';

  @override
  String get inviteBackToApp => 'Vissza az alkalmazásba';

  @override
  String get inviteNotFound => 'Ez a meghívó nem létezik, vagy törölték.';

  @override
  String get inviteNoLongerValid => 'Ez a meghívó már nem érvényes.';

  @override
  String get inviteAlreadyAccepted => 'Ezt a meghívót már elfogadták.';

  @override
  String get inviteOpenProject => 'Projekt megnyitása';

  @override
  String inviteWrongAccount(String email, String current) {
    return 'Ez a meghívó a(z) $email címre szól, de te $current fiókkal vagy bejelentkezve. Az elfogadáshoz a meghívott címmel jelentkezz be.';
  }

  @override
  String get inviteSwitchAccount => 'Bejelentkezés másik fiókkal';

  @override
  String shareLeaving(String project) {
    return 'Kilépés folyamatban: „$project”…';
  }

  @override
  String get commonYou => 'Te';

  @override
  String get notifKindMention => 'Említés';

  @override
  String get notifKindAssigned => 'Rád bízott feladat';

  @override
  String get notifFilterMention => 'Említések';

  @override
  String get notifFilterAssigned => 'Rám bízott';

  @override
  String get taskAssignee => 'Felelős';

  @override
  String get taskAssigneeNone => 'Senki';

  @override
  String get taskAssignedToMe => 'Rám bízott';

  @override
  String get taskComments => 'Megjegyzések';

  @override
  String get commentsEmpty => 'Még nincs megjegyzés.';

  @override
  String get commentsHint => 'Írj megjegyzést…';

  @override
  String get commentsHintMention =>
      'Írj megjegyzést… (@ jellel említhetsz valakit)';

  @override
  String get commentsSend => 'Küldés';

  @override
  String get activityTitle => 'Tevékenységnapló';

  @override
  String get activityShow => 'Tevékenységnapló megjelenítése';

  @override
  String get activityHide => 'Tevékenységnapló elrejtése';

  @override
  String get activityEmpty => 'Még nincs tevékenység.';

  @override
  String activityMore(int count) {
    return 'További $count megjelenítése';
  }

  @override
  String activityTaskCreated(String actor, String title) {
    return '$actor létrehozta a(z) „$title” feladatot';
  }

  @override
  String activityTaskUpdated(String actor, String title) {
    return '$actor módosította: „$title”';
  }

  @override
  String activityTaskRenamed(String actor, String old, String title) {
    return '$actor átnevezte: „$old” → „$title”';
  }

  @override
  String activityTaskClosed(String actor, String title) {
    return '$actor lezárta (nem releváns): „$title”';
  }

  @override
  String get taskClose => 'Lezárás';

  @override
  String get taskCloseHint => 'Lezárás elkészülés nélkül (már nem releváns)';

  @override
  String get taskClosed => 'Lezárva';

  @override
  String get taskAssignToMe => 'Rám bízom';

  @override
  String get taskSaved => 'Mentve';

  @override
  String get taskUnsavedTitle => 'Nem mentett módosítások';

  @override
  String get taskUnsavedMessage =>
      'Vannak mentetlen módosításaid. Elveted őket?';

  @override
  String get taskDiscard => 'Elvetés';

  @override
  String get commentPin => 'Kitűzés';

  @override
  String get commentUnpin => 'Kitűzés megszüntetése';

  @override
  String get commentPinned => 'Kitűzve';

  @override
  String get activityDoCreated => 'létrehozta a feladatot';

  @override
  String get activityDoUpdated => 'módosította a feladatot';

  @override
  String activityDoRenamed(String old, String title) {
    return 'átnevezte: „$old” → „$title”';
  }

  @override
  String get activityDoCompleted => 'elvégezte';

  @override
  String get activityDoClosed => 'lezárta (nem releváns)';

  @override
  String get activityDoReopened => 'újranyitotta';

  @override
  String get activityDoDeleted => 'törölte';

  @override
  String get activityDoAssigned => 'kiosztotta neki:';

  @override
  String get activityDoUnassigned => 'levette a felelőst';

  @override
  String activityDoStateChanged(String state) {
    return 'áthelyezte ide: $state';
  }

  @override
  String get activityDoCommented => 'megjegyzést írt';

  @override
  String activityTaskCompleted(String actor, String title) {
    return '$actor elvégezte: „$title”';
  }

  @override
  String activityTaskReopened(String actor, String title) {
    return '$actor újranyitotta: „$title”';
  }

  @override
  String activityTaskDeleted(String actor, String title) {
    return '$actor törölte a(z) „$title” feladatot';
  }

  @override
  String activityTaskAssigned(String actor, String title, String assignee) {
    return '$actor kiosztotta: „$title” → $assignee';
  }

  @override
  String activityTaskUnassigned(String actor, String title) {
    return '$actor levette a felelőst: „$title”';
  }

  @override
  String activityTaskStateChanged(String actor, String title, String state) {
    return '$actor áthelyezte: „$title” → $state';
  }

  @override
  String activityTaskCommented(String actor, String title) {
    return '$actor megjegyzést írt: „$title”';
  }

  @override
  String activityNoteCreated(String actor, String title) {
    return '$actor létrehozta a(z) „$title” jegyzetet';
  }

  @override
  String activityNoteRenamed(String actor, String old, String title) {
    return '$actor átnevezte a jegyzetet: „$old” → „$title”';
  }

  @override
  String activityNoteDeleted(String actor, String title) {
    return '$actor törölte a(z) „$title” jegyzetet';
  }

  @override
  String get noteArchive => 'Archiválás';

  @override
  String get noteArchivedSnack => 'Jegyzet archiválva';

  @override
  String get noteRestore => 'Visszaállítás';

  @override
  String get noteRestoredSnack => 'Jegyzet visszaállítva';

  @override
  String get noteDeleteForever => 'Végleges törlés';

  @override
  String notesArchivedLink(int count) {
    return 'Archivált jegyzetek ($count)';
  }

  @override
  String get notesArchivedTitle => 'Archivált jegyzetek';

  @override
  String get notesArchivedEmpty => 'Ebben a projektben nincs archivált jegyzet';

  @override
  String get noteArchivedBanner => 'Ez a jegyzet archivált.';

  @override
  String activityNoteArchived(String actor, String title) {
    return '$actor archiválta a(z) „$title” jegyzetet';
  }

  @override
  String activityNoteRestored(String actor, String title) {
    return '$actor visszaállította a(z) „$title” jegyzetet';
  }

  @override
  String get commentReply => 'Válasz';

  @override
  String get commentReplyHint => 'Írj választ…';

  @override
  String get notesColArchived => 'Archiválva';

  @override
  String get noteColName => 'Jegyzet';

  @override
  String get navTimeReport => 'Időkimutatás';

  @override
  String get timeSpent => 'Ráfordított idő';

  @override
  String timeSpentTotal(String total) {
    return 'Ráfordított idő · $total';
  }

  @override
  String get timeLog => 'Idő rögzítése';

  @override
  String get timeLogTitle => 'Ráfordított idő rögzítése';

  @override
  String get timeDuration => 'Időtartam';

  @override
  String get timeDurationHint => 'pl. 1:30, 45p, 2ó';

  @override
  String get timeDurationInvalid => 'Adj meg 1 perc és 24 óra közötti időt';

  @override
  String get timeDay => 'Nap';

  @override
  String get timeNote => 'Megjegyzés (nem kötelező)';

  @override
  String get timeNone => 'Még nincs rögzített idő.';

  @override
  String get timeDeleteEntry => 'Bejegyzés törlése';

  @override
  String get timeMine => 'Saját';

  @override
  String get timeEveryone => 'Mindenki';

  @override
  String get timeReportEmpty => 'Ebben a hónapban nincs rögzített idő.';

  @override
  String get timeReportTotal => 'Összesen';

  @override
  String timeReportActiveDays(int count) {
    return '$count munkanap';
  }

  @override
  String get timeReportByProject => 'Projektenként';

  @override
  String get timeReportByTask => 'Feladatonként';

  @override
  String get timeReportByPerson => 'Személyenként';

  @override
  String get timeReportByDay => 'Naponként';

  @override
  String get timeReportEntries => 'Bejegyzések';

  @override
  String get timeReportPrevMonth => 'Előző hónap';

  @override
  String get timeReportNextMonth => 'Következő hónap';

  @override
  String get timeReportCopy => 'Másolás táblázatként';

  @override
  String get timeReportCopied =>
      'A kimutatás a vágólapra került (táblázatkezelőbe illeszthető).';

  @override
  String get timeReportDeletedTask => 'Törölt feladat';

  @override
  String durationHm(int h, int m) {
    return '$h ó $m p';
  }

  @override
  String durationH(int h) {
    return '$h ó';
  }

  @override
  String get timeColProject => 'Projekt';

  @override
  String get timeColTask => 'Feladat';

  @override
  String get timeColPerson => 'Személy';

  @override
  String get timeColHours => 'Óra';

  @override
  String get timeColNote => 'Megjegyzés';

  @override
  String durationM(int m) {
    return '$m p';
  }

  @override
  String get syncOffline =>
      'Offline mód – a változásaid az eszközön megmaradnak, és a kapcsolat visszatértekor szinkronizálódnak';

  @override
  String syncOfflinePending(int count) {
    return '$count változás várakozik';
  }

  @override
  String syncSyncing(int count) {
    return 'Szinkronizálás… ($count változás)';
  }

  @override
  String get syncDone => 'Újra online – minden változás szinkronizálva';

  @override
  String syncConflictBanner(int count) {
    return '$count ütköző módosítás a megosztott adatokban';
  }

  @override
  String get syncConflictReview => 'Megnézem';

  @override
  String get syncConflictsTitle => 'Ütköző módosítások';

  @override
  String get syncConflictsIntro =>
      'Ezeket más is módosította, miközben te is (például amíg offline voltál), így a változásod felülíródott. Válaszd ki, melyik változat maradjon.';

  @override
  String syncConflictBy(String name) {
    return '$name módosította';
  }

  @override
  String get syncConflictMine => 'A te változatod';

  @override
  String get syncConflictTheirs => 'Jelenlegi változat';

  @override
  String get syncConflictKeepMine => 'Az enyém visszaállítása';

  @override
  String get syncConflictKeepTheirs => 'Jelenlegi megtartása';

  @override
  String get syncConflictNone => 'Nincs több ütközés.';

  @override
  String get syncSaveConflictTitle => 'Közben módosult';

  @override
  String syncSaveConflictMessage(String name) {
    return 'Amióta megnyitottad, $name is módosította ugyanezeket a részeket. Melyik változat maradjon?';
  }

  @override
  String get syncSaveKeepMine => 'Az enyém mentése';

  @override
  String get syncSaveKeepTheirs => 'Az övé maradjon';

  @override
  String get syncGroupTitle => 'Cím';

  @override
  String get syncGroupNotes => 'Leírás';

  @override
  String get syncGroupStatus => 'Állapot';

  @override
  String get syncGroupUrgent => 'Sürgős';

  @override
  String get syncGroupType => 'Típus';

  @override
  String get syncGroupAssignee => 'Felelős';

  @override
  String get syncGroupSchedule => 'Határidő és ismétlődés';

  @override
  String get syncGroupTags => 'Címkék';

  @override
  String get syncGroupSubtasks => 'Részfeladatok';

  @override
  String get syncGroupAttachments => 'Mellékletek';

  @override
  String get syncGroupNoteContent => 'A jegyzet tartalma';

  @override
  String get syncValueEmpty => '(üres)';

  @override
  String get syncValueDone => 'Kész';

  @override
  String get syncValueOpen => 'Nyitott';

  @override
  String get syncValueClosed => 'Lezárva';

  @override
  String get syncValueYes => 'Igen';

  @override
  String get syncValueNo => 'Nem';

  @override
  String get syncValueNone => 'Nincs';

  @override
  String get syncValueRepeats => 'ismétlődik';

  @override
  String syncValueSubtasks(int done, int total) {
    return '$done/$total kész';
  }

  @override
  String syncValueAttachments(int count) {
    return '$count melléklet';
  }

  @override
  String get syncStateSynced => 'Szinkronban';

  @override
  String get syncStateOffline => 'Nincs szinkronban – nincs internetkapcsolat';

  @override
  String get syncStateSyncing => 'Szinkronizálás…';

  @override
  String get syncStateFailed => 'Nincs szinkronban – a mentés nem sikerült';

  @override
  String get timeColLink => 'Link';

  @override
  String get settingsSubscription => 'Előfizetés';

  @override
  String get proFeatureTitle => 'Pro funkció';

  @override
  String get subscribeButton => 'Előfizetés';

  @override
  String get subscriptionTrialStarted =>
      'Elindult a 14 napos Pro próbaidőszakod.';

  @override
  String get subscriptionTrialUsed =>
      'Az ingyenes Pro próbaidőszakot már felhasználtad.';

  @override
  String get subscriptionFreeForever => 'Ingyenes csomag, lejárat nélkül';

  @override
  String get subscriptionNoExpiry => 'Lejárat nélkül';

  @override
  String subscriptionTrialUntil(String date) {
    return 'A próbaidőszak vége: $date';
  }

  @override
  String subscriptionValidUntil(String date) {
    return 'Érvényes eddig: $date';
  }

  @override
  String get subscriptionTrial => 'próba';

  @override
  String get subscriptionCurrent => 'Jelenlegi csomag';

  @override
  String get subscriptionProjects => 'Saját projektek';

  @override
  String get subscriptionStorage => 'Tárhely';

  @override
  String get subscriptionNoUploads => 'Fájlfeltöltés nélkül';

  @override
  String subscriptionReadOnlyProjects(int max) {
    return 'Ingyenes csomagban $max saját projekted szerkeszthető, a többi csak olvasható (semmi nem törlődik).';
  }

  @override
  String get subscriptionStartTrial => '14 napos Pro próba indítása';

  @override
  String get subscriptionManage => 'Előfizetés kezelése';

  @override
  String get subscriptionProIncludes => 'A Pro csomag tartalma';

  @override
  String get subscriptionFreeIncludes =>
      'Az ingyenes csomagban is elérhető: feladatok, jegyzetek, offline mód, emlékeztetők, időkövetés, és a veled megosztott projektekben való részvétel.';

  @override
  String get proFeatureProjects => 'Korlátlan számú projekt';

  @override
  String get proFeatureUploads =>
      'Fájlcsatolás: 5 GB tárhely, fájlonként 25 MB';

  @override
  String get proFeatureGuests => 'Projektmegosztás legfeljebb 3 vendéggel';

  @override
  String get proFeatureLive => 'Jegyzetek valós idejű közös szerkesztése';

  @override
  String get proFeatureExport => 'Időkimutatás exportja (CSV, PDF)';

  @override
  String get proFeatureKeySync => 'Zárolt jegyzetek minden eszközödön';

  @override
  String get tierFree => 'Ingyenes';

  @override
  String get tierPro => 'Pro';

  @override
  String get tierTeam => 'Team';

  @override
  String proProjectLimit(int max) {
    return 'Az ingyenes csomagban legfeljebb $max saját projekted lehet. Több projekt a Pro csomag része.';
  }

  @override
  String get projectReadOnlyOwner =>
      'Ez a projekt csak olvasható: az ingyenes csomagban 3 projekt szerkeszthető. Semmi nem törlődött.';

  @override
  String get projectReadOnlyMember =>
      'Ez a projekt a tulajdonosa csomagja miatt csak olvasható.';

  @override
  String get proLearnMore => 'Részletek';

  @override
  String get proUploads =>
      'A fájlcsatolás a Pro csomag része, 5 GB tárhellyel és fájlonként 25 MB-ig.';

  @override
  String get proUploadsShort => 'A fájlcsatolás a Pro csomag része.';

  @override
  String get taskAttachQuotaFull => 'Megtelt a tárhelyed.';

  @override
  String get taskAttachNotAllowed =>
      'A feltöltés nem engedélyezett: megtelt a projekt tulajdonosának tárhelye, vagy lejárt a Pro csomagja.';

  @override
  String get proGuests =>
      'Vendégek meghívása a projektjeidbe a Pro csomag része (legfeljebb 3 vendég).';

  @override
  String get shareErrorGuestLimit =>
      'Elérted a vendégkorlátot (összesen 3 vendég az összes projektedben).';

  @override
  String get proExport =>
      'Az időkimutatás exportja (táblázat, CSV, PDF) a Pro csomag része. Az időkövetés maga ingyenes marad.';

  @override
  String get timeReportExport => 'Exportálás';

  @override
  String get timeReportCsv => 'Mentés CSV-ként';

  @override
  String get timeReportPdf => 'Mentés PDF-ként';

  @override
  String get timeReportSaved => 'A kimutatás elmentve.';

  @override
  String get timeReportExportFailed => 'Nem sikerült menteni a kimutatást.';

  @override
  String get subscriptionBuyYearly => 'Pro – éves előfizetés';

  @override
  String get subscriptionBuyMonthly => 'Pro – havi előfizetés';

  @override
  String get subscriptionInvoices => 'Számlák és fizetési adatok';

  @override
  String get subscriptionAlreadyActive =>
      'Már van élő előfizetésed, az „Előfizetés kezelése” alatt módosíthatod.';

  @override
  String get subscriptionPaymentFailed =>
      'Nem sikerült megnyitni a fizetési oldalt. Próbáld újra.';

  @override
  String subscriptionRenews(String date) {
    return 'Megújul: $date';
  }

  @override
  String subscriptionCancelledUntil(String date) {
    return 'Lemondva, eddig érvényes: $date';
  }

  @override
  String get settingsTeam => 'Csapat';

  @override
  String get teamIntro =>
      'Dolgozzatok együtt csapatban: közös csapatprojektek, egy számla, közös tárhely (helyenként 20 GB). A személyes projektjeid a csapat elől rejtve maradnak, az adminok sem látják őket.';

  @override
  String get teamCreate => 'Csapat létrehozása';

  @override
  String get teamName => 'Csapat neve';

  @override
  String get teamRename => 'Csapat átnevezése';

  @override
  String get teamInvitesForMe => 'Csapatmeghívók';

  @override
  String teamInviteFrom(String name, String team) {
    return '$name meghívott a(z) „$team” csapatba.';
  }

  @override
  String get teamAccept => 'Csatlakozom';

  @override
  String get teamDecline => 'Elutasítom';

  @override
  String get teamJoined => 'Csatlakoztál a csapathoz.';

  @override
  String get teamMembers => 'Tagok';

  @override
  String get teamInvite => 'Tag meghívása';

  @override
  String get teamInviteEmailHint => 'E-mail cím';

  @override
  String get teamInviteSent => 'Meghívó elküldve.';

  @override
  String get teamInviteSaved =>
      'A meghívó elkészült. E-mailt nem sikerült küldeni, az appban a Beállítások → Csapat alatt látja.';

  @override
  String get teamPendingInvites => 'Függő meghívók';

  @override
  String get teamRevoke => 'Visszavonás';

  @override
  String get teamRoleOwner => 'Tulajdonos';

  @override
  String get teamRoleAdmin => 'Admin';

  @override
  String get teamRoleMember => 'Tag';

  @override
  String get teamMakeAdmin => 'Adminná teszem';

  @override
  String get teamMakeMember => 'Taggá teszem';

  @override
  String get teamRemove => 'Eltávolítás a csapatból';

  @override
  String teamRemoveTitle(String name) {
    return 'Eltávolítod: $name?';
  }

  @override
  String get teamRemoveMessage =>
      'Nem fér hozzá többé a csapatprojektekhez. Az általa birtokolt csapatprojekteket átveszi:';

  @override
  String get teamRemoved => 'Tag eltávolítva.';

  @override
  String get teamLeave => 'Kilépés a csapatból';

  @override
  String get teamLeaveMessage =>
      'A csapatprojektjeidet a csapat tulajdonosa veszi át, a személyes projektjeid nálad maradnak.';

  @override
  String get teamDelete => 'Csapat megszüntetése';

  @override
  String get teamDeleteMessage =>
      'A csapatprojektek a tulajdonosuknál maradnak, de már nem lesznek a teljes csapattal megosztva.';

  @override
  String teamSeats(int members, int seats) {
    return '$members tag · $seats fizetett hely';
  }

  @override
  String get teamSeatsHint =>
      'Minden fizetett hely egy tagot vagy függő meghívót foglal (legalább 2). A helyek számát a tulajdonos módosíthatja, a Paddle arányosan számláz.';

  @override
  String get teamNotActive => 'A csapatnak nincs aktív Team előfizetése.';

  @override
  String get teamOwnerPays => 'Az előfizetést a csapat tulajdonosa kezeli.';

  @override
  String get teamBuyYearly => 'Team éves – 49,99 € / fő';

  @override
  String get teamBuyMonthly => 'Team havi – 4,99 € / fő';

  @override
  String get teamPrivacyNote =>
      'A személyes projekteket a csapat sosem látja, az adminok sem. Csak a csapatprojektként létrehozott projektek közösek.';

  @override
  String get teamErrorAlreadyInTeam =>
      'Már tagja vagy egy csapatnak. Előbb lépj ki belőle.';

  @override
  String get teamErrorAlreadyMember => 'Már tagja a csapatnak.';

  @override
  String get teamErrorActiveSubscription =>
      'Előbb mondd le a csapat előfizetését.';

  @override
  String get teamErrorPermission => 'Ehhez nincs jogosultságod.';

  @override
  String get teamProject => 'Csapatprojekt';

  @override
  String teamProjectHint(String team) {
    return 'A(z) „$team” csapat minden tagja hozzáfér.';
  }

  @override
  String subscriptionViaTeam(String team) {
    return 'A(z) „$team” csapaton keresztül';
  }

  @override
  String get subscriptionViaTeamShort => 'A csapatodon keresztül';

  @override
  String get notePrivate => 'Privát';

  @override
  String get noteMakePrivate => 'Priváttá teszem';

  @override
  String get noteMakeShared => 'Megosztom a projekttel';

  @override
  String get notePrivateHint => 'Ezt a jegyzetet csak te látod.';

  @override
  String get notePrivateTeamOnly =>
      'A privát jegyzet közös projektben a Team csomag része.';

  @override
  String get proFeatureTeam =>
      'Team: csapatprojektek, szerepkörök, privát jegyzetek, 1 éves tevékenységnapló';

  @override
  String get navScope => 'Nézet';

  @override
  String get navScopePersonal => 'Saját projektek';

  @override
  String get projectReadOnlyTeam =>
      'A csapat előfizetése lejárt, ezért a csapatprojektek csak olvashatók, amíg a tulajdonos meg nem újítja.';

  @override
  String get projectReadOnlyGuest =>
      'A tulajdonos csomagja kevesebb vendéget enged, ezért ez a projekt számodra csak olvasható.';

  @override
  String get teamProjectsInactive =>
      'A csapatnak nincs érvényes előfizetése, ezért új csapatprojekt nem hozható létre. Válts a saját projektjeidre az oldalmenüben, vagy kérd meg a tulajdonost, hogy újítsa meg.';

  @override
  String get teamSeatsFullTitle => 'Nincs szabad hely';

  @override
  String get teamSeatsFullAskOwner =>
      'Minden fizetett hely foglalt (tagok és függő meghívók). Kérd meg a csapat tulajdonosát, hogy növelje a helyek számát.';

  @override
  String get teamSeatsFullMessage =>
      'Minden fizetett hely foglalt (tagok és függő meghívók). Növeld a helyek számát, ha többeket szeretnél meghívni.';

  @override
  String get teamSeatsChange => 'Helyek módosítása';

  @override
  String teamSeatsSaved(int seats) {
    return 'Helyek száma: $seats';
  }

  @override
  String teamSeatsUsed(int used, int seats) {
    return '$used / $seats fizetett hely foglalt';
  }

  @override
  String get teamSeatsInUse =>
      'Ennél több tag és függő meghívó van. Előbb távolíts el valakit, vagy vonj vissza egy meghívót.';

  @override
  String get teamSeatsProrated =>
      'A változást a Paddle azonnal, arányosan számlázza.';

  @override
  String teamSeatsMinHint(int min) {
    return 'Legalább $min (tagok és függő meghívók).';
  }

  @override
  String get teamTransferOwner => 'Tulajdonjog átadása';

  @override
  String teamTransferMessage(String name) {
    return '$name lesz a csapat tulajdonosa, és ő kezeli a számlázást. Te adminként a csapatban maradsz.';
  }

  @override
  String get teamTransferConfirm => 'Átadás';

  @override
  String teamTransferred(String name) {
    return '$name lett a tulajdonos';
  }

  @override
  String get teamOwnerMustTransfer =>
      'Tulajdonosként nem léphetsz ki a csapatból. Előbb add át a tulajdonjogot egy másik tagnak, vagy szüntesd meg a csapatot.';

  @override
  String get teamDoublePayTitle => 'Már van Pro előfizetésed';

  @override
  String get teamDoublePayMessage =>
      'A saját Pro előfizetésed a csapat előfizetése mellett is megmarad, így mindkettőért fizetnél. A Pro-t külön lemondhatod az Előfizetés oldalon.';

  @override
  String get teamDoublePayContinue => 'Folytatom';

  @override
  String get subscriptionChangePlan => 'Csomag váltása';

  @override
  String get subscriptionChangePlanHint =>
      'A jelenlegi időszak fel nem használt részét jóváírjuk.';

  @override
  String get teamToProMonthly => 'Váltás saját Pro-ra, havi';

  @override
  String get teamToProYearly => 'Váltás saját Pro-ra, éves';

  @override
  String get teamToProTitle => 'Váltasz Team-ről Pro-ra?';

  @override
  String get teamToProMessage =>
      'A csapat előfizetése a saját Pro előfizetésed lesz. A csapat elveszti a fizetős csomagot: a türelmi idő után a csapatprojektek csak olvashatók.';

  @override
  String get subscriptionPlanChanged => 'Csomag módosítva';

  @override
  String get subscriptionSamePlan => 'Már ez a csomagod';

  @override
  String get subscriptionAlreadyPro => 'Már van saját Pro előfizetésed';

  @override
  String get subscriptionNoActive => 'Nincs módosítható élő előfizetés';

  @override
  String get accountDelete => 'Fiók törlése';

  @override
  String get accountDeleteButton => 'Végleges törlés';

  @override
  String get accountDeleteConfirm =>
      'A fiókod, a saját projektjeid a feladatokkal és jegyzetekkel, valamint a feltöltött fájljaid véglegesen törlődnek. A megosztott projektekből kilépsz, a csapatprojektek a csapatnál maradnak. Ez nem vonható vissza.';

  @override
  String get accountDeleteCancelFirst =>
      'Élő előfizetésed van. Előbb mondd le a Beállítások → Előfizetés → Előfizetés kezelése alatt, utána törölheted a fiókodat.';

  @override
  String get accountDeleteCancelTeamFirst =>
      'Élő előfizetésű csapat tulajdonosa vagy. Előbb mondd le a csapat előfizetését (Beállítások → Csapat), utána törölheted a fiókodat.';

  @override
  String get teamPick => 'Csapat';

  @override
  String get subscriptionMyTeams => 'Csapataim';

  @override
  String get subscriptionTeamsSeparate =>
      'A csapatprojektekre a csapat csomagja érvényes. A személyes projektjeidre a saját csomagod vonatkozik, a kettőt külön számlázzuk és külön mondható le.';

  @override
  String get navScopeTeams => 'Csapatok';

  @override
  String get tierBadgeFree => 'Free';

  @override
  String get tierBadgePro => 'Pro';

  @override
  String teamErrorPaddle(String code) {
    return 'A fizetési szolgáltató (Paddle) elutasította a módosítást. Hibakód: $code';
  }

  @override
  String teamSeatsIncreaseWarning(int added, int total) {
    return 'Ez automatikusan módosítja az előfizetésedet: a +$added hely időarányos díját a Paddle most azonnal kiszámlázza a mentett fizetési módodra, és a következő megújítástól $total hellyel számol.';
  }

  @override
  String get teamSeatsContinue => 'Tovább';

  @override
  String get teamSeatsConfirmTitle => 'Módosítod az előfizetést?';

  @override
  String teamSeatsConfirmMessage(int from, int to) {
    return 'A fizetett helyek új száma $to lesz (most $from). Ezzel az előfizetésed azonnal módosul, és a különbözetet a Paddle most kiszámlázza. Biztosan folytatod?';
  }

  @override
  String get teamSeatsConfirmAction => 'Igen, módosítom és fizetek';

  @override
  String get shareInviteTitle => 'Felhasználó meghívása';

  @override
  String get viewReleases => 'Release-ek';

  @override
  String get viewRoadmap => 'Roadmap';

  @override
  String get navRoadmap => 'Roadmap';

  @override
  String get proReleases =>
      'A release-ek és a roadmap a Pro csomag része. A feladatokat release-ekbe csoportosíthatod, követheted a haladásukat, és idővonalon tervezheted őket.';

  @override
  String get syncGroupRelease => 'Release';

  @override
  String get taskRelease => 'Release';

  @override
  String get releaseUnknown => 'Ismeretlen release';

  @override
  String get releaseBacklog => 'Backlog';

  @override
  String get releaseBacklogEmpty => 'Nincs release-en kívüli nyitott feladat.';

  @override
  String get releaseStatus => 'Állapot';

  @override
  String get releaseStatusPlanned => 'Tervezett';

  @override
  String get releaseStatusInProgress => 'Folyamatban';

  @override
  String get releaseStatusReleased => 'Kiadva';

  @override
  String get releaseNoDate => 'Nincs céldátum';

  @override
  String releaseOverdue(String date) {
    return 'Lejárt · $date';
  }

  @override
  String get releaseNew => 'Új release';

  @override
  String get releaseNameHint => 'A release neve, pl. v1.2';

  @override
  String get releaseNameRequired => 'Adj nevet a release-nek.';

  @override
  String get releaseTargetDate => 'Céldátum';

  @override
  String get releaseStartDate => 'Kezdés';

  @override
  String get releaseDates => 'Dátumok';

  @override
  String get releaseDatesHint =>
      'Kezdődátummal a roadmapen sávként, nélküle mérföldkőként jelenik meg.';

  @override
  String get releaseColor => 'Szín';

  @override
  String get releaseColorProject => 'A projekt színe';

  @override
  String releaseHideReleased(int count) {
    return 'Kiadottak elrejtése ($count)';
  }

  @override
  String get releaseEmpty =>
      'Még nincs release. Hozz létre egyet, majd húzd bele a feladatokat.';

  @override
  String get releaseExpand => 'Feladatok mutatása';

  @override
  String get releaseCollapse => 'Feladatok elrejtése';

  @override
  String releaseProgress(int done, int total, int percent) {
    return '$done/$total kész ($percent%)';
  }

  @override
  String get releaseDropHere => 'Még nincs feladat hozzárendelve.';

  @override
  String get releaseNotFound =>
      'Ez a release nem létezik, vagy már nincs hozzáférésed.';

  @override
  String get releaseSaved => 'Release mentve';

  @override
  String get releaseDeleteTitle => 'Release törlése';

  @override
  String get releaseDeleteMessage =>
      'A release és a dokumentumai törlődnek. A feladatai megmaradnak, és visszakerülnek a Backlogba.';

  @override
  String get releaseAddTask => 'Feladat hozzáadása';

  @override
  String get releaseRemoveTask => 'Eltávolítás';

  @override
  String get releaseNotesHint => 'Leírás, release notes…';

  @override
  String get releaseDocuments => 'Dokumentumok';

  @override
  String get releaseTasks => 'Feladatok';

  @override
  String get releaseNoTasks => 'Ebben a release-ben még nincs feladat.';

  @override
  String get roadmapMonths => 'Hónapok';

  @override
  String get roadmapQuarters => 'Negyedévek';

  @override
  String roadmapQuarter(int quarter, String year) {
    return '$year. Q$quarter';
  }

  @override
  String get roadmapEmpty =>
      'Még nincs release. A projektek Release-ek nézetében hozhatsz létre.';

  @override
  String get roadmapUndated => 'Céldátum nélkül';

  @override
  String get roadmapProTitle => 'Roadmap';

  @override
  String get projectSummary => 'Összefoglaló';

  @override
  String get navBackToProjects => 'Vissza a projektekhez';

  @override
  String get tasksTabOpen => 'Nyitott';

  @override
  String get tasksTabRecentlyDone => 'Nemrég lezárt';

  @override
  String get projectRecentlyDoneEmpty =>
      'Ebben a projektben még nincs lezárt feladat.';

  @override
  String get summaryOpenTasks => 'Nyitott feladat';

  @override
  String get summaryDoneTasks => 'Lezárt feladat';

  @override
  String get summaryNotes => 'Jegyzet';

  @override
  String get summaryActiveRelease => 'Aktuális release';

  @override
  String get summaryUpNext => 'Következő feladatok';

  @override
  String get summaryRecentNotes => 'Legutóbbi jegyzetek';

  @override
  String get summaryShowAll => 'Mind';

  @override
  String get summaryNoOpenTasks => 'Nincs nyitott feladat.';

  @override
  String get notesEmpty => 'Még nincs jegyzet.';

  @override
  String get releaseRemoveTaskTitle => 'Feladat eltávolítása';

  @override
  String releaseRemoveTaskMessage(String name) {
    return 'A(z) „$name” feladat kikerül ebből a release-ből. Maga a feladat nem törlődik.';
  }

  @override
  String get releaseAddTaskSearchHint => 'Feladat keresése…';

  @override
  String noteLastUpdated(String date) {
    return 'Utoljára frissítve: $date';
  }

  @override
  String get projectColorCustom => 'Saját szín';

  @override
  String get projectIconUpload => 'Ikon feltöltése (PNG vagy SVG)';

  @override
  String projectIconUploadHint(int kb) {
    return 'Saját ikont is feltölthetsz: PNG vagy SVG, legfeljebb $kb KB.';
  }

  @override
  String projectIconTooLarge(int kb) {
    return 'Az ikon túl nagy (legfeljebb $kb KB).';
  }

  @override
  String get projectIconWrongType => 'Csak PNG vagy SVG fájl tölthető fel.';

  @override
  String get noteArchivedBadge => 'Archivált';

  @override
  String get searchSectionTasks => 'Feladatok';

  @override
  String get searchSectionNotes => 'Jegyzetek';

  @override
  String get searchMoreResults => 'További találatok';

  @override
  String get searchBackToAll => 'Vissza az összes találathoz';

  @override
  String get releaseStatusReadyToRelease => 'Kiadásra kész';
}
