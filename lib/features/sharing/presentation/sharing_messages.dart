import '../../../core/l10n/l10n.dart';
import '../domain/project_invite.dart';

/// A megosztás hibáinak szövege.
String sharingErrorText(SharingException e, AppLocalizations l10n) =>
    switch (e.error) {
      SharingError.alreadyMember => l10n.shareErrorAlreadyMember,
      SharingError.invalidEmail => l10n.valEmailInvalid,
      SharingError.wrongEmail => l10n.shareErrorWrongEmail,
      SharingError.notPending => l10n.inviteNoLongerValid,
      SharingError.notFound => l10n.inviteNotFound,
      SharingError.proRequired => l10n.proGuests,
      SharingError.guestLimit => l10n.shareErrorGuestLimit,
      SharingError.other => l10n.shareErrorGeneric,
    };
