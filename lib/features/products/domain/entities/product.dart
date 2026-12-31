import 'package:equatable/equatable.dart';

// Entidad de dominio inmutable para un producto del inventario
class Product extends Equatable {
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

  const Product({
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

  bool get isLowStock => stock <= minStock;
  bool get hasBundle => bundleQuantity != null && bundleQuantity! >= 2 && bundlePrice != null && bundlePrice! > 0;
  bool get hasLoyaltyCard => loyaltyGoal != null && loyaltyGoal! >= 2;

  Product copyWith({
    int? id,
    String? name,
    String? description,
    String? category,
    double? costPrice,
    double? salePrice,
    int? stock,
    int? minStock,
    String? unit,
    String? barcode,
    String? imagePath,
    bool clearImagePath = false,
    int? bundleQuantity,
    double? bundlePrice,
    bool clearBundle = false,
    int? loyaltyGoal,
    String? loyaltyReward,
    bool clearLoyalty = false,
    bool? isActive,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      costPrice: costPrice ?? this.costPrice,
      salePrice: salePrice ?? this.salePrice,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      unit: unit ?? this.unit,
      barcode: barcode ?? this.barcode,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      bundleQuantity: clearBundle ? null : (bundleQuantity ?? this.bundleQuantity),
      bundlePrice: clearBundle ? null : (bundlePrice ?? this.bundlePrice),
      loyaltyGoal: clearLoyalty ? null : (loyaltyGoal ?? this.loyaltyGoal),
      loyaltyReward: clearLoyalty ? null : (loyaltyReward ?? this.loyaltyReward),
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, description, category, costPrice, salePrice, stock, minStock, unit, barcode, imagePath, bundleQuantity, bundlePrice, loyaltyGoal, loyaltyReward, isActive];
}
