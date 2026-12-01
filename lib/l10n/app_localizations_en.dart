// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Alpha Plus';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonCreate => 'Create';

  @override
  String get commonBack => 'Back';

  @override
  String get commonRename => 'Rename';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonEdit => 'Edit';

  @override
  String commonError(String error) {
    return 'Something went wrong: $error';
  }

  @override
  String get navHome => 'Summary';

  @override
  String get navProjects => 'Projects';

  @override
  String get navSettings => 'Settings';

  @override
  String get navMenu => 'Menu';

  @override
  String get navNewProject => 'New project';

  @override
  String get navNoProjects => 'No projects yet';

  @override
  String get settingsProfile => 'My profile';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingDay => 'Hi';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String homeGreeting(String greeting) {
    return '$greeting!';
  }

  @override
  String homeGreetingNamed(String greeting, String name) {
    return '$greeting, $name!';
  }

  @override
  String get homeToday => 'Today\'s tasks';

  @override
  String get homeUpcoming => 'Upcoming tasks';

  @override
  String homeUpcomingSubtitle(int days) {
    return 'next $days days';
  }

  @override
  String get projectsArchivedFilter => 'Archived';

  @override
  String get projectsEmptyArchived => 'No archived projects';

  @override
  String get projectsEmpty => 'No projects yet';

  @override
  String get projectsEmptyMessage =>
      'Create a project and organize your tasks into lists.';

  @override
  String get projectArchivedLabel => 'Archived';

  @override
  String projectOpenTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open tasks',
      one: '1 open task',
      zero: 'No open tasks',
    );
    return '$_temp0';
  }

  @override
  String get projectEditorNew => 'New project';

  @override
  String get projectEditorEdit => 'Edit project';

  @override
  String get projectNameHint => 'Project name';

  @override
  String get projectColor => 'Color';

  @override
  String get projectIcon => 'Icon';

  @override
  String get projectArchive => 'Archive';

  @override
  String get projectUnarchive => 'Restore';

  @override
  String get projectArchivedSnack => 'Project archived';

  @override
  String get projectRestoredSnack => 'Project restored';

  @override
  String get projectNotFound => 'Project not found';

  @override
  String get projectArchivedBanner =>
      'This project is archived. Its tasks are hidden from the home page.';

  @override
  String get listsEmpty => 'No folders yet';

  @override
  String get listsEmptyMessage => 'Create a folder for your tasks.';

  @override
  String get listNew => 'New folder';

  @override
  String get listNameHint => 'Folder name';

  @override
  String get listRenameTitle => 'Rename folder';

  @override
  String get listDeleteTitle => 'Delete folder';

  @override
  String listDeleteMessage(String name) {
    return 'The folder “$name” and all of its tasks will be deleted. This cannot be undone.';
  }

  @override
  String get listEmpty => 'Empty folder';

  @override
  String get listEmptyMessage => 'Add a task or a reminder.';

  @override
  String get listAllDone => 'All tasks done! 🎉';

  @override
  String listCompletedSection(int count) {
    return 'Completed tasks ($count)';
  }

  @override
  String get taskQuickAdd => 'Quickly add a new task…';

  @override
  String get taskNew => 'New task';

  @override
  String get taskEdit => 'Edit task';

  @override
  String get taskTitleHint => 'What needs to be done?';

  @override
  String get taskNotesHint => 'Notes';

  @override
  String get taskDone => 'Done';

  @override
  String get taskDue => 'Due date / reminder';

  @override
  String get taskToday => 'Today';

  @override
  String get taskTomorrow => 'Tomorrow';

  @override
  String get taskDate => 'Date';

  @override
  String get taskTime => 'Time';

  @override
  String get taskTags => 'Tags';

  @override
  String get taskTagAdd => 'Add tag';

  @override
  String get taskSubtasks => 'Subtasks';

  @override
  String taskSubtasksProgress(int done, int total, int percent) {
    return 'Subtasks  ·  $done/$total ($percent%)';
  }

  @override
  String get taskNewSubtask => 'New subtask';

  @override
  String get taskTitleRequired => 'Give the task a title.';

  @override
  String get taskDeleteTitle => 'Delete task';

  @override
  String get taskDeleteMessage => 'Are you sure you want to delete this task?';

  @override
  String get dateToday => 'Today';

  @override
  String get dateTomorrow => 'Tomorrow';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authName => 'Name';

  @override
  String get authSignInTitle => 'Sign in';

  @override
  String get authSignInSubtitle =>
      'Your tasks stay in sync on all your devices.';

  @override
  String get authForgotPassword => 'Forgot password';

  @override
  String get authSignInButton => 'Sign in';

  @override
  String get authNoAccount => 'Don\'t have an account?';

  @override
  String get authRegisterLink => 'Sign up';

  @override
  String get authRegisterTitle => 'Sign up';

  @override
  String get authRegisterSubtitle =>
      'Create your account with your email address.';

  @override
  String get authPasswordAgain => 'Password again';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authHaveAccount => 'Already have an account?';

  @override
  String get authForgotTitle => 'Forgot password';

  @override
  String get authForgotSubtitle =>
      'Enter your email and we\'ll send you a reset link.';

  @override
  String get authSendLink => 'Send link';

  @override
  String get authCheckInbox => 'Check your inbox';

  @override
  String authResetSent(String email) {
    return 'If an account exists for $email, we\'ve sent a password reset link to it.';
  }

  @override
  String get authBackToSignIn => 'Back to sign in';

  @override
  String get valEmailEmpty => 'Enter your email address.';

  @override
  String get valEmailInvalid => 'Invalid email address.';

  @override
  String get valPasswordEmpty => 'Enter your password.';

  @override
  String get valPasswordShort => 'At least 6 characters.';

  @override
  String get valRequired => 'Required field.';

  @override
  String get valNameRequired => 'Enter your name.';

  @override
  String get valPasswordsMismatch => 'The passwords don\'t match.';

  @override
  String get valValuesMismatch => 'The values don\'t match.';

  @override
  String get valCurrentPassword => 'Enter your current password.';

  @override
  String get errInvalidEmail => 'Invalid email address.';

  @override
  String get errUserDisabled => 'This account has been disabled.';

  @override
  String get errWrongCredentials => 'Wrong email or password.';

  @override
  String get errEmailInUse => 'This email address is already registered.';

  @override
  String get errWeakPassword =>
      'The password is too weak (at least 6 characters).';

  @override
  String get errRecentLogin => 'For security reasons, sign in again and retry.';

  @override
  String get errTooManyRequests =>
      'Too many attempts. Wait a bit and try again.';

  @override
  String get errNetwork => 'No internet connection.';

  @override
  String get errNotSignedIn => 'You are not signed in.';

  @override
  String get errUnknown => 'An unknown error occurred.';

  @override
  String get errUnexpected => 'Unexpected error. Please try again.';

  @override
  String get profileEmailNotVerified => 'Your email address is not verified';

  @override
  String get profileEmailNotVerifiedHint =>
      'Check your inbox or request a new verification email.';

  @override
  String get profileResend => 'Resend';

  @override
  String get profileVerificationSent => 'Verification email sent.';

  @override
  String get profileChangeName => 'Change name';

  @override
  String get profileNameUpdated => 'Name updated.';

  @override
  String get profileFullNameHint => 'Full name';

  @override
  String get profileChangeEmail => 'Change email address';

  @override
  String get profileChangeEmailDescription =>
      'We\'ll send a confirmation email to the new address. Your address changes only after you open the link in it.';

  @override
  String get profileNewEmail => 'New email address';

  @override
  String get profileSendVerification => 'Send confirmation email';

  @override
  String get profileEmailChangeSent =>
      'Confirmation email sent to the new address. After confirming, sign in again.';

  @override
  String get profileChangePassword => 'Change password';

  @override
  String get profileNewPassword => 'New password';

  @override
  String get profileNewPasswordAgain => 'New password again';

  @override
  String get profilePasswordChanged => 'Password changed.';

  @override
  String get profileCurrentPassword => 'Current password';

  @override
  String get profileSignOut => 'Sign out';

  @override
  String get profileSignOutConfirm => 'Are you sure you want to sign out?';

  @override
  String get profileEmailVerifiedCheck => 'I have confirmed it';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsAbout => 'About';

  @override
  String get themeTitle => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeSystemHint => 'Follows your device settings';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutDescription =>
      'A clean task manager with projects, folders, subtasks and tags, in sync on all your devices.';

  @override
  String aboutCopyright(String year) {
    return '© $year Godány Tamás';
  }

  @override
  String get quickList => 'Quick list';

  @override
  String get taskLocation => 'Location';

  @override
  String get taskLocationQuick => 'Quick list (no project)';

  @override
  String get projectFolders => 'Folders';

  @override
  String get projectTasks => 'Tasks';

  @override
  String get projectTasksEmpty => 'No tasks directly in this project yet.';

  @override
  String get taskHasNotes => 'Notes';

  @override
  String get commonOk => 'OK';

  @override
  String get navSearch => 'Search';

  @override
  String get navTags => 'Tags';

  @override
  String tagsMore(int count) {
    return '$count more';
  }

  @override
  String get tagsAllTitle => 'All tags';

  @override
  String get tagsEmpty =>
      'No tags yet. Add tags to your tasks and they show up here.';

  @override
  String tagTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String get searchHint => 'Search titles, tags and notes…';

  @override
  String get searchStatusOpen => 'Open';

  @override
  String get searchStatusDone => 'Done';

  @override
  String get searchStatusAll => 'All';

  @override
  String searchResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String get searchNoResults => 'No matching tasks.';

  @override
  String get searchPrompt => 'Type something to search, or pick a filter.';

  @override
  String get searchClear => 'Clear filters';

  @override
  String dailyGoalTooltip(int goal) {
    return 'Daily goal: complete $goal tasks';
  }

  @override
  String dailyGoalSemantics(int done, int goal) {
    return '$done of $goal tasks done today';
  }

  @override
  String get taskLocationNewFolder => 'New folder…';

  @override
  String taskLocationNewFolderNamed(String name) {
    return '$name (new)';
  }

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String get languageSystemHint =>
      'Follows your device (English if it isn\'t supported)';

  @override
  String get searchStatus => 'Status';

  @override
  String get searchTags => 'Tags';

  @override
  String get searchProjects => 'Projects';

  @override
  String get filterClear => 'Clear';

  @override
  String get filterDone => 'Done';

  @override
  String get homeAllClearTitle => 'Time for a coffee break';

  @override
  String get homeAllClearMessage =>
      'There\'s nothing to do. If something comes up, add it above.';

  @override
  String get taskUrgent => 'Urgent';

  @override
  String get taskUrgentHint => 'Shown in its own section on the Summary';

  @override
  String get homeUrgent => 'Urgent';

  @override
  String get searchUrgency => 'Urgency';

  @override
  String get searchUrgencyAll => 'Urgency: any';

  @override
  String get taskRecurrence => 'Repeat';

  @override
  String get recurNone => 'Does not repeat';

  @override
  String recurEveryDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n days',
      one: 'Daily',
    );
    return '$_temp0';
  }

  @override
  String recurEveryWeeks(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n weeks',
      one: 'Weekly',
    );
    return '$_temp0';
  }

  @override
  String recurEveryMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n months',
      one: 'Monthly',
    );
    return '$_temp0';
  }

  @override
  String recurEveryYears(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n years',
      one: 'Yearly',
    );
    return '$_temp0';
  }

  @override
  String get recurLess => 'More often';

  @override
  String get recurMore => 'Less often';

  @override
  String get recurHint =>
      'When you complete it, the next occurrence is created automatically.';

  @override
  String get navRecentlyDone => 'Recently completed';

  @override
  String get recentlyDoneEmpty => 'Nothing completed yet.';

  @override
  String get authFirstName => 'First name';

  @override
  String get authLastName => 'Last name';

  @override
  String syncWriteFailed(String code) {
    return 'Couldn\'t save to the cloud ($code). This change may only show on this device.';
  }

  @override
  String get timeInvalid => 'Enter a valid time (00:00–23:59).';

  @override
  String get settingsGoals => 'Daily goal';

  @override
  String get goalDailyTitle => 'Tasks per day';

  @override
  String get goalDailyHint =>
      'Completed tasks and subtasks both count. Shown in the top-right corner.';

  @override
  String get searchDue => 'Due';

  @override
  String get searchDueAny => 'Any time';

  @override
  String get searchDueToday => 'Today and overdue';

  @override
  String get searchDueUpcoming => 'Next 7 days';

  @override
  String homeMoreTasks(int count) {
    return 'More tasks ($count)';
  }

  @override
  String get commonExpand => 'Show subtasks';

  @override
  String get commonCollapse => 'Hide subtasks';

  @override
  String get reminderTitle => 'Reminder';

  @override
  String get reminderNone => 'No reminder';

  @override
  String get reminderAtTime => 'At due time';

  @override
  String reminderMinutesBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes before',
      one: '1 minute before',
    );
    return '$_temp0';
  }

  @override
  String reminderHoursBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours before',
      one: '1 hour before',
    );
    return '$_temp0';
  }

  @override
  String reminderDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String get reminderCustom => 'Custom…';

  @override
  String get reminderNeedsDue => 'Set a due date for a reminder';

  @override
  String get reminderUnitMinutes => 'minutes before';

  @override
  String get reminderUnitHours => 'hours before';

  @override
  String get reminderUnitDays => 'days before';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get notificationsEmpty => 'No notifications yet.';

  @override
  String get notificationsTaskMissing => 'This task no longer exists.';

  @override
  String get notificationsMarkAllRead => 'Mark all as read';

  @override
  String get notificationsDisabled =>
      'Notifications are turned off for this device. Allow them in the system settings.';

  @override
  String get notificationsEnable => 'Turn on notifications';

  @override
  String pushSetupFailed(String reason) {
    return 'Push notifications aren\'t set up on this device: $reason';
  }

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonOpen => 'Open';

  @override
  String taskCompletedAt(String when) {
    return 'Completed: $when';
  }

  @override
  String get notificationsMarkUnread => 'Mark as unread';

  @override
  String get notificationsMarkRead => 'Mark as read';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get pushToggleTitle => 'Push notifications on this device';

  @override
  String get pushToggleHint =>
      'When off, this device gets no push messages. Reminders still appear in the Notifications list.';

  @override
  String get homeReminders => 'Reminders';

  @override
  String get commonUndo => 'Undo';

  @override
  String get taskDeletedSnack => 'Task deleted';

  @override
  String get notificationsDelete => 'Delete';

  @override
  String get notificationsDeleteAll => 'Delete all';

  @override
  String get notificationsDeleteAllTitle => 'Delete all notifications?';

  @override
  String get notificationsDeleteAllMessage =>
      'The notification list will be cleared on every device. This can\'t be undone.';

  @override
  String get commonMore => 'More';

  @override
  String get taskArchive => 'Archive';

  @override
  String get taskReopen => 'Reopen';

  @override
  String get notificationsReadShort => 'Read';

  @override
  String get notificationsUnreadShort => 'Unread';

  @override
  String get notifKindScheduled => 'Scheduled reminder';

  @override
  String get notifKindRecurring => 'Recurring reminder';

  @override
  String get notifKindSystem => 'System message';

  @override
  String get notifFilterAll => 'All';

  @override
  String get notifFilterScheduled => 'Scheduled';

  @override
  String get notifFilterRecurring => 'Recurring';

  @override
  String get notifFilterSystem => 'System';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredMessage =>
      'An important update is available. Please update to the latest version to keep using the app.';

  @override
  String get updateRequiredButton => 'Update';

  @override
  String get folderLocked => 'Locked folder';

  @override
  String get folderLockedHint =>
      'Enter the password to see what\'s in this folder.';

  @override
  String get folderPassword => 'Password';

  @override
  String get folderPasswordConfirm => 'Confirm password';

  @override
  String get folderUnlock => 'Unlock';

  @override
  String get folderWrongPassword => 'Wrong password.';

  @override
  String get folderRememberPassword =>
      'Save password to this device\'s keychain';

  @override
  String get folderForgotPassword => 'Forgot password?';

  @override
  String get folderSetPassword => 'Set password';

  @override
  String get folderChangePassword => 'Change password';

  @override
  String get folderRemovePassword => 'Turn off password';

  @override
  String get folderLockNow => 'Lock now';

  @override
  String get folderPasswordMismatch => 'The passwords don\'t match.';

  @override
  String get folderPasswordTooShort => 'Use at least 4 characters.';

  @override
  String get folderResetTitle => 'Reset password';

  @override
  String get folderResetMessage =>
      'We\'ll send a 6-digit code to your account\'s email address. Use it to set a new password for the folder.';

  @override
  String get folderResetSend => 'Send code';

  @override
  String folderResetSent(String email) {
    return 'Code sent to $email';
  }

  @override
  String get folderResetCode => 'Code from the email';

  @override
  String get folderResetNewPassword => 'New password';

  @override
  String get folderResetDone => 'New password set.';

  @override
  String folderResetFailed(String error) {
    return 'Didn\'t work: $error';
  }

  @override
  String get folderLockedCount => 'Locked';

  @override
  String get folderPasswordSaved => 'Password protection on.';

  @override
  String get folderResetWrongCode => 'Wrong code.';

  @override
  String get folderResetExpired => 'The code has expired. Request a new one.';

  @override
  String get folderResetTooMany =>
      'Too many wrong attempts. Request a new code.';

  @override
  String get folderResetNoEmail => 'Your account has no email address.';

  @override
  String get folderResetMailFailed =>
      'Couldn\'t send the email. Try again later.';

  @override
  String get folderUnlockBiometric => 'Unlock with Face ID / Touch ID';

  @override
  String get folderBiometricOption =>
      'Unlock with Face ID / Touch ID on this device';

  @override
  String folderBiometricReason(String name) {
    return 'Unlock the \"$name\" folder';
  }

  @override
  String get folderEscrowFailed =>
      'Password protection is on, but the recovery key couldn\'t be stored on the server, so a forgotten password can\'t be reset right now.';

  @override
  String get folderLockedTaskSnack =>
      'This task is in a locked folder. Unlock the folder first.';

  @override
  String get folderSyncOption => 'Sync with iCloud Keychain';

  @override
  String get folderSyncHint =>
      'Unlock it on your iPhone, iPad and Mac signed in with the same Apple ID.';

  @override
  String get homeNotifications => 'New notifications';

  @override
  String get listArchive => 'Archive';

  @override
  String get listRestore => 'Restore';

  @override
  String get listArchiveTitle => 'Archive folder';

  @override
  String listArchiveMessage(String name) {
    return 'The folder “$name” will be hidden, and its tasks won’t appear on the home page or in search. You can restore it any time.';
  }

  @override
  String listArchiveOpenTasks(int count) {
    return 'Note: this folder still has $count open tasks!';
  }

  @override
  String get listArchivedSnack => 'Folder archived';

  @override
  String get listRestoredSnack => 'Folder restored';

  @override
  String listArchivedFolders(int count) {
    return 'Archived ($count)';
  }

  @override
  String get listArchivedBanner =>
      'This folder is archived. Its tasks are hidden from the home page and search.';

  @override
  String get taskType => 'Type';

  @override
  String get taskTypeTask => 'Task';

  @override
  String get taskTypeBug => 'Bug';

  @override
  String get taskTypeQuestion => 'Question';

  @override
  String get taskState => 'Status';

  @override
  String get stateTodo => 'To do';

  @override
  String get stateDone => 'Done';

  @override
  String get projectStates => 'Statuses';

  @override
  String get projectStatesHint =>
      'The first status is where tasks start, the last one means done. Drag to reorder the ones in between.';

  @override
  String get projectStateAdd => 'Add status';

  @override
  String get projectStateName => 'Status name';

  @override
  String get viewList => 'List';

  @override
  String get viewBoard => 'Board';

  @override
  String get boardEmptyColumn => 'No tasks';

  @override
  String projectsFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders',
      one: '1 folder',
    );
    return '$_temp0';
  }

  @override
  String projectsTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String projectsOpenCount(int count) {
    return '$count open';
  }

  @override
  String projectsUpdated(String date) {
    return 'Updated $date';
  }

  @override
  String get projectsColName => 'Project';

  @override
  String get projectsColFolders => 'Folders';

  @override
  String get projectsColTasks => 'Tasks';

  @override
  String get projectsColUpdated => 'Last updated';

  @override
  String projectsArchivedSection(int count) {
    return 'Archived projects ($count)';
  }

  @override
  String get projectArchiveTitle => 'Archive project';

  @override
  String projectArchiveMessage(String name) {
    return 'The project “$name” moves to the bottom of the list, and its tasks won’t appear on the home page or in search. You can restore it any time.';
  }

  @override
  String projectArchiveOpenTasks(int count) {
    return 'Note: this project still has $count open tasks!';
  }
}
