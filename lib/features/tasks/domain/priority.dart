/// Feladat prioritása, növekvő fontossági sorrendben.
enum Priority {
  none,
  low,
  medium,
  high,
  critical;

  static Priority fromName(Object? name) => Priority.values.firstWhere(
        (p) => p.name == name,
        orElse: () => Priority.none,
      );
}
