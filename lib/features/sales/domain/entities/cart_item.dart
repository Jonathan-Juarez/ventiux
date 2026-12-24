import 'package:equatable/equatable.dart';

// Ítem en carrito con cálculo opcional de precio por paquete del mismo producto
class CartItem extends Equatable {
  final int productId;
  final String productName;
  final double unitPrice;
  final int maxStock;
  final int quantity;
  final int? bundleQuantity;
  final double? bundlePrice;

  const CartItem({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.maxStock,
    this.quantity = 1,
    this.bundleQuantity,
    this.bundlePrice,
  });

  bool get hasBundle => bundleQuantity != null && bundleQuantity! >= 2 && bundlePrice != null && bundlePrice! > 0;
  double get regularSubtotal => unitPrice * quantity;

  double get subtotal {
    if (hasBundle && quantity >= bundleQuantity!) {
      final packages = quantity ~/ bundleQuantity!;
      final remainder = quantity % bundleQuantity!;
      return (packages * bundlePrice!) + (remainder * unitPrice);
    }
    return unitPrice * quantity;
  }

  CartItem copyWith({int? quantity, int? maxStock, int? bundleQuantity, double? bundlePrice}) => CartItem(
        productId: productId,
        productName: productName,
        unitPrice: unitPrice,
        maxStock: maxStock ?? this.maxStock,
        quantity: quantity ?? this.quantity,
        bundleQuantity: bundleQuantity ?? this.bundleQuantity,
        bundlePrice: bundlePrice ?? this.bundlePrice,
      );

  @override
  List<Object?> get props => [productId, productName, unitPrice, maxStock, quantity, bundleQuantity, bundlePrice];
}
