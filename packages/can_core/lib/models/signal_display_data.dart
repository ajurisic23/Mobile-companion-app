class SignalDisplayData {
  const SignalDisplayData({
    required this.tag,
    required this.name,
    required this.value,
    this.unit,
    this.isFavorite = false,
  });

  final String tag;
  final String name;
  final String value;
  final String? unit;
  final bool isFavorite;

  SignalDisplayData copyWith({bool? isFavorite}) {
    return SignalDisplayData(
      tag: tag,
      name: name,
      value: value,
      unit: unit,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
