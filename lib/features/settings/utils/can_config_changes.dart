import 'package:mobile_companion_app/features/settings/models/can_config_update.dart';
import 'package:mobile_companion_app/features/settings/models/can_reader_config.dart';

CanConfigUpdate buildCanConfigUpdate({
  required CanReaderConfig current,
  required bool enabled,
  required bool termination,
  required bool discoveryMode,
  required int? baudRate,
  String? activeProfile,
}) {
  return CanConfigUpdate(
    enabled: enabled != (current.enabled ?? false) ? enabled : null,
    termination:
    termination != (current.termination ?? false) ? termination : null,
    discoveryMode:
    discoveryMode != (current.discoveryMode ?? false) ? discoveryMode : null,
    baudRate: baudRate != null && baudRate != current.baudRate ? baudRate : null,
    activeProfile:
    activeProfile != null && activeProfile != current.activeProfile
        ? activeProfile
        : null,
  );
}