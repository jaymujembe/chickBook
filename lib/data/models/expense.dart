/// What a cost was for.
enum ExpenseCategory {
  feed('Feed'),
  medication('Medication'),
  labour('Labour'),
  power('Heating & power'),
  transport('Transport'),
  bedding('Bedding'),
  other('Other');

  const ExpenseCategory(this.label);

  final String label;

  /// Turns the text saved in the database back into a category.
  static ExpenseCategory fromKey(String key) {
    return ExpenseCategory.values.firstWhere(
      (c) => c.name == key,
      orElse: () => ExpenseCategory.other,
    );
  }
}

/// Money spent on a batch (feed, medicine, labour...).
/// The cost of the chicks themselves is stored on the batch.
class Expense {
  final int? id;
  final int batchId;
  final DateTime date;
  final ExpenseCategory category;
  final double amount;
  final String? description;

  const Expense({
    this.id,
    required this.batchId,
    required this.date,
    required this.category,
    required this.amount,
    this.description,
  });

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'batch_id': batchId,
      'date': date.toIso8601String(),
      'category': category.name,
      'amount': amount,
      'description': description,
    };
  }

  factory Expense.fromMap(Map<String, Object?> map) {
    return Expense(
      id: map['id'] as int?,
      batchId: map['batch_id'] as int,
      date: DateTime.parse(map['date'] as String),
      category: ExpenseCategory.fromKey(map['category'] as String),
      amount: (map['amount'] as num).toDouble(),
      description: map['description'] as String?,
    );
  }
}