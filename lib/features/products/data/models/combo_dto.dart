import '../../domain/entities/combo.dart';

// DTO de persistencia SQLite para combos y sus productos componentes
class ComboDto {
  final int? id;
  final String name;
  final String description;
  final double salePrice;
  final bool isActive;
  final List<ComboItem> items;

  const ComboDto({
    this.id,
    required this.name,
    this.description = '',
    required this.salePrice,
    this.isActive = true,
    this.items = const [],
  });

  factory ComboDto.fromMap(Map<String, dynamic> map, List<Map<String, dynamic>> itemRows) => ComboDto(
        id: map['id'] as int?,
        name: (map['name'] as String?) ?? '',
        description: (map['description'] as String?) ?? '',
        salePrice: ((map['sale_price'] as num?) ?? 0.0).toDouble(),
        isActive: (map['is_active'] as int?) == 1,
        items: itemRows
            .map((r) => ComboItem(productId: (r['product_id'] as num).toInt(), quantity: (r['quantity'] as num).toInt()))
            .toList(),
      );

  factory ComboDto.fromEntity(Combo entity) => ComboDto(
        id: entity.id,
        name: entity.name,
        description: entity.description,
        salePrice: entity.salePrice,
        isActive: entity.isActive,
        items: entity.items,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'description': description,
        'sale_price': salePrice,
        'is_active': isActive ? 1 : 0,
      };

  Combo toEntity() => Combo(
        id: id,
        name: name,
        description: description,
        salePrice: salePrice,
        isActive: isActive,
        items: items,
      );
}
