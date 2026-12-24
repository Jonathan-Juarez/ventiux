// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sale_riverpod.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SaleState {

 Map<int, CartItem> get cartItems; List<Combo> get activeCombos; List<Sale> get salesHistory; List<SalesEvent> get events; SalesEvent? get selectedEvent; bool get isLoading; String? get errorMessage;
/// Create a copy of SaleState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SaleStateCopyWith<SaleState> get copyWith => _$SaleStateCopyWithImpl<SaleState>(this as SaleState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SaleState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SaleState&&const DeepCollectionEquality().equals(other.cartItems, _this.cartItems)&&const DeepCollectionEquality().equals(other.activeCombos, _this.activeCombos)&&const DeepCollectionEquality().equals(other.salesHistory, _this.salesHistory)&&const DeepCollectionEquality().equals(other.events, _this.events)&&(identical(other.selectedEvent, _this.selectedEvent) || other.selectedEvent == _this.selectedEvent)&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.errorMessage, _this.errorMessage) || other.errorMessage == _this.errorMessage));
}


@override
int get hashCode {
  final _this = this as SaleState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.cartItems),const DeepCollectionEquality().hash(_this.activeCombos),const DeepCollectionEquality().hash(_this.salesHistory),const DeepCollectionEquality().hash(_this.events),_this.selectedEvent,_this.isLoading,_this.errorMessage);
}

@override
String toString() {
  final _this = this as SaleState;
  return 'SaleState(cartItems: ${_this.cartItems}, activeCombos: ${_this.activeCombos}, salesHistory: ${_this.salesHistory}, events: ${_this.events}, selectedEvent: ${_this.selectedEvent}, isLoading: ${_this.isLoading}, errorMessage: ${_this.errorMessage})';
}


}

/// @nodoc
abstract mixin class $SaleStateCopyWith<$Res>  {
  factory $SaleStateCopyWith(SaleState value, $Res Function(SaleState) _then) = _$SaleStateCopyWithImpl;
@useResult
$Res call({
 Map<int, CartItem> cartItems, List<Combo> activeCombos, List<Sale> salesHistory, List<SalesEvent> events, SalesEvent? selectedEvent, bool isLoading, String? errorMessage
});




}
/// @nodoc
class _$SaleStateCopyWithImpl<$Res>
    implements $SaleStateCopyWith<$Res> {
  _$SaleStateCopyWithImpl(this._self, this._then);

  final SaleState _self;
  final $Res Function(SaleState) _then;

/// Create a copy of SaleState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? cartItems = null,Object? activeCombos = null,Object? salesHistory = null,Object? events = null,Object? selectedEvent = freezed,Object? isLoading = null,Object? errorMessage = freezed,}) {
  return _then(SaleState(
cartItems: null == cartItems ? _self.cartItems : cartItems // ignore: cast_nullable_to_non_nullable
as Map<int, CartItem>,activeCombos: null == activeCombos ? _self.activeCombos : activeCombos // ignore: cast_nullable_to_non_nullable
as List<Combo>,salesHistory: null == salesHistory ? _self.salesHistory : salesHistory // ignore: cast_nullable_to_non_nullable
as List<Sale>,events: null == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as List<SalesEvent>,selectedEvent: freezed == selectedEvent ? _self.selectedEvent : selectedEvent // ignore: cast_nullable_to_non_nullable
as SalesEvent?,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SaleState].
extension SaleStatePatterns on SaleState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SaleState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SaleState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SaleState value)  $default,){
final _that = this;
switch (_that) {
case _SaleState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SaleState value)?  $default,){
final _that = this;
switch (_that) {
case _SaleState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Map<int, CartItem> cartItems,  List<Combo> activeCombos,  List<Sale> salesHistory,  List<SalesEvent> events,  SalesEvent? selectedEvent,  bool isLoading,  String? errorMessage)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SaleState() when $default != null:
return $default(_that.cartItems,_that.activeCombos,_that.salesHistory,_that.events,_that.selectedEvent,_that.isLoading,_that.errorMessage);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Map<int, CartItem> cartItems,  List<Combo> activeCombos,  List<Sale> salesHistory,  List<SalesEvent> events,  SalesEvent? selectedEvent,  bool isLoading,  String? errorMessage)  $default,) {final _that = this;
switch (_that) {
case _SaleState():
return $default(_that.cartItems,_that.activeCombos,_that.salesHistory,_that.events,_that.selectedEvent,_that.isLoading,_that.errorMessage);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Map<int, CartItem> cartItems,  List<Combo> activeCombos,  List<Sale> salesHistory,  List<SalesEvent> events,  SalesEvent? selectedEvent,  bool isLoading,  String? errorMessage)?  $default,) {final _that = this;
switch (_that) {
case _SaleState() when $default != null:
return $default(_that.cartItems,_that.activeCombos,_that.salesHistory,_that.events,_that.selectedEvent,_that.isLoading,_that.errorMessage);case _:
  return null;

}
}

}

