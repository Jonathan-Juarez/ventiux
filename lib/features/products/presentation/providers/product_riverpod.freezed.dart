// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product_riverpod.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProductState {

 List<Product> get products; List<Product> get allProducts; List<Combo> get combos; List<String> get availableCategories; bool get isLoading; String get searchQuery; String get selectedCategory; String? get errorMessage;
/// Create a copy of ProductState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductStateCopyWith<ProductState> get copyWith => _$ProductStateCopyWithImpl<ProductState>(this as ProductState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProductState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductState&&const DeepCollectionEquality().equals(other.products, _this.products)&&const DeepCollectionEquality().equals(other.allProducts, _this.allProducts)&&const DeepCollectionEquality().equals(other.combos, _this.combos)&&const DeepCollectionEquality().equals(other.availableCategories, _this.availableCategories)&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.searchQuery, _this.searchQuery) || other.searchQuery == _this.searchQuery)&&(identical(other.selectedCategory, _this.selectedCategory) || other.selectedCategory == _this.selectedCategory)&&(identical(other.errorMessage, _this.errorMessage) || other.errorMessage == _this.errorMessage));
}


@override
int get hashCode {
  final _this = this as ProductState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.products),const DeepCollectionEquality().hash(_this.allProducts),const DeepCollectionEquality().hash(_this.combos),const DeepCollectionEquality().hash(_this.availableCategories),_this.isLoading,_this.searchQuery,_this.selectedCategory,_this.errorMessage);
}

@override
String toString() {
  final _this = this as ProductState;
  return 'ProductState(products: ${_this.products}, allProducts: ${_this.allProducts}, combos: ${_this.combos}, availableCategories: ${_this.availableCategories}, isLoading: ${_this.isLoading}, searchQuery: ${_this.searchQuery}, selectedCategory: ${_this.selectedCategory}, errorMessage: ${_this.errorMessage})';
}


}

/// @nodoc
abstract mixin class $ProductStateCopyWith<$Res>  {
  factory $ProductStateCopyWith(ProductState value, $Res Function(ProductState) _then) = _$ProductStateCopyWithImpl;
@useResult
$Res call({
 List<Product> products, List<Product> allProducts, List<Combo> combos, List<String> availableCategories, bool isLoading, String searchQuery, String selectedCategory, String? errorMessage
});




}
/// @nodoc
class _$ProductStateCopyWithImpl<$Res>
    implements $ProductStateCopyWith<$Res> {
  _$ProductStateCopyWithImpl(this._self, this._then);

  final ProductState _self;
  final $Res Function(ProductState) _then;

/// Create a copy of ProductState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? products = null,Object? allProducts = null,Object? combos = null,Object? availableCategories = null,Object? isLoading = null,Object? searchQuery = null,Object? selectedCategory = null,Object? errorMessage = freezed,}) {
  return _then(ProductState(
products: null == products ? _self.products : products // ignore: cast_nullable_to_non_nullable
as List<Product>,allProducts: null == allProducts ? _self.allProducts : allProducts // ignore: cast_nullable_to_non_nullable
as List<Product>,combos: null == combos ? _self.combos : combos // ignore: cast_nullable_to_non_nullable
as List<Combo>,availableCategories: null == availableCategories ? _self.availableCategories : availableCategories // ignore: cast_nullable_to_non_nullable
as List<String>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,searchQuery: null == searchQuery ? _self.searchQuery : searchQuery // ignore: cast_nullable_to_non_nullable
as String,selectedCategory: null == selectedCategory ? _self.selectedCategory : selectedCategory // ignore: cast_nullable_to_non_nullable
as String,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProductState].
extension ProductStatePatterns on ProductState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProductState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProductState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProductState value)  $default,){
final _that = this;
switch (_that) {
case _ProductState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProductState value)?  $default,){
final _that = this;
switch (_that) {
case _ProductState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Product> products,  List<Product> allProducts,  List<Combo> combos,  List<String> availableCategories,  bool isLoading,  String searchQuery,  String selectedCategory,  String? errorMessage)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProductState() when $default != null:
return $default(_that.products,_that.allProducts,_that.combos,_that.availableCategories,_that.isLoading,_that.searchQuery,_that.selectedCategory,_that.errorMessage);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Product> products,  List<Product> allProducts,  List<Combo> combos,  List<String> availableCategories,  bool isLoading,  String searchQuery,  String selectedCategory,  String? errorMessage)  $default,) {final _that = this;
switch (_that) {
case _ProductState():
return $default(_that.products,_that.allProducts,_that.combos,_that.availableCategories,_that.isLoading,_that.searchQuery,_that.selectedCategory,_that.errorMessage);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Product> products,  List<Product> allProducts,  List<Combo> combos,  List<String> availableCategories,  bool isLoading,  String searchQuery,  String selectedCategory,  String? errorMessage)?  $default,) {final _that = this;
switch (_that) {
case _ProductState() when $default != null:
return $default(_that.products,_that.allProducts,_that.combos,_that.availableCategories,_that.isLoading,_that.searchQuery,_that.selectedCategory,_that.errorMessage);case _:
  return null;

}
}

}

