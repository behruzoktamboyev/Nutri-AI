/// Formatting helpers for metric units and integer UZS amounts.
library;

const List<String> _uzMonths = [
  'yanvar',
  'fevral',
  'mart',
  'aprel',
  'may',
  'iyun',
  'iyul',
  'avgust',
  'sentabr',
  'oktabr',
  'noyabr',
  'dekabr',
];

/// Formats integer UZS as `39 000 so'm`. Never accepts a double.
String formatUzs(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write(' ');
    }
  }
  return '${negative ? '-' : ''}$buffer so\'m';
}

/// Formats an integer-ish number with space thousands separators.
String formatInt(num value) {
  final rounded = value.round();
  final negative = rounded < 0;
  final digits = rounded.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write(' ');
    }
  }
  return '${negative ? '-' : ''}$buffer';
}

String formatKcal(num value) => '${formatInt(value)} kcal';

String formatGrams(num value) {
  final rounded = value.roundToDouble();
  if ((value - rounded).abs() < 0.05) {
    return '${formatInt(rounded)} g';
  }
  return '${value.toStringAsFixed(1)} g';
}

String formatMl(num value) => '${formatInt(value)} ml';

String formatKg(num value) {
  final rounded = value.roundToDouble();
  if ((value - rounded).abs() < 0.005) {
    return '${value.toStringAsFixed(1)} kg';
  }
  return '${value.toStringAsFixed(1)} kg';
}

String formatDayDate(DateTime date) {
  return '${date.day} ${_uzMonths[date.month - 1]}';
}

String formatShortDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year}';
}

String formatRange(DateTime start, DateTime end) {
  return '${start.day}–${formatDayDate(end)}';
}

String formatGroceryAmount(double grams) {
  if (grams >= 1000) {
    final kg = grams / 1000;
    final text = (kg - kg.roundToDouble()).abs() < 0.05
        ? kg.round().toString()
        : kg.toStringAsFixed(1).replaceAll('.', ',');
    return '$text kg';
  }
  return '${formatInt(grams)} g';
}

String formatGroceryMl(double ml) {
  if (ml >= 1000) {
    return '${(ml / 1000).toStringAsFixed(1).replaceAll('.', ',')} l';
  }
  return '${formatInt(ml)} ml';
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String isoDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

String formatDecimalTrimmed(double value) {
  if ((value - value.roundToDouble()).abs() < 0.05) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1);
}
