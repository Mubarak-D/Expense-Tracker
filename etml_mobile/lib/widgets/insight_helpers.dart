import 'package:flutter/material.dart';

import '../core/theme.dart';

BoxDecoration glassDecoration() {
  return BoxDecoration(
    color: EtmlColors.surface,
    borderRadius: BorderRadius.circular(24),
    boxShadow: const [
      BoxShadow(color: Color(0x1410291F), blurRadius: 24, offset: Offset(0, 8)),
    ],
  );
}

/// Override with --dart-define=CURRENCY="LKR " (or any prefix).
const currencySymbol = String.fromEnvironment('CURRENCY', defaultValue: r'$');

const tabularFigures = [FontFeature.tabularFigures()];

/// "$43,780" or "$12.50": thousands separators, cents only when there are any.
String formatMoney(double value) {
  final cents = (value.abs() * 100).round();
  final raw = (cents ~/ 100).toString();
  final buffer = StringBuffer();

  for (var index = 0; index < raw.length; index++) {
    final positionFromEnd = raw.length - index;
    buffer.write(raw[index]);
    if (positionFromEnd > 1 && positionFromEnd % 3 == 1) {
      buffer.write(',');
    }
  }
  if (cents % 100 != 0) {
    buffer.write('.${(cents % 100).toString().padLeft(2, '0')}');
  }

  return '${value < 0 && cents != 0 ? '-' : ''}$currencySymbol$buffer';
}

/// "Today", "Yesterday" or "Thu 3 Dec" (year added when it differs).
String dayLabel(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final year = date.year == today.year ? '' : ' ${date.year}';
  return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]}$year';
}

String formatDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

/// Accepts "12.50" or "12,50". "1,000" is rejected rather than read as 1.
double? parseAmount(String? input) {
  final text = (input ?? '').trim();
  if (!RegExp(r'^(\d+([.,]\d{0,2})?|[.,]\d{1,2})$').hasMatch(text)) return null;
  final value = double.tryParse(text.replaceAll(',', '.'));
  return value != null && value > 0 ? value : null;
}

String? validateAmount(String? value) => parseAmount(value) == null
    ? 'Enter an amount above 0, up to 2 decimals.'
    : null;

String? validateDescription(String? value) {
  final length = (value ?? '').trim().length;
  if (length < 3) return 'Description is too short.';
  if (length > maxDescriptionLength) {
    return 'Keep it under $maxDescriptionLength characters.';
  }
  return null;
}

const maxDescriptionLength = 200;

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
