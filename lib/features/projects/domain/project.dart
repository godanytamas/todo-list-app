import '../../subscription/domain/tier.dart';
import 'project_state.dart';

/// Egy projekt tagjának megjelenítendő adatai (a szerver tartja karban).
class ProjectMember {
  const ProjectMember({required this.uid, this.name = '', this.email = ''});

  final String uid;
  final String name;
  final String email;

  /// Név, ha nincs, az e-mail cím.
  String get label => name.isNotEmpty ? name : email;
}

/// Projekt: feladatlisták csoportja saját színnel és ikonnal.
class Project {
  const Project({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconKey,
    this.archived = false,
    this.createdAt,
    this.updatedAt,
    this.states = ProjectStates.defaults,
    this.ownerId = '',
    this.members = const [],
    this.memberInfo = const {},
    this.ownerTier = Tier.free,
    this.ownerTierUntil,
    this.readOnly = false,
    this.guestReadOnly = false,
    this.teamId,
  });

  /// Csapatprojekt: a csapat minden tagja tagja (a szerver tartja
  /// karban). Személyes projektnél null, ezt a csapat nem látja.
  final String? teamId;

  bool get isTeamProject => teamId != null && teamId!.isNotEmpty;

  /// A tulajdonos csomagja (a szerver tükrözi a projektre), lejáratig.
  final Tier ownerTier;
  final DateTime? ownerTierUntil;

  /// A tulajdonos most érvényes csomagja.
  Tier get ownerTierNow => effectiveTier(ownerTier, ownerTierUntil);

  /// Free csomagban a 3 saját projekt fölötti: csak olvasható (a szerver
  /// jelöli, nem törlődik).
  final bool readOnly;

  /// A tulajdonos vendégkorlátja fölötti vendég vagyok: nekem csak
  /// olvasható (a szerver jelöli: `readOnlyMembers`).
  final bool guestReadOnly;

  /// Nekem csak olvasható (a projekt egésze, vagy vendégként én).
  bool get readOnlyForMe => readOnly || guestReadOnly;

  /// Nem lehet benne új feladatot, jegyzetet létrehozni (archivált vagy
  /// csak olvasható).
  bool get locked => archived || readOnlyForMe;

  /// A tulajdonos (ő hívhat meg és távolíthat el tagot, ő archiválhatja).
  final String ownerId;

  /// A tagok azonosítói (a tulajdonossal együtt). A feladatok és jegyzetek
  /// `access` mezője ennek a másolata.
  final List<String> members;

  /// A tagok neve és e-mail címe azonosító szerint.
  final Map<String, ProjectMember> memberInfo;

  /// Többen is tagjai.
  bool get isShared => members.length > 1;

  bool isOwner(String? uid) =>
      uid != null && (ownerId.isEmpty || ownerId == uid);

  /// Mással megosztott projekt, amelynek nem én vagyok a tulajdonosa.
  bool sharedWithMe(String? uid) => !isOwner(uid);

  /// A munkafolyamat állapotai sorrendben (az utolsó a kész).
  final List<ProjectState> states;

  final String id;
  final String name;

  /// ARGB színkód (pl. 0xFF003049).
  final int colorValue;

  /// Az ikon kulcsa (a megjelenítés a UI rétegben dől el).
  final String iconKey;
  final bool archived;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Project copyWith({
    String? name,
    int? colorValue,
    String? iconKey,
    bool? archived,
    List<ProjectState>? states,
  }) => Project(
    id: id,
    name: name ?? this.name,
    colorValue: colorValue ?? this.colorValue,
    iconKey: iconKey ?? this.iconKey,
    archived: archived ?? this.archived,
    createdAt: createdAt,
    updatedAt: updatedAt,
    states: states ?? this.states,
    ownerId: ownerId,
    members: members,
    memberInfo: memberInfo,
    ownerTier: ownerTier,
    ownerTierUntil: ownerTierUntil,
    readOnly: readOnly,
    guestReadOnly: guestReadOnly,
    teamId: teamId,
  );
}
