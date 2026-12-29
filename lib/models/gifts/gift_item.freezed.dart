// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'gift_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GiftItem {

 String get giftId; String get name; int get priceStars; double get priceGram; int get totalStock; bool get isUpgradeable; String get editionNumber; bool get hasCloverBadge; bool get hasPickaxeBadge; int get modelCount; int get backdropCount; int get symbolCount;@ColorListConverter() List<Color> get backgroundGradient; List<String> get sampleModelNames; String? get releaseTag; bool get isPlaceholder;
/// Create a copy of GiftItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GiftItemCopyWith<GiftItem> get copyWith => _$GiftItemCopyWithImpl<GiftItem>(this as GiftItem, _$identity);

  /// Serializes this GiftItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GiftItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GiftItem&&(identical(other.giftId, _this.giftId) || other.giftId == _this.giftId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.priceStars, _this.priceStars) || other.priceStars == _this.priceStars)&&(identical(other.priceGram, _this.priceGram) || other.priceGram == _this.priceGram)&&(identical(other.totalStock, _this.totalStock) || other.totalStock == _this.totalStock)&&(identical(other.isUpgradeable, _this.isUpgradeable) || other.isUpgradeable == _this.isUpgradeable)&&(identical(other.editionNumber, _this.editionNumber) || other.editionNumber == _this.editionNumber)&&(identical(other.hasCloverBadge, _this.hasCloverBadge) || other.hasCloverBadge == _this.hasCloverBadge)&&(identical(other.hasPickaxeBadge, _this.hasPickaxeBadge) || other.hasPickaxeBadge == _this.hasPickaxeBadge)&&(identical(other.modelCount, _this.modelCount) || other.modelCount == _this.modelCount)&&(identical(other.backdropCount, _this.backdropCount) || other.backdropCount == _this.backdropCount)&&(identical(other.symbolCount, _this.symbolCount) || other.symbolCount == _this.symbolCount)&&const DeepCollectionEquality().equals(other.backgroundGradient, _this.backgroundGradient)&&const DeepCollectionEquality().equals(other.sampleModelNames, _this.sampleModelNames)&&(identical(other.releaseTag, _this.releaseTag) || other.releaseTag == _this.releaseTag)&&(identical(other.isPlaceholder, _this.isPlaceholder) || other.isPlaceholder == _this.isPlaceholder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GiftItem;
  return Object.hash(runtimeType,_this.giftId,_this.name,_this.priceStars,_this.priceGram,_this.totalStock,_this.isUpgradeable,_this.editionNumber,_this.hasCloverBadge,_this.hasPickaxeBadge,_this.modelCount,_this.backdropCount,_this.symbolCount,const DeepCollectionEquality().hash(_this.backgroundGradient),const DeepCollectionEquality().hash(_this.sampleModelNames),_this.releaseTag,_this.isPlaceholder);
}

@override
String toString() {
  final _this = this as GiftItem;
  return 'GiftItem(giftId: ${_this.giftId}, name: ${_this.name}, priceStars: ${_this.priceStars}, priceGram: ${_this.priceGram}, totalStock: ${_this.totalStock}, isUpgradeable: ${_this.isUpgradeable}, editionNumber: ${_this.editionNumber}, hasCloverBadge: ${_this.hasCloverBadge}, hasPickaxeBadge: ${_this.hasPickaxeBadge}, modelCount: ${_this.modelCount}, backdropCount: ${_this.backdropCount}, symbolCount: ${_this.symbolCount}, backgroundGradient: ${_this.backgroundGradient}, sampleModelNames: ${_this.sampleModelNames}, releaseTag: ${_this.releaseTag}, isPlaceholder: ${_this.isPlaceholder})';
}


}

