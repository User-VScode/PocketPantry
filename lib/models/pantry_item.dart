class PantryItem {
  const PantryItem({
    required this.id,
    required this.name,
    required this.expiryDate,
    required this.price,
    this.barcode,
  });

  final String id;
  final String name;
  final DateTime expiryDate;
  final double price;
  final String? barcode;

  PantryItem copyWith({
    String? id,
    String? name,
    DateTime? expiryDate,
    double? price,
    String? barcode,
    bool clearBarcode = false,
  }) {
    return PantryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      expiryDate: expiryDate ?? this.expiryDate,
      price: price ?? this.price,
      barcode: clearBarcode ? null : (barcode ?? this.barcode),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'expiryDate': expiryDate.toIso8601String(),
        'price': price,
        'barcode': barcode,
      };

  factory PantryItem.fromJson(Map<String, Object?> json) {
    final rawDate = json['expiryDate'];
    final rawPrice = json['price'];
    if (json['id'] is! String ||
        json['name'] is! String ||
        rawDate is! String ||
        rawPrice is! num) {
      throw const FormatException('Invalid saved pantry item.');
    }

    return PantryItem(
      id: json['id']! as String,
      name: json['name']! as String,
      expiryDate: DateTime.parse(rawDate),
      price: (rawPrice as num).toDouble(),
      barcode: json['barcode'] as String?,
    );
  }
}
