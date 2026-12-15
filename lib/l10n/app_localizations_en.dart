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
  String get projectsEmptyArchived => 'No archived projects';

  @override
  String get projectsEmpty => 'No projects yet';

  @override
  String get projectsEmptyMessage =>
      'Create a project and organize your tasks into lists.';

  @override
  String get projectArchivedLabel => 'Archived';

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
  String get projectArchive => 'Archive project';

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
  String get listAllDone => 'All tasks done!';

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
      'A clean task manager with projects, notes, subtasks and tags, in sync on all your devices.';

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
  String get projectNotes => 'Notes';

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
  String get settingsGoals => 'Application';

  @override
  String get settingsDailyGoalSection => 'Daily goal';

  @override
  String get projectSettingsGeneral => 'Project';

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
  String get noteLocked => 'Locked note';

  @override
  String get noteLockedHint =>
      'Enter the password to see what\'s in this note.';

  @override
  String get notePassword => 'Password';

  @override
  String get notePasswordConfirm => 'Confirm password';

  @override
  String get noteUnlock => 'Unlock';

  @override
  String get noteWrongPassword => 'Wrong password.';

  @override
  String get noteForgotPassword => 'Forgot password?';

  @override
  String get noteSetPassword => 'Set password';

  @override
  String get noteChangePassword => 'Change password';

  @override
  String get noteRemovePassword => 'Turn off password';

  @override
  String get noteLockNow => 'Lock now';

  @override
  String get notePasswordMismatch => 'The passwords don\'t match.';

  @override
  String get notePasswordTooShort => 'Use at least 4 characters.';

  @override
  String get noteResetTitle => 'Reset password';

  @override
  String get noteResetMessage =>
      'We\'ll send a 6-digit code to your account\'s email address. Use it to set a new password for the note.';

  @override
  String get noteResetSend => 'Send code';

  @override
  String noteResetSent(String email) {
    return 'Code sent to $email';
  }

  @override
  String get noteResetCode => 'Code from the email';

  @override
  String get noteResetNewPassword => 'New password';

  @override
  String get noteResetDone => 'New password set.';

  @override
  String noteResetFailed(String error) {
    return 'Didn\'t work: $error';
  }

  @override
  String get notePasswordSaved => 'Password protection on.';

  @override
  String get noteResetWrongCode => 'Wrong code.';

  @override
  String get noteResetExpired => 'The code has expired. Request a new one.';

  @override
  String get noteResetTooMany => 'Too many wrong attempts. Request a new code.';

  @override
  String get noteResetNoEmail => 'Your account has no email address.';

  @override
  String get noteResetMailFailed =>
      'Couldn\'t send the email. Try again later.';

  @override
  String get noteUnlockBiometric => 'Unlock with Face ID / Touch ID';

  @override
  String get noteBiometricOption =>
      'Unlock with Face ID / Touch ID on this device';

  @override
  String noteBiometricReason(String name) {
    return 'Unlock the \"$name\" note';
  }

  @override
  String get noteEscrowFailed =>
      'Password protection is on, but the recovery key couldn\'t be stored on the server, so a forgotten password can\'t be reset right now.';

  @override
  String get noteSyncOption => 'Sync with iCloud Keychain';

  @override
  String get noteSyncHint =>
      'Unlock it on your iPhone, iPad and Mac signed in with the same Apple ID.';

  @override
  String get homeNotifications => 'New notifications';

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
  String get stateTodo => 'Backlog';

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
  String projectsNoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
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
  String get projectsColNotes => 'Notes';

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

  @override
  String projectArchiveTypeName(String name) {
    return 'Type the project name to confirm: $name';
  }

  @override
  String get projectDangerZone => 'Danger zone';

  @override
  String get noteNew => 'New note';

  @override
  String get noteTitleHint => 'Note title';

  @override
  String get noteRenameTitle => 'Rename note';

  @override
  String get noteDeleteTitle => 'Delete note';

  @override
  String noteDeleteMessage(String name) {
    return 'The note “$name” will be deleted. This can’t be undone.';
  }

  @override
  String get noteUntitled => 'Untitled note';

  @override
  String noteLiveEditing(String names) {
    return 'Also editing: $names';
  }

  @override
  String noteEditLockedBy(String name) {
    return '$name is editing this note. It is read-only until they finish; their saved changes appear here too.';
  }

  @override
  String get noteLiveOffline =>
      'No live connection, so co-editing is off right now. Your changes are saved as usual.';

  @override
  String get noteContentHint => 'Start writing…';

  @override
  String get noteSaving => 'Saving…';

  @override
  String get noteSaved => 'Saved';

  @override
  String get taskAttachments => 'Attachments';

  @override
  String get taskAttach => 'Browse';

  @override
  String taskAttachHint(int mb) {
    return 'Up to $mb MB per file, 10 files per task.';
  }

  @override
  String get taskAttachUploading => 'Uploading…';

  @override
  String taskAttachTooLarge(String name, int mb) {
    return '“$name” is too large ($mb MB max).';
  }

  @override
  String get taskAttachLimit => 'You can attach up to 10 files.';

  @override
  String taskAttachFailed(String name) {
    return 'Couldn’t upload: $name';
  }

  @override
  String get taskAttachWait => 'Wait for the upload to finish.';

  @override
  String get taskAttachOpenFailed => 'Couldn’t open the file.';

  @override
  String get taskAttachDrop => 'Drop files here';

  @override
  String get taskAttachDropOr => 'or';

  @override
  String taskAttachPickFailed(String error) {
    return 'Couldn’t open the file picker: $error';
  }

  @override
  String get notifKindInvite => 'Project invitation';

  @override
  String get notifFilterInvite => 'Invitations';

  @override
  String get projectSettings => 'Settings';

  @override
  String get projectSettingsTooltip => 'Project settings';

  @override
  String get shareCollaborators => 'Collaborators';

  @override
  String get shareOwnerHint =>
      'Invite people by email. They can edit the project\'s tasks and notes once they accept.';

  @override
  String get shareMemberHint =>
      'This project was shared with you. Only the owner can invite or remove collaborators.';

  @override
  String get shareInviteHint => 'Email address';

  @override
  String get shareInvite => 'Invite';

  @override
  String shareInviteSent(String email) {
    return 'Invitation sent to $email.';
  }

  @override
  String shareInviteSentNoMail(String email) {
    return 'Invitation created for $email, but the email couldn\'t be sent. Try resending it later.';
  }

  @override
  String get shareInvitePending => 'Invitation pending';

  @override
  String get shareInviteResend => 'Resend invitation';

  @override
  String get shareInviteRevoke => 'Revoke invitation';

  @override
  String shareInviteRevoked(String email) {
    return 'Invitation to $email revoked.';
  }

  @override
  String get shareOwner => 'Owner';

  @override
  String get shareYou => 'you';

  @override
  String get shareUnknownMember => 'Collaborator';

  @override
  String get shareRemove => 'Remove';

  @override
  String get shareRemoveTitle => 'Remove collaborator';

  @override
  String shareRemoveMessage(String name, String project) {
    return '$name will no longer see the \"$project\" project.';
  }

  @override
  String get shareLeave => 'Leave project';

  @override
  String get shareLeaveTitle => 'Leave project';

  @override
  String shareLeaveMessage(String project) {
    return 'You will no longer see the \"$project\" project. The owner can invite you again.';
  }

  @override
  String shareLeft(String project) {
    return 'You left \"$project\".';
  }

  @override
  String get shareSharedWithMe => 'Shared with me';

  @override
  String get shareMyProjects => 'My projects';

  @override
  String get shareInvitesSection => 'Invitations';

  @override
  String get shareSharedProject => 'Shared project';

  @override
  String shareInvitedBy(String name) {
    return 'Invited by $name';
  }

  @override
  String get shareErrorAlreadyMember => 'They are already a collaborator.';

  @override
  String get shareErrorWrongEmail =>
      'This invitation was sent to a different email address.';

  @override
  String get shareErrorGeneric => 'Something went wrong. Please try again.';

  @override
  String get inviteTitle => 'Project invitation';

  @override
  String get inviteSomeone => 'Someone';

  @override
  String inviteMessage(String name, String project) {
    return '$name invited you to collaborate on the \"$project\" project.';
  }

  @override
  String inviteRecipient(String email) {
    return 'Sent to $email';
  }

  @override
  String get inviteSignInHint =>
      'Sign in with this email address to accept the invitation.';

  @override
  String get inviteRegisterHint =>
      'To accept the invitation, create an account with this email address.';

  @override
  String get inviteAccept => 'Accept';

  @override
  String get inviteDecline => 'Decline';

  @override
  String get inviteBackToApp => 'Back to the app';

  @override
  String get inviteNotFound =>
      'This invitation doesn\'t exist or has been deleted.';

  @override
  String get inviteNoLongerValid => 'This invitation is no longer valid.';

  @override
  String get inviteAlreadyAccepted =>
      'This invitation has already been accepted.';

  @override
  String get inviteOpenProject => 'Open project';

  @override
  String inviteWrongAccount(String email, String current) {
    return 'This invitation was sent to $email, but you\'re signed in as $current. Sign in with the invited address to accept it.';
  }

  @override
  String get inviteSwitchAccount => 'Sign in with another account';

  @override
  String shareLeaving(String project) {
    return 'Leaving \"$project\"…';
  }

  @override
  String get commonYou => 'You';

  @override
  String get notifKindMention => 'Mention';

  @override
  String get notifKindAssigned => 'Assigned to you';

  @override
  String get notifFilterMention => 'Mentions';

  @override
  String get notifFilterAssigned => 'Assigned';

  @override
  String get taskAssignee => 'Assignee';

  @override
  String get taskAssigneeNone => 'Nobody';

  @override
  String get taskAssignedToMe => 'Assigned to me';

  @override
  String get taskComments => 'Comments';

  @override
  String get commentsEmpty => 'No comments yet.';

  @override
  String get commentsHint => 'Write a comment…';

  @override
  String get commentsHintMention => 'Write a comment… (@ to mention someone)';

  @override
  String get commentsSend => 'Send';

  @override
  String get activityTitle => 'Activity';

  @override
  String get activityShow => 'Show activity';

  @override
  String get activityHide => 'Hide activity';

  @override
  String get activityEmpty => 'No activity yet.';

  @override
  String activityMore(int count) {
    return 'Show $count more';
  }

  @override
  String activityTaskCreated(String actor, String title) {
    return '$actor created the task \"$title\"';
  }

  @override
  String activityTaskUpdated(String actor, String title) {
    return '$actor edited \"$title\"';
  }

  @override
  String activityTaskRenamed(String actor, String old, String title) {
    return '$actor renamed \"$old\" to \"$title\"';
  }

  @override
  String activityTaskClosed(String actor, String title) {
    return '$actor closed \"$title\" as not relevant';
  }

  @override
  String get taskClose => 'Close';

  @override
  String get taskCloseHint => 'Close without completing (no longer relevant)';

  @override
  String get taskClosed => 'Closed';

  @override
  String get taskAssignToMe => 'Assign to me';

  @override
  String get taskSaved => 'Saved';

  @override
  String get taskUnsavedTitle => 'Unsaved changes';

  @override
  String get taskUnsavedMessage => 'You have unsaved changes. Discard them?';

  @override
  String get taskDiscard => 'Discard';

  @override
  String get commentPin => 'Pin';

  @override
  String get commentUnpin => 'Unpin';

  @override
  String get commentPinned => 'Pinned';

  @override
  String get activityDoCreated => 'created this task';

  @override
  String get activityDoUpdated => 'updated the task';

  @override
  String activityDoRenamed(String old, String title) {
    return 'renamed it from \"$old\" to \"$title\"';
  }

  @override
  String get activityDoCompleted => 'completed it';

  @override
  String get activityDoClosed => 'closed it as not relevant';

  @override
  String get activityDoReopened => 'reopened it';

  @override
  String get activityDoDeleted => 'deleted it';

  @override
  String get activityDoAssigned => 'assigned it to';

  @override
  String get activityDoUnassigned => 'removed the assignee';

  @override
  String activityDoStateChanged(String state) {
    return 'moved it to $state';
  }

  @override
  String get activityDoCommented => 'added a comment';

  @override
  String activityTaskCompleted(String actor, String title) {
    return '$actor completed \"$title\"';
  }

  @override
  String activityTaskReopened(String actor, String title) {
    return '$actor reopened \"$title\"';
  }

  @override
  String activityTaskDeleted(String actor, String title) {
    return '$actor deleted the task \"$title\"';
  }

  @override
  String activityTaskAssigned(String actor, String title, String assignee) {
    return '$actor assigned \"$title\" to $assignee';
  }

  @override
  String activityTaskUnassigned(String actor, String title) {
    return '$actor removed the assignee of \"$title\"';
  }

  @override
  String activityTaskStateChanged(String actor, String title, String state) {
    return '$actor moved \"$title\" to $state';
  }

  @override
  String activityTaskCommented(String actor, String title) {
    return '$actor commented on \"$title\"';
  }

  @override
  String activityNoteCreated(String actor, String title) {
    return '$actor created the note \"$title\"';
  }

  @override
  String activityNoteRenamed(String actor, String old, String title) {
    return '$actor renamed the note \"$old\" to \"$title\"';
  }

  @override
  String activityNoteDeleted(String actor, String title) {
    return '$actor deleted the note \"$title\"';
  }

  @override
  String get noteArchive => 'Archive';

  @override
  String get noteArchivedSnack => 'Note archived';

  @override
  String get noteRestore => 'Restore';

  @override
  String get noteRestoredSnack => 'Note restored';

  @override
  String get noteDeleteForever => 'Delete permanently';

  @override
  String notesArchivedLink(int count) {
    return 'Archived notes ($count)';
  }

  @override
  String get notesArchivedTitle => 'Archived notes';

  @override
  String get notesArchivedEmpty => 'No archived notes in this project';

  @override
  String get noteArchivedBanner => 'This note is archived.';

  @override
  String activityNoteArchived(String actor, String title) {
    return '$actor archived the note \"$title\"';
  }

  @override
  String activityNoteRestored(String actor, String title) {
    return '$actor restored the note \"$title\"';
  }

  @override
  String get commentReply => 'Reply';

  @override
  String get commentReplyHint => 'Write a reply…';

  @override
  String get notesColArchived => 'Archived';

  @override
  String get noteColName => 'Note';

  @override
  String get navTimeReport => 'Time report';

  @override
  String get timeSpent => 'Time spent';

  @override
  String timeSpentTotal(String total) {
    return 'Time spent · $total';
  }

  @override
  String get timeLog => 'Log time';

  @override
  String get timeLogTitle => 'Log time spent';

  @override
  String get timeDuration => 'Duration';

  @override
  String get timeDurationHint => 'e.g. 1:30, 45m, 2h';

  @override
  String get timeDurationInvalid =>
      'Enter a duration between 1 minute and 24 hours';

  @override
  String get timeDay => 'Day';

  @override
  String get timeNote => 'Note (optional)';

  @override
  String get timeNone => 'No time logged yet.';

  @override
  String get timeDeleteEntry => 'Delete entry';

  @override
  String get timeMine => 'Mine';

  @override
  String get timeEveryone => 'Everyone';

  @override
  String get timeReportEmpty => 'No time logged in this month.';

  @override
  String get timeReportTotal => 'Total';

  @override
  String timeReportActiveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count working days',
      one: '1 working day',
    );
    return '$_temp0';
  }

  @override
  String get timeReportByProject => 'By project';

  @override
  String get timeReportByTask => 'By task';

  @override
  String get timeReportByPerson => 'By person';

  @override
  String get timeReportByDay => 'By day';

  @override
  String get timeReportEntries => 'Entries';

  @override
  String get timeReportPrevMonth => 'Previous month';

  @override
  String get timeReportNextMonth => 'Next month';

  @override
  String get timeReportCopy => 'Copy as table';

  @override
  String get timeReportCopied =>
      'Report copied to the clipboard (paste it into a spreadsheet).';

  @override
  String get timeReportDeletedTask => 'Deleted task';

  @override
  String durationHm(int h, int m) {
    return '${h}h ${m}m';
  }

  @override
  String durationH(int h) {
    return '${h}h';
  }

  @override
  String get timeColProject => 'Project';

  @override
  String get timeColTask => 'Task';

  @override
  String get timeColPerson => 'Person';

  @override
  String get timeColHours => 'Hours';

  @override
  String get timeColNote => 'Note';

  @override
  String durationM(int m) {
    return '${m}m';
  }

  @override
  String get syncOffline =>
      'Offline – your changes are kept on this device and will sync when you are back online';

  @override
  String syncOfflinePending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting',
      one: '1 change waiting',
    );
    return '$_temp0';
  }

  @override
  String syncSyncing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Syncing $count changes…',
      one: 'Syncing 1 change…',
    );
    return '$_temp0';
  }

  @override
  String get syncDone => 'Back online – all changes synced';

  @override
  String syncConflictBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conflicting changes in shared items',
      one: '1 conflicting change in shared items',
    );
    return '$_temp0';
  }

  @override
  String get syncConflictReview => 'Review';

  @override
  String get syncConflictsTitle => 'Conflicting changes';

  @override
  String get syncConflictsIntro =>
      'Someone else changed these at the same time as you (for example while you were offline), so your change was overwritten. Choose which version to keep.';

  @override
  String syncConflictBy(String name) {
    return 'Changed by $name';
  }

  @override
  String get syncConflictMine => 'Your version';

  @override
  String get syncConflictTheirs => 'Current version';

  @override
  String get syncConflictKeepMine => 'Restore mine';

  @override
  String get syncConflictKeepTheirs => 'Keep current';

  @override
  String get syncConflictNone => 'No conflicts left.';

  @override
  String get syncSaveConflictTitle => 'Changed in the meantime';

  @override
  String syncSaveConflictMessage(String name) {
    return 'Since you opened this task, $name changed the same parts. Which version should be kept?';
  }

  @override
  String get syncSaveKeepMine => 'Save mine';

  @override
  String get syncSaveKeepTheirs => 'Keep theirs';

  @override
  String get syncGroupTitle => 'Title';

  @override
  String get syncGroupNotes => 'Description';

  @override
  String get syncGroupStatus => 'Status';

  @override
  String get syncGroupUrgent => 'Urgent';

  @override
  String get syncGroupType => 'Type';

  @override
  String get syncGroupAssignee => 'Assignee';

  @override
  String get syncGroupSchedule => 'Due date and repeat';

  @override
  String get syncGroupTags => 'Tags';

  @override
  String get syncGroupSubtasks => 'Subtasks';

  @override
  String get syncGroupAttachments => 'Attachments';

  @override
  String get syncGroupNoteContent => 'Note content';

  @override
  String get syncValueEmpty => '(empty)';

  @override
  String get syncValueDone => 'Done';

  @override
  String get syncValueOpen => 'Open';

  @override
  String get syncValueClosed => 'Closed';

  @override
  String get syncValueYes => 'Yes';

  @override
  String get syncValueNo => 'No';

  @override
  String get syncValueNone => 'None';

  @override
  String get syncValueRepeats => 'repeats';

  @override
  String syncValueSubtasks(int done, int total) {
    return '$done/$total done';
  }

  @override
  String syncValueAttachments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attachments',
      one: '1 attachment',
    );
    return '$_temp0';
  }

  @override
  String get syncStateSynced => 'Synced';

  @override
  String get syncStateOffline => 'Not synced – no internet connection';

  @override
  String get syncStateSyncing => 'Syncing…';

  @override
  String get syncStateFailed => 'Not synced – saving failed';

  @override
  String get timeColLink => 'Link';

  @override
  String get settingsSubscription => 'Subscription';

  @override
  String get proFeatureTitle => 'Pro feature';

  @override
  String get subscribeButton => 'Subscribe';

  @override
  String get subscriptionTrialStarted => 'Your 14-day Pro trial has started.';

  @override
  String get subscriptionTrialUsed =>
      'You have already used your free Pro trial.';

  @override
  String get subscriptionFreeForever => 'Free plan, no expiry';

  @override
  String get subscriptionNoExpiry => 'No expiry';

  @override
  String subscriptionTrialUntil(String date) {
    return 'Trial ends on $date';
  }

  @override
  String subscriptionValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get subscriptionTrial => 'trial';

  @override
  String get subscriptionCurrent => 'Current plan';

  @override
  String get subscriptionProjects => 'Own projects';

  @override
  String get subscriptionStorage => 'File storage';

  @override
  String get subscriptionNoUploads => 'No file uploads';

  @override
  String subscriptionReadOnlyProjects(int max) {
    return 'On the Free plan only $max of your projects are editable; the rest are read-only (nothing is deleted).';
  }

  @override
  String get subscriptionStartTrial => 'Start 14-day Pro trial';

  @override
  String get subscriptionManage => 'Manage subscription';

  @override
  String get subscriptionProIncludes => 'Pro includes';

  @override
  String get subscriptionFreeIncludes =>
      'Free includes tasks, notes, offline mode, reminders, time tracking, and joining projects shared with you.';

  @override
  String get proFeatureProjects => 'Unlimited projects';

  @override
  String get proFeatureUploads =>
      'File attachments: 5 GB storage, up to 25 MB per file';

  @override
  String get proFeatureGuests => 'Share projects with up to 3 guests';

  @override
  String get proFeatureLive => 'Real-time co-editing of notes';

  @override
  String get proFeatureExport => 'Time report export (CSV, PDF)';

  @override
  String get proFeatureKeySync => 'Locked notes on all your devices';

  @override
  String get tierFree => 'Free';

  @override
  String get tierPro => 'Pro';

  @override
  String get tierTeam => 'Team';

  @override
  String proProjectLimit(int max) {
    return 'The Free plan includes up to $max projects of your own. More projects are a Pro feature.';
  }

  @override
  String get projectReadOnlyOwner =>
      'This project is read-only: the Free plan allows only 3 editable projects. Nothing has been deleted.';

  @override
  String get projectReadOnlyMember =>
      'This project is read-only because of its owner\'s plan.';

  @override
  String get proLearnMore => 'Details';

  @override
  String get proUploads =>
      'Attaching files is a Pro feature. Pro includes 5 GB of storage and files up to 25 MB.';

  @override
  String get proUploadsShort => 'Attaching files is a Pro feature.';

  @override
  String get taskAttachQuotaFull => 'Your storage is full.';

  @override
  String get taskAttachNotAllowed =>
      'Upload not allowed: the project owner\'s storage is full or their Pro plan has expired.';

  @override
  String get proGuests =>
      'Inviting guests to your projects is a Pro feature (up to 3 guests).';

  @override
  String get shareErrorGuestLimit =>
      'You\'ve reached the guest limit (3 guests across all your projects).';

  @override
  String get proExport =>
      'Exporting the time report (table, CSV, PDF) is a Pro feature. Time tracking itself stays free.';

  @override
  String get timeReportExport => 'Export';

  @override
  String get timeReportCsv => 'Save as CSV';

  @override
  String get timeReportPdf => 'Save as PDF';

  @override
  String get timeReportSaved => 'Report saved.';

  @override
  String get timeReportExportFailed => 'Couldn\'t save the report.';

  @override
  String get subscriptionBuyYearly => 'Pro – yearly';

  @override
  String get subscriptionBuyMonthly => 'Pro – monthly';

  @override
  String get subscriptionInvoices => 'Invoices and payment details';

  @override
  String get subscriptionAlreadyActive =>
      'You already have an active subscription. You can manage it under Manage subscription.';

  @override
  String get subscriptionPaymentFailed =>
      'Couldn\'t open the payment page. Please try again.';

  @override
  String subscriptionRenews(String date) {
    return 'Renews on $date';
  }

  @override
  String subscriptionCancelledUntil(String date) {
    return 'Cancelled, valid until $date';
  }

  @override
  String get settingsTeam => 'Team';

  @override
  String get teamIntro =>
      'Work together in a team: shared team projects, one invoice, a common storage quota (20 GB per seat). Your personal projects stay hidden from the team, even from admins.';

  @override
  String get teamCreate => 'Create team';

  @override
  String get teamName => 'Team name';

  @override
  String get teamRename => 'Rename team';

  @override
  String get teamInvitesForMe => 'Team invitations';

  @override
  String teamInviteFrom(String name, String team) {
    return '$name invited you to the \"$team\" team.';
  }

  @override
  String get teamAccept => 'Join';

  @override
  String get teamDecline => 'Decline';

  @override
  String get teamJoined => 'You joined the team.';

  @override
  String get teamMembers => 'Members';

  @override
  String get teamInvite => 'Invite member';

  @override
  String get teamInviteEmailHint => 'Email address';

  @override
  String get teamInviteSent => 'Invitation sent.';

  @override
  String get teamInviteSaved =>
      'Invitation created. The email could not be sent, they will see it in the app under Settings → Team.';

  @override
  String get teamPendingInvites => 'Pending invitations';

  @override
  String get teamRevoke => 'Revoke';

  @override
  String get teamRoleOwner => 'Owner';

  @override
  String get teamRoleAdmin => 'Admin';

  @override
  String get teamRoleMember => 'Member';

  @override
  String get teamMakeAdmin => 'Make admin';

  @override
  String get teamMakeMember => 'Make member';

  @override
  String get teamRemove => 'Remove from team';

  @override
  String teamRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get teamRemoveMessage =>
      'They lose access to the team projects. Team projects they own are taken over by:';

  @override
  String get teamRemoved => 'Member removed.';

  @override
  String get teamLeave => 'Leave team';

  @override
  String get teamLeaveMessage =>
      'Your team projects are taken over by the team owner, your personal projects stay with you.';

  @override
  String get teamDelete => 'Delete team';

  @override
  String get teamDeleteMessage =>
      'Team projects stay with their owners but are no longer shared with the whole team.';

  @override
  String teamSeats(int members, int seats) {
    return '$members members · $seats paid seats';
  }

  @override
  String get teamSeatsHint =>
      'Each paid seat holds one member or pending invite (at least 2). Only the owner can change the number of seats; Paddle bills the change proportionally.';

  @override
  String get teamNotActive => 'The team has no active Team subscription.';

  @override
  String get teamOwnerPays => 'The team owner manages the subscription.';

  @override
  String get teamBuyYearly => 'Team yearly – €49.99 / user';

  @override
  String get teamBuyMonthly => 'Team monthly – €4.99 / user';

  @override
  String get teamPrivacyNote =>
      'Personal projects are never visible to the team, not even to admins. Only projects created as team projects are shared.';

  @override
  String get teamErrorAlreadyInTeam =>
      'You are already in a team. Leave it first.';

  @override
  String get teamErrorAlreadyMember => 'They are already a member.';

  @override
  String get teamErrorActiveSubscription =>
      'Cancel the team subscription first.';

  @override
  String get teamErrorPermission => 'You don\'t have permission for this.';

  @override
  String get teamProject => 'Team project';

  @override
  String teamProjectHint(String team) {
    return 'Every member of \"$team\" gets access.';
  }

  @override
  String subscriptionViaTeam(String team) {
    return 'Through the \"$team\" team';
  }

  @override
  String get subscriptionViaTeamShort => 'Through your team';

  @override
  String get notePrivate => 'Private';

  @override
  String get noteMakePrivate => 'Make private';

  @override
  String get noteMakeShared => 'Share with project';

  @override
  String get notePrivateHint => 'Only you can see this note.';

  @override
  String get notePrivateTeamOnly =>
      'Private notes in shared projects are part of the Team plan.';

  @override
  String get proFeatureTeam =>
      'Team: shared projects, roles, private notes, 1-year activity log';

  @override
  String get navScope => 'View';

  @override
  String get navScopePersonal => 'My projects';

  @override
  String get projectReadOnlyTeam =>
      'The team\'s subscription has expired, so team projects are read-only until the owner renews it.';

  @override
  String get projectReadOnlyGuest =>
      'The owner\'s plan allows fewer guests, so this project is read-only for you.';

  @override
  String get teamProjectsInactive =>
      'The team has no active subscription, so new team projects can\'t be created. Switch to your own projects in the sidebar, or ask the owner to renew.';

  @override
  String get teamSeatsFullTitle => 'No free seats';

  @override
  String get teamSeatsFullAskOwner =>
      'All paid seats are taken (members and pending invites). Ask the team owner to add more seats.';

  @override
  String get teamSeatsFullMessage =>
      'All paid seats are taken (members and pending invites). Increase the number of seats to invite more people.';

  @override
  String get teamSeatsChange => 'Change seats';

  @override
  String teamSeatsSaved(int seats) {
    return 'Seats: $seats';
  }

  @override
  String teamSeatsUsed(int used, int seats) {
    return '$used of $seats paid seats taken';
  }

  @override
  String get teamSeatsInUse =>
      'There are more members and pending invites than that. Remove someone or revoke an invite first.';

  @override
  String get teamSeatsProrated =>
      'Paddle bills the change proportionally right away.';

  @override
  String teamSeatsMinHint(int min) {
    return 'At least $min (members and pending invites).';
  }

  @override
  String get teamTransferOwner => 'Make owner';

  @override
  String teamTransferMessage(String name) {
    return '$name becomes the owner of the team and will manage billing. You stay in the team as an admin.';
  }

  @override
  String get teamTransferConfirm => 'Transfer';

  @override
  String teamTransferred(String name) {
    return '$name is now the owner';
  }

  @override
  String get teamOwnerMustTransfer =>
      'As the owner you can\'t leave the team. Make another member the owner first, or delete the team.';

  @override
  String get teamDoublePayTitle => 'You already have Pro';

  @override
  String get teamDoublePayMessage =>
      'Your own Pro subscription stays active next to the team subscription, so you would pay for both. You can cancel Pro separately under Subscription.';

  @override
  String get teamDoublePayContinue => 'Continue';

  @override
  String get subscriptionChangePlan => 'Change plan';

  @override
  String get subscriptionChangePlanHint =>
      'The unused part of the current period is credited.';

  @override
  String get teamToProMonthly => 'Switch to my own Pro, monthly';

  @override
  String get teamToProYearly => 'Switch to my own Pro, yearly';

  @override
  String get teamToProTitle => 'Switch team to Pro?';

  @override
  String get teamToProMessage =>
      'The team subscription becomes your own Pro subscription. The team loses its paid plan: after the grace period team projects become read-only.';

  @override
  String get subscriptionPlanChanged => 'Plan changed';

  @override
  String get subscriptionSamePlan => 'This is already your plan';

  @override
  String get subscriptionAlreadyPro =>
      'You already have your own Pro subscription';

  @override
  String get subscriptionNoActive =>
      'There is no active subscription to change';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeleteButton => 'Delete permanently';

  @override
  String get accountDeleteConfirm =>
      'Your account, your own projects with their tasks and notes, and your uploaded files are deleted permanently. You leave shared projects. Team projects stay with the team. This can\'t be undone.';

  @override
  String get accountDeleteCancelFirst =>
      'You have an active subscription. Cancel it first under Settings → Subscription → Manage subscription, then delete your account.';

  @override
  String get accountDeleteCancelTeamFirst =>
      'You own a team with an active subscription. Cancel the team subscription first (Settings → Team), then delete your account.';

  @override
  String get teamPick => 'Team';

  @override
  String get subscriptionMyTeams => 'My teams';

  @override
  String get subscriptionTeamsSeparate =>
      'Team projects use the team\'s plan. Your own plan applies to your personal projects, and the two are billed and cancelled separately.';

  @override
  String get navScopeTeams => 'Teams';

  @override
  String get tierBadgeFree => 'Free';

  @override
  String get tierBadgePro => 'Pro';

  @override
  String teamErrorPaddle(String code) {
    return 'The payment provider (Paddle) rejected the change. Error code: $code';
  }

  @override
  String teamSeatsIncreaseWarning(int added, int total) {
    return 'This changes your subscription automatically: Paddle charges the prorated price of the +$added seats to your saved payment method right away, and bills $total seats from the next renewal.';
  }

  @override
  String get teamSeatsContinue => 'Continue';

  @override
  String get teamSeatsConfirmTitle => 'Change your subscription?';

  @override
  String teamSeatsConfirmMessage(int from, int to) {
    return 'Paid seats go from $from to $to. Your subscription changes right away and Paddle charges the difference now. Do you want to continue?';
  }

  @override
  String get teamSeatsConfirmAction => 'Yes, change and pay';

  @override
  String get shareInviteTitle => 'Invite user';

  @override
  String get viewReleases => 'Releases';

  @override
  String get viewRoadmap => 'Roadmap';

  @override
  String get navRoadmap => 'Roadmap';

  @override
  String get proReleases =>
      'Releases and the roadmap are a Pro feature. With Pro you can group tasks into releases, track their progress and plan them on a timeline.';

  @override
  String get syncGroupRelease => 'Release';

  @override
  String get taskRelease => 'Release';

  @override
  String get releaseUnknown => 'Unknown release';

  @override
  String get releaseBacklog => 'Backlog';

  @override
  String get releaseBacklogEmpty => 'No open tasks outside releases.';

  @override
  String get releaseStatus => 'Status';

  @override
  String get releaseStatusPlanned => 'Planned';

  @override
  String get releaseStatusInProgress => 'In progress';

  @override
  String get releaseStatusReleased => 'Released';

  @override
  String get releaseNoDate => 'No target date';

  @override
  String releaseOverdue(String date) {
    return 'Overdue · $date';
  }

  @override
  String get releaseNew => 'New release';

  @override
  String get releaseNameHint => 'Release name, e.g. v1.2';

  @override
  String get releaseNameRequired => 'Give the release a name.';

  @override
  String get releaseTargetDate => 'Target date';

  @override
  String get releaseStartDate => 'Start';

  @override
  String get releaseDates => 'Dates';

  @override
  String get releaseDatesHint =>
      'With a start date the release shows as a bar on the roadmap, otherwise as a milestone.';

  @override
  String get releaseColor => 'Color';

  @override
  String get releaseColorProject => 'Project color';

  @override
  String releaseHideReleased(int count) {
    return 'Hide released ($count)';
  }

  @override
  String get releaseEmpty =>
      'No releases yet. Create one, then drag tasks into it.';

  @override
  String get releaseExpand => 'Show tasks';

  @override
  String get releaseCollapse => 'Hide tasks';

  @override
  String releaseProgress(int done, int total, int percent) {
    return '$done/$total done ($percent%)';
  }

  @override
  String get releaseDropHere => 'No tasks assigned yet.';

  @override
  String get releaseNotFound =>
      'This release doesn\'t exist or you no longer have access to it.';

  @override
  String get releaseSaved => 'Release saved';

  @override
  String get releaseDeleteTitle => 'Delete release';

  @override
  String get releaseDeleteMessage =>
      'The release and its documents will be deleted. Its tasks stay and move back to the Backlog.';

  @override
  String get releaseAddTask => 'Add task';

  @override
  String get releaseRemoveTask => 'Remove';

  @override
  String get releaseNotesHint => 'Description, release notes…';

  @override
  String get releaseDocuments => 'Documents';

  @override
  String get releaseTasks => 'Tasks';

  @override
  String get releaseNoTasks => 'No tasks in this release yet.';

  @override
  String get roadmapMonths => 'Months';

  @override
  String get roadmapQuarters => 'Quarters';

  @override
  String roadmapQuarter(int quarter, String year) {
    return 'Q$quarter $year';
  }

  @override
  String get roadmapEmpty =>
      'No releases yet. Create releases in a project\'s Releases view.';

  @override
  String get roadmapUndated => 'No target date';

  @override
  String get roadmapProTitle => 'Roadmap';

  @override
  String get projectSummary => 'Summary';

  @override
  String get navBackToProjects => 'Back to projects';

  @override
  String get tasksTabOpen => 'Open';

  @override
  String get tasksTabRecentlyDone => 'Recently completed';

  @override
  String get projectRecentlyDoneEmpty =>
      'No completed tasks in this project yet.';

  @override
  String get summaryOpenTasks => 'Open tasks';

  @override
  String get summaryDoneTasks => 'Completed';

  @override
  String get summaryNotes => 'Notes';

  @override
  String get summaryActiveRelease => 'Current release';

  @override
  String get summaryUpNext => 'Up next';

  @override
  String get summaryRecentNotes => 'Recent notes';

  @override
  String get summaryShowAll => 'Show all';

  @override
  String get summaryNoOpenTasks => 'No open tasks.';

  @override
  String get notesEmpty => 'No notes yet.';

  @override
  String get releaseRemoveTaskTitle => 'Remove task';

  @override
  String releaseRemoveTaskMessage(String name) {
    return '“$name” will be removed from this release. The task itself is not deleted.';
  }

  @override
  String get releaseAddTaskSearchHint => 'Search tasks…';

  @override
  String noteLastUpdated(String date) {
    return 'Last updated: $date';
  }

  @override
  String get projectColorCustom => 'Custom color';

  @override
  String get projectIconUpload => 'Upload icon (PNG or SVG)';

  @override
  String projectIconUploadHint(int kb) {
    return 'You can also upload your own icon: PNG or SVG, up to $kb KB.';
  }

  @override
  String projectIconTooLarge(int kb) {
    return 'The icon is too large (max $kb KB).';
  }

  @override
  String get projectIconWrongType => 'Only PNG or SVG files can be uploaded.';

  @override
  String get noteArchivedBadge => 'Archived';

  @override
  String get searchSectionTasks => 'Tasks';

  @override
  String get searchSectionNotes => 'Notes';

  @override
  String get searchMoreResults => 'More results';

  @override
  String get searchBackToAll => 'Back to all results';

  @override
  String get releaseStatusReadyToRelease => 'Ready to release';
}
