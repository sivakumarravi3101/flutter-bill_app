class Products {
  int? id;
  String itemName, imagepath;
  double quantity, cost, price;
  int barcodeno;
  String? unit;
  String? phoneticEn; // English phonetic key
  String? phoneticTa; // Tamil phonetic key

  Products({
    required this.itemName,
    required this.barcodeno,
    required this.quantity,
    required this.price,
    required this.cost,
    required this.imagepath,
    this.id,
    this.unit,
    this.phoneticEn, // ← NEW
    this.phoneticTa, // ← NEW
  });
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'unit': unit,
      'itemName': itemName,
      'barcodeno': barcodeno,
      'quantity': quantity,
      'cost': cost,
      'price': price,
      'imagepath': imagepath,
      'phonetic_en': phoneticEn, // ← NEW
      'phonetic_ta': phoneticTa, // ← NEW
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'id': id,
      'itemName': itemName,
      'barcodeno': barcodeno,
      'quantity': quantity,
      'cost': cost,
      'price': price,
      'imagepath': imagepath,
    };
  }

  factory Products.fromMap(Map<String, dynamic> map) {
    return Products(
      id: map['id'] as int?,
      itemName: (map['itemName'] as String?) ?? '',
      barcodeno: (map['barcodeno'] as int?) ?? 0,
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      cost: (map['cost'] as num?)?.toDouble() ?? 0.0,
      imagepath: (map['imagepath'] as String?) ?? '',
      unit: map['unit'] as String?,
      phoneticEn: map['phonetic_en'] as String?,
      phoneticTa: map['phonetic_ta'] as String?,
    );
  }
}
