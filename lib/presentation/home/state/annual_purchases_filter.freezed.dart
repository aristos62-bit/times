// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'annual_purchases_filter.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AnnualPurchasesFilter {

 int? get supplierId; int? get categoryId; int? get subCategoryId; int? get itemGroupId;
/// Create a copy of AnnualPurchasesFilter
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AnnualPurchasesFilterCopyWith<AnnualPurchasesFilter> get copyWith => _$AnnualPurchasesFilterCopyWithImpl<AnnualPurchasesFilter>(this as AnnualPurchasesFilter, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AnnualPurchasesFilter;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AnnualPurchasesFilter&&(identical(other.supplierId, _this.supplierId) || other.supplierId == _this.supplierId)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.subCategoryId, _this.subCategoryId) || other.subCategoryId == _this.subCategoryId)&&(identical(other.itemGroupId, _this.itemGroupId) || other.itemGroupId == _this.itemGroupId));
}


@override
int get hashCode {
  final _this = this as AnnualPurchasesFilter;
  return Object.hash(runtimeType,_this.supplierId,_this.categoryId,_this.subCategoryId,_this.itemGroupId);
}

@override
String toString() {
  final _this = this as AnnualPurchasesFilter;
  return 'AnnualPurchasesFilter(supplierId: ${_this.supplierId}, categoryId: ${_this.categoryId}, subCategoryId: ${_this.subCategoryId}, itemGroupId: ${_this.itemGroupId})';
}


}

/// @nodoc
abstract mixin class $AnnualPurchasesFilterCopyWith<$Res>  {
  factory $AnnualPurchasesFilterCopyWith(AnnualPurchasesFilter value, $Res Function(AnnualPurchasesFilter) _then) = _$AnnualPurchasesFilterCopyWithImpl;
@useResult
$Res call({
 int? supplierId, int? categoryId, int? subCategoryId, int? itemGroupId
});




}
/// @nodoc
class _$AnnualPurchasesFilterCopyWithImpl<$Res>
    implements $AnnualPurchasesFilterCopyWith<$Res> {
  _$AnnualPurchasesFilterCopyWithImpl(this._self, this._then);

  final AnnualPurchasesFilter _self;
  final $Res Function(AnnualPurchasesFilter) _then;

/// Create a copy of AnnualPurchasesFilter
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? supplierId = freezed,Object? categoryId = freezed,Object? subCategoryId = freezed,Object? itemGroupId = freezed,}) {
  return _then(AnnualPurchasesFilter(
supplierId: freezed == supplierId ? _self.supplierId : supplierId // ignore: cast_nullable_to_non_nullable
as int?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as int?,subCategoryId: freezed == subCategoryId ? _self.subCategoryId : subCategoryId // ignore: cast_nullable_to_non_nullable
as int?,itemGroupId: freezed == itemGroupId ? _self.itemGroupId : itemGroupId // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [AnnualPurchasesFilter].
extension AnnualPurchasesFilterPatterns on AnnualPurchasesFilter {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AnnualPurchasesFilter value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AnnualPurchasesFilter() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AnnualPurchasesFilter value)  $default,){
final _that = this;
switch (_that) {
case _AnnualPurchasesFilter():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AnnualPurchasesFilter value)?  $default,){
final _that = this;
switch (_that) {
case _AnnualPurchasesFilter() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? supplierId,  int? categoryId,  int? subCategoryId,  int? itemGroupId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AnnualPurchasesFilter() when $default != null:
return $default(_that.supplierId,_that.categoryId,_that.subCategoryId,_that.itemGroupId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? supplierId,  int? categoryId,  int? subCategoryId,  int? itemGroupId)  $default,) {final _that = this;
switch (_that) {
case _AnnualPurchasesFilter():
return $default(_that.supplierId,_that.categoryId,_that.subCategoryId,_that.itemGroupId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? supplierId,  int? categoryId,  int? subCategoryId,  int? itemGroupId)?  $default,) {final _that = this;
switch (_that) {
case _AnnualPurchasesFilter() when $default != null:
return $default(_that.supplierId,_that.categoryId,_that.subCategoryId,_that.itemGroupId);case _:
  return null;

}
}

}

/// @nodoc


class _AnnualPurchasesFilter extends AnnualPurchasesFilter {
  const _AnnualPurchasesFilter({this.supplierId, this.categoryId, this.subCategoryId, this.itemGroupId}): super._();
  

@override final  int? supplierId;
@override final  int? categoryId;
@override final  int? subCategoryId;
@override final  int? itemGroupId;

/// Create a copy of AnnualPurchasesFilter
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AnnualPurchasesFilterCopyWith<_AnnualPurchasesFilter> get copyWith => __$AnnualPurchasesFilterCopyWithImpl<_AnnualPurchasesFilter>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AnnualPurchasesFilter&&(identical(other.supplierId, supplierId) || other.supplierId == supplierId)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.subCategoryId, subCategoryId) || other.subCategoryId == subCategoryId)&&(identical(other.itemGroupId, itemGroupId) || other.itemGroupId == itemGroupId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,supplierId,categoryId,subCategoryId,itemGroupId);
}

@override
String toString() {
    return 'AnnualPurchasesFilter(supplierId: $supplierId, categoryId: $categoryId, subCategoryId: $subCategoryId, itemGroupId: $itemGroupId)';
}


}

/// @nodoc
abstract mixin class _$AnnualPurchasesFilterCopyWith<$Res> implements $AnnualPurchasesFilterCopyWith<$Res> {
  factory _$AnnualPurchasesFilterCopyWith(_AnnualPurchasesFilter value, $Res Function(_AnnualPurchasesFilter) _then) = __$AnnualPurchasesFilterCopyWithImpl;
@override @useResult
$Res call({
 int? supplierId, int? categoryId, int? subCategoryId, int? itemGroupId
});




}
/// @nodoc
class __$AnnualPurchasesFilterCopyWithImpl<$Res>
    implements _$AnnualPurchasesFilterCopyWith<$Res> {
  __$AnnualPurchasesFilterCopyWithImpl(this._self, this._then);

  final _AnnualPurchasesFilter _self;
  final $Res Function(_AnnualPurchasesFilter) _then;

/// Create a copy of AnnualPurchasesFilter
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? supplierId = freezed,Object? categoryId = freezed,Object? subCategoryId = freezed,Object? itemGroupId = freezed,}) {
  return _then(_AnnualPurchasesFilter(
supplierId: freezed == supplierId ? _self.supplierId : supplierId // ignore: cast_nullable_to_non_nullable
as int?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as int?,subCategoryId: freezed == subCategoryId ? _self.subCategoryId : subCategoryId // ignore: cast_nullable_to_non_nullable
as int?,itemGroupId: freezed == itemGroupId ? _self.itemGroupId : itemGroupId // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
