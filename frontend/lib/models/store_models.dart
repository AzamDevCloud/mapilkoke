class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.categoryId,
    this.description,
    this.image,
    this.categoryName,
  });

  final int id;
  final String name;
  final num price;
  final int stock;
  final int? categoryId;
  final String? description;
  final String? image;
  final String? categoryName;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: int.parse(json['id'].toString()),
    name: json['nama']?.toString() ?? '',
    price: num.tryParse(json['harga'].toString()) ?? 0,
    stock: int.tryParse(json['stok'].toString()) ?? 0,
    categoryId: int.tryParse(json['category_id'].toString()),
    description: json['deskripsi']?.toString(),
    image: json['gambar']?.toString(),
    categoryName: json['category_name']?.toString(),
  );
}

class Category {
  const Category({required this.id, required this.name});

  final int id;
  final String name;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: int.parse(json['id'].toString()),
    name: json['nama']?.toString() ?? '',
  );
}

typedef ApiRecord = Map<String, dynamic>;

ApiRecord asRecord(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  throw const FormatException('Format data dari server tidak valid.');
}

List<ApiRecord> asRecordList(dynamic value) {
  if (value is! List) {
    throw const FormatException('Format daftar dari server tidak valid.');
  }
  return value.map(asRecord).toList();
}
