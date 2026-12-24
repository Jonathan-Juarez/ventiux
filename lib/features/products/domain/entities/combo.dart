import 'package:equatable/equatable.dart';
import 'product.dart';

// Componente individual dentro de un combo de productos
class ComboItem extends Equatable {
  final int productId;
  final int quantity;

  const ComboItem({required this.productId, required this.quantity});

  @override
  List<Object?> get props => [productId, quantity];
}

// Combo de dos o más productos con precio especial y disponibilidad calculada al vuelo
class Combo extends Equatable {
  final int? id;
  final String name;
  final String description;
  final double salePrice;
  final bool isActive;
  final List<ComboItem> items;

  const Combo({
    this.id,
    required this.name,
    this.description = '',
    required this.salePrice,
    this.isActive = true,
    this.items = const [],
  });

  bool isCompleteIn(Map<int, Product> productsById) =>
      items.isNotEmpty && items.every((i) => productsById.containsKey(i.productId) && i.quantity > 0);

  int availableStock(Map<int, Product> productsById, {Map<int, int> reservedByProduct = const {}}) {
    if (!isCompleteIn(productsById)) return 0;
    var minAvailable = 1 << 30;
    for (final item in items) {
      final product = productsById[item.productId]!;
      final freeStock = product.stock - (reservedByProduct[item.productId] ?? 0);
      final possible = freeStock <= 0 ? 0 : freeStock ~/ item.quantity;
      if (possible < minAvailable) minAvailable = possible;
    }
    return minAvailable == (1 << 30) ? 0 : minAvailable;
  }

  double regularPrice(Map<int, Product> productsById) {
    if (!isCompleteIn(productsById)) return 0.0;
    return items.fold(0.0, (sum, i) => sum + (productsById[i.productId]!.salePrice * i.quantity));
  }

  double savings(Map<int, Product> productsById) {
    final regular = regularPrice(productsById);
    return regular > salePrice ? regular - salePrice : 0.0;
  }

  Combo copyWith({int? id, String? name, String? description, double? salePrice, bool? isActive, List<ComboItem>? items}) {
    return Combo(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      salePrice: salePrice ?? this.salePrice,
      isActive: isActive ?? this.isActive,
      items: items ?? this.items,
    );
  }

  @override
  List<Object?> get props => [id, name, description, salePrice, isActive, items];
}
