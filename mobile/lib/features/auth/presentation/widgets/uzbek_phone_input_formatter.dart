import 'package:flutter/services.dart';

/// Formats an Uzbek phone number as `+998 90-123-45-67` while typing.
class UzbekPhoneInputFormatter extends TextInputFormatter {
  const UzbekPhoneInputFormatter();

  static const String _prefix = '+998 ';
  static const List<int> _groupSizes = [2, 3, 2, 2];
  static final RegExp _nonDigits = RegExp(r'[^0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    final allDigits = raw.replaceAll(_nonDigits, '');
    final hasCountryPrefix = raw.trimLeft().startsWith('+998') ||
        (allDigits.length > 9 && allDigits.startsWith('998'));
    var localDigits = hasCountryPrefix && allDigits.startsWith('998')
        ? allDigits.substring(3)
        : allDigits;
    if (localDigits.length > 9) {
      localDigits = localDigits.substring(0, 9);
    }
    if (localDigits.isEmpty) {
      return const TextEditingValue(
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final buffer = StringBuffer(_prefix);
    final digitEndOffsets = <int>[];
    var sourceIndex = 0;
    var remaining = localDigits.length;
    for (var group = 0; group < _groupSizes.length && remaining > 0; group++) {
      if (group > 0) buffer.write('-');
      final take =
          _groupSizes[group] < remaining ? _groupSizes[group] : remaining;
      for (var i = 0; i < take; i++) {
        buffer.write(localDigits[sourceIndex]);
        sourceIndex++;
        remaining--;
        digitEndOffsets.add(buffer.length);
      }
    }
    final formatted = buffer.toString();

    final rawCursor = newValue.selection.isValid
        ? newValue.selection.baseOffset.clamp(0, raw.length)
        : raw.length;
    final beforeCursor = raw.substring(0, rawCursor);
    var digitsBeforeCursor = beforeCursor.replaceAll(_nonDigits, '');
    final beforeHasCountryPrefix = beforeCursor.trimLeft().startsWith('+998') ||
        (digitsBeforeCursor.length > 9 && digitsBeforeCursor.startsWith('998'));
    if (beforeHasCountryPrefix && digitsBeforeCursor.startsWith('998')) {
      digitsBeforeCursor = digitsBeforeCursor.substring(3);
    }
    final localCount = digitsBeforeCursor.length.clamp(
      0,
      localDigits.length,
    );
    final cursorOffset =
        localCount == 0 ? _prefix.length : digitEndOffsets[localCount - 1];

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }
}
