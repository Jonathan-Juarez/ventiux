import '../../domain/entities/product.dart';

// DTO de persistencia SQLite para la tabla products
class ProductDto {
  final int? id;
  final String name;
  final String description;
  final String category;
  final double costPrice;
  final double salePrice;
  final int stock;
  final int minStock;
  final String unit;
  final String? barcode;
  final String? imagePath;
  final int? bundleQuantity;
  final double? bundlePrice;
  final int? loyaltyGoal;
  final String? loyaltyReward;
  final bool isActive;

  const ProductDto({
    this.id,
    required this.name,
    this.description = '',
    required this.category,
    this.costPrice = 0.0,
    required this.salePrice,
    required this.stock,
    this.minStock = 5,
    this.unit = 'unidad',
    this.barcode,
    this.imagePath,
    this.bundleQuantity,
    this.bundlePrice,
    this.loyaltyGoal,
    this.loyaltyReward,
    this.isActive = true,
  });

  factory ProductDto.fromMap(Map<String, dynamic> map) {
    return ProductDto(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'General',
      costPrice: ((map['cost_price'] as num?) ?? 0.0).toDouble(),
      salePrice: ((map['sale_price'] as num?) ?? 0.0).toDouble(),
      stock: ((map['stock'] as num?) ?? 0).toInt(),
      minStock: ((map['min_stock'] as num?) ?? 5).toInt(),
      unit: (map['unit'] as String?) ?? 'unidad',
      barcode: map['barcode'] as String?,
      imagePath: map['image_path'] as String?,
      bundleQuantity: (map['bundle_quantity'] as num?)?.toInt(),
      bundlePrice: (map['bundle_price'] as num?)?.toDouble(),
      loyaltyGoal: (map['loyalty_goal'] as num?)?.toInt(),
      loyaltyReward: map['loyalty_reward'] as String?,
      isActive: (map['is_active'] as int?) == 1,
    );
  }

  factory ProductDto.fromEntity(Product entity) {
    return ProductDto(
      id: entity.id,
      name: entity.name,
      description: entity.description,
      category: entity.category,
      costPrice: entity.costPrice,
      salePrice: entity.salePrice,
      stock: entity.stock,
      minStock: entity.minStock,
      unit: entity.unit,
      barcode: entity.barcode,
      imagePath: entity.imagePath,
      bundleQuantity: entity.bundleQuantity,
      bundlePrice: entity.bundlePrice,
      loyaltyGoal: entity.loyaltyGoal,
      loyaltyReward: entity.loyaltyReward,
      isActive: entity.isActive,
    );
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'description': description,
        'category': category,
        'cost_price': costPrice,
        'sale_price': salePrice,
        'stock': stock,
        'min_stock': minStock,
        'unit': unit,
        'barcode': barcode,
        'image_path': imagePath,
        'bundle_quantity': bundleQuantity,
        'bundle_price': bundlePrice,
        'loyalty_goal': loyaltyGoal,
        'loyalty_reward': loyaltyReward,
        'is_active': isActive ? 1 : 0,
      };

  Product toEntity() => Product(
        id: id,
        name: name,
        description: description,
        category: category,
        costPrice: costPrice,
        salePrice: salePrice,
        stock: stock,
        minStock: minStock,
        unit: unit,
        barcode: barcode,
        imagePath: imagePath,
        bundleQuantity: bundleQuantity,
        bundlePrice: bundlePrice,
        loyaltyGoal: loyaltyGoal,
        loyaltyReward: loyaltyReward,
        isActive: isActive,
      );
}
