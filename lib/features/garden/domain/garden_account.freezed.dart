// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'garden_account.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GardenAccount {

/// Lifetime points, which set the level. A purchase leaves them alone.
 int get points; int get pointsSpent;/// The seed bag.
 Map<PlantKind, int> get seeds;/// The biomes as stored. [sizes] adds the free home.
 Map<GardenPlace, BiomeSize> get biomes;/// The ground of the first place.
 Biome get home;/// Birthday seeds that all mascots together have given so far.
 int get birthdaySeeds;/// Whether the user has had the first seed.
 bool get welcomed;/// The day of the last water, or empty before the first.
 String get wateredOn;/// Lifetime logged actions.
 Map<ActionCategory, int> get actionCounts;
/// Create a copy of GardenAccount
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GardenAccountCopyWith<GardenAccount> get copyWith => _$GardenAccountCopyWithImpl<GardenAccount>(this as GardenAccount, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GardenAccount;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GardenAccount&&(identical(other.points, _this.points) || other.points == _this.points)&&(identical(other.pointsSpent, _this.pointsSpent) || other.pointsSpent == _this.pointsSpent)&&const DeepCollectionEquality().equals(other.seeds, _this.seeds)&&const DeepCollectionEquality().equals(other.biomes, _this.biomes)&&(identical(other.home, _this.home) || other.home == _this.home)&&(identical(other.birthdaySeeds, _this.birthdaySeeds) || other.birthdaySeeds == _this.birthdaySeeds)&&(identical(other.welcomed, _this.welcomed) || other.welcomed == _this.welcomed)&&(identical(other.wateredOn, _this.wateredOn) || other.wateredOn == _this.wateredOn)&&const DeepCollectionEquality().equals(other.actionCounts, _this.actionCounts));
}


@override
int get hashCode {
  final _this = this as GardenAccount;
  return Object.hash(runtimeType,_this.points,_this.pointsSpent,const DeepCollectionEquality().hash(_this.seeds),const DeepCollectionEquality().hash(_this.biomes),_this.home,_this.birthdaySeeds,_this.welcomed,_this.wateredOn,const DeepCollectionEquality().hash(_this.actionCounts));
}

@override
String toString() {
  final _this = this as GardenAccount;
  return 'GardenAccount(points: ${_this.points}, pointsSpent: ${_this.pointsSpent}, seeds: ${_this.seeds}, biomes: ${_this.biomes}, home: ${_this.home}, birthdaySeeds: ${_this.birthdaySeeds}, welcomed: ${_this.welcomed}, wateredOn: ${_this.wateredOn}, actionCounts: ${_this.actionCounts})';
}


}

/// @nodoc
abstract mixin class $GardenAccountCopyWith<$Res>  {
  factory $GardenAccountCopyWith(GardenAccount value, $Res Function(GardenAccount) _then) = _$GardenAccountCopyWithImpl;
@useResult
$Res call({
 int points, int pointsSpent, Map<PlantKind, int> seeds, Map<GardenPlace, BiomeSize> biomes, Biome home, int birthdaySeeds, bool welcomed, String wateredOn, Map<ActionCategory, int> actionCounts
});




}
/// @nodoc
class _$GardenAccountCopyWithImpl<$Res>
    implements $GardenAccountCopyWith<$Res> {
  _$GardenAccountCopyWithImpl(this._self, this._then);

  final GardenAccount _self;
  final $Res Function(GardenAccount) _then;

/// Create a copy of GardenAccount
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? points = null,Object? pointsSpent = null,Object? seeds = null,Object? biomes = null,Object? home = null,Object? birthdaySeeds = null,Object? welcomed = null,Object? wateredOn = null,Object? actionCounts = null,}) {
  return _then(GardenAccount(
points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,pointsSpent: null == pointsSpent ? _self.pointsSpent : pointsSpent // ignore: cast_nullable_to_non_nullable
as int,seeds: null == seeds ? _self.seeds : seeds // ignore: cast_nullable_to_non_nullable
as Map<PlantKind, int>,biomes: null == biomes ? _self.biomes : biomes // ignore: cast_nullable_to_non_nullable
as Map<GardenPlace, BiomeSize>,home: null == home ? _self.home : home // ignore: cast_nullable_to_non_nullable
as Biome,birthdaySeeds: null == birthdaySeeds ? _self.birthdaySeeds : birthdaySeeds // ignore: cast_nullable_to_non_nullable
as int,welcomed: null == welcomed ? _self.welcomed : welcomed // ignore: cast_nullable_to_non_nullable
as bool,wateredOn: null == wateredOn ? _self.wateredOn : wateredOn // ignore: cast_nullable_to_non_nullable
as String,actionCounts: null == actionCounts ? _self.actionCounts : actionCounts // ignore: cast_nullable_to_non_nullable
as Map<ActionCategory, int>,
  ));
}

}


