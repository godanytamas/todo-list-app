/// Újrafelhasználható Firebase réteg.
///
/// A csomag szándékosan nem ismeri az alkalmazás domain modelljeit: csak
/// általános építőköveket ad (inicializálás, hitelesítés, felhasználóhoz
/// kötött típusos Firestore kollekciók). Így bármely más Flutter projektben
/// is használható.
library;

export 'src/firebase_kit_init.dart';
export 'src/auth/auth_failure.dart';
export 'src/auth/auth_service.dart';
export 'src/auth/auth_user.dart';
export 'src/firestore/field_sync.dart';
export 'src/firestore/firestore_converters.dart';
export 'src/firestore/public_doc.dart';
export 'src/firestore/sync_errors.dart';
export 'src/firestore/typed_collection.dart';
export 'src/firestore/user_scoped_store.dart';
