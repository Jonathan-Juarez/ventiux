import 'package:equatable/equatable.dart';

// Entidad de cliente frecuente con teléfono opcional
class Customer extends Equatable {
  final int? id;
  final String name;
  final String? phone;
  final DateTime createdAt;

  const Customer({this.id, required this.name, this.phone, required this.createdAt});

  factory Customer.fromMap(Map<String, dynamic> map) => Customer(
        id: map['id'] as int?,
        name: (map['name'] as String?) ?? '',
        phone: map['phone'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name.trim(),
        'phone': phone?.trim().isNotEmpty == true ? phone!.trim() : null,
        'created_at': createdAt.toIso8601String(),
      };

  Customer copyWith({int? id, String? name, String? phone, bool clearPhone = false, DateTime? createdAt}) => Customer(
        id: id ?? this.id,
        name: name ?? this.name,
        phone: clearPhone ? null : (phone ?? this.phone),
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  List<Object?> get props => [id, name, phone, createdAt];
}
