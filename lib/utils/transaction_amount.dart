import '../models/transaction_record.dart';
import '../models/transaction_type.dart';

const maxCents = 9223372036854775807;

/// Strict decimal notation, no grouping or exponent syntax.
int? parseAmountCents(String input) {
  final normalized = StringBuffer();
  for (final code in input.trim().codeUnits) {
    if (code >= 0x660 && code <= 0x669) {
      normalized.write(code - 0x660);
    } else if (code >= 0x6f0 && code <= 0x6f9) {
      normalized.write(code - 0x6f0);
    } else if (code == 0x66b || code == 44) {
      normalized.write('.');
    } else {
      normalized.writeCharCode(code);
    }
  }
  final match = RegExp(r'^([0-9]+)(?:\.([0-9]{1,2}))?$')
      .firstMatch(normalized.toString());
  if (match == null) return null;
  final whole = match[1]!.replaceFirst(RegExp(r'^0+'), '');
  if (whole.length > 17) return null;
  final value = BigInt.parse(whole + (match[2] ?? '').padRight(2, '0'));
  if (value <= BigInt.zero || value > BigInt.from(maxCents)) return null;
  return value.toInt();
}

String editableAmount(int cents) {
  final value = BigInt.from(cents).abs();
  final unit = BigInt.from(100);
  final fraction = (value % unit).toString().padLeft(2, '0');
  return '${cents < 0 ? '-' : ''}${value ~/ unit}.$fraction';
}

/// Every subset of positive amounts fits if the unfiltered type total fits.
/// Subtract before summing, including when inspecting legacy data.
bool fitsTotal(
  Iterable<TransactionRecord> records,
  TransactionType type, {
  int additional = 0,
  int? replacingId,
}) {
  if (additional < 0) return false;
  var remaining = maxCents - additional;
  for (final row in records) {
    if (row.type != type || (replacingId != null && row.id == replacingId)) {
      continue;
    }
    if (row.amountCents <= 0 || row.amountCents > remaining) return false;
    remaining -= row.amountCents;
  }
  return true;
}