/// @nodoc


class _SaleState extends SaleState {
  const _SaleState({ Map<int, CartItem> cartItems = const {},  List<Combo> activeCombos = const [],  List<Sale> salesHistory = const [],  List<SalesEvent> events = const [], this.selectedEvent, this.isLoading = false, this.errorMessage}): _cartItems = cartItems,_activeCombos = activeCombos,_salesHistory = salesHistory,_events = events,super._();
  

 final  Map<int, CartItem> _cartItems;
@override@JsonKey() Map<int, CartItem> get cartItems {
  if (_cartItems is EqualUnmodifiableMapView) return _cartItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_cartItems);
}

 final  List<Combo> _activeCombos;
@override@JsonKey() List<Combo> get activeCombos {
  if (_activeCombos is EqualUnmodifiableListView) return _activeCombos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_activeCombos);
}

 final  List<Sale> _salesHistory;
@override@JsonKey() List<Sale> get salesHistory {
  if (_salesHistory is EqualUnmodifiableListView) return _salesHistory;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_salesHistory);
}

 final  List<SalesEvent> _events;
@override@JsonKey() List<SalesEvent> get events {
  if (_events is EqualUnmodifiableListView) return _events;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_events);
}

@override final  SalesEvent? selectedEvent;
@override@JsonKey() final  bool isLoading;
@override final  String? errorMessage;

/// Create a copy of SaleState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SaleStateCopyWith<_SaleState> get copyWith => __$SaleStateCopyWithImpl<_SaleState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SaleState&&const DeepCollectionEquality().equals(other.cartItems, _cartItems)&&const DeepCollectionEquality().equals(other.activeCombos, _activeCombos)&&const DeepCollectionEquality().equals(other.salesHistory, _salesHistory)&&const DeepCollectionEquality().equals(other.events, _events)&&(identical(other.selectedEvent, selectedEvent) || other.selectedEvent == selectedEvent)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_cartItems),const DeepCollectionEquality().hash(_activeCombos),const DeepCollectionEquality().hash(_salesHistory),const DeepCollectionEquality().hash(_events),selectedEvent,isLoading,errorMessage);
}

@override
String toString() {
    return 'SaleState(cartItems: $cartItems, activeCombos: $activeCombos, salesHistory: $salesHistory, events: $events, selectedEvent: $selectedEvent, isLoading: $isLoading, errorMessage: $errorMessage)';
}


}

/// @nodoc
abstract mixin class _$SaleStateCopyWith<$Res> implements $SaleStateCopyWith<$Res> {
  factory _$SaleStateCopyWith(_SaleState value, $Res Function(_SaleState) _then) = __$SaleStateCopyWithImpl;
@override @useResult
$Res call({
 Map<int, CartItem> cartItems, List<Combo> activeCombos, List<Sale> salesHistory, List<SalesEvent> events, SalesEvent? selectedEvent, bool isLoading, String? errorMessage
});




}
/// @nodoc
class __$SaleStateCopyWithImpl<$Res>
    implements _$SaleStateCopyWith<$Res> {
  __$SaleStateCopyWithImpl(this._self, this._then);

  final _SaleState _self;
  final $Res Function(_SaleState) _then;

/// Create a copy of SaleState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? cartItems = null,Object? activeCombos = null,Object? salesHistory = null,Object? events = null,Object? selectedEvent = freezed,Object? isLoading = null,Object? errorMessage = freezed,}) {
  return _then(_SaleState(
cartItems: null == cartItems ? _self._cartItems : cartItems // ignore: cast_nullable_to_non_nullable
as Map<int, CartItem>,activeCombos: null == activeCombos ? _self._activeCombos : activeCombos // ignore: cast_nullable_to_non_nullable
as List<Combo>,salesHistory: null == salesHistory ? _self._salesHistory : salesHistory // ignore: cast_nullable_to_non_nullable
as List<Sale>,events: null == events ? _self._events : events // ignore: cast_nullable_to_non_nullable
as List<SalesEvent>,selectedEvent: freezed == selectedEvent ? _self.selectedEvent : selectedEvent // ignore: cast_nullable_to_non_nullable
as SalesEvent?,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
