import 'signal_status.dart';

class SignalDisplayData {
  const SignalDisplayData({
    required this.tag,
    required this.name,
    required this.value,
    this.unit,
    this.isFavorite = false,
    this.lastUpdatedAt,
    this.status = SignalStatus.live,
  });

  final String tag;
  final String name;
  final String value;
  final String? unit;
  final bool isFavorite;
  final DateTime? lastUpdatedAt;
  final SignalStatus status;

  SignalDisplayData copyWith({bool? isFavorite}) {
    return SignalDisplayData(
      tag: tag,
      name: name,
      value: value,
      unit: unit,
      isFavorite: isFavorite ?? this.isFavorite,
      lastUpdatedAt: lastUpdatedAt,
      status: status,
    );
  }
}