/// Adds pattern-matching-related methods to [GardenAccount].
extension GardenAccountPatterns on GardenAccount {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GardenAccount value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GardenAccount() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GardenAccount value)  $default,){
final _that = this;
switch (_that) {
case _GardenAccount():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GardenAccount value)?  $default,){
final _that = this;
switch (_that) {
case _GardenAccount() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int points,  int pointsSpent,  Map<PlantKind, int> seeds,  Map<GardenPlace, BiomeSize> biomes,  Biome home,  int birthdaySeeds,  bool welcomed,  String wateredOn,  Map<ActionCategory, int> actionCounts)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GardenAccount() when $default != null:
return $default(_that.points,_that.pointsSpent,_that.seeds,_that.biomes,_that.home,_that.birthdaySeeds,_that.welcomed,_that.wateredOn,_that.actionCounts);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int points,  int pointsSpent,  Map<PlantKind, int> seeds,  Map<GardenPlace, BiomeSize> biomes,  Biome home,  int birthdaySeeds,  bool welcomed,  String wateredOn,  Map<ActionCategory, int> actionCounts)  $default,) {final _that = this;
switch (_that) {
case _GardenAccount():
return $default(_that.points,_that.pointsSpent,_that.seeds,_that.biomes,_that.home,_that.birthdaySeeds,_that.welcomed,_that.wateredOn,_that.actionCounts);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int points,  int pointsSpent,  Map<PlantKind, int> seeds,  Map<GardenPlace, BiomeSize> biomes,  Biome home,  int birthdaySeeds,  bool welcomed,  String wateredOn,  Map<ActionCategory, int> actionCounts)?  $default,) {final _that = this;
switch (_that) {
case _GardenAccount() when $default != null:
return $default(_that.points,_that.pointsSpent,_that.seeds,_that.biomes,_that.home,_that.birthdaySeeds,_that.welcomed,_that.wateredOn,_that.actionCounts);case _:
  return null;

}
}

}

/// @nodoc


class _GardenAccount extends GardenAccount {
  const _GardenAccount({this.points = 0, this.pointsSpent = 0,  Map<PlantKind, int> seeds = const {},  Map<GardenPlace, BiomeSize> biomes = const {}, this.home = Biome.meadow, this.birthdaySeeds = 0, this.welcomed = false, this.wateredOn = '',  Map<ActionCategory, int> actionCounts = const {}}): _seeds = seeds,_biomes = biomes,_actionCounts = actionCounts,super._();
  

/// Lifetime points, which set the level. A purchase leaves them alone.
@override@JsonKey() final  int points;
@override@JsonKey() final  int pointsSpent;
/// The seed bag.
 final  Map<PlantKind, int> _seeds;
/// The seed bag.
@override@JsonKey() Map<PlantKind, int> get seeds {
  if (_seeds is EqualUnmodifiableMapView) return _seeds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_seeds);
}

/// The biomes as stored. [sizes] adds the free home.
 final  Map<GardenPlace, BiomeSize> _biomes;
/// The biomes as stored. [sizes] adds the free home.
@override@JsonKey() Map<GardenPlace, BiomeSize> get biomes {
  if (_biomes is EqualUnmodifiableMapView) return _biomes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_biomes);
}

/// The ground of the first place.
@override@JsonKey() final  Biome home;
/// Birthday seeds that all mascots together have given so far.
@override@JsonKey() final  int birthdaySeeds;
/// Whether the user has had the first seed.
@override@JsonKey() final  bool welcomed;
/// The day of the last water, or empty before the first.
@override@JsonKey() final  String wateredOn;
/// Lifetime logged actions.
 final  Map<ActionCategory, int> _actionCounts;
