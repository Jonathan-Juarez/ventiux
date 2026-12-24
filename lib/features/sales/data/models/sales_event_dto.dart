import '../../domain/entities/sales_event.dart';

class EventExpenseDto {
  final int? id;
  final int eventId;
  final String description;
  final double amount;
  final DateTime dateTime;

  const EventExpenseDto({
    this.id,
    required this.eventId,
    required this.description,
    required this.amount,
    required this.dateTime,
  });

  factory EventExpenseDto.fromMap(Map<String, dynamic> map) => EventExpenseDto(
        id: map['id'] as int?,
        eventId: (map['event_id'] as num).toInt(),
        description: (map['description'] as String?) ?? '',
        amount: (map['amount'] as num).toDouble(),
        dateTime: DateTime.parse(map['date_time'] as String),
      );

  factory EventExpenseDto.fromEntity(EventExpense entity) => EventExpenseDto(
        id: entity.id,
        eventId: entity.eventId,
        description: entity.description,
        amount: entity.amount,
        dateTime: entity.dateTime,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'event_id': eventId,
        'description': description,
        'amount': amount,
        'date_time': dateTime.toIso8601String(),
      };

  EventExpense toEntity() => EventExpense(
        id: id,
        eventId: eventId,
        description: description,
        amount: amount,
        dateTime: dateTime,
      );
}

class SalesEventDto {
  final int? id;
  final String name;
  final String? description;
  final DateTime createdAt;
  final bool isActive;
  final double discountPercent;
  final double? cashCounted;
  final List<EventExpenseDto> expenses;

  const SalesEventDto({
    this.id,
    required this.name,
    this.description,
    required this.createdAt,
    this.isActive = true,
    this.discountPercent = 0.0,
    this.cashCounted,
    this.expenses = const [],
  });

  factory SalesEventDto.fromMap(Map<String, dynamic> map, {List<EventExpenseDto> expenses = const []}) =>
      SalesEventDto(
        id: map['id'] as int?,
        name: (map['name'] as String?) ?? '',
        description: map['description'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
        isActive: (map['is_active'] as int?) == 1,
        discountPercent: (map['discount_percent'] as num?)?.toDouble() ?? 0.0,
        cashCounted: (map['cash_counted'] as num?)?.toDouble(),
        expenses: expenses,
      );

  factory SalesEventDto.fromEntity(SalesEvent entity) => SalesEventDto(
        id: entity.id,
        name: entity.name,
        description: entity.description,
        createdAt: entity.createdAt,
        isActive: entity.isActive,
        discountPercent: entity.discountPercent,
        cashCounted: entity.cashCounted,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'description': description,
        'created_at': createdAt.toIso8601String(),
        'is_active': isActive ? 1 : 0,
        'discount_percent': discountPercent,
        'cash_counted': cashCounted,
      };

  SalesEvent toEntity() => SalesEvent(
        id: id,
        name: name,
        description: description,
        createdAt: createdAt,
        isActive: isActive,
        discountPercent: discountPercent,
        cashCounted: cashCounted,
        expenses: expenses.map((e) => e.toEntity()).toList(),
      );
}
