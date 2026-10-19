/// Birds sold from a batch on one day.
class Sale {
  final int? id;
  final int batchId;
  final DateTime date;
  final int birdsSold;
  final double totalAmount; // all the money received for these birds
  final String? buyer;
  final String? notes;

  const Sale({
    this.id,
    required this.batchId,
    required this.date,
    required this.birdsSold,
    required this.totalAmount,
    this.buyer,
    this.notes,
  });

  double get pricePerBird => birdsSold == 0 ? 0.0 : totalAmount / birdsSold;

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'batch_id': batchId,
      'date': date.toIso8601String(),
      'birds_sold': birdsSold,
      'total_amount': totalAmount,
      'buyer': buyer,
      'notes': notes,
    };
  }

  factory Sale.fromMap(Map<String, Object?> map) {
    return Sale(
      id: map['id'] as int?,
      batchId: map['batch_id'] as int,
      date: DateTime.parse(map['date'] as String),
      birdsSold: map['birds_sold'] as int,
      totalAmount: (map['total_amount'] as num).toDouble(),
      buyer: map['buyer'] as String?,
      notes: map['notes'] as String?,
    );
  }
}