/// @nodoc
abstract mixin class $GiftItemCopyWith<$Res>  {
  factory $GiftItemCopyWith(GiftItem value, $Res Function(GiftItem) _then) = _$GiftItemCopyWithImpl;
@useResult
$Res call({
 String giftId, String name, int priceStars, double priceGram, int totalStock, bool isUpgradeable, String editionNumber, bool hasCloverBadge, bool hasPickaxeBadge, int modelCount, int backdropCount, int symbolCount,@ColorListConverter() List<Color> backgroundGradient, List<String> sampleModelNames, String? releaseTag, bool isPlaceholder
});




}
/// @nodoc
class _$GiftItemCopyWithImpl<$Res>
    implements $GiftItemCopyWith<$Res> {
  _$GiftItemCopyWithImpl(this._self, this._then);

  final GiftItem _self;
  final $Res Function(GiftItem) _then;

/// Create a copy of GiftItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? giftId = null,Object? name = null,Object? priceStars = null,Object? priceGram = null,Object? totalStock = null,Object? isUpgradeable = null,Object? editionNumber = null,Object? hasCloverBadge = null,Object? hasPickaxeBadge = null,Object? modelCount = null,Object? backdropCount = null,Object? symbolCount = null,Object? backgroundGradient = null,Object? sampleModelNames = null,Object? releaseTag = freezed,Object? isPlaceholder = null,}) {
  return _then(GiftItem(
giftId: null == giftId ? _self.giftId : giftId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,priceStars: null == priceStars ? _self.priceStars : priceStars // ignore: cast_nullable_to_non_nullable
as int,priceGram: null == priceGram ? _self.priceGram : priceGram // ignore: cast_nullable_to_non_nullable
as double,totalStock: null == totalStock ? _self.totalStock : totalStock // ignore: cast_nullable_to_non_nullable
as int,isUpgradeable: null == isUpgradeable ? _self.isUpgradeable : isUpgradeable // ignore: cast_nullable_to_non_nullable
as bool,editionNumber: null == editionNumber ? _self.editionNumber : editionNumber // ignore: cast_nullable_to_non_nullable
as String,hasCloverBadge: null == hasCloverBadge ? _self.hasCloverBadge : hasCloverBadge // ignore: cast_nullable_to_non_nullable
as bool,hasPickaxeBadge: null == hasPickaxeBadge ? _self.hasPickaxeBadge : hasPickaxeBadge // ignore: cast_nullable_to_non_nullable
as bool,modelCount: null == modelCount ? _self.modelCount : modelCount // ignore: cast_nullable_to_non_nullable
as int,backdropCount: null == backdropCount ? _self.backdropCount : backdropCount // ignore: cast_nullable_to_non_nullable
as int,symbolCount: null == symbolCount ? _self.symbolCount : symbolCount // ignore: cast_nullable_to_non_nullable
as int,backgroundGradient: null == backgroundGradient ? _self.backgroundGradient : backgroundGradient // ignore: cast_nullable_to_non_nullable
as List<Color>,sampleModelNames: null == sampleModelNames ? _self.sampleModelNames : sampleModelNames // ignore: cast_nullable_to_non_nullable
as List<String>,releaseTag: freezed == releaseTag ? _self.releaseTag : releaseTag // ignore: cast_nullable_to_non_nullable
as String?,isPlaceholder: null == isPlaceholder ? _self.isPlaceholder : isPlaceholder // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [GiftItem].
extension GiftItemPatterns on GiftItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GiftItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GiftItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GiftItem value)  $default,){
final _that = this;
switch (_that) {
case _GiftItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GiftItem value)?  $default,){
final _that = this;
switch (_that) {
case _GiftItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String giftId,  String name,  int priceStars,  double priceGram,  int totalStock,  bool isUpgradeable,  String editionNumber,  bool hasCloverBadge,  bool hasPickaxeBadge,  int modelCount,  int backdropCount,  int symbolCount, @ColorListConverter()  List<Color> backgroundGradient,  List<String> sampleModelNames,  String? releaseTag,  bool isPlaceholder)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GiftItem() when $default != null:
return $default(_that.giftId,_that.name,_that.priceStars,_that.priceGram,_that.totalStock,_that.isUpgradeable,_that.editionNumber,_that.hasCloverBadge,_that.hasPickaxeBadge,_that.modelCount,_that.backdropCount,_that.symbolCount,_that.backgroundGradient,_that.sampleModelNames,_that.releaseTag,_that.isPlaceholder);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String giftId,  String name,  int priceStars,  double priceGram,  int totalStock,  bool isUpgradeable,  String editionNumber,  bool hasCloverBadge,  bool hasPickaxeBadge,  int modelCount,  int backdropCount,  int symbolCount, @ColorListConverter()  List<Color> backgroundGradient,  List<String> sampleModelNames,  String? releaseTag,  bool isPlaceholder)  $default,) {final _that = this;
switch (_that) {
case _GiftItem():
return $default(_that.giftId,_that.name,_that.priceStars,_that.priceGram,_that.totalStock,_that.isUpgradeable,_that.editionNumber,_that.hasCloverBadge,_that.hasPickaxeBadge,_that.modelCount,_that.backdropCount,_that.symbolCount,_that.backgroundGradient,_that.sampleModelNames,_that.releaseTag,_that.isPlaceholder);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String giftId,  String name,  int priceStars,  double priceGram,  int totalStock,  bool isUpgradeable,  String editionNumber,  bool hasCloverBadge,  bool hasPickaxeBadge,  int modelCount,  int backdropCount,  int symbolCount, @ColorListConverter()  List<Color> backgroundGradient,  List<String> sampleModelNames,  String? releaseTag,  bool isPlaceholder)?  $default,) {final _that = this;
switch (_that) {
case _GiftItem() when $default != null:
return $default(_that.giftId,_that.name,_that.priceStars,_that.priceGram,_that.totalStock,_that.isUpgradeable,_that.editionNumber,_that.hasCloverBadge,_that.hasPickaxeBadge,_that.modelCount,_that.backdropCount,_that.symbolCount,_that.backgroundGradient,_that.sampleModelNames,_that.releaseTag,_that.isPlaceholder);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GiftItem extends GiftItem {
  const _GiftItem({required this.giftId, required this.name, required this.priceStars, required this.priceGram, this.totalStock = 0, this.isUpgradeable = false, required this.editionNumber, this.hasCloverBadge = true, this.hasPickaxeBadge = true, this.modelCount = 1, this.backdropCount = 1, this.symbolCount = 1, @ColorListConverter()  List<Color> backgroundGradient = const [Color(0xFF2E384D), Color(0xFF1E2330)],  List<String> sampleModelNames = const [], this.releaseTag, this.isPlaceholder = false}): _backgroundGradient = backgroundGradient,_sampleModelNames = sampleModelNames,super._();
  factory _GiftItem.fromJson(Map<String, dynamic> json) => _$GiftItemFromJson(json);

@override final  String giftId;
@override final  String name;
@override final  int priceStars;
@override final  double priceGram;
@override@JsonKey() final  int totalStock;
@override@JsonKey() final  bool isUpgradeable;
@override final  String editionNumber;
@override@JsonKey() final  bool hasCloverBadge;
@override@JsonKey() final  bool hasPickaxeBadge;
@override@JsonKey() final  int modelCount;
@override@JsonKey() final  int backdropCount;
@override@JsonKey() final  int symbolCount;
 final  List<Color> _backgroundGradient;
@override@JsonKey()@ColorListConverter() List<Color> get backgroundGradient {
  if (_backgroundGradient is EqualUnmodifiableListView) return _backgroundGradient;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_backgroundGradient);
}

 final  List<String> _sampleModelNames;
@override@JsonKey() List<String> get sampleModelNames {
  if (_sampleModelNames is EqualUnmodifiableListView) return _sampleModelNames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sampleModelNames);
}

@override final  String? releaseTag;
@override@JsonKey() final  bool isPlaceholder;

/// Create a copy of GiftItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GiftItemCopyWith<_GiftItem> get copyWith => __$GiftItemCopyWithImpl<_GiftItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GiftItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GiftItem&&(identical(other.giftId, giftId) || other.giftId == giftId)&&(identical(other.name, name) || other.name == name)&&(identical(other.priceStars, priceStars) || other.priceStars == priceStars)&&(identical(other.priceGram, priceGram) || other.priceGram == priceGram)&&(identical(other.totalStock, totalStock) || other.totalStock == totalStock)&&(identical(other.isUpgradeable, isUpgradeable) || other.isUpgradeable == isUpgradeable)&&(identical(other.editionNumber, editionNumber) || other.editionNumber == editionNumber)&&(identical(other.hasCloverBadge, hasCloverBadge) || other.hasCloverBadge == hasCloverBadge)&&(identical(other.hasPickaxeBadge, hasPickaxeBadge) || other.hasPickaxeBadge == hasPickaxeBadge)&&(identical(other.modelCount, modelCount) || other.modelCount == modelCount)&&(identical(other.backdropCount, backdropCount) || other.backdropCount == backdropCount)&&(identical(other.symbolCount, symbolCount) || other.symbolCount == symbolCount)&&const DeepCollectionEquality().equals(other.backgroundGradient, _backgroundGradient)&&const DeepCollectionEquality().equals(other.sampleModelNames, _sampleModelNames)&&(identical(other.releaseTag, releaseTag) || other.releaseTag == releaseTag)&&(identical(other.isPlaceholder, isPlaceholder) || other.isPlaceholder == isPlaceholder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,giftId,name,priceStars,priceGram,totalStock,isUpgradeable,editionNumber,hasCloverBadge,hasPickaxeBadge,modelCount,backdropCount,symbolCount,const DeepCollectionEquality().hash(_backgroundGradient),const DeepCollectionEquality().hash(_sampleModelNames),releaseTag,isPlaceholder);
}

