class ProductModel {
  final String id;
  final String title;
  final String price;
  final String availabilityTag;

  const ProductModel({
    required this.id,
    required this.title,
    required this.price,
    required this.availabilityTag,
  });

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Unnamed Item',
      price: map['price']?.toString() ?? 'Price Pending',
      availabilityTag: map['availability_tag']?.toString() ?? 'all',
    );
  }
}