/// Lifetime logged actions.
@override@JsonKey() Map<ActionCategory, int> get actionCounts {
  if (_actionCounts is EqualUnmodifiableMapView) return _actionCounts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_actionCounts);
}


/// Create a copy of GardenAccount
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GardenAccountCopyWith<_GardenAccount> get copyWith => __$GardenAccountCopyWithImpl<_GardenAccount>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GardenAccount&&(identical(other.points, points) || other.points == points)&&(identical(other.pointsSpent, pointsSpent) || other.pointsSpent == pointsSpent)&&const DeepCollectionEquality().equals(other.seeds, _seeds)&&const DeepCollectionEquality().equals(other.biomes, _biomes)&&(identical(other.home, home) || other.home == home)&&(identical(other.birthdaySeeds, birthdaySeeds) || other.birthdaySeeds == birthdaySeeds)&&(identical(other.welcomed, welcomed) || other.welcomed == welcomed)&&(identical(other.wateredOn, wateredOn) || other.wateredOn == wateredOn)&&const DeepCollectionEquality().equals(other.actionCounts, _actionCounts));
}


@override
int get hashCode {
    return Object.hash(runtimeType,points,pointsSpent,const DeepCollectionEquality().hash(_seeds),const DeepCollectionEquality().hash(_biomes),home,birthdaySeeds,welcomed,wateredOn,const DeepCollectionEquality().hash(_actionCounts));
}

@override
String toString() {
    return 'GardenAccount(points: $points, pointsSpent: $pointsSpent, seeds: $seeds, biomes: $biomes, home: $home, birthdaySeeds: $birthdaySeeds, welcomed: $welcomed, wateredOn: $wateredOn, actionCounts: $actionCounts)';
}


}

/// @nodoc
abstract mixin class _$GardenAccountCopyWith<$Res> implements $GardenAccountCopyWith<$Res> {
  factory _$GardenAccountCopyWith(_GardenAccount value, $Res Function(_GardenAccount) _then) = __$GardenAccountCopyWithImpl;
@override @useResult
$Res call({
 int points, int pointsSpent, Map<PlantKind, int> seeds, Map<GardenPlace, BiomeSize> biomes, Biome home, int birthdaySeeds, bool welcomed, String wateredOn, Map<ActionCategory, int> actionCounts
});




}
/// @nodoc
class __$GardenAccountCopyWithImpl<$Res>
    implements _$GardenAccountCopyWith<$Res> {
  __$GardenAccountCopyWithImpl(this._self, this._then);

  final _GardenAccount _self;
  final $Res Function(_GardenAccount) _then;

/// Create a copy of GardenAccount
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? points = null,Object? pointsSpent = null,Object? seeds = null,Object? biomes = null,Object? home = null,Object? birthdaySeeds = null,Object? welcomed = null,Object? wateredOn = null,Object? actionCounts = null,}) {
  return _then(_GardenAccount(
points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,pointsSpent: null == pointsSpent ? _self.pointsSpent : pointsSpent // ignore: cast_nullable_to_non_nullable
as int,seeds: null == seeds ? _self._seeds : seeds // ignore: cast_nullable_to_non_nullable
as Map<PlantKind, int>,biomes: null == biomes ? _self._biomes : biomes // ignore: cast_nullable_to_non_nullable
as Map<GardenPlace, BiomeSize>,home: null == home ? _self.home : home // ignore: cast_nullable_to_non_nullable
as Biome,birthdaySeeds: null == birthdaySeeds ? _self.birthdaySeeds : birthdaySeeds // ignore: cast_nullable_to_non_nullable
as int,welcomed: null == welcomed ? _self.welcomed : welcomed // ignore: cast_nullable_to_non_nullable
as bool,wateredOn: null == wateredOn ? _self.wateredOn : wateredOn // ignore: cast_nullable_to_non_nullable
as String,actionCounts: null == actionCounts ? _self._actionCounts : actionCounts // ignore: cast_nullable_to_non_nullable
as Map<ActionCategory, int>,
  ));
}


}

// dart format on
