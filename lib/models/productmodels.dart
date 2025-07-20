class Products {
  int? id;
  String itemName, imagepath;
  double quantity, cost, price;
  int barcodeno;
  Products({
    required this.itemName,
    required this.barcodeno,
    required this.quantity,
    required this.price,
    required this.cost,
    required this.imagepath,
    this.id,
  });
  Map<String, dynamic> toMap() {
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
      id: map['id'],
      itemName: map['itemName'],
      barcodeno: map['barcodeno'],
      quantity: map['quantity'],
      price: map['price'],
      cost: map['cost'],
      imagepath: map['imagepath'],
    );
  }
}