/// @nodoc


class _ProductState extends ProductState {
  const _ProductState({ List<Product> products = const [],  List<Product> allProducts = const [],  List<Combo> combos = const [],  List<String> availableCategories = const [], this.isLoading = false, this.searchQuery = '', this.selectedCategory = 'Todas', this.errorMessage}): _products = products,_allProducts = allProducts,_combos = combos,_availableCategories = availableCategories,super._();
  

 final  List<Product> _products;
@override@JsonKey() List<Product> get products {
  if (_products is EqualUnmodifiableListView) return _products;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_products);
}

 final  List<Product> _allProducts;
@override@JsonKey() List<Product> get allProducts {
  if (_allProducts is EqualUnmodifiableListView) return _allProducts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allProducts);
}

 final  List<Combo> _combos;
@override@JsonKey() List<Combo> get combos {
  if (_combos is EqualUnmodifiableListView) return _combos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_combos);
}

 final  List<String> _availableCategories;
@override@JsonKey() List<String> get availableCategories {
  if (_availableCategories is EqualUnmodifiableListView) return _availableCategories;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_availableCategories);
}

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  String searchQuery;
@override@JsonKey() final  String selectedCategory;
@override final  String? errorMessage;

/// Create a copy of ProductState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProductStateCopyWith<_ProductState> get copyWith => __$ProductStateCopyWithImpl<_ProductState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProductState&&const DeepCollectionEquality().equals(other.products, _products)&&const DeepCollectionEquality().equals(other.allProducts, _allProducts)&&const DeepCollectionEquality().equals(other.combos, _combos)&&const DeepCollectionEquality().equals(other.availableCategories, _availableCategories)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.searchQuery, searchQuery) || other.searchQuery == searchQuery)&&(identical(other.selectedCategory, selectedCategory) || other.selectedCategory == selectedCategory)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_products),const DeepCollectionEquality().hash(_allProducts),const DeepCollectionEquality().hash(_combos),const DeepCollectionEquality().hash(_availableCategories),isLoading,searchQuery,selectedCategory,errorMessage);
}

@override
String toString() {
    return 'ProductState(products: $products, allProducts: $allProducts, combos: $combos, availableCategories: $availableCategories, isLoading: $isLoading, searchQuery: $searchQuery, selectedCategory: $selectedCategory, errorMessage: $errorMessage)';
}


}

/// @nodoc
abstract mixin class _$ProductStateCopyWith<$Res> implements $ProductStateCopyWith<$Res> {
  factory _$ProductStateCopyWith(_ProductState value, $Res Function(_ProductState) _then) = __$ProductStateCopyWithImpl;
@override @useResult
$Res call({
 List<Product> products, List<Product> allProducts, List<Combo> combos, List<String> availableCategories, bool isLoading, String searchQuery, String selectedCategory, String? errorMessage
});




}
/// @nodoc
class __$ProductStateCopyWithImpl<$Res>
    implements _$ProductStateCopyWith<$Res> {
  __$ProductStateCopyWithImpl(this._self, this._then);

  final _ProductState _self;
  final $Res Function(_ProductState) _then;

/// Create a copy of ProductState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? products = null,Object? allProducts = null,Object? combos = null,Object? availableCategories = null,Object? isLoading = null,Object? searchQuery = null,Object? selectedCategory = null,Object? errorMessage = freezed,}) {
  return _then(_ProductState(
products: null == products ? _self._products : products // ignore: cast_nullable_to_non_nullable
as List<Product>,allProducts: null == allProducts ? _self._allProducts : allProducts // ignore: cast_nullable_to_non_nullable
as List<Product>,combos: null == combos ? _self._combos : combos // ignore: cast_nullable_to_non_nullable
as List<Combo>,availableCategories: null == availableCategories ? _self._availableCategories : availableCategories // ignore: cast_nullable_to_non_nullable
as List<String>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,searchQuery: null == searchQuery ? _self.searchQuery : searchQuery // ignore: cast_nullable_to_non_nullable
as String,selectedCategory: null == selectedCategory ? _self.selectedCategory : selectedCategory // ignore: cast_nullable_to_non_nullable
as String,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
