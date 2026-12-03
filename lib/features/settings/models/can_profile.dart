class CanProfile {
  const CanProfile({
    required this.name,
    this.kind,
    this.readOnly = false,
    this.derivedFrom,
    this.messageCount,
    this.inUseBy = const [],
  });

  final String name;
  final String? kind;
  final bool readOnly;
  final String? derivedFrom;
  final int? messageCount;
  final List<String> inUseBy;

  factory CanProfile.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('Profile is not an object');
    }

    final name = json['name'];
    if (name is! String || name.isEmpty) {
      throw const FormatException('Profile has no name');
    }

    final kind = json['kind'];
    final readOnly = json['readOnly'];
    final derivedFrom = json['derivedFrom'];
    final messageCount = json['messageCount'];
    final inUseBy = json['inUseBy'];

    return CanProfile(
      name: name,
      kind: kind is String ? kind : null,
      readOnly: readOnly is bool && readOnly,
      derivedFrom: derivedFrom is String ? derivedFrom : null,
      messageCount: messageCount is int ? messageCount : null,
      inUseBy:
      inUseBy is List ? inUseBy.whereType<String>().toList() : const [],
    );
  }

  static List<CanProfile> listFromJson(Object? json) {
    if (json is! Map || json['profiles'] is! List) {
      throw const FormatException('Profile list is malformed');
    }

    final profiles = <CanProfile>[];
    for (final entry in json['profiles'] as List) {
      try {
        profiles.add(CanProfile.fromJson(entry));
      } on FormatException {
        continue;
      }
    }
    return profiles;
  }
}