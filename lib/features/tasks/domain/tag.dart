/// Elmentett címke, amely később listából választható.
class Tag {
  const Tag({required this.id, required this.name});

  final String id;
  final String name;

  /// Kis- és nagybetűtől független kulcs, hogy ne legyenek duplikátumok.
  static String keyOf(String name) => name.trim().toLowerCase();
}
