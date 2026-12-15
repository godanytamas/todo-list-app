import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hu.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
    Locale('hu'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Alpha Plus'**
  String get appName;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get commonRename;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong: {error}'**
  String commonError(String error);

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get navHome;

  /// No description provided for @navProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get navProjects;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get navMenu;

  /// No description provided for @navNewProject.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get navNewProject;

  /// No description provided for @navNoProjects.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get navNoProjects;

  /// No description provided for @settingsProfile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get settingsProfile;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGreetingMorning;

  /// No description provided for @homeGreetingDay.
  ///
  /// In en, this message translates to:
  /// **'Hi'**
  String get homeGreetingDay;

  /// No description provided for @homeGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get homeGreetingEvening;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'{greeting}!'**
  String homeGreeting(String greeting);

  /// No description provided for @homeGreetingNamed.
  ///
  /// In en, this message translates to:
  /// **'{greeting}, {name}!'**
  String homeGreetingNamed(String greeting, String name);

  /// No description provided for @homeToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s tasks'**
  String get homeToday;

  /// No description provided for @projectsEmptyArchived.
  ///
  /// In en, this message translates to:
  /// **'No archived projects'**
  String get projectsEmptyArchived;

  /// No description provided for @projectsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get projectsEmpty;

  /// No description provided for @projectsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Create a project and organize your tasks into lists.'**
  String get projectsEmptyMessage;

  /// No description provided for @projectArchivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get projectArchivedLabel;

  /// No description provided for @projectEditorNew.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get projectEditorNew;

  /// No description provided for @projectEditorEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get projectEditorEdit;

  /// No description provided for @projectNameHint.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get projectNameHint;

  /// No description provided for @projectColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get projectColor;

  /// No description provided for @projectIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get projectIcon;

  /// No description provided for @projectArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive project'**
  String get projectArchive;

  /// No description provided for @projectUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get projectUnarchive;

  /// No description provided for @projectArchivedSnack.
  ///
  /// In en, this message translates to:
  /// **'Project archived'**
  String get projectArchivedSnack;

  /// No description provided for @projectRestoredSnack.
  ///
  /// In en, this message translates to:
  /// **'Project restored'**
  String get projectRestoredSnack;

  /// No description provided for @projectNotFound.
  ///
  /// In en, this message translates to:
  /// **'Project not found'**
  String get projectNotFound;

  /// No description provided for @projectArchivedBanner.
  ///
  /// In en, this message translates to:
  /// **'This project is archived. Its tasks are hidden from the home page.'**
  String get projectArchivedBanner;

  /// No description provided for @listAllDone.
  ///
  /// In en, this message translates to:
  /// **'All tasks done!'**
  String get listAllDone;

  /// No description provided for @listCompletedSection.
  ///
  /// In en, this message translates to:
  /// **'Completed tasks ({count})'**
  String listCompletedSection(int count);

  /// No description provided for @taskQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quickly add a new task…'**
  String get taskQuickAdd;

  /// No description provided for @taskNew.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get taskNew;

  /// No description provided for @taskEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get taskEdit;

  /// No description provided for @taskTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What needs to be done?'**
  String get taskTitleHint;

  /// No description provided for @taskNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get taskNotesHint;

  /// No description provided for @taskDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get taskDone;

  /// No description provided for @taskDue.
  ///
  /// In en, this message translates to:
  /// **'Due date / reminder'**
  String get taskDue;

  /// No description provided for @taskToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get taskToday;

  /// No description provided for @taskTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get taskTomorrow;

  /// No description provided for @taskDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get taskDate;

  /// No description provided for @taskTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get taskTime;

  /// No description provided for @taskTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get taskTags;

  /// No description provided for @taskTagAdd.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get taskTagAdd;

  /// No description provided for @taskSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get taskSubtasks;

  /// No description provided for @taskSubtasksProgress.
  ///
  /// In en, this message translates to:
  /// **'Subtasks  ·  {done}/{total} ({percent}%)'**
  String taskSubtasksProgress(int done, int total, int percent);

  /// No description provided for @taskNewSubtask.
  ///
  /// In en, this message translates to:
  /// **'New subtask'**
  String get taskNewSubtask;

  /// No description provided for @taskTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the task a title.'**
  String get taskTitleRequired;

  /// No description provided for @taskDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get taskDeleteTitle;

  /// No description provided for @taskDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this task?'**
  String get taskDeleteMessage;

  /// No description provided for @dateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateToday;

  /// No description provided for @dateTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get dateTomorrow;

  /// No description provided for @dateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateYesterday;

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

  /// No description provided for @authName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get authName;

  /// No description provided for @authSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignInTitle;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your tasks stay in sync on all your devices.'**
  String get authSignInSubtitle;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get authForgotPassword;

  /// No description provided for @authSignInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignInButton;

  /// No description provided for @authNoAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get authNoAccount;

  /// No description provided for @authRegisterLink.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get authRegisterLink;

  /// No description provided for @authRegisterTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get authRegisterTitle;

  /// No description provided for @authRegisterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account with your email address.'**
  String get authRegisterSubtitle;

  /// No description provided for @authPasswordAgain.
  ///
  /// In en, this message translates to:
  /// **'Password again'**
  String get authPasswordAgain;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccount;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authHaveAccount;

  /// No description provided for @authForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get authForgotTitle;

  /// No description provided for @authForgotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we\'ll send you a reset link.'**
  String get authForgotSubtitle;

  /// No description provided for @authSendLink.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get authSendLink;

  /// No description provided for @authCheckInbox.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox'**
  String get authCheckInbox;

  /// No description provided for @authResetSent.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for {email}, we\'ve sent a password reset link to it.'**
  String authResetSent(String email);

  /// No description provided for @authBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get authBackToSignIn;

  /// No description provided for @valEmailEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address.'**
  String get valEmailEmpty;

  /// No description provided for @valEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid email address.'**
  String get valEmailInvalid;

  /// No description provided for @valPasswordEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get valPasswordEmpty;

  /// No description provided for @valPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters.'**
  String get valPasswordShort;

  /// No description provided for @valRequired.
  ///
  /// In en, this message translates to:
  /// **'Required field.'**
  String get valRequired;

  /// No description provided for @valNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get valNameRequired;

  /// No description provided for @valPasswordsMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords don\'t match.'**
  String get valPasswordsMismatch;

  /// No description provided for @valValuesMismatch.
  ///
  /// In en, this message translates to:
  /// **'The values don\'t match.'**
  String get valValuesMismatch;

  /// No description provided for @valCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password.'**
  String get valCurrentPassword;

  /// No description provided for @errInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Invalid email address.'**
  String get errInvalidEmail;

  /// No description provided for @errUserDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled.'**
  String get errUserDisabled;

  /// No description provided for @errWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get errWrongCredentials;

  /// No description provided for @errEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'This email address is already registered.'**
  String get errEmailInUse;

  /// No description provided for @errWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'The password is too weak (at least 6 characters).'**
  String get errWeakPassword;

  /// No description provided for @errRecentLogin.
  ///
  /// In en, this message translates to:
  /// **'For security reasons, sign in again and retry.'**
  String get errRecentLogin;

  /// No description provided for @errTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a bit and try again.'**
  String get errTooManyRequests;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection.'**
  String get errNetwork;

  /// No description provided for @errNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'You are not signed in.'**
  String get errNotSignedIn;

  /// No description provided for @errUnknown.
  ///
  /// In en, this message translates to:
  /// **'An unknown error occurred.'**
  String get errUnknown;

  /// No description provided for @errUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Unexpected error. Please try again.'**
  String get errUnexpected;

  /// No description provided for @profileEmailNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Your email address is not verified'**
  String get profileEmailNotVerified;

  /// No description provided for @profileEmailNotVerifiedHint.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox or request a new verification email.'**
  String get profileEmailNotVerifiedHint;

  /// No description provided for @profileResend.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get profileResend;

  /// No description provided for @profileVerificationSent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent.'**
  String get profileVerificationSent;

  /// No description provided for @profileChangeName.
  ///
  /// In en, this message translates to:
  /// **'Change name'**
  String get profileChangeName;

  /// No description provided for @profileNameUpdated.
  ///
  /// In en, this message translates to:
  /// **'Name updated.'**
  String get profileNameUpdated;

  /// No description provided for @profileFullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get profileFullNameHint;

  /// No description provided for @profileChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email address'**
  String get profileChangeEmail;

  /// No description provided for @profileChangeEmailDescription.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send a confirmation email to the new address. Your address changes only after you open the link in it.'**
  String get profileChangeEmailDescription;

  /// No description provided for @profileNewEmail.
  ///
  /// In en, this message translates to:
  /// **'New email address'**
  String get profileNewEmail;

  /// No description provided for @profileSendVerification.
  ///
  /// In en, this message translates to:
  /// **'Send confirmation email'**
  String get profileSendVerification;

  /// No description provided for @profileEmailChangeSent.
  ///
  /// In en, this message translates to:
  /// **'Confirmation email sent to the new address. After confirming, sign in again.'**
  String get profileEmailChangeSent;

  /// No description provided for @profileChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get profileChangePassword;

  /// No description provided for @profileNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get profileNewPassword;

  /// No description provided for @profileNewPasswordAgain.
  ///
  /// In en, this message translates to:
  /// **'New password again'**
  String get profileNewPasswordAgain;

  /// No description provided for @profilePasswordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed.'**
  String get profilePasswordChanged;

  /// No description provided for @profileCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get profileCurrentPassword;

  /// No description provided for @profileSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get profileSignOut;

  /// No description provided for @profileSignOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out?'**
  String get profileSignOutConfirm;

  /// No description provided for @profileEmailVerifiedCheck.
  ///
  /// In en, this message translates to:
  /// **'I have confirmed it'**
  String get profileEmailVerifiedCheck;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeTitle;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeSystemHint.
  ///
  /// In en, this message translates to:
  /// **'Follows your device settings'**
  String get themeSystemHint;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'A clean task manager with projects, notes, subtasks and tags, in sync on all your devices.'**
  String get aboutDescription;

  /// No description provided for @aboutCopyright.
  ///
  /// In en, this message translates to:
  /// **'© {year} Godány Tamás'**
  String aboutCopyright(String year);

  /// No description provided for @quickList.
  ///
  /// In en, this message translates to:
  /// **'Quick list'**
  String get quickList;

  /// No description provided for @taskLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get taskLocation;

  /// No description provided for @taskLocationQuick.
  ///
  /// In en, this message translates to:
  /// **'Quick list (no project)'**
  String get taskLocationQuick;

  /// No description provided for @projectNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get projectNotes;

  /// No description provided for @projectTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get projectTasks;

  /// No description provided for @projectTasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tasks directly in this project yet.'**
  String get projectTasksEmpty;

  /// No description provided for @taskHasNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get taskHasNotes;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get navTags;

  /// No description provided for @tagsMore.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String tagsMore(int count);

  /// No description provided for @tagsAllTitle.
  ///
  /// In en, this message translates to:
  /// **'All tags'**
  String get tagsAllTitle;

  /// No description provided for @tagsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Add tags to your tasks and they show up here.'**
  String get tagsEmpty;

  /// No description provided for @tagTaskCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task} other{{count} tasks}}'**
  String tagTaskCount(int count);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search titles, tags and notes…'**
  String get searchHint;

  /// No description provided for @searchStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get searchStatusOpen;

  /// No description provided for @searchStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get searchStatusDone;

  /// No description provided for @searchStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get searchStatusAll;

  /// No description provided for @searchResults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String searchResults(int count);

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching tasks.'**
  String get searchNoResults;

  /// No description provided for @searchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type something to search, or pick a filter.'**
  String get searchPrompt;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get searchClear;

  /// No description provided for @dailyGoalTooltip.
  ///
  /// In en, this message translates to:
  /// **'Daily goal: complete {goal} tasks'**
  String dailyGoalTooltip(int goal);

  /// No description provided for @dailyGoalSemantics.
  ///
  /// In en, this message translates to:
  /// **'{done} of {goal} tasks done today'**
  String dailyGoalSemantics(int done, int goal);

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get languageSystem;

  /// No description provided for @languageSystemHint.
  ///
  /// In en, this message translates to:
  /// **'Follows your device (English if it isn\'t supported)'**
  String get languageSystemHint;

  /// No description provided for @searchStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get searchStatus;

  /// No description provided for @searchTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get searchTags;

  /// No description provided for @searchProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get searchProjects;

  /// No description provided for @filterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get filterClear;

  /// No description provided for @filterDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get filterDone;

  /// No description provided for @homeAllClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for a coffee break'**
  String get homeAllClearTitle;

  /// No description provided for @homeAllClearMessage.
  ///
  /// In en, this message translates to:
  /// **'There\'s nothing to do. If something comes up, add it above.'**
  String get homeAllClearMessage;

  /// No description provided for @taskUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get taskUrgent;

  /// No description provided for @taskUrgentHint.
  ///
  /// In en, this message translates to:
  /// **'Shown in its own section on the Summary'**
  String get taskUrgentHint;

  /// No description provided for @homeUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get homeUrgent;

  /// No description provided for @searchUrgency.
  ///
  /// In en, this message translates to:
  /// **'Urgency'**
  String get searchUrgency;

  /// No description provided for @searchUrgencyAll.
  ///
  /// In en, this message translates to:
  /// **'Urgency: any'**
  String get searchUrgencyAll;

  /// No description provided for @taskRecurrence.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get taskRecurrence;

  /// No description provided for @recurNone.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get recurNone;

  /// No description provided for @recurEveryDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Daily} other{Every {n} days}}'**
  String recurEveryDays(int n);

  /// No description provided for @recurEveryWeeks.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Weekly} other{Every {n} weeks}}'**
  String recurEveryWeeks(int n);

  /// No description provided for @recurEveryMonths.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Monthly} other{Every {n} months}}'**
  String recurEveryMonths(int n);

  /// No description provided for @recurEveryYears.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Yearly} other{Every {n} years}}'**
  String recurEveryYears(int n);

  /// No description provided for @recurLess.
  ///
  /// In en, this message translates to:
  /// **'More often'**
  String get recurLess;

  /// No description provided for @recurMore.
  ///
  /// In en, this message translates to:
  /// **'Less often'**
  String get recurMore;

  /// No description provided for @recurHint.
  ///
  /// In en, this message translates to:
  /// **'When you complete it, the next occurrence is created automatically.'**
  String get recurHint;

  /// No description provided for @navRecentlyDone.
  ///
  /// In en, this message translates to:
  /// **'Recently completed'**
  String get navRecentlyDone;

  /// No description provided for @recentlyDoneEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing completed yet.'**
  String get recentlyDoneEmpty;

  /// No description provided for @authFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get authFirstName;

  /// No description provided for @authLastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get authLastName;

  /// No description provided for @syncWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save to the cloud ({code}). This change may only show on this device.'**
  String syncWriteFailed(String code);

  /// No description provided for @timeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid time (00:00–23:59).'**
  String get timeInvalid;

  /// No description provided for @settingsGoals.
  ///
  /// In en, this message translates to:
  /// **'Application'**
  String get settingsGoals;

  /// No description provided for @settingsDailyGoalSection.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get settingsDailyGoalSection;

  /// No description provided for @projectSettingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get projectSettingsGeneral;

  /// No description provided for @goalDailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks per day'**
  String get goalDailyTitle;

  /// No description provided for @goalDailyHint.
  ///
  /// In en, this message translates to:
  /// **'Completed tasks and subtasks both count. Shown in the top-right corner.'**
  String get goalDailyHint;

  /// No description provided for @searchDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get searchDue;

  /// No description provided for @searchDueAny.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get searchDueAny;

  /// No description provided for @searchDueToday.
  ///
  /// In en, this message translates to:
  /// **'Today and overdue'**
  String get searchDueToday;

  /// No description provided for @searchDueUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Next 7 days'**
  String get searchDueUpcoming;

  /// No description provided for @homeMoreTasks.
  ///
  /// In en, this message translates to:
  /// **'More tasks ({count})'**
  String homeMoreTasks(int count);

  /// No description provided for @commonExpand.
  ///
  /// In en, this message translates to:
  /// **'Show subtasks'**
  String get commonExpand;

  /// No description provided for @commonCollapse.
  ///
  /// In en, this message translates to:
  /// **'Hide subtasks'**
  String get commonCollapse;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminderTitle;

  /// No description provided for @reminderNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get reminderNone;

  /// No description provided for @reminderAtTime.
  ///
  /// In en, this message translates to:
  /// **'At due time'**
  String get reminderAtTime;

  /// No description provided for @reminderMinutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute before} other{{count} minutes before}}'**
  String reminderMinutesBefore(int count);

  /// No description provided for @reminderHoursBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour before} other{{count} hours before}}'**
  String reminderHoursBefore(int count);

  /// No description provided for @reminderDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day before} other{{count} days before}}'**
  String reminderDaysBefore(int count);

  /// No description provided for @reminderCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get reminderCustom;

  /// No description provided for @reminderNeedsDue.
  ///
  /// In en, this message translates to:
  /// **'Set a due date for a reminder'**
  String get reminderNeedsDue;

  /// No description provided for @reminderUnitMinutes.
  ///
  /// In en, this message translates to:
  /// **'minutes before'**
  String get reminderUnitMinutes;

  /// No description provided for @reminderUnitHours.
  ///
  /// In en, this message translates to:
  /// **'hours before'**
  String get reminderUnitHours;

  /// No description provided for @reminderUnitDays.
  ///
  /// In en, this message translates to:
  /// **'days before'**
  String get reminderUnitDays;

  /// No description provided for @navNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get navNotifications;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get notificationsEmpty;

  /// No description provided for @notificationsTaskMissing.
  ///
  /// In en, this message translates to:
  /// **'This task no longer exists.'**
  String get notificationsTaskMissing;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for this device. Allow them in the system settings.'**
  String get notificationsDisabled;

  /// No description provided for @notificationsEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get notificationsEnable;

  /// No description provided for @pushSetupFailed.
  ///
  /// In en, this message translates to:
  /// **'Push notifications aren\'t set up on this device: {reason}'**
  String pushSetupFailed(String reason);

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get commonOpen;

  /// No description provided for @taskCompletedAt.
  ///
  /// In en, this message translates to:
  /// **'Completed: {when}'**
  String taskCompletedAt(String when);

  /// No description provided for @notificationsMarkUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get notificationsMarkUnread;

  /// No description provided for @notificationsMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get notificationsMarkRead;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @pushToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Push notifications on this device'**
  String get pushToggleTitle;

  /// No description provided for @pushToggleHint.
  ///
  /// In en, this message translates to:
  /// **'When off, this device gets no push messages. Reminders still appear in the Notifications list.'**
  String get pushToggleHint;

  /// No description provided for @homeReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get homeReminders;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @taskDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Task deleted'**
  String get taskDeletedSnack;

  /// No description provided for @notificationsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get notificationsDelete;

  /// No description provided for @notificationsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get notificationsDeleteAll;

  /// No description provided for @notificationsDeleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all notifications?'**
  String get notificationsDeleteAllTitle;

  /// No description provided for @notificationsDeleteAllMessage.
  ///
  /// In en, this message translates to:
  /// **'The notification list will be cleared on every device. This can\'t be undone.'**
  String get notificationsDeleteAllMessage;

  /// No description provided for @commonMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get commonMore;

  /// No description provided for @taskArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get taskArchive;

  /// No description provided for @taskReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get taskReopen;

  /// No description provided for @notificationsReadShort.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get notificationsReadShort;

  /// No description provided for @notificationsUnreadShort.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get notificationsUnreadShort;

  /// No description provided for @notifKindScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled reminder'**
  String get notifKindScheduled;

  /// No description provided for @notifKindRecurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring reminder'**
  String get notifKindRecurring;

  /// No description provided for @notifKindSystem.
  ///
  /// In en, this message translates to:
  /// **'System message'**
  String get notifKindSystem;

  /// No description provided for @notifFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notifFilterAll;

  /// No description provided for @notifFilterScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get notifFilterScheduled;

  /// No description provided for @notifFilterRecurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get notifFilterRecurring;

  /// No description provided for @notifFilterSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get notifFilterSystem;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'An important update is available. Please update to the latest version to keep using the app.'**
  String get updateRequiredMessage;

  /// No description provided for @updateRequiredButton.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateRequiredButton;

  /// No description provided for @noteLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked note'**
  String get noteLocked;

  /// No description provided for @noteLockedHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the password to see what\'s in this note.'**
  String get noteLockedHint;

  /// No description provided for @notePassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get notePassword;

  /// No description provided for @notePasswordConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get notePasswordConfirm;

  /// No description provided for @noteUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get noteUnlock;

  /// No description provided for @noteWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password.'**
  String get noteWrongPassword;

  /// No description provided for @noteForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get noteForgotPassword;

  /// No description provided for @noteSetPassword.
  ///
  /// In en, this message translates to:
  /// **'Set password'**
  String get noteSetPassword;

  /// No description provided for @noteChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get noteChangePassword;

  /// No description provided for @noteRemovePassword.
  ///
  /// In en, this message translates to:
  /// **'Turn off password'**
  String get noteRemovePassword;

  /// No description provided for @noteLockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock now'**
  String get noteLockNow;

  /// No description provided for @notePasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords don\'t match.'**
  String get notePasswordMismatch;

  /// No description provided for @notePasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 4 characters.'**
  String get notePasswordTooShort;

  /// No description provided for @noteResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get noteResetTitle;

  /// No description provided for @noteResetMessage.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send a 6-digit code to your account\'s email address. Use it to set a new password for the note.'**
  String get noteResetMessage;

  /// No description provided for @noteResetSend.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get noteResetSend;

  /// No description provided for @noteResetSent.
  ///
  /// In en, this message translates to:
  /// **'Code sent to {email}'**
  String noteResetSent(String email);

  /// No description provided for @noteResetCode.
  ///
  /// In en, this message translates to:
  /// **'Code from the email'**
  String get noteResetCode;

  /// No description provided for @noteResetNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get noteResetNewPassword;

  /// No description provided for @noteResetDone.
  ///
  /// In en, this message translates to:
  /// **'New password set.'**
  String get noteResetDone;

  /// No description provided for @noteResetFailed.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t work: {error}'**
  String noteResetFailed(String error);

  /// No description provided for @notePasswordSaved.
  ///
  /// In en, this message translates to:
  /// **'Password protection on.'**
  String get notePasswordSaved;

  /// No description provided for @noteResetWrongCode.
  ///
  /// In en, this message translates to:
  /// **'Wrong code.'**
  String get noteResetWrongCode;

  /// No description provided for @noteResetExpired.
  ///
  /// In en, this message translates to:
  /// **'The code has expired. Request a new one.'**
  String get noteResetExpired;

  /// No description provided for @noteResetTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong attempts. Request a new code.'**
  String get noteResetTooMany;

  /// No description provided for @noteResetNoEmail.
  ///
  /// In en, this message translates to:
  /// **'Your account has no email address.'**
  String get noteResetNoEmail;

  /// No description provided for @noteResetMailFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the email. Try again later.'**
  String get noteResetMailFailed;

  /// No description provided for @noteUnlockBiometric.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Face ID / Touch ID'**
  String get noteUnlockBiometric;

  /// No description provided for @noteBiometricOption.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Face ID / Touch ID on this device'**
  String get noteBiometricOption;

  /// No description provided for @noteBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock the \"{name}\" note'**
  String noteBiometricReason(String name);

  /// No description provided for @noteEscrowFailed.
  ///
  /// In en, this message translates to:
  /// **'Password protection is on, but the recovery key couldn\'t be stored on the server, so a forgotten password can\'t be reset right now.'**
  String get noteEscrowFailed;

  /// No description provided for @noteSyncOption.
  ///
  /// In en, this message translates to:
  /// **'Sync with iCloud Keychain'**
  String get noteSyncOption;

  /// No description provided for @noteSyncHint.
  ///
  /// In en, this message translates to:
  /// **'Unlock it on your iPhone, iPad and Mac signed in with the same Apple ID.'**
  String get noteSyncHint;

  /// No description provided for @homeNotifications.
  ///
  /// In en, this message translates to:
  /// **'New notifications'**
  String get homeNotifications;

  /// No description provided for @taskType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get taskType;

  /// No description provided for @taskTypeTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get taskTypeTask;

  /// No description provided for @taskTypeBug.
  ///
  /// In en, this message translates to:
  /// **'Bug'**
  String get taskTypeBug;

  /// No description provided for @taskTypeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get taskTypeQuestion;

  /// No description provided for @taskState.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get taskState;

  /// No description provided for @stateTodo.
  ///
  /// In en, this message translates to:
  /// **'Backlog'**
  String get stateTodo;

  /// No description provided for @stateDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get stateDone;

  /// No description provided for @projectStates.
  ///
  /// In en, this message translates to:
  /// **'Statuses'**
  String get projectStates;

  /// No description provided for @projectStatesHint.
  ///
  /// In en, this message translates to:
  /// **'The first status is where tasks start, the last one means done. Drag to reorder the ones in between.'**
  String get projectStatesHint;

  /// No description provided for @projectStateAdd.
  ///
  /// In en, this message translates to:
  /// **'Add status'**
  String get projectStateAdd;

  /// No description provided for @projectStateName.
  ///
  /// In en, this message translates to:
  /// **'Status name'**
  String get projectStateName;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get viewList;

  /// No description provided for @viewBoard.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get viewBoard;

  /// No description provided for @boardEmptyColumn.
  ///
  /// In en, this message translates to:
  /// **'No tasks'**
  String get boardEmptyColumn;

  /// No description provided for @projectsNoteCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note} other{{count} notes}}'**
  String projectsNoteCount(int count);

  /// No description provided for @projectsTaskCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task} other{{count} tasks}}'**
  String projectsTaskCount(int count);

  /// No description provided for @projectsOpenCount.
  ///
  /// In en, this message translates to:
  /// **'{count} open'**
  String projectsOpenCount(int count);

  /// No description provided for @projectsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String projectsUpdated(String date);

  /// No description provided for @projectsColName.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get projectsColName;

  /// No description provided for @projectsColNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get projectsColNotes;

  /// No description provided for @projectsColTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get projectsColTasks;

  /// No description provided for @projectsColUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated'**
  String get projectsColUpdated;

  /// No description provided for @projectsArchivedSection.
  ///
  /// In en, this message translates to:
  /// **'Archived projects ({count})'**
  String projectsArchivedSection(int count);

  /// No description provided for @projectArchiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive project'**
  String get projectArchiveTitle;

  /// No description provided for @projectArchiveMessage.
  ///
  /// In en, this message translates to:
  /// **'The project “{name}” moves to the bottom of the list, and its tasks won’t appear on the home page or in search. You can restore it any time.'**
  String projectArchiveMessage(String name);

  /// No description provided for @projectArchiveOpenTasks.
  ///
  /// In en, this message translates to:
  /// **'Note: this project still has {count} open tasks!'**
  String projectArchiveOpenTasks(int count);

  /// No description provided for @projectArchiveTypeName.
  ///
  /// In en, this message translates to:
  /// **'Type the project name to confirm: {name}'**
  String projectArchiveTypeName(String name);

  /// No description provided for @projectDangerZone.
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get projectDangerZone;

  /// No description provided for @noteNew.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get noteNew;

  /// No description provided for @noteTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Note title'**
  String get noteTitleHint;

  /// No description provided for @noteRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename note'**
  String get noteRenameTitle;

  /// No description provided for @noteDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get noteDeleteTitle;

  /// No description provided for @noteDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The note “{name}” will be deleted. This can’t be undone.'**
  String noteDeleteMessage(String name);

  /// No description provided for @noteUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled note'**
  String get noteUntitled;

  /// No description provided for @noteLiveEditing.
  ///
  /// In en, this message translates to:
  /// **'Also editing: {names}'**
  String noteLiveEditing(String names);

  /// No description provided for @noteEditLockedBy.
  ///
  /// In en, this message translates to:
  /// **'{name} is editing this note. It is read-only until they finish; their saved changes appear here too.'**
  String noteEditLockedBy(String name);

  /// No description provided for @noteLiveOffline.
  ///
  /// In en, this message translates to:
  /// **'No live connection, so co-editing is off right now. Your changes are saved as usual.'**
  String get noteLiveOffline;

  /// No description provided for @noteContentHint.
  ///
  /// In en, this message translates to:
  /// **'Start writing…'**
  String get noteContentHint;

  /// No description provided for @noteSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get noteSaving;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get noteSaved;

  /// No description provided for @taskAttachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get taskAttachments;

  /// No description provided for @taskAttach.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get taskAttach;

  /// No description provided for @taskAttachHint.
  ///
  /// In en, this message translates to:
  /// **'Up to {mb} MB per file, 10 files per task.'**
  String taskAttachHint(int mb);

  /// No description provided for @taskAttachUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get taskAttachUploading;

  /// No description provided for @taskAttachTooLarge.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is too large ({mb} MB max).'**
  String taskAttachTooLarge(String name, int mb);

  /// No description provided for @taskAttachLimit.
  ///
  /// In en, this message translates to:
  /// **'You can attach up to 10 files.'**
  String get taskAttachLimit;

  /// No description provided for @taskAttachFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t upload: {name}'**
  String taskAttachFailed(String name);

  /// No description provided for @taskAttachWait.
  ///
  /// In en, this message translates to:
  /// **'Wait for the upload to finish.'**
  String get taskAttachWait;

  /// No description provided for @taskAttachOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the file.'**
  String get taskAttachOpenFailed;

  /// No description provided for @taskAttachDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop files here'**
  String get taskAttachDrop;

  /// No description provided for @taskAttachDropOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get taskAttachDropOr;

  /// No description provided for @taskAttachPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the file picker: {error}'**
  String taskAttachPickFailed(String error);

  /// No description provided for @notifKindInvite.
  ///
  /// In en, this message translates to:
  /// **'Project invitation'**
  String get notifKindInvite;

  /// No description provided for @notifFilterInvite.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get notifFilterInvite;

  /// No description provided for @projectSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get projectSettings;

  /// No description provided for @projectSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Project settings'**
  String get projectSettingsTooltip;

  /// No description provided for @shareCollaborators.
  ///
  /// In en, this message translates to:
  /// **'Collaborators'**
  String get shareCollaborators;

  /// No description provided for @shareOwnerHint.
  ///
  /// In en, this message translates to:
  /// **'Invite people by email. They can edit the project\'s tasks and notes once they accept.'**
  String get shareOwnerHint;

  /// No description provided for @shareMemberHint.
  ///
  /// In en, this message translates to:
  /// **'This project was shared with you. Only the owner can invite or remove collaborators.'**
  String get shareMemberHint;

  /// No description provided for @shareInviteHint.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get shareInviteHint;

  /// No description provided for @shareInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get shareInvite;

  /// No description provided for @shareInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent to {email}.'**
  String shareInviteSent(String email);

  /// No description provided for @shareInviteSentNoMail.
  ///
  /// In en, this message translates to:
  /// **'Invitation created for {email}, but the email couldn\'t be sent. Try resending it later.'**
  String shareInviteSentNoMail(String email);

  /// No description provided for @shareInvitePending.
  ///
  /// In en, this message translates to:
  /// **'Invitation pending'**
  String get shareInvitePending;

  /// No description provided for @shareInviteResend.
  ///
  /// In en, this message translates to:
  /// **'Resend invitation'**
  String get shareInviteResend;

  /// No description provided for @shareInviteRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke invitation'**
  String get shareInviteRevoke;

  /// No description provided for @shareInviteRevoked.
  ///
  /// In en, this message translates to:
  /// **'Invitation to {email} revoked.'**
  String shareInviteRevoked(String email);

  /// No description provided for @shareOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get shareOwner;

  /// No description provided for @shareYou.
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get shareYou;

  /// No description provided for @shareUnknownMember.
  ///
  /// In en, this message translates to:
  /// **'Collaborator'**
  String get shareUnknownMember;

  /// No description provided for @shareRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get shareRemove;

  /// No description provided for @shareRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove collaborator'**
  String get shareRemoveTitle;

  /// No description provided for @shareRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} will no longer see the \"{project}\" project.'**
  String shareRemoveMessage(String name, String project);

  /// No description provided for @shareLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave project'**
  String get shareLeave;

  /// No description provided for @shareLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave project'**
  String get shareLeaveTitle;

  /// No description provided for @shareLeaveMessage.
  ///
  /// In en, this message translates to:
  /// **'You will no longer see the \"{project}\" project. The owner can invite you again.'**
  String shareLeaveMessage(String project);

  /// No description provided for @shareLeft.
  ///
  /// In en, this message translates to:
  /// **'You left \"{project}\".'**
  String shareLeft(String project);

  /// No description provided for @shareSharedWithMe.
  ///
  /// In en, this message translates to:
  /// **'Shared with me'**
  String get shareSharedWithMe;

  /// No description provided for @shareMyProjects.
  ///
  /// In en, this message translates to:
  /// **'My projects'**
  String get shareMyProjects;

  /// No description provided for @shareInvitesSection.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get shareInvitesSection;

  /// No description provided for @shareSharedProject.
  ///
  /// In en, this message translates to:
  /// **'Shared project'**
  String get shareSharedProject;

  /// No description provided for @shareInvitedBy.
  ///
  /// In en, this message translates to:
  /// **'Invited by {name}'**
  String shareInvitedBy(String name);

  /// No description provided for @shareErrorAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'They are already a collaborator.'**
  String get shareErrorAlreadyMember;

  /// No description provided for @shareErrorWrongEmail.
  ///
  /// In en, this message translates to:
  /// **'This invitation was sent to a different email address.'**
  String get shareErrorWrongEmail;

  /// No description provided for @shareErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get shareErrorGeneric;

  /// No description provided for @inviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Project invitation'**
  String get inviteTitle;

  /// No description provided for @inviteSomeone.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get inviteSomeone;

  /// No description provided for @inviteMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to collaborate on the \"{project}\" project.'**
  String inviteMessage(String name, String project);

  /// No description provided for @inviteRecipient.
  ///
  /// In en, this message translates to:
  /// **'Sent to {email}'**
  String inviteRecipient(String email);

  /// No description provided for @inviteSignInHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in with this email address to accept the invitation.'**
  String get inviteSignInHint;

  /// No description provided for @inviteRegisterHint.
  ///
  /// In en, this message translates to:
  /// **'To accept the invitation, create an account with this email address.'**
  String get inviteRegisterHint;

  /// No description provided for @inviteAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get inviteAccept;

  /// No description provided for @inviteDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get inviteDecline;

  /// No description provided for @inviteBackToApp.
  ///
  /// In en, this message translates to:
  /// **'Back to the app'**
  String get inviteBackToApp;

  /// No description provided for @inviteNotFound.
  ///
  /// In en, this message translates to:
  /// **'This invitation doesn\'t exist or has been deleted.'**
  String get inviteNotFound;

  /// No description provided for @inviteNoLongerValid.
  ///
  /// In en, this message translates to:
  /// **'This invitation is no longer valid.'**
  String get inviteNoLongerValid;

  /// No description provided for @inviteAlreadyAccepted.
  ///
  /// In en, this message translates to:
  /// **'This invitation has already been accepted.'**
  String get inviteAlreadyAccepted;

  /// No description provided for @inviteOpenProject.
  ///
  /// In en, this message translates to:
  /// **'Open project'**
  String get inviteOpenProject;

  /// No description provided for @inviteWrongAccount.
  ///
  /// In en, this message translates to:
  /// **'This invitation was sent to {email}, but you\'re signed in as {current}. Sign in with the invited address to accept it.'**
  String inviteWrongAccount(String email, String current);

  /// No description provided for @inviteSwitchAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in with another account'**
  String get inviteSwitchAccount;

  /// No description provided for @shareLeaving.
  ///
  /// In en, this message translates to:
  /// **'Leaving \"{project}\"…'**
  String shareLeaving(String project);

  /// No description provided for @commonYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get commonYou;

  /// No description provided for @notifKindMention.
  ///
  /// In en, this message translates to:
  /// **'Mention'**
  String get notifKindMention;

  /// No description provided for @notifKindAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned to you'**
  String get notifKindAssigned;

  /// No description provided for @notifFilterMention.
  ///
  /// In en, this message translates to:
  /// **'Mentions'**
  String get notifFilterMention;

  /// No description provided for @notifFilterAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned'**
  String get notifFilterAssigned;

  /// No description provided for @taskAssignee.
  ///
  /// In en, this message translates to:
  /// **'Assignee'**
  String get taskAssignee;

  /// No description provided for @taskAssigneeNone.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get taskAssigneeNone;

  /// No description provided for @taskAssignedToMe.
  ///
  /// In en, this message translates to:
  /// **'Assigned to me'**
  String get taskAssignedToMe;

  /// No description provided for @taskComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get taskComments;

  /// No description provided for @commentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No comments yet.'**
  String get commentsEmpty;

  /// No description provided for @commentsHint.
  ///
  /// In en, this message translates to:
  /// **'Write a comment…'**
  String get commentsHint;

  /// No description provided for @commentsHintMention.
  ///
  /// In en, this message translates to:
  /// **'Write a comment… (@ to mention someone)'**
  String get commentsHintMention;

  /// No description provided for @commentsSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get commentsSend;

  /// No description provided for @activityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTitle;

  /// No description provided for @activityShow.
  ///
  /// In en, this message translates to:
  /// **'Show activity'**
  String get activityShow;

  /// No description provided for @activityHide.
  ///
  /// In en, this message translates to:
  /// **'Hide activity'**
  String get activityHide;

  /// No description provided for @activityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activity yet.'**
  String get activityEmpty;

  /// No description provided for @activityMore.
  ///
  /// In en, this message translates to:
  /// **'Show {count} more'**
  String activityMore(int count);

  /// No description provided for @activityTaskCreated.
  ///
  /// In en, this message translates to:
  /// **'{actor} created the task \"{title}\"'**
  String activityTaskCreated(String actor, String title);

  /// No description provided for @activityTaskUpdated.
  ///
  /// In en, this message translates to:
  /// **'{actor} edited \"{title}\"'**
  String activityTaskUpdated(String actor, String title);

  /// No description provided for @activityTaskRenamed.
  ///
  /// In en, this message translates to:
  /// **'{actor} renamed \"{old}\" to \"{title}\"'**
  String activityTaskRenamed(String actor, String old, String title);

  /// No description provided for @activityTaskClosed.
  ///
  /// In en, this message translates to:
  /// **'{actor} closed \"{title}\" as not relevant'**
  String activityTaskClosed(String actor, String title);

  /// No description provided for @taskClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get taskClose;

  /// No description provided for @taskCloseHint.
  ///
  /// In en, this message translates to:
  /// **'Close without completing (no longer relevant)'**
  String get taskCloseHint;

  /// No description provided for @taskClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get taskClosed;

  /// No description provided for @taskAssignToMe.
  ///
  /// In en, this message translates to:
  /// **'Assign to me'**
  String get taskAssignToMe;

  /// No description provided for @taskSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get taskSaved;

  /// No description provided for @taskUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get taskUnsavedTitle;

  /// No description provided for @taskUnsavedMessage.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Discard them?'**
  String get taskUnsavedMessage;

  /// No description provided for @taskDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get taskDiscard;

  /// No description provided for @commentPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get commentPin;

  /// No description provided for @commentUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get commentUnpin;

  /// No description provided for @commentPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get commentPinned;

  /// No description provided for @activityDoCreated.
  ///
  /// In en, this message translates to:
  /// **'created this task'**
  String get activityDoCreated;

  /// No description provided for @activityDoUpdated.
  ///
  /// In en, this message translates to:
  /// **'updated the task'**
  String get activityDoUpdated;

  /// No description provided for @activityDoRenamed.
  ///
  /// In en, this message translates to:
  /// **'renamed it from \"{old}\" to \"{title}\"'**
  String activityDoRenamed(String old, String title);

  /// No description provided for @activityDoCompleted.
  ///
  /// In en, this message translates to:
  /// **'completed it'**
  String get activityDoCompleted;

  /// No description provided for @activityDoClosed.
  ///
  /// In en, this message translates to:
  /// **'closed it as not relevant'**
  String get activityDoClosed;

  /// No description provided for @activityDoReopened.
  ///
  /// In en, this message translates to:
  /// **'reopened it'**
  String get activityDoReopened;

  /// No description provided for @activityDoDeleted.
  ///
  /// In en, this message translates to:
  /// **'deleted it'**
  String get activityDoDeleted;

  /// No description provided for @activityDoAssigned.
  ///
  /// In en, this message translates to:
  /// **'assigned it to'**
  String get activityDoAssigned;

  /// No description provided for @activityDoUnassigned.
  ///
  /// In en, this message translates to:
  /// **'removed the assignee'**
  String get activityDoUnassigned;

  /// No description provided for @activityDoStateChanged.
  ///
  /// In en, this message translates to:
  /// **'moved it to {state}'**
  String activityDoStateChanged(String state);

  /// No description provided for @activityDoCommented.
  ///
  /// In en, this message translates to:
  /// **'added a comment'**
  String get activityDoCommented;

  /// No description provided for @activityTaskCompleted.
  ///
  /// In en, this message translates to:
  /// **'{actor} completed \"{title}\"'**
  String activityTaskCompleted(String actor, String title);

  /// No description provided for @activityTaskReopened.
  ///
  /// In en, this message translates to:
  /// **'{actor} reopened \"{title}\"'**
  String activityTaskReopened(String actor, String title);

  /// No description provided for @activityTaskDeleted.
  ///
  /// In en, this message translates to:
  /// **'{actor} deleted the task \"{title}\"'**
  String activityTaskDeleted(String actor, String title);

  /// No description provided for @activityTaskAssigned.
  ///
  /// In en, this message translates to:
  /// **'{actor} assigned \"{title}\" to {assignee}'**
  String activityTaskAssigned(String actor, String title, String assignee);

  /// No description provided for @activityTaskUnassigned.
  ///
  /// In en, this message translates to:
  /// **'{actor} removed the assignee of \"{title}\"'**
  String activityTaskUnassigned(String actor, String title);

  /// No description provided for @activityTaskStateChanged.
  ///
  /// In en, this message translates to:
  /// **'{actor} moved \"{title}\" to {state}'**
  String activityTaskStateChanged(String actor, String title, String state);

  /// No description provided for @activityTaskCommented.
  ///
  /// In en, this message translates to:
  /// **'{actor} commented on \"{title}\"'**
  String activityTaskCommented(String actor, String title);

  /// No description provided for @activityNoteCreated.
  ///
  /// In en, this message translates to:
  /// **'{actor} created the note \"{title}\"'**
  String activityNoteCreated(String actor, String title);

  /// No description provided for @activityNoteRenamed.
  ///
  /// In en, this message translates to:
  /// **'{actor} renamed the note \"{old}\" to \"{title}\"'**
  String activityNoteRenamed(String actor, String old, String title);

  /// No description provided for @activityNoteDeleted.
  ///
  /// In en, this message translates to:
  /// **'{actor} deleted the note \"{title}\"'**
  String activityNoteDeleted(String actor, String title);

  /// No description provided for @noteArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get noteArchive;

  /// No description provided for @noteArchivedSnack.
  ///
  /// In en, this message translates to:
  /// **'Note archived'**
  String get noteArchivedSnack;

  /// No description provided for @noteRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get noteRestore;

  /// No description provided for @noteRestoredSnack.
  ///
  /// In en, this message translates to:
  /// **'Note restored'**
  String get noteRestoredSnack;

  /// No description provided for @noteDeleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get noteDeleteForever;

  /// No description provided for @notesArchivedLink.
  ///
  /// In en, this message translates to:
  /// **'Archived notes ({count})'**
  String notesArchivedLink(int count);

  /// No description provided for @notesArchivedTitle.
  ///
  /// In en, this message translates to:
  /// **'Archived notes'**
  String get notesArchivedTitle;

  /// No description provided for @notesArchivedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No archived notes in this project'**
  String get notesArchivedEmpty;

  /// No description provided for @noteArchivedBanner.
  ///
  /// In en, this message translates to:
  /// **'This note is archived.'**
  String get noteArchivedBanner;

  /// No description provided for @activityNoteArchived.
  ///
  /// In en, this message translates to:
  /// **'{actor} archived the note \"{title}\"'**
  String activityNoteArchived(String actor, String title);

  /// No description provided for @activityNoteRestored.
  ///
  /// In en, this message translates to:
  /// **'{actor} restored the note \"{title}\"'**
  String activityNoteRestored(String actor, String title);

  /// No description provided for @commentReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get commentReply;

  /// No description provided for @commentReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Write a reply…'**
  String get commentReplyHint;

  /// No description provided for @notesColArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get notesColArchived;

  /// No description provided for @noteColName.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteColName;

  /// No description provided for @navTimeReport.
  ///
  /// In en, this message translates to:
  /// **'Time report'**
  String get navTimeReport;

  /// No description provided for @timeSpent.
  ///
  /// In en, this message translates to:
  /// **'Time spent'**
  String get timeSpent;

  /// No description provided for @timeSpentTotal.
  ///
  /// In en, this message translates to:
  /// **'Time spent · {total}'**
  String timeSpentTotal(String total);

  /// No description provided for @timeLog.
  ///
  /// In en, this message translates to:
  /// **'Log time'**
  String get timeLog;

  /// No description provided for @timeLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Log time spent'**
  String get timeLogTitle;

  /// No description provided for @timeDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get timeDuration;

  /// No description provided for @timeDurationHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 1:30, 45m, 2h'**
  String get timeDurationHint;

  /// No description provided for @timeDurationInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a duration between 1 minute and 24 hours'**
  String get timeDurationInvalid;

  /// No description provided for @timeDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get timeDay;

  /// No description provided for @timeNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get timeNote;

  /// No description provided for @timeNone.
  ///
  /// In en, this message translates to:
  /// **'No time logged yet.'**
  String get timeNone;

  /// No description provided for @timeDeleteEntry.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get timeDeleteEntry;

  /// No description provided for @timeMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get timeMine;

  /// No description provided for @timeEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get timeEveryone;

  /// No description provided for @timeReportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No time logged in this month.'**
  String get timeReportEmpty;

  /// No description provided for @timeReportTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get timeReportTotal;

  /// No description provided for @timeReportActiveDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 working day} other{{count} working days}}'**
  String timeReportActiveDays(int count);

  /// No description provided for @timeReportByProject.
  ///
  /// In en, this message translates to:
  /// **'By project'**
  String get timeReportByProject;

  /// No description provided for @timeReportByTask.
  ///
  /// In en, this message translates to:
  /// **'By task'**
  String get timeReportByTask;

  /// No description provided for @timeReportByPerson.
  ///
  /// In en, this message translates to:
  /// **'By person'**
  String get timeReportByPerson;

  /// No description provided for @timeReportByDay.
  ///
  /// In en, this message translates to:
  /// **'By day'**
  String get timeReportByDay;

  /// No description provided for @timeReportEntries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get timeReportEntries;

  /// No description provided for @timeReportPrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get timeReportPrevMonth;

  /// No description provided for @timeReportNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get timeReportNextMonth;

  /// No description provided for @timeReportCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy as table'**
  String get timeReportCopy;

  /// No description provided for @timeReportCopied.
  ///
  /// In en, this message translates to:
  /// **'Report copied to the clipboard (paste it into a spreadsheet).'**
  String get timeReportCopied;

  /// No description provided for @timeReportDeletedTask.
  ///
  /// In en, this message translates to:
  /// **'Deleted task'**
  String get timeReportDeletedTask;

  /// No description provided for @durationHm.
  ///
  /// In en, this message translates to:
  /// **'{h}h {m}m'**
  String durationHm(int h, int m);

  /// No description provided for @durationH.
  ///
  /// In en, this message translates to:
  /// **'{h}h'**
  String durationH(int h);

  /// No description provided for @timeColProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get timeColProject;

  /// No description provided for @timeColTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get timeColTask;

  /// No description provided for @timeColPerson.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get timeColPerson;

  /// No description provided for @timeColHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get timeColHours;

  /// No description provided for @timeColNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get timeColNote;

  /// No description provided for @durationM.
  ///
  /// In en, this message translates to:
  /// **'{m}m'**
  String durationM(int m);

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline – your changes are kept on this device and will sync when you are back online'**
  String get syncOffline;

  /// No description provided for @syncOfflinePending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting} other{{count} changes waiting}}'**
  String syncOfflinePending(int count);

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Syncing 1 change…} other{Syncing {count} changes…}}'**
  String syncSyncing(int count);

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'Back online – all changes synced'**
  String get syncDone;

  /// No description provided for @syncConflictBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 conflicting change in shared items} other{{count} conflicting changes in shared items}}'**
  String syncConflictBanner(int count);

  /// No description provided for @syncConflictReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get syncConflictReview;

  /// No description provided for @syncConflictsTitle.
  ///
  /// In en, this message translates to:
  /// **'Conflicting changes'**
  String get syncConflictsTitle;

  /// No description provided for @syncConflictsIntro.
  ///
  /// In en, this message translates to:
  /// **'Someone else changed these at the same time as you (for example while you were offline), so your change was overwritten. Choose which version to keep.'**
  String get syncConflictsIntro;

  /// No description provided for @syncConflictBy.
  ///
  /// In en, this message translates to:
  /// **'Changed by {name}'**
  String syncConflictBy(String name);

  /// No description provided for @syncConflictMine.
  ///
  /// In en, this message translates to:
  /// **'Your version'**
  String get syncConflictMine;

  /// No description provided for @syncConflictTheirs.
  ///
  /// In en, this message translates to:
  /// **'Current version'**
  String get syncConflictTheirs;

  /// No description provided for @syncConflictKeepMine.
  ///
  /// In en, this message translates to:
  /// **'Restore mine'**
  String get syncConflictKeepMine;

  /// No description provided for @syncConflictKeepTheirs.
  ///
  /// In en, this message translates to:
  /// **'Keep current'**
  String get syncConflictKeepTheirs;

  /// No description provided for @syncConflictNone.
  ///
  /// In en, this message translates to:
  /// **'No conflicts left.'**
  String get syncConflictNone;

  /// No description provided for @syncSaveConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Changed in the meantime'**
  String get syncSaveConflictTitle;

  /// No description provided for @syncSaveConflictMessage.
  ///
  /// In en, this message translates to:
  /// **'Since you opened this task, {name} changed the same parts. Which version should be kept?'**
  String syncSaveConflictMessage(String name);

  /// No description provided for @syncSaveKeepMine.
  ///
  /// In en, this message translates to:
  /// **'Save mine'**
  String get syncSaveKeepMine;

  /// No description provided for @syncSaveKeepTheirs.
  ///
  /// In en, this message translates to:
  /// **'Keep theirs'**
  String get syncSaveKeepTheirs;

  /// No description provided for @syncGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get syncGroupTitle;

  /// No description provided for @syncGroupNotes.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get syncGroupNotes;

  /// No description provided for @syncGroupStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get syncGroupStatus;

  /// No description provided for @syncGroupUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get syncGroupUrgent;

  /// No description provided for @syncGroupType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get syncGroupType;

  /// No description provided for @syncGroupAssignee.
  ///
  /// In en, this message translates to:
  /// **'Assignee'**
  String get syncGroupAssignee;

  /// No description provided for @syncGroupSchedule.
  ///
  /// In en, this message translates to:
  /// **'Due date and repeat'**
  String get syncGroupSchedule;

  /// No description provided for @syncGroupTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get syncGroupTags;

  /// No description provided for @syncGroupSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get syncGroupSubtasks;

  /// No description provided for @syncGroupAttachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get syncGroupAttachments;

  /// No description provided for @syncGroupNoteContent.
  ///
  /// In en, this message translates to:
  /// **'Note content'**
  String get syncGroupNoteContent;

  /// No description provided for @syncValueEmpty.
  ///
  /// In en, this message translates to:
  /// **'(empty)'**
  String get syncValueEmpty;

  /// No description provided for @syncValueDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get syncValueDone;

  /// No description provided for @syncValueOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get syncValueOpen;

  /// No description provided for @syncValueClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get syncValueClosed;

  /// No description provided for @syncValueYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get syncValueYes;

  /// No description provided for @syncValueNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get syncValueNo;

  /// No description provided for @syncValueNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get syncValueNone;

  /// No description provided for @syncValueRepeats.
  ///
  /// In en, this message translates to:
  /// **'repeats'**
  String get syncValueRepeats;

  /// No description provided for @syncValueSubtasks.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} done'**
  String syncValueSubtasks(int done, int total);

  /// No description provided for @syncValueAttachments.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 attachment} other{{count} attachments}}'**
  String syncValueAttachments(int count);

  /// No description provided for @syncStateSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncStateSynced;

  /// No description provided for @syncStateOffline.
  ///
  /// In en, this message translates to:
  /// **'Not synced – no internet connection'**
  String get syncStateOffline;

  /// No description provided for @syncStateSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncStateSyncing;

  /// No description provided for @syncStateFailed.
  ///
  /// In en, this message translates to:
  /// **'Not synced – saving failed'**
  String get syncStateFailed;

  /// No description provided for @timeColLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get timeColLink;

  /// No description provided for @settingsSubscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get settingsSubscription;

  /// No description provided for @proFeatureTitle.
  ///
  /// In en, this message translates to:
  /// **'Pro feature'**
  String get proFeatureTitle;

  /// No description provided for @subscribeButton.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get subscribeButton;

  /// No description provided for @subscriptionTrialStarted.
  ///
  /// In en, this message translates to:
  /// **'Your 14-day Pro trial has started.'**
  String get subscriptionTrialStarted;

  /// No description provided for @subscriptionTrialUsed.
  ///
  /// In en, this message translates to:
  /// **'You have already used your free Pro trial.'**
  String get subscriptionTrialUsed;

  /// No description provided for @subscriptionFreeForever.
  ///
  /// In en, this message translates to:
  /// **'Free plan, no expiry'**
  String get subscriptionFreeForever;

  /// No description provided for @subscriptionNoExpiry.
  ///
  /// In en, this message translates to:
  /// **'No expiry'**
  String get subscriptionNoExpiry;

  /// No description provided for @subscriptionTrialUntil.
  ///
  /// In en, this message translates to:
  /// **'Trial ends on {date}'**
  String subscriptionTrialUntil(String date);

  /// No description provided for @subscriptionValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String subscriptionValidUntil(String date);

  /// No description provided for @subscriptionTrial.
  ///
  /// In en, this message translates to:
  /// **'trial'**
  String get subscriptionTrial;

  /// No description provided for @subscriptionCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current plan'**
  String get subscriptionCurrent;

  /// No description provided for @subscriptionProjects.
  ///
  /// In en, this message translates to:
  /// **'Own projects'**
  String get subscriptionProjects;

  /// No description provided for @subscriptionStorage.
  ///
  /// In en, this message translates to:
  /// **'File storage'**
  String get subscriptionStorage;

  /// No description provided for @subscriptionNoUploads.
  ///
  /// In en, this message translates to:
  /// **'No file uploads'**
  String get subscriptionNoUploads;

  /// No description provided for @subscriptionReadOnlyProjects.
  ///
  /// In en, this message translates to:
  /// **'On the Free plan only {max} of your projects are editable; the rest are read-only (nothing is deleted).'**
  String subscriptionReadOnlyProjects(int max);

  /// No description provided for @subscriptionStartTrial.
  ///
  /// In en, this message translates to:
  /// **'Start 14-day Pro trial'**
  String get subscriptionStartTrial;

  /// No description provided for @subscriptionManage.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get subscriptionManage;

  /// No description provided for @subscriptionProIncludes.
  ///
  /// In en, this message translates to:
  /// **'Pro includes'**
  String get subscriptionProIncludes;

  /// No description provided for @subscriptionFreeIncludes.
  ///
  /// In en, this message translates to:
  /// **'Free includes tasks, notes, offline mode, reminders, time tracking, and joining projects shared with you.'**
  String get subscriptionFreeIncludes;

  /// No description provided for @proFeatureProjects.
  ///
  /// In en, this message translates to:
  /// **'Unlimited projects'**
  String get proFeatureProjects;

  /// No description provided for @proFeatureUploads.
  ///
  /// In en, this message translates to:
  /// **'File attachments: 5 GB storage, up to 25 MB per file'**
  String get proFeatureUploads;

  /// No description provided for @proFeatureGuests.
  ///
  /// In en, this message translates to:
  /// **'Share projects with up to 3 guests'**
  String get proFeatureGuests;

  /// No description provided for @proFeatureLive.
  ///
  /// In en, this message translates to:
  /// **'Real-time co-editing of notes'**
  String get proFeatureLive;

  /// No description provided for @proFeatureExport.
  ///
  /// In en, this message translates to:
  /// **'Time report export (CSV, PDF)'**
  String get proFeatureExport;

  /// No description provided for @proFeatureKeySync.
  ///
  /// In en, this message translates to:
  /// **'Locked notes on all your devices'**
  String get proFeatureKeySync;

  /// No description provided for @tierFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get tierFree;

  /// No description provided for @tierPro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get tierPro;

  /// No description provided for @tierTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get tierTeam;

  /// No description provided for @proProjectLimit.
  ///
  /// In en, this message translates to:
  /// **'The Free plan includes up to {max} projects of your own. More projects are a Pro feature.'**
  String proProjectLimit(int max);

  /// No description provided for @projectReadOnlyOwner.
  ///
  /// In en, this message translates to:
  /// **'This project is read-only: the Free plan allows only 3 editable projects. Nothing has been deleted.'**
  String get projectReadOnlyOwner;

  /// No description provided for @projectReadOnlyMember.
  ///
  /// In en, this message translates to:
  /// **'This project is read-only because of its owner\'s plan.'**
  String get projectReadOnlyMember;

  /// No description provided for @proLearnMore.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get proLearnMore;

  /// No description provided for @proUploads.
  ///
  /// In en, this message translates to:
  /// **'Attaching files is a Pro feature. Pro includes 5 GB of storage and files up to 25 MB.'**
  String get proUploads;

  /// No description provided for @proUploadsShort.
  ///
  /// In en, this message translates to:
  /// **'Attaching files is a Pro feature.'**
  String get proUploadsShort;

  /// No description provided for @taskAttachQuotaFull.
  ///
  /// In en, this message translates to:
  /// **'Your storage is full.'**
  String get taskAttachQuotaFull;

  /// No description provided for @taskAttachNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Upload not allowed: the project owner\'s storage is full or their Pro plan has expired.'**
  String get taskAttachNotAllowed;

  /// No description provided for @proGuests.
  ///
  /// In en, this message translates to:
  /// **'Inviting guests to your projects is a Pro feature (up to 3 guests).'**
  String get proGuests;

  /// No description provided for @shareErrorGuestLimit.
  ///
  /// In en, this message translates to:
  /// **'You\'ve reached the guest limit (3 guests across all your projects).'**
  String get shareErrorGuestLimit;

  /// No description provided for @proExport.
  ///
  /// In en, this message translates to:
  /// **'Exporting the time report (table, CSV, PDF) is a Pro feature. Time tracking itself stays free.'**
  String get proExport;

  /// No description provided for @timeReportExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get timeReportExport;

  /// No description provided for @timeReportCsv.
  ///
  /// In en, this message translates to:
  /// **'Save as CSV'**
  String get timeReportCsv;

  /// No description provided for @timeReportPdf.
  ///
  /// In en, this message translates to:
  /// **'Save as PDF'**
  String get timeReportPdf;

  /// No description provided for @timeReportSaved.
  ///
  /// In en, this message translates to:
  /// **'Report saved.'**
  String get timeReportSaved;

  /// No description provided for @timeReportExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the report.'**
  String get timeReportExportFailed;

  /// No description provided for @subscriptionBuyYearly.
  ///
  /// In en, this message translates to:
  /// **'Pro – yearly'**
  String get subscriptionBuyYearly;

  /// No description provided for @subscriptionBuyMonthly.
  ///
  /// In en, this message translates to:
  /// **'Pro – monthly'**
  String get subscriptionBuyMonthly;

  /// No description provided for @subscriptionInvoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices and payment details'**
  String get subscriptionInvoices;

  /// No description provided for @subscriptionAlreadyActive.
  ///
  /// In en, this message translates to:
  /// **'You already have an active subscription. You can manage it under Manage subscription.'**
  String get subscriptionAlreadyActive;

  /// No description provided for @subscriptionPaymentFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the payment page. Please try again.'**
  String get subscriptionPaymentFailed;

  /// No description provided for @subscriptionRenews.
  ///
  /// In en, this message translates to:
  /// **'Renews on {date}'**
  String subscriptionRenews(String date);

  /// No description provided for @subscriptionCancelledUntil.
  ///
  /// In en, this message translates to:
  /// **'Cancelled, valid until {date}'**
  String subscriptionCancelledUntil(String date);

  /// No description provided for @settingsTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get settingsTeam;

  /// No description provided for @teamIntro.
  ///
  /// In en, this message translates to:
  /// **'Work together in a team: shared team projects, one invoice, a common storage quota (20 GB per seat). Your personal projects stay hidden from the team, even from admins.'**
  String get teamIntro;

  /// No description provided for @teamCreate.
  ///
  /// In en, this message translates to:
  /// **'Create team'**
  String get teamCreate;

  /// No description provided for @teamName.
  ///
  /// In en, this message translates to:
  /// **'Team name'**
  String get teamName;

  /// No description provided for @teamRename.
  ///
  /// In en, this message translates to:
  /// **'Rename team'**
  String get teamRename;

  /// No description provided for @teamInvitesForMe.
  ///
  /// In en, this message translates to:
  /// **'Team invitations'**
  String get teamInvitesForMe;

  /// No description provided for @teamInviteFrom.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to the \"{team}\" team.'**
  String teamInviteFrom(String name, String team);

  /// No description provided for @teamAccept.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get teamAccept;

  /// No description provided for @teamDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get teamDecline;

  /// No description provided for @teamJoined.
  ///
  /// In en, this message translates to:
  /// **'You joined the team.'**
  String get teamJoined;

  /// No description provided for @teamMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get teamMembers;

  /// No description provided for @teamInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite member'**
  String get teamInvite;

  /// No description provided for @teamInviteEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get teamInviteEmailHint;

  /// No description provided for @teamInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent.'**
  String get teamInviteSent;

  /// No description provided for @teamInviteSaved.
  ///
  /// In en, this message translates to:
  /// **'Invitation created. The email could not be sent, they will see it in the app under Settings → Team.'**
  String get teamInviteSaved;

  /// No description provided for @teamPendingInvites.
  ///
  /// In en, this message translates to:
  /// **'Pending invitations'**
  String get teamPendingInvites;

  /// No description provided for @teamRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get teamRevoke;

  /// No description provided for @teamRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get teamRoleOwner;

  /// No description provided for @teamRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get teamRoleAdmin;

  /// No description provided for @teamRoleMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get teamRoleMember;

  /// No description provided for @teamMakeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get teamMakeAdmin;

  /// No description provided for @teamMakeMember.
  ///
  /// In en, this message translates to:
  /// **'Make member'**
  String get teamMakeMember;

  /// No description provided for @teamRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from team'**
  String get teamRemove;

  /// No description provided for @teamRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String teamRemoveTitle(String name);

  /// No description provided for @teamRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'They lose access to the team projects. Team projects they own are taken over by:'**
  String get teamRemoveMessage;

  /// No description provided for @teamRemoved.
  ///
  /// In en, this message translates to:
  /// **'Member removed.'**
  String get teamRemoved;

  /// No description provided for @teamLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave team'**
  String get teamLeave;

  /// No description provided for @teamLeaveMessage.
  ///
  /// In en, this message translates to:
  /// **'Your team projects are taken over by the team owner, your personal projects stay with you.'**
  String get teamLeaveMessage;

  /// No description provided for @teamDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete team'**
  String get teamDelete;

  /// No description provided for @teamDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Team projects stay with their owners but are no longer shared with the whole team.'**
  String get teamDeleteMessage;

  /// No description provided for @teamSeats.
  ///
  /// In en, this message translates to:
  /// **'{members} members · {seats} paid seats'**
  String teamSeats(int members, int seats);

  /// No description provided for @teamSeatsHint.
  ///
  /// In en, this message translates to:
  /// **'Each paid seat holds one member or pending invite (at least 2). Only the owner can change the number of seats; Paddle bills the change proportionally.'**
  String get teamSeatsHint;

  /// No description provided for @teamNotActive.
  ///
  /// In en, this message translates to:
  /// **'The team has no active Team subscription.'**
  String get teamNotActive;

  /// No description provided for @teamOwnerPays.
  ///
  /// In en, this message translates to:
  /// **'The team owner manages the subscription.'**
  String get teamOwnerPays;

  /// No description provided for @teamBuyYearly.
  ///
  /// In en, this message translates to:
  /// **'Team yearly – €49.99 / user'**
  String get teamBuyYearly;

  /// No description provided for @teamBuyMonthly.
  ///
  /// In en, this message translates to:
  /// **'Team monthly – €4.99 / user'**
  String get teamBuyMonthly;

  /// No description provided for @teamPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Personal projects are never visible to the team, not even to admins. Only projects created as team projects are shared.'**
  String get teamPrivacyNote;

  /// No description provided for @teamErrorAlreadyInTeam.
  ///
  /// In en, this message translates to:
  /// **'You are already in a team. Leave it first.'**
  String get teamErrorAlreadyInTeam;

  /// No description provided for @teamErrorAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'They are already a member.'**
  String get teamErrorAlreadyMember;

  /// No description provided for @teamErrorActiveSubscription.
  ///
  /// In en, this message translates to:
  /// **'Cancel the team subscription first.'**
  String get teamErrorActiveSubscription;

  /// No description provided for @teamErrorPermission.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission for this.'**
  String get teamErrorPermission;

  /// No description provided for @teamProject.
  ///
  /// In en, this message translates to:
  /// **'Team project'**
  String get teamProject;

  /// No description provided for @teamProjectHint.
  ///
  /// In en, this message translates to:
  /// **'Every member of \"{team}\" gets access.'**
  String teamProjectHint(String team);

  /// No description provided for @subscriptionViaTeam.
  ///
  /// In en, this message translates to:
  /// **'Through the \"{team}\" team'**
  String subscriptionViaTeam(String team);

  /// No description provided for @subscriptionViaTeamShort.
  ///
  /// In en, this message translates to:
  /// **'Through your team'**
  String get subscriptionViaTeamShort;

  /// No description provided for @notePrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get notePrivate;

  /// No description provided for @noteMakePrivate.
  ///
  /// In en, this message translates to:
  /// **'Make private'**
  String get noteMakePrivate;

  /// No description provided for @noteMakeShared.
  ///
  /// In en, this message translates to:
  /// **'Share with project'**
  String get noteMakeShared;

  /// No description provided for @notePrivateHint.
  ///
  /// In en, this message translates to:
  /// **'Only you can see this note.'**
  String get notePrivateHint;

  /// No description provided for @notePrivateTeamOnly.
  ///
  /// In en, this message translates to:
  /// **'Private notes in shared projects are part of the Team plan.'**
  String get notePrivateTeamOnly;

  /// No description provided for @proFeatureTeam.
  ///
  /// In en, this message translates to:
  /// **'Team: shared projects, roles, private notes, 1-year activity log'**
  String get proFeatureTeam;

  /// No description provided for @navScope.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get navScope;

  /// No description provided for @navScopePersonal.
  ///
  /// In en, this message translates to:
  /// **'My projects'**
  String get navScopePersonal;

  /// No description provided for @projectReadOnlyTeam.
  ///
  /// In en, this message translates to:
  /// **'The team\'s subscription has expired, so team projects are read-only until the owner renews it.'**
  String get projectReadOnlyTeam;

  /// No description provided for @projectReadOnlyGuest.
  ///
  /// In en, this message translates to:
  /// **'The owner\'s plan allows fewer guests, so this project is read-only for you.'**
  String get projectReadOnlyGuest;

  /// No description provided for @teamProjectsInactive.
  ///
  /// In en, this message translates to:
  /// **'The team has no active subscription, so new team projects can\'t be created. Switch to your own projects in the sidebar, or ask the owner to renew.'**
  String get teamProjectsInactive;

  /// No description provided for @teamSeatsFullTitle.
  ///
  /// In en, this message translates to:
  /// **'No free seats'**
  String get teamSeatsFullTitle;

  /// No description provided for @teamSeatsFullAskOwner.
  ///
  /// In en, this message translates to:
  /// **'All paid seats are taken (members and pending invites). Ask the team owner to add more seats.'**
  String get teamSeatsFullAskOwner;

  /// No description provided for @teamSeatsFullMessage.
  ///
  /// In en, this message translates to:
  /// **'All paid seats are taken (members and pending invites). Increase the number of seats to invite more people.'**
  String get teamSeatsFullMessage;

  /// No description provided for @teamSeatsChange.
  ///
  /// In en, this message translates to:
  /// **'Change seats'**
  String get teamSeatsChange;

  /// No description provided for @teamSeatsSaved.
  ///
  /// In en, this message translates to:
  /// **'Seats: {seats}'**
  String teamSeatsSaved(int seats);

  /// No description provided for @teamSeatsUsed.
  ///
  /// In en, this message translates to:
  /// **'{used} of {seats} paid seats taken'**
  String teamSeatsUsed(int used, int seats);

  /// No description provided for @teamSeatsInUse.
  ///
  /// In en, this message translates to:
  /// **'There are more members and pending invites than that. Remove someone or revoke an invite first.'**
  String get teamSeatsInUse;

  /// No description provided for @teamSeatsProrated.
  ///
  /// In en, this message translates to:
  /// **'Paddle bills the change proportionally right away.'**
  String get teamSeatsProrated;

  /// No description provided for @teamSeatsMinHint.
  ///
  /// In en, this message translates to:
  /// **'At least {min} (members and pending invites).'**
  String teamSeatsMinHint(int min);

  /// No description provided for @teamTransferOwner.
  ///
  /// In en, this message translates to:
  /// **'Make owner'**
  String get teamTransferOwner;

  /// No description provided for @teamTransferMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} becomes the owner of the team and will manage billing. You stay in the team as an admin.'**
  String teamTransferMessage(String name);

  /// No description provided for @teamTransferConfirm.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get teamTransferConfirm;

  /// No description provided for @teamTransferred.
  ///
  /// In en, this message translates to:
  /// **'{name} is now the owner'**
  String teamTransferred(String name);

  /// No description provided for @teamOwnerMustTransfer.
  ///
  /// In en, this message translates to:
  /// **'As the owner you can\'t leave the team. Make another member the owner first, or delete the team.'**
  String get teamOwnerMustTransfer;

  /// No description provided for @teamDoublePayTitle.
  ///
  /// In en, this message translates to:
  /// **'You already have Pro'**
  String get teamDoublePayTitle;

  /// No description provided for @teamDoublePayMessage.
  ///
  /// In en, this message translates to:
  /// **'Your own Pro subscription stays active next to the team subscription, so you would pay for both. You can cancel Pro separately under Subscription.'**
  String get teamDoublePayMessage;

  /// No description provided for @teamDoublePayContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get teamDoublePayContinue;

  /// No description provided for @subscriptionChangePlan.
  ///
  /// In en, this message translates to:
  /// **'Change plan'**
  String get subscriptionChangePlan;

  /// No description provided for @subscriptionChangePlanHint.
  ///
  /// In en, this message translates to:
  /// **'The unused part of the current period is credited.'**
  String get subscriptionChangePlanHint;

  /// No description provided for @teamToProMonthly.
  ///
  /// In en, this message translates to:
  /// **'Switch to my own Pro, monthly'**
  String get teamToProMonthly;

  /// No description provided for @teamToProYearly.
  ///
  /// In en, this message translates to:
  /// **'Switch to my own Pro, yearly'**
  String get teamToProYearly;

  /// No description provided for @teamToProTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch team to Pro?'**
  String get teamToProTitle;

  /// No description provided for @teamToProMessage.
  ///
  /// In en, this message translates to:
  /// **'The team subscription becomes your own Pro subscription. The team loses its paid plan: after the grace period team projects become read-only.'**
  String get teamToProMessage;

  /// No description provided for @subscriptionPlanChanged.
  ///
  /// In en, this message translates to:
  /// **'Plan changed'**
  String get subscriptionPlanChanged;

  /// No description provided for @subscriptionSamePlan.
  ///
  /// In en, this message translates to:
  /// **'This is already your plan'**
  String get subscriptionSamePlan;

  /// No description provided for @subscriptionAlreadyPro.
  ///
  /// In en, this message translates to:
  /// **'You already have your own Pro subscription'**
  String get subscriptionAlreadyPro;

  /// No description provided for @subscriptionNoActive.
  ///
  /// In en, this message translates to:
  /// **'There is no active subscription to change'**
  String get subscriptionNoActive;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDelete;

  /// No description provided for @accountDeleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get accountDeleteButton;

  /// No description provided for @accountDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Your account, your own projects with their tasks and notes, and your uploaded files are deleted permanently. You leave shared projects. Team projects stay with the team. This can\'t be undone.'**
  String get accountDeleteConfirm;

  /// No description provided for @accountDeleteCancelFirst.
  ///
  /// In en, this message translates to:
  /// **'You have an active subscription. Cancel it first under Settings → Subscription → Manage subscription, then delete your account.'**
  String get accountDeleteCancelFirst;

  /// No description provided for @accountDeleteCancelTeamFirst.
  ///
  /// In en, this message translates to:
  /// **'You own a team with an active subscription. Cancel the team subscription first (Settings → Team), then delete your account.'**
  String get accountDeleteCancelTeamFirst;

  /// No description provided for @teamPick.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get teamPick;

  /// No description provided for @subscriptionMyTeams.
  ///
  /// In en, this message translates to:
  /// **'My teams'**
  String get subscriptionMyTeams;

  /// No description provided for @subscriptionTeamsSeparate.
  ///
  /// In en, this message translates to:
  /// **'Team projects use the team\'s plan. Your own plan applies to your personal projects, and the two are billed and cancelled separately.'**
  String get subscriptionTeamsSeparate;

  /// No description provided for @navScopeTeams.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get navScopeTeams;

  /// No description provided for @tierBadgeFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get tierBadgeFree;

  /// No description provided for @tierBadgePro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get tierBadgePro;

  /// No description provided for @teamErrorPaddle.
  ///
  /// In en, this message translates to:
  /// **'The payment provider (Paddle) rejected the change. Error code: {code}'**
  String teamErrorPaddle(String code);

  /// No description provided for @teamSeatsIncreaseWarning.
  ///
  /// In en, this message translates to:
  /// **'This changes your subscription automatically: Paddle charges the prorated price of the +{added} seats to your saved payment method right away, and bills {total} seats from the next renewal.'**
  String teamSeatsIncreaseWarning(int added, int total);

  /// No description provided for @teamSeatsContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get teamSeatsContinue;

  /// No description provided for @teamSeatsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Change your subscription?'**
  String get teamSeatsConfirmTitle;

  /// No description provided for @teamSeatsConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Paid seats go from {from} to {to}. Your subscription changes right away and Paddle charges the difference now. Do you want to continue?'**
  String teamSeatsConfirmMessage(int from, int to);

  /// No description provided for @teamSeatsConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Yes, change and pay'**
  String get teamSeatsConfirmAction;

  /// No description provided for @shareInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite user'**
  String get shareInviteTitle;

  /// No description provided for @viewReleases.
  ///
  /// In en, this message translates to:
  /// **'Releases'**
  String get viewReleases;

  /// No description provided for @viewRoadmap.
  ///
  /// In en, this message translates to:
  /// **'Roadmap'**
  String get viewRoadmap;

  /// No description provided for @navRoadmap.
  ///
  /// In en, this message translates to:
  /// **'Roadmap'**
  String get navRoadmap;

  /// No description provided for @proReleases.
  ///
  /// In en, this message translates to:
  /// **'Releases and the roadmap are a Pro feature. With Pro you can group tasks into releases, track their progress and plan them on a timeline.'**
  String get proReleases;

  /// No description provided for @syncGroupRelease.
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get syncGroupRelease;

  /// No description provided for @taskRelease.
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get taskRelease;

  /// No description provided for @releaseUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown release'**
  String get releaseUnknown;

  /// No description provided for @releaseBacklog.
  ///
  /// In en, this message translates to:
  /// **'Backlog'**
  String get releaseBacklog;

  /// No description provided for @releaseBacklogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No open tasks outside releases.'**
  String get releaseBacklogEmpty;

  /// No description provided for @releaseStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get releaseStatus;

  /// No description provided for @releaseStatusPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get releaseStatusPlanned;

  /// No description provided for @releaseStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get releaseStatusInProgress;

  /// No description provided for @releaseStatusReleased.
  ///
  /// In en, this message translates to:
  /// **'Released'**
  String get releaseStatusReleased;

  /// No description provided for @releaseNoDate.
  ///
  /// In en, this message translates to:
  /// **'No target date'**
  String get releaseNoDate;

  /// No description provided for @releaseOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue · {date}'**
  String releaseOverdue(String date);

  /// No description provided for @releaseNew.
  ///
  /// In en, this message translates to:
  /// **'New release'**
  String get releaseNew;

  /// No description provided for @releaseNameHint.
  ///
  /// In en, this message translates to:
  /// **'Release name, e.g. v1.2'**
  String get releaseNameHint;

  /// No description provided for @releaseNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the release a name.'**
  String get releaseNameRequired;

  /// No description provided for @releaseTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date'**
  String get releaseTargetDate;

  /// No description provided for @releaseStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get releaseStartDate;

  /// No description provided for @releaseDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get releaseDates;

  /// No description provided for @releaseDatesHint.
  ///
  /// In en, this message translates to:
  /// **'With a start date the release shows as a bar on the roadmap, otherwise as a milestone.'**
  String get releaseDatesHint;

  /// No description provided for @releaseColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get releaseColor;

  /// No description provided for @releaseColorProject.
  ///
  /// In en, this message translates to:
  /// **'Project color'**
  String get releaseColorProject;

  /// No description provided for @releaseHideReleased.
  ///
  /// In en, this message translates to:
  /// **'Hide released ({count})'**
  String releaseHideReleased(int count);

  /// No description provided for @releaseEmpty.
  ///
  /// In en, this message translates to:
  /// **'No releases yet. Create one, then drag tasks into it.'**
  String get releaseEmpty;

  /// No description provided for @releaseExpand.
  ///
  /// In en, this message translates to:
  /// **'Show tasks'**
  String get releaseExpand;

  /// No description provided for @releaseCollapse.
  ///
  /// In en, this message translates to:
  /// **'Hide tasks'**
  String get releaseCollapse;

  /// No description provided for @releaseProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} done ({percent}%)'**
  String releaseProgress(int done, int total, int percent);

  /// No description provided for @releaseDropHere.
  ///
  /// In en, this message translates to:
  /// **'No tasks assigned yet.'**
  String get releaseDropHere;

  /// No description provided for @releaseNotFound.
  ///
  /// In en, this message translates to:
  /// **'This release doesn\'t exist or you no longer have access to it.'**
  String get releaseNotFound;

  /// No description provided for @releaseSaved.
  ///
  /// In en, this message translates to:
  /// **'Release saved'**
  String get releaseSaved;

  /// No description provided for @releaseDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete release'**
  String get releaseDeleteTitle;

  /// No description provided for @releaseDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The release and its documents will be deleted. Its tasks stay and move back to the Backlog.'**
  String get releaseDeleteMessage;

  /// No description provided for @releaseAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get releaseAddTask;

  /// No description provided for @releaseRemoveTask.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get releaseRemoveTask;

  /// No description provided for @releaseNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Description, release notes…'**
  String get releaseNotesHint;

  /// No description provided for @releaseDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get releaseDocuments;

  /// No description provided for @releaseTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get releaseTasks;

  /// No description provided for @releaseNoTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks in this release yet.'**
  String get releaseNoTasks;

  /// No description provided for @roadmapMonths.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get roadmapMonths;

  /// No description provided for @roadmapQuarters.
  ///
  /// In en, this message translates to:
  /// **'Quarters'**
  String get roadmapQuarters;

  /// No description provided for @roadmapQuarter.
  ///
  /// In en, this message translates to:
  /// **'Q{quarter} {year}'**
  String roadmapQuarter(int quarter, String year);

  /// No description provided for @roadmapEmpty.
  ///
  /// In en, this message translates to:
  /// **'No releases yet. Create releases in a project\'s Releases view.'**
  String get roadmapEmpty;

  /// No description provided for @roadmapUndated.
  ///
  /// In en, this message translates to:
  /// **'No target date'**
  String get roadmapUndated;

  /// No description provided for @roadmapProTitle.
  ///
  /// In en, this message translates to:
  /// **'Roadmap'**
  String get roadmapProTitle;

  /// No description provided for @projectSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get projectSummary;

  /// No description provided for @navBackToProjects.
  ///
  /// In en, this message translates to:
  /// **'Back to projects'**
  String get navBackToProjects;

  /// No description provided for @tasksTabOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tasksTabOpen;

  /// No description provided for @tasksTabRecentlyDone.
  ///
  /// In en, this message translates to:
  /// **'Recently completed'**
  String get tasksTabRecentlyDone;

  /// No description provided for @projectRecentlyDoneEmpty.
  ///
  /// In en, this message translates to:
  /// **'No completed tasks in this project yet.'**
  String get projectRecentlyDoneEmpty;

  /// No description provided for @summaryOpenTasks.
  ///
  /// In en, this message translates to:
  /// **'Open tasks'**
  String get summaryOpenTasks;

  /// No description provided for @summaryDoneTasks.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get summaryDoneTasks;

  /// No description provided for @summaryNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get summaryNotes;

  /// No description provided for @summaryActiveRelease.
  ///
  /// In en, this message translates to:
  /// **'Current release'**
  String get summaryActiveRelease;

  /// No description provided for @summaryUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get summaryUpNext;

  /// No description provided for @summaryRecentNotes.
  ///
  /// In en, this message translates to:
  /// **'Recent notes'**
  String get summaryRecentNotes;

  /// No description provided for @summaryShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get summaryShowAll;

  /// No description provided for @summaryNoOpenTasks.
  ///
  /// In en, this message translates to:
  /// **'No open tasks.'**
  String get summaryNoOpenTasks;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet.'**
  String get notesEmpty;

  /// No description provided for @releaseRemoveTaskTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove task'**
  String get releaseRemoveTaskTitle;

  /// No description provided for @releaseRemoveTaskMessage.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be removed from this release. The task itself is not deleted.'**
  String releaseRemoveTaskMessage(String name);

  /// No description provided for @releaseAddTaskSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks…'**
  String get releaseAddTaskSearchHint;

  /// No description provided for @noteLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated: {date}'**
  String noteLastUpdated(String date);

  /// No description provided for @projectColorCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom color'**
  String get projectColorCustom;

  /// No description provided for @projectIconUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload icon (PNG or SVG)'**
  String get projectIconUpload;

  /// No description provided for @projectIconUploadHint.
  ///
  /// In en, this message translates to:
  /// **'You can also upload your own icon: PNG or SVG, up to {kb} KB.'**
  String projectIconUploadHint(int kb);

  /// No description provided for @projectIconTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The icon is too large (max {kb} KB).'**
  String projectIconTooLarge(int kb);

  /// No description provided for @projectIconWrongType.
  ///
  /// In en, this message translates to:
  /// **'Only PNG or SVG files can be uploaded.'**
  String get projectIconWrongType;

  /// No description provided for @noteArchivedBadge.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get noteArchivedBadge;

  /// No description provided for @searchSectionTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get searchSectionTasks;

  /// No description provided for @searchSectionNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get searchSectionNotes;

  /// No description provided for @searchMoreResults.
  ///
  /// In en, this message translates to:
  /// **'More results'**
  String get searchMoreResults;

  /// No description provided for @searchBackToAll.
  ///
  /// In en, this message translates to:
  /// **'Back to all results'**
  String get searchBackToAll;

  /// No description provided for @releaseStatusReadyToRelease.
  ///
  /// In en, this message translates to:
  /// **'Ready to release'**
  String get releaseStatusReadyToRelease;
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
      <String>['en', 'hu'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hu':
      return AppLocalizationsHu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
