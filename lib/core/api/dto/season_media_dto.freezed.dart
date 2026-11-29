// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'season_media_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SeasonDriverPortraitDto {

 String get driverId; String get constructorId; String get mediaId;
/// Create a copy of SeasonDriverPortraitDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SeasonDriverPortraitDtoCopyWith<SeasonDriverPortraitDto> get copyWith => _$SeasonDriverPortraitDtoCopyWithImpl<SeasonDriverPortraitDto>(this as SeasonDriverPortraitDto, _$identity);

  /// Serializes this SeasonDriverPortraitDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SeasonDriverPortraitDto&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.constructorId, constructorId) || other.constructorId == constructorId)&&(identical(other.mediaId, mediaId) || other.mediaId == mediaId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,driverId,constructorId,mediaId);

@override
String toString() {
  return 'SeasonDriverPortraitDto(driverId: $driverId, constructorId: $constructorId, mediaId: $mediaId)';
}


}

/// @nodoc
abstract mixin class $SeasonDriverPortraitDtoCopyWith<$Res>  {
  factory $SeasonDriverPortraitDtoCopyWith(SeasonDriverPortraitDto value, $Res Function(SeasonDriverPortraitDto) _then) = _$SeasonDriverPortraitDtoCopyWithImpl;
@useResult
$Res call({
 String driverId, String constructorId, String mediaId
});




}
/// @nodoc
class _$SeasonDriverPortraitDtoCopyWithImpl<$Res>
    implements $SeasonDriverPortraitDtoCopyWith<$Res> {
  _$SeasonDriverPortraitDtoCopyWithImpl(this._self, this._then);

  final SeasonDriverPortraitDto _self;
  final $Res Function(SeasonDriverPortraitDto) _then;

/// Create a copy of SeasonDriverPortraitDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? driverId = null,Object? constructorId = null,Object? mediaId = null,}) {
  return _then(_self.copyWith(
driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,constructorId: null == constructorId ? _self.constructorId : constructorId // ignore: cast_nullable_to_non_nullable
as String,mediaId: null == mediaId ? _self.mediaId : mediaId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SeasonDriverPortraitDto].
extension SeasonDriverPortraitDtoPatterns on SeasonDriverPortraitDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SeasonDriverPortraitDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SeasonDriverPortraitDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SeasonDriverPortraitDto value)  $default,){
final _that = this;
switch (_that) {
case _SeasonDriverPortraitDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SeasonDriverPortraitDto value)?  $default,){
final _that = this;
switch (_that) {
case _SeasonDriverPortraitDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String driverId,  String constructorId,  String mediaId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SeasonDriverPortraitDto() when $default != null:
return $default(_that.driverId,_that.constructorId,_that.mediaId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String driverId,  String constructorId,  String mediaId)  $default,) {final _that = this;
switch (_that) {
case _SeasonDriverPortraitDto():
return $default(_that.driverId,_that.constructorId,_that.mediaId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String driverId,  String constructorId,  String mediaId)?  $default,) {final _that = this;
switch (_that) {
case _SeasonDriverPortraitDto() when $default != null:
return $default(_that.driverId,_that.constructorId,_that.mediaId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SeasonDriverPortraitDto implements SeasonDriverPortraitDto {
  const _SeasonDriverPortraitDto({required this.driverId, required this.constructorId, required this.mediaId});
  factory _SeasonDriverPortraitDto.fromJson(Map<String, dynamic> json) => _$SeasonDriverPortraitDtoFromJson(json);

@override final  String driverId;
@override final  String constructorId;
@override final  String mediaId;

/// Create a copy of SeasonDriverPortraitDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SeasonDriverPortraitDtoCopyWith<_SeasonDriverPortraitDto> get copyWith => __$SeasonDriverPortraitDtoCopyWithImpl<_SeasonDriverPortraitDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SeasonDriverPortraitDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SeasonDriverPortraitDto&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.constructorId, constructorId) || other.constructorId == constructorId)&&(identical(other.mediaId, mediaId) || other.mediaId == mediaId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,driverId,constructorId,mediaId);

@override
String toString() {
  return 'SeasonDriverPortraitDto(driverId: $driverId, constructorId: $constructorId, mediaId: $mediaId)';
}


}

/// @nodoc
abstract mixin class _$SeasonDriverPortraitDtoCopyWith<$Res> implements $SeasonDriverPortraitDtoCopyWith<$Res> {
  factory _$SeasonDriverPortraitDtoCopyWith(_SeasonDriverPortraitDto value, $Res Function(_SeasonDriverPortraitDto) _then) = __$SeasonDriverPortraitDtoCopyWithImpl;
@override @useResult
$Res call({
 String driverId, String constructorId, String mediaId
});




}
/// @nodoc
class __$SeasonDriverPortraitDtoCopyWithImpl<$Res>
    implements _$SeasonDriverPortraitDtoCopyWith<$Res> {
  __$SeasonDriverPortraitDtoCopyWithImpl(this._self, this._then);

  final _SeasonDriverPortraitDto _self;
  final $Res Function(_SeasonDriverPortraitDto) _then;

/// Create a copy of SeasonDriverPortraitDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? driverId = null,Object? constructorId = null,Object? mediaId = null,}) {
  return _then(_SeasonDriverPortraitDto(
driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,constructorId: null == constructorId ? _self.constructorId : constructorId // ignore: cast_nullable_to_non_nullable
as String,mediaId: null == mediaId ? _self.mediaId : mediaId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SeasonConstructorMediaDto {

 String get constructorId; String get mediaId;
/// Create a copy of SeasonConstructorMediaDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SeasonConstructorMediaDtoCopyWith<SeasonConstructorMediaDto> get copyWith => _$SeasonConstructorMediaDtoCopyWithImpl<SeasonConstructorMediaDto>(this as SeasonConstructorMediaDto, _$identity);

  /// Serializes this SeasonConstructorMediaDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SeasonConstructorMediaDto&&(identical(other.constructorId, constructorId) || other.constructorId == constructorId)&&(identical(other.mediaId, mediaId) || other.mediaId == mediaId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,constructorId,mediaId);

@override
String toString() {
  return 'SeasonConstructorMediaDto(constructorId: $constructorId, mediaId: $mediaId)';
}


}

/// @nodoc
abstract mixin class $SeasonConstructorMediaDtoCopyWith<$Res>  {
  factory $SeasonConstructorMediaDtoCopyWith(SeasonConstructorMediaDto value, $Res Function(SeasonConstructorMediaDto) _then) = _$SeasonConstructorMediaDtoCopyWithImpl;
@useResult
$Res call({
 String constructorId, String mediaId
});




}
/// @nodoc
class _$SeasonConstructorMediaDtoCopyWithImpl<$Res>
    implements $SeasonConstructorMediaDtoCopyWith<$Res> {
  _$SeasonConstructorMediaDtoCopyWithImpl(this._self, this._then);

  final SeasonConstructorMediaDto _self;
  final $Res Function(SeasonConstructorMediaDto) _then;

/// Create a copy of SeasonConstructorMediaDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? constructorId = null,Object? mediaId = null,}) {
  return _then(_self.copyWith(
constructorId: null == constructorId ? _self.constructorId : constructorId // ignore: cast_nullable_to_non_nullable
as String,mediaId: null == mediaId ? _self.mediaId : mediaId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SeasonConstructorMediaDto].
extension SeasonConstructorMediaDtoPatterns on SeasonConstructorMediaDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SeasonConstructorMediaDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SeasonConstructorMediaDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SeasonConstructorMediaDto value)  $default,){
final _that = this;
switch (_that) {
case _SeasonConstructorMediaDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SeasonConstructorMediaDto value)?  $default,){
final _that = this;
switch (_that) {
case _SeasonConstructorMediaDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String constructorId,  String mediaId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SeasonConstructorMediaDto() when $default != null:
return $default(_that.constructorId,_that.mediaId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String constructorId,  String mediaId)  $default,) {final _that = this;
switch (_that) {
case _SeasonConstructorMediaDto():
return $default(_that.constructorId,_that.mediaId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String constructorId,  String mediaId)?  $default,) {final _that = this;
switch (_that) {
case _SeasonConstructorMediaDto() when $default != null:
return $default(_that.constructorId,_that.mediaId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SeasonConstructorMediaDto implements SeasonConstructorMediaDto {
  const _SeasonConstructorMediaDto({required this.constructorId, required this.mediaId});
  factory _SeasonConstructorMediaDto.fromJson(Map<String, dynamic> json) => _$SeasonConstructorMediaDtoFromJson(json);

@override final  String constructorId;
@override final  String mediaId;

/// Create a copy of SeasonConstructorMediaDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SeasonConstructorMediaDtoCopyWith<_SeasonConstructorMediaDto> get copyWith => __$SeasonConstructorMediaDtoCopyWithImpl<_SeasonConstructorMediaDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SeasonConstructorMediaDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SeasonConstructorMediaDto&&(identical(other.constructorId, constructorId) || other.constructorId == constructorId)&&(identical(other.mediaId, mediaId) || other.mediaId == mediaId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,constructorId,mediaId);

@override
String toString() {
  return 'SeasonConstructorMediaDto(constructorId: $constructorId, mediaId: $mediaId)';
}


}

/// @nodoc
abstract mixin class _$SeasonConstructorMediaDtoCopyWith<$Res> implements $SeasonConstructorMediaDtoCopyWith<$Res> {
  factory _$SeasonConstructorMediaDtoCopyWith(_SeasonConstructorMediaDto value, $Res Function(_SeasonConstructorMediaDto) _then) = __$SeasonConstructorMediaDtoCopyWithImpl;
@override @useResult
$Res call({
 String constructorId, String mediaId
});




}
/// @nodoc
class __$SeasonConstructorMediaDtoCopyWithImpl<$Res>
    implements _$SeasonConstructorMediaDtoCopyWith<$Res> {
  __$SeasonConstructorMediaDtoCopyWithImpl(this._self, this._then);

  final _SeasonConstructorMediaDto _self;
  final $Res Function(_SeasonConstructorMediaDto) _then;

/// Create a copy of SeasonConstructorMediaDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? constructorId = null,Object? mediaId = null,}) {
  return _then(_SeasonConstructorMediaDto(
constructorId: null == constructorId ? _self.constructorId : constructorId // ignore: cast_nullable_to_non_nullable
as String,mediaId: null == mediaId ? _self.mediaId : mediaId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SeasonGrandPrixLayoutDto {

 int get round; String get circuitId; String get mediaId;
/// Create a copy of SeasonGrandPrixLayoutDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SeasonGrandPrixLayoutDtoCopyWith<SeasonGrandPrixLayoutDto> get copyWith => _$SeasonGrandPrixLayoutDtoCopyWithImpl<SeasonGrandPrixLayoutDto>(this as SeasonGrandPrixLayoutDto, _$identity);

  /// Serializes this SeasonGrandPrixLayoutDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SeasonGrandPrixLayoutDto&&(identical(other.round, round) || other.round == round)&&(identical(other.circuitId, circuitId) || other.circuitId == circuitId)&&(identical(other.mediaId, mediaId) || other.mediaId == mediaId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,round,circuitId,mediaId);

@override
String toString() {
  return 'SeasonGrandPrixLayoutDto(round: $round, circuitId: $circuitId, mediaId: $mediaId)';
}


}

/// @nodoc
abstract mixin class $SeasonGrandPrixLayoutDtoCopyWith<$Res>  {
  factory $SeasonGrandPrixLayoutDtoCopyWith(SeasonGrandPrixLayoutDto value, $Res Function(SeasonGrandPrixLayoutDto) _then) = _$SeasonGrandPrixLayoutDtoCopyWithImpl;
@useResult
$Res call({
 int round, String circuitId, String mediaId
});




}
/// @nodoc
class _$SeasonGrandPrixLayoutDtoCopyWithImpl<$Res>
    implements $SeasonGrandPrixLayoutDtoCopyWith<$Res> {
  _$SeasonGrandPrixLayoutDtoCopyWithImpl(this._self, this._then);

  final SeasonGrandPrixLayoutDto _self;
  final $Res Function(SeasonGrandPrixLayoutDto) _then;

/// Create a copy of SeasonGrandPrixLayoutDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? round = null,Object? circuitId = null,Object? mediaId = null,}) {
  return _then(_self.copyWith(
round: null == round ? _self.round : round // ignore: cast_nullable_to_non_nullable
as int,circuitId: null == circuitId ? _self.circuitId : circuitId // ignore: cast_nullable_to_non_nullable
as String,mediaId: null == mediaId ? _self.mediaId : mediaId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SeasonGrandPrixLayoutDto].
extension SeasonGrandPrixLayoutDtoPatterns on SeasonGrandPrixLayoutDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SeasonGrandPrixLayoutDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SeasonGrandPrixLayoutDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SeasonGrandPrixLayoutDto value)  $default,){
final _that = this;
switch (_that) {
case _SeasonGrandPrixLayoutDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SeasonGrandPrixLayoutDto value)?  $default,){
final _that = this;
switch (_that) {
case _SeasonGrandPrixLayoutDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int round,  String circuitId,  String mediaId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SeasonGrandPrixLayoutDto() when $default != null:
return $default(_that.round,_that.circuitId,_that.mediaId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int round,  String circuitId,  String mediaId)  $default,) {final _that = this;
switch (_that) {
case _SeasonGrandPrixLayoutDto():
return $default(_that.round,_that.circuitId,_that.mediaId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int round,  String circuitId,  String mediaId)?  $default,) {final _that = this;
switch (_that) {
case _SeasonGrandPrixLayoutDto() when $default != null:
return $default(_that.round,_that.circuitId,_that.mediaId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SeasonGrandPrixLayoutDto implements SeasonGrandPrixLayoutDto {
  const _SeasonGrandPrixLayoutDto({required this.round, required this.circuitId, required this.mediaId});
  factory _SeasonGrandPrixLayoutDto.fromJson(Map<String, dynamic> json) => _$SeasonGrandPrixLayoutDtoFromJson(json);

@override final  int round;
@override final  String circuitId;
@override final  String mediaId;

/// Create a copy of SeasonGrandPrixLayoutDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SeasonGrandPrixLayoutDtoCopyWith<_SeasonGrandPrixLayoutDto> get copyWith => __$SeasonGrandPrixLayoutDtoCopyWithImpl<_SeasonGrandPrixLayoutDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SeasonGrandPrixLayoutDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SeasonGrandPrixLayoutDto&&(identical(other.round, round) || other.round == round)&&(identical(other.circuitId, circuitId) || other.circuitId == circuitId)&&(identical(other.mediaId, mediaId) || other.mediaId == mediaId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,round,circuitId,mediaId);

@override
String toString() {
  return 'SeasonGrandPrixLayoutDto(round: $round, circuitId: $circuitId, mediaId: $mediaId)';
}


}

/// @nodoc
abstract mixin class _$SeasonGrandPrixLayoutDtoCopyWith<$Res> implements $SeasonGrandPrixLayoutDtoCopyWith<$Res> {
  factory _$SeasonGrandPrixLayoutDtoCopyWith(_SeasonGrandPrixLayoutDto value, $Res Function(_SeasonGrandPrixLayoutDto) _then) = __$SeasonGrandPrixLayoutDtoCopyWithImpl;
@override @useResult
$Res call({
 int round, String circuitId, String mediaId
});




}
/// @nodoc
class __$SeasonGrandPrixLayoutDtoCopyWithImpl<$Res>
    implements _$SeasonGrandPrixLayoutDtoCopyWith<$Res> {
  __$SeasonGrandPrixLayoutDtoCopyWithImpl(this._self, this._then);

  final _SeasonGrandPrixLayoutDto _self;
  final $Res Function(_SeasonGrandPrixLayoutDto) _then;

/// Create a copy of SeasonGrandPrixLayoutDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? round = null,Object? circuitId = null,Object? mediaId = null,}) {
  return _then(_SeasonGrandPrixLayoutDto(
round: null == round ? _self.round : round // ignore: cast_nullable_to_non_nullable
as int,circuitId: null == circuitId ? _self.circuitId : circuitId // ignore: cast_nullable_to_non_nullable
as String,mediaId: null == mediaId ? _self.mediaId : mediaId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SeasonMediaCatalogDto {

 int get season; String? get catalogVersion; List<MediaAssetDto> get assets; List<SeasonDriverPortraitDto> get driverPortraits; List<SeasonConstructorMediaDto> get constructorCars; List<SeasonConstructorMediaDto> get constructorLogos; List<SeasonGrandPrixLayoutDto> get grandPrixLayouts;
/// Create a copy of SeasonMediaCatalogDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SeasonMediaCatalogDtoCopyWith<SeasonMediaCatalogDto> get copyWith => _$SeasonMediaCatalogDtoCopyWithImpl<SeasonMediaCatalogDto>(this as SeasonMediaCatalogDto, _$identity);

  /// Serializes this SeasonMediaCatalogDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SeasonMediaCatalogDto&&(identical(other.season, season) || other.season == season)&&(identical(other.catalogVersion, catalogVersion) || other.catalogVersion == catalogVersion)&&const DeepCollectionEquality().equals(other.assets, assets)&&const DeepCollectionEquality().equals(other.driverPortraits, driverPortraits)&&const DeepCollectionEquality().equals(other.constructorCars, constructorCars)&&const DeepCollectionEquality().equals(other.constructorLogos, constructorLogos)&&const DeepCollectionEquality().equals(other.grandPrixLayouts, grandPrixLayouts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,season,catalogVersion,const DeepCollectionEquality().hash(assets),const DeepCollectionEquality().hash(driverPortraits),const DeepCollectionEquality().hash(constructorCars),const DeepCollectionEquality().hash(constructorLogos),const DeepCollectionEquality().hash(grandPrixLayouts));

@override
String toString() {
  return 'SeasonMediaCatalogDto(season: $season, catalogVersion: $catalogVersion, assets: $assets, driverPortraits: $driverPortraits, constructorCars: $constructorCars, constructorLogos: $constructorLogos, grandPrixLayouts: $grandPrixLayouts)';
}


}

/// @nodoc
abstract mixin class $SeasonMediaCatalogDtoCopyWith<$Res>  {
  factory $SeasonMediaCatalogDtoCopyWith(SeasonMediaCatalogDto value, $Res Function(SeasonMediaCatalogDto) _then) = _$SeasonMediaCatalogDtoCopyWithImpl;
@useResult
$Res call({
 int season, String? catalogVersion, List<MediaAssetDto> assets, List<SeasonDriverPortraitDto> driverPortraits, List<SeasonConstructorMediaDto> constructorCars, List<SeasonConstructorMediaDto> constructorLogos, List<SeasonGrandPrixLayoutDto> grandPrixLayouts
});




}
/// @nodoc
class _$SeasonMediaCatalogDtoCopyWithImpl<$Res>
    implements $SeasonMediaCatalogDtoCopyWith<$Res> {
  _$SeasonMediaCatalogDtoCopyWithImpl(this._self, this._then);

  final SeasonMediaCatalogDto _self;
  final $Res Function(SeasonMediaCatalogDto) _then;

/// Create a copy of SeasonMediaCatalogDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? season = null,Object? catalogVersion = freezed,Object? assets = null,Object? driverPortraits = null,Object? constructorCars = null,Object? constructorLogos = null,Object? grandPrixLayouts = null,}) {
  return _then(_self.copyWith(
season: null == season ? _self.season : season // ignore: cast_nullable_to_non_nullable
as int,catalogVersion: freezed == catalogVersion ? _self.catalogVersion : catalogVersion // ignore: cast_nullable_to_non_nullable
as String?,assets: null == assets ? _self.assets : assets // ignore: cast_nullable_to_non_nullable
as List<MediaAssetDto>,driverPortraits: null == driverPortraits ? _self.driverPortraits : driverPortraits // ignore: cast_nullable_to_non_nullable
as List<SeasonDriverPortraitDto>,constructorCars: null == constructorCars ? _self.constructorCars : constructorCars // ignore: cast_nullable_to_non_nullable
as List<SeasonConstructorMediaDto>,constructorLogos: null == constructorLogos ? _self.constructorLogos : constructorLogos // ignore: cast_nullable_to_non_nullable
as List<SeasonConstructorMediaDto>,grandPrixLayouts: null == grandPrixLayouts ? _self.grandPrixLayouts : grandPrixLayouts // ignore: cast_nullable_to_non_nullable
as List<SeasonGrandPrixLayoutDto>,
  ));
}

}


/// Adds pattern-matching-related methods to [SeasonMediaCatalogDto].
extension SeasonMediaCatalogDtoPatterns on SeasonMediaCatalogDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SeasonMediaCatalogDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SeasonMediaCatalogDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SeasonMediaCatalogDto value)  $default,){
final _that = this;
switch (_that) {
case _SeasonMediaCatalogDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SeasonMediaCatalogDto value)?  $default,){
final _that = this;
switch (_that) {
case _SeasonMediaCatalogDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int season,  String? catalogVersion,  List<MediaAssetDto> assets,  List<SeasonDriverPortraitDto> driverPortraits,  List<SeasonConstructorMediaDto> constructorCars,  List<SeasonConstructorMediaDto> constructorLogos,  List<SeasonGrandPrixLayoutDto> grandPrixLayouts)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SeasonMediaCatalogDto() when $default != null:
return $default(_that.season,_that.catalogVersion,_that.assets,_that.driverPortraits,_that.constructorCars,_that.constructorLogos,_that.grandPrixLayouts);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int season,  String? catalogVersion,  List<MediaAssetDto> assets,  List<SeasonDriverPortraitDto> driverPortraits,  List<SeasonConstructorMediaDto> constructorCars,  List<SeasonConstructorMediaDto> constructorLogos,  List<SeasonGrandPrixLayoutDto> grandPrixLayouts)  $default,) {final _that = this;
switch (_that) {
case _SeasonMediaCatalogDto():
return $default(_that.season,_that.catalogVersion,_that.assets,_that.driverPortraits,_that.constructorCars,_that.constructorLogos,_that.grandPrixLayouts);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int season,  String? catalogVersion,  List<MediaAssetDto> assets,  List<SeasonDriverPortraitDto> driverPortraits,  List<SeasonConstructorMediaDto> constructorCars,  List<SeasonConstructorMediaDto> constructorLogos,  List<SeasonGrandPrixLayoutDto> grandPrixLayouts)?  $default,) {final _that = this;
switch (_that) {
case _SeasonMediaCatalogDto() when $default != null:
return $default(_that.season,_that.catalogVersion,_that.assets,_that.driverPortraits,_that.constructorCars,_that.constructorLogos,_that.grandPrixLayouts);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SeasonMediaCatalogDto implements SeasonMediaCatalogDto {
  const _SeasonMediaCatalogDto({required this.season, this.catalogVersion, required final  List<MediaAssetDto> assets, required final  List<SeasonDriverPortraitDto> driverPortraits, required final  List<SeasonConstructorMediaDto> constructorCars, required final  List<SeasonConstructorMediaDto> constructorLogos, required final  List<SeasonGrandPrixLayoutDto> grandPrixLayouts}): _assets = assets,_driverPortraits = driverPortraits,_constructorCars = constructorCars,_constructorLogos = constructorLogos,_grandPrixLayouts = grandPrixLayouts;
  factory _SeasonMediaCatalogDto.fromJson(Map<String, dynamic> json) => _$SeasonMediaCatalogDtoFromJson(json);

@override final  int season;
@override final  String? catalogVersion;
 final  List<MediaAssetDto> _assets;
@override List<MediaAssetDto> get assets {
  if (_assets is EqualUnmodifiableListView) return _assets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_assets);
}

 final  List<SeasonDriverPortraitDto> _driverPortraits;
@override List<SeasonDriverPortraitDto> get driverPortraits {
  if (_driverPortraits is EqualUnmodifiableListView) return _driverPortraits;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_driverPortraits);
}

 final  List<SeasonConstructorMediaDto> _constructorCars;
@override List<SeasonConstructorMediaDto> get constructorCars {
  if (_constructorCars is EqualUnmodifiableListView) return _constructorCars;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_constructorCars);
}

 final  List<SeasonConstructorMediaDto> _constructorLogos;
@override List<SeasonConstructorMediaDto> get constructorLogos {
  if (_constructorLogos is EqualUnmodifiableListView) return _constructorLogos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_constructorLogos);
}

 final  List<SeasonGrandPrixLayoutDto> _grandPrixLayouts;
@override List<SeasonGrandPrixLayoutDto> get grandPrixLayouts {
  if (_grandPrixLayouts is EqualUnmodifiableListView) return _grandPrixLayouts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_grandPrixLayouts);
}


/// Create a copy of SeasonMediaCatalogDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SeasonMediaCatalogDtoCopyWith<_SeasonMediaCatalogDto> get copyWith => __$SeasonMediaCatalogDtoCopyWithImpl<_SeasonMediaCatalogDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SeasonMediaCatalogDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SeasonMediaCatalogDto&&(identical(other.season, season) || other.season == season)&&(identical(other.catalogVersion, catalogVersion) || other.catalogVersion == catalogVersion)&&const DeepCollectionEquality().equals(other._assets, _assets)&&const DeepCollectionEquality().equals(other._driverPortraits, _driverPortraits)&&const DeepCollectionEquality().equals(other._constructorCars, _constructorCars)&&const DeepCollectionEquality().equals(other._constructorLogos, _constructorLogos)&&const DeepCollectionEquality().equals(other._grandPrixLayouts, _grandPrixLayouts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,season,catalogVersion,const DeepCollectionEquality().hash(_assets),const DeepCollectionEquality().hash(_driverPortraits),const DeepCollectionEquality().hash(_constructorCars),const DeepCollectionEquality().hash(_constructorLogos),const DeepCollectionEquality().hash(_grandPrixLayouts));

@override
String toString() {
  return 'SeasonMediaCatalogDto(season: $season, catalogVersion: $catalogVersion, assets: $assets, driverPortraits: $driverPortraits, constructorCars: $constructorCars, constructorLogos: $constructorLogos, grandPrixLayouts: $grandPrixLayouts)';
}


}

/// @nodoc
abstract mixin class _$SeasonMediaCatalogDtoCopyWith<$Res> implements $SeasonMediaCatalogDtoCopyWith<$Res> {
  factory _$SeasonMediaCatalogDtoCopyWith(_SeasonMediaCatalogDto value, $Res Function(_SeasonMediaCatalogDto) _then) = __$SeasonMediaCatalogDtoCopyWithImpl;
@override @useResult
$Res call({
 int season, String? catalogVersion, List<MediaAssetDto> assets, List<SeasonDriverPortraitDto> driverPortraits, List<SeasonConstructorMediaDto> constructorCars, List<SeasonConstructorMediaDto> constructorLogos, List<SeasonGrandPrixLayoutDto> grandPrixLayouts
});




}
/// @nodoc
class __$SeasonMediaCatalogDtoCopyWithImpl<$Res>
    implements _$SeasonMediaCatalogDtoCopyWith<$Res> {
  __$SeasonMediaCatalogDtoCopyWithImpl(this._self, this._then);

  final _SeasonMediaCatalogDto _self;
  final $Res Function(_SeasonMediaCatalogDto) _then;

/// Create a copy of SeasonMediaCatalogDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? season = null,Object? catalogVersion = freezed,Object? assets = null,Object? driverPortraits = null,Object? constructorCars = null,Object? constructorLogos = null,Object? grandPrixLayouts = null,}) {
  return _then(_SeasonMediaCatalogDto(
season: null == season ? _self.season : season // ignore: cast_nullable_to_non_nullable
as int,catalogVersion: freezed == catalogVersion ? _self.catalogVersion : catalogVersion // ignore: cast_nullable_to_non_nullable
as String?,assets: null == assets ? _self._assets : assets // ignore: cast_nullable_to_non_nullable
as List<MediaAssetDto>,driverPortraits: null == driverPortraits ? _self._driverPortraits : driverPortraits // ignore: cast_nullable_to_non_nullable
as List<SeasonDriverPortraitDto>,constructorCars: null == constructorCars ? _self._constructorCars : constructorCars // ignore: cast_nullable_to_non_nullable
as List<SeasonConstructorMediaDto>,constructorLogos: null == constructorLogos ? _self._constructorLogos : constructorLogos // ignore: cast_nullable_to_non_nullable
as List<SeasonConstructorMediaDto>,grandPrixLayouts: null == grandPrixLayouts ? _self._grandPrixLayouts : grandPrixLayouts // ignore: cast_nullable_to_non_nullable
as List<SeasonGrandPrixLayoutDto>,
  ));
}


}

// dart format on
