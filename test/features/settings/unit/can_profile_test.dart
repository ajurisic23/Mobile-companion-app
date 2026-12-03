import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_companion_app/features/settings/models/can_profile.dart';

void main() {
  group('CanProfile.fromJson', () {
    test('reads all fields of a full profile', () {
      final profile = CanProfile.fromJson({
        'name': 'custom.json',
        'kind': 'user',
        'readOnly': false,
        'derivedFrom': 'j1939-can0.json',
        'messageCount': 14,
        'inUseBy': ['can0', 'can1'],
      });

      expect(profile.name, 'custom.json');
      expect(profile.kind, 'user');
      expect(profile.readOnly, isFalse);
      expect(profile.derivedFrom, 'j1939-can0.json');
      expect(profile.messageCount, 14);
      expect(profile.inUseBy, ['can0', 'can1']);
    });

    test('leaves optional fields empty when they are missing', () {
      final profile = CanProfile.fromJson({'name': 'j1939-can0.json'});

      expect(profile.name, 'j1939-can0.json');
      expect(profile.kind, isNull);
      expect(profile.readOnly, isFalse);
      expect(profile.derivedFrom, isNull);
      expect(profile.messageCount, isNull);
      expect(profile.inUseBy, isEmpty);
    });

    test('ignores optional fields with an unexpected type', () {
      final profile = CanProfile.fromJson({
        'name': 'j1939-can0.json',
        'kind': 5,
        'readOnly': 'yes',
        'messageCount': 'many',
        'inUseBy': 'can0',
      });

      expect(profile.kind, isNull);
      expect(profile.readOnly, isFalse);
      expect(profile.messageCount, isNull);
      expect(profile.inUseBy, isEmpty);
    });

    test('keeps only text entries in inUseBy', () {
      final profile = CanProfile.fromJson({
        'name': 'p.json',
        'inUseBy': ['can0', 1, null],
      });

      expect(profile.inUseBy, ['can0']);
    });

    test('throws when the name is missing or empty', () {
      expect(() => CanProfile.fromJson({}), throwsA(isA<FormatException>()));
      expect(
            () => CanProfile.fromJson({'name': ''}),
        throwsA(isA<FormatException>()),
      );
      expect(
            () => CanProfile.fromJson({'name': 3}),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws when the profile is not an object', () {
      expect(
            () => CanProfile.fromJson('p.json'),
        throwsA(isA<FormatException>()),
      );
      expect(() => CanProfile.fromJson(null), throwsA(isA<FormatException>()));
    });
  });

  group('CanProfile.listFromJson', () {
    test('reads every profile of the list', () {
      final profiles = CanProfile.listFromJson({
        'profiles': [
          {'name': 'a.json', 'readOnly': true},
          {'name': 'b.json'},
        ],
      });

      expect(profiles.map((profile) => profile.name), ['a.json', 'b.json']);
      expect(profiles.first.readOnly, isTrue);
    });

    test('returns an empty list when there are no profiles', () {
      expect(CanProfile.listFromJson({'profiles': []}), isEmpty);
    });

    test('skips entries that cannot be used', () {
      final profiles = CanProfile.listFromJson({
        'profiles': [
          {'name': 'a.json'},
          {'kind': 'user'},
          'not an object',
          {'name': 'b.json'},
        ],
      });

      expect(profiles.map((profile) => profile.name), ['a.json', 'b.json']);
    });

    test('throws when the response has no profile list', () {
      expect(
            () => CanProfile.listFromJson({}),
        throwsA(isA<FormatException>()),
      );
      expect(
            () => CanProfile.listFromJson({'profiles': 'none'}),
        throwsA(isA<FormatException>()),
      );
      expect(
            () => CanProfile.listFromJson([1, 2]),
        throwsA(isA<FormatException>()),
      );
    });
  });
}