@override
String toString() {
    return 'GiftItem(giftId: $giftId, name: $name, priceStars: $priceStars, priceGram: $priceGram, totalStock: $totalStock, isUpgradeable: $isUpgradeable, editionNumber: $editionNumber, hasCloverBadge: $hasCloverBadge, hasPickaxeBadge: $hasPickaxeBadge, modelCount: $modelCount, backdropCount: $backdropCount, symbolCount: $symbolCount, backgroundGradient: $backgroundGradient, sampleModelNames: $sampleModelNames, releaseTag: $releaseTag, isPlaceholder: $isPlaceholder)';
}


}

/// @nodoc
abstract mixin class _$GiftItemCopyWith<$Res> implements $GiftItemCopyWith<$Res> {
  factory _$GiftItemCopyWith(_GiftItem value, $Res Function(_GiftItem) _then) = __$GiftItemCopyWithImpl;
@override @useResult
$Res call({
 String giftId, String name, int priceStars, double priceGram, int totalStock, bool isUpgradeable, String editionNumber, bool hasCloverBadge, bool hasPickaxeBadge, int modelCount, int backdropCount, int symbolCount,@ColorListConverter() List<Color> backgroundGradient, List<String> sampleModelNames, String? releaseTag, bool isPlaceholder
});




}
/// @nodoc
class __$GiftItemCopyWithImpl<$Res>
    implements _$GiftItemCopyWith<$Res> {
  __$GiftItemCopyWithImpl(this._self, this._then);

  final _GiftItem _self;
  final $Res Function(_GiftItem) _then;

/// Create a copy of GiftItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? giftId = null,Object? name = null,Object? priceStars = null,Object? priceGram = null,Object? totalStock = null,Object? isUpgradeable = null,Object? editionNumber = null,Object? hasCloverBadge = null,Object? hasPickaxeBadge = null,Object? modelCount = null,Object? backdropCount = null,Object? symbolCount = null,Object? backgroundGradient = null,Object? sampleModelNames = null,Object? releaseTag = freezed,Object? isPlaceholder = null,}) {
  return _then(_GiftItem(
giftId: null == giftId ? _self.giftId : giftId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,priceStars: null == priceStars ? _self.priceStars : priceStars // ignore: cast_nullable_to_non_nullable
as int,priceGram: null == priceGram ? _self.priceGram : priceGram // ignore: cast_nullable_to_non_nullable
as double,totalStock: null == totalStock ? _self.totalStock : totalStock // ignore: cast_nullable_to_non_nullable
as int,isUpgradeable: null == isUpgradeable ? _self.isUpgradeable : isUpgradeable // ignore: cast_nullable_to_non_nullable
as bool,editionNumber: null == editionNumber ? _self.editionNumber : editionNumber // ignore: cast_nullable_to_non_nullable
as String,hasCloverBadge: null == hasCloverBadge ? _self.hasCloverBadge : hasCloverBadge // ignore: cast_nullable_to_non_nullable
as bool,hasPickaxeBadge: null == hasPickaxeBadge ? _self.hasPickaxeBadge : hasPickaxeBadge // ignore: cast_nullable_to_non_nullable
as bool,modelCount: null == modelCount ? _self.modelCount : modelCount // ignore: cast_nullable_to_non_nullable
as int,backdropCount: null == backdropCount ? _self.backdropCount : backdropCount // ignore: cast_nullable_to_non_nullable
as int,symbolCount: null == symbolCount ? _self.symbolCount : symbolCount // ignore: cast_nullable_to_non_nullable
as int,backgroundGradient: null == backgroundGradient ? _self._backgroundGradient : backgroundGradient // ignore: cast_nullable_to_non_nullable
as List<Color>,sampleModelNames: null == sampleModelNames ? _self._sampleModelNames : sampleModelNames // ignore: cast_nullable_to_non_nullable
as List<String>,releaseTag: freezed == releaseTag ? _self.releaseTag : releaseTag // ignore: cast_nullable_to_non_nullable
as String?,isPlaceholder: null == isPlaceholder ? _self.isPlaceholder : isPlaceholder // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
