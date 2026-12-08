const int minBaudRate = 10000;
const int maxBaudRate = 1000000;

final RegExp _digitsOnly = RegExp(r'^\d+$');

String? validateBaudRate(String? input) {
  final text = input?.trim() ?? '';

  if (text.isEmpty) {
    return 'Enter a baud rate.';
  }

  if (!_digitsOnly.hasMatch(text)) {
    return 'Baud rate must be a whole number.';
  }

  final value = int.tryParse(text);
  if (value == null || value < minBaudRate || value > maxBaudRate) {
    return 'Baud rate must be between $minBaudRate and $maxBaudRate bit/s.';
  }

  return null;
}

int? parseBaudRate(String? input) {
  final text = input?.trim() ?? '';
  if (!_digitsOnly.hasMatch(text)) {
    return null;
  }
  return int.tryParse(text);
}