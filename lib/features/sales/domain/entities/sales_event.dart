import 'package:equatable/equatable.dart';

class EventExpense extends Equatable {
  final int? id;
  final int eventId;
  final String description;
  final double amount;
  final DateTime dateTime;

  const EventExpense({
    this.id,
    required this.eventId,
    required this.description,
    required this.amount,
    required this.dateTime,
  });

  @override
  List<Object?> get props => [id, eventId, description, amount, dateTime];
}

class SalesEvent extends Equatable {
  final int? id;
  final String name;
  final String? description;
  final DateTime createdAt;
  final bool isActive;
  final double discountPercent;
  final double? cashCounted;
  final List<EventExpense> expenses;

  const SalesEvent({
    this.id,
    required this.name,
    this.description,
    required this.createdAt,
    this.isActive = true,
    this.discountPercent = 0.0,
    this.cashCounted,
    this.expenses = const [],
  });

  double get totalExpenses => expenses.fold(0.0, (sum, e) => sum + e.amount);

  SalesEvent copyWith({
    int? id,
    String? name,
    String? description,
    DateTime? createdAt,
    bool? isActive,
    double? discountPercent,
    double? cashCounted,
    bool clearCashCounted = false,
    List<EventExpense>? expenses,
  }) {
    return SalesEvent(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
      discountPercent: discountPercent ?? this.discountPercent,
      cashCounted: clearCashCounted ? null : (cashCounted ?? this.cashCounted),
      expenses: expenses ?? this.expenses,
    );
  }

  @override
  List<Object?> get props => [id, name, description, createdAt, isActive, discountPercent, cashCounted, expenses];
}
