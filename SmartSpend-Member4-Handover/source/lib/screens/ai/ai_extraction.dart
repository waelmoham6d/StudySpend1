import '../../models/spend_category.dart';
import '../../models/transaction_record.dart';
import '../../models/transaction_type.dart';

/// A proposed transaction returned by the proxy. It is always reviewed before
/// it is written to the local database.
class AiExtraction {
  const AiExtraction({
    required this.amountCents,
    required this.type,
    required this.category,
    required this.date,
    required this.description,
  });

  final int amountCents;
  final TransactionType type;
  final SpendCategory category;
  final DateTime date;
  final String description;

  TransactionRecord toDraft({DateTime? createdAt}) => TransactionRecord(
        amountCents: amountCents,
        type: type,
        category: category,
        date: date,
        description: description,
        createdAt: createdAt ?? DateTime.now(),
      );

  factory AiExtraction.fromJson(Map<String, dynamic> json) {
    final amount = json['amount'];
    final cents = json['amount_cents'];
    final amountCents = cents is num
        ? cents.round()
        : amount is num
            ? (amount * 100).round()
            : int.tryParse('$cents') ?? 0;
    if (amountCents <= 0) {
      throw const FormatException(
          'The AI response did not include a valid amount.');
    }
    final type = TransactionType.tryParse(json['type']);
    if (type == null) {
      throw const FormatException(
          'The AI response did not include a valid transaction type.');
    }
    final category = SpendCategory.tryParse(json['category']);
    if (category == null || !category.supports(type)) {
      throw const FormatException(
          'The AI response did not include a valid category.');
    }
    final dateValue = json['date']?.toString();
    return AiExtraction(
      amountCents: amountCents,
      type: type,
      category: category,
      date: dateOnly(DateTime.tryParse(dateValue ?? '') ?? DateTime.now()),
      description: (json['description'] ?? '').toString().trim(),
    );
  }
}
