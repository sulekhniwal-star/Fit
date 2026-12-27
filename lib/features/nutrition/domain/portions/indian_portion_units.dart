/// Supported Indian household & standard portion units (TASK 034 / NUT-001).
enum IndianPortionUnit {
  katori('katori'),
  glass('glass'),
  spoon('spoon'),
  piece('piece'),
  serving('serving'),
  rotiCount('roti'),
  idliCount('idli'),
  percentagePortion('%');

  final String symbol;

  const IndianPortionUnit(this.symbol);
}

enum PortionSizeModifier {
  small(0.75, 'Small'),
  medium(1.0, 'Medium'),
  large(1.3, 'Large');

  final double factor;
  final String label;

  const PortionSizeModifier(this.factor, this.label);
}

enum PortionConversionSafety {
  /// Conversion follows a documented standard or food-specific portion weight.
  deterministic,

  /// Conversion cannot be established safely without dish context;
  /// marked PROPOSED and requires explicit user confirmation.
  proposed,
}
