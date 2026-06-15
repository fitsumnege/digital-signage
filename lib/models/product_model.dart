class ProductModel {
  final String id;
  final String title;
  final String price;

  const ProductModel({
    required this.id,
    required this.title,
    required this.price,
  });

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Unnamed Item',
      price: map['price']?.toString() ?? 'Price Pending',
    );
  }
}