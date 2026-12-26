// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'food_item_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FoodItem {

 String get id; String get group; String get nameEn; String get nameJa; String get nameEs; double get kgCo2ePerKg; List<ServingPreset> get servings; List<String> get searchTermsEn; List<String> get searchTermsJa; List<String> get searchTermsEs;/// What a less familiar food is and where it comes from. Empty for
/// foods that need no introduction.
 String get about; String get aboutJa; String get aboutEs; String get calculationNotes; String get calculationNotesJa; String get calculationNotesEs; List<EmissionSource> get sources; String get weightBasis; String get entryMode; String get defaultServingId;/// System boundary of the value: 1 is the dataset's cradle-to-retail
/// boundary, including values derived from it; 2 is any other.
 int get sourceTier; String? get tieGroup;/// This item's mean over its median, from the source or derived from
/// it. Null when no median is published, which counts as 1.
///
/// The calculator re-totals each meal on medians (mean / ratio) and
/// names no winner that loses or ties there.
 double? get statisticRatio;/// The published median itself, for a median of zero or below that
/// a positive ratio cannot express. Takes precedence over the ratio.
 double? get medianKgCo2ePerKg;
/// Create a copy of FoodItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodItemCopyWith<FoodItem> get copyWith => _$FoodItemCopyWithImpl<FoodItem>(this as FoodItem, _$identity);

  /// Serializes this FoodItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FoodItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.group, _this.group) || other.group == _this.group)&&(identical(other.nameEn, _this.nameEn) || other.nameEn == _this.nameEn)&&(identical(other.nameJa, _this.nameJa) || other.nameJa == _this.nameJa)&&(identical(other.nameEs, _this.nameEs) || other.nameEs == _this.nameEs)&&(identical(other.kgCo2ePerKg, _this.kgCo2ePerKg) || other.kgCo2ePerKg == _this.kgCo2ePerKg)&&const DeepCollectionEquality().equals(other.servings, _this.servings)&&const DeepCollectionEquality().equals(other.searchTermsEn, _this.searchTermsEn)&&const DeepCollectionEquality().equals(other.searchTermsJa, _this.searchTermsJa)&&const DeepCollectionEquality().equals(other.searchTermsEs, _this.searchTermsEs)&&(identical(other.about, _this.about) || other.about == _this.about)&&(identical(other.aboutJa, _this.aboutJa) || other.aboutJa == _this.aboutJa)&&(identical(other.aboutEs, _this.aboutEs) || other.aboutEs == _this.aboutEs)&&(identical(other.calculationNotes, _this.calculationNotes) || other.calculationNotes == _this.calculationNotes)&&(identical(other.calculationNotesJa, _this.calculationNotesJa) || other.calculationNotesJa == _this.calculationNotesJa)&&(identical(other.calculationNotesEs, _this.calculationNotesEs) || other.calculationNotesEs == _this.calculationNotesEs)&&const DeepCollectionEquality().equals(other.sources, _this.sources)&&(identical(other.weightBasis, _this.weightBasis) || other.weightBasis == _this.weightBasis)&&(identical(other.entryMode, _this.entryMode) || other.entryMode == _this.entryMode)&&(identical(other.defaultServingId, _this.defaultServingId) || other.defaultServingId == _this.defaultServingId)&&(identical(other.sourceTier, _this.sourceTier) || other.sourceTier == _this.sourceTier)&&(identical(other.tieGroup, _this.tieGroup) || other.tieGroup == _this.tieGroup)&&(identical(other.statisticRatio, _this.statisticRatio) || other.statisticRatio == _this.statisticRatio)&&(identical(other.medianKgCo2ePerKg, _this.medianKgCo2ePerKg) || other.medianKgCo2ePerKg == _this.medianKgCo2ePerKg));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FoodItem;
  return Object.hashAll([runtimeType,_this.id,_this.group,_this.nameEn,_this.nameJa,_this.nameEs,_this.kgCo2ePerKg,const DeepCollectionEquality().hash(_this.servings),const DeepCollectionEquality().hash(_this.searchTermsEn),const DeepCollectionEquality().hash(_this.searchTermsJa),const DeepCollectionEquality().hash(_this.searchTermsEs),_this.about,_this.aboutJa,_this.aboutEs,_this.calculationNotes,_this.calculationNotesJa,_this.calculationNotesEs,const DeepCollectionEquality().hash(_this.sources),_this.weightBasis,_this.entryMode,_this.defaultServingId,_this.sourceTier,_this.tieGroup,_this.statisticRatio,_this.medianKgCo2ePerKg]);
}

@override
String toString() {
  final _this = this as FoodItem;
  return 'FoodItem(id: ${_this.id}, group: ${_this.group}, nameEn: ${_this.nameEn}, nameJa: ${_this.nameJa}, nameEs: ${_this.nameEs}, kgCo2ePerKg: ${_this.kgCo2ePerKg}, servings: ${_this.servings}, searchTermsEn: ${_this.searchTermsEn}, searchTermsJa: ${_this.searchTermsJa}, searchTermsEs: ${_this.searchTermsEs}, about: ${_this.about}, aboutJa: ${_this.aboutJa}, aboutEs: ${_this.aboutEs}, calculationNotes: ${_this.calculationNotes}, calculationNotesJa: ${_this.calculationNotesJa}, calculationNotesEs: ${_this.calculationNotesEs}, sources: ${_this.sources}, weightBasis: ${_this.weightBasis}, entryMode: ${_this.entryMode}, defaultServingId: ${_this.defaultServingId}, sourceTier: ${_this.sourceTier}, tieGroup: ${_this.tieGroup}, statisticRatio: ${_this.statisticRatio}, medianKgCo2ePerKg: ${_this.medianKgCo2ePerKg})';
}


}

/// @nodoc
abstract mixin class $FoodItemCopyWith<$Res>  {
  factory $FoodItemCopyWith(FoodItem value, $Res Function(FoodItem) _then) = _$FoodItemCopyWithImpl;
@useResult
$Res call({
 String id, String group, String nameEn, String nameJa, String nameEs, double kgCo2ePerKg, List<ServingPreset> servings, List<String> searchTermsEn, List<String> searchTermsJa, List<String> searchTermsEs, String about, String aboutJa, String aboutEs, String calculationNotes, String calculationNotesJa, String calculationNotesEs, List<EmissionSource> sources, String weightBasis, String entryMode, String defaultServingId, int sourceTier, String? tieGroup, double? statisticRatio, double? medianKgCo2ePerKg
});




}
/// @nodoc
class _$FoodItemCopyWithImpl<$Res>
    implements $FoodItemCopyWith<$Res> {
  _$FoodItemCopyWithImpl(this._self, this._then);

  final FoodItem _self;
  final $Res Function(FoodItem) _then;

/// Create a copy of FoodItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? group = null,Object? nameEn = null,Object? nameJa = null,Object? nameEs = null,Object? kgCo2ePerKg = null,Object? servings = null,Object? searchTermsEn = null,Object? searchTermsJa = null,Object? searchTermsEs = null,Object? about = null,Object? aboutJa = null,Object? aboutEs = null,Object? calculationNotes = null,Object? calculationNotesJa = null,Object? calculationNotesEs = null,Object? sources = null,Object? weightBasis = null,Object? entryMode = null,Object? defaultServingId = null,Object? sourceTier = null,Object? tieGroup = freezed,Object? statisticRatio = freezed,Object? medianKgCo2ePerKg = freezed,}) {
  return _then(FoodItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,group: null == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as String,nameEn: null == nameEn ? _self.nameEn : nameEn // ignore: cast_nullable_to_non_nullable
as String,nameJa: null == nameJa ? _self.nameJa : nameJa // ignore: cast_nullable_to_non_nullable
as String,nameEs: null == nameEs ? _self.nameEs : nameEs // ignore: cast_nullable_to_non_nullable
as String,kgCo2ePerKg: null == kgCo2ePerKg ? _self.kgCo2ePerKg : kgCo2ePerKg // ignore: cast_nullable_to_non_nullable
as double,servings: null == servings ? _self.servings : servings // ignore: cast_nullable_to_non_nullable
as List<ServingPreset>,searchTermsEn: null == searchTermsEn ? _self.searchTermsEn : searchTermsEn // ignore: cast_nullable_to_non_nullable
as List<String>,searchTermsJa: null == searchTermsJa ? _self.searchTermsJa : searchTermsJa // ignore: cast_nullable_to_non_nullable
as List<String>,searchTermsEs: null == searchTermsEs ? _self.searchTermsEs : searchTermsEs // ignore: cast_nullable_to_non_nullable
as List<String>,about: null == about ? _self.about : about // ignore: cast_nullable_to_non_nullable
as String,aboutJa: null == aboutJa ? _self.aboutJa : aboutJa // ignore: cast_nullable_to_non_nullable
as String,aboutEs: null == aboutEs ? _self.aboutEs : aboutEs // ignore: cast_nullable_to_non_nullable
as String,calculationNotes: null == calculationNotes ? _self.calculationNotes : calculationNotes // ignore: cast_nullable_to_non_nullable
as String,calculationNotesJa: null == calculationNotesJa ? _self.calculationNotesJa : calculationNotesJa // ignore: cast_nullable_to_non_nullable
as String,calculationNotesEs: null == calculationNotesEs ? _self.calculationNotesEs : calculationNotesEs // ignore: cast_nullable_to_non_nullable
as String,sources: null == sources ? _self.sources : sources // ignore: cast_nullable_to_non_nullable
as List<EmissionSource>,weightBasis: null == weightBasis ? _self.weightBasis : weightBasis // ignore: cast_nullable_to_non_nullable
as String,entryMode: null == entryMode ? _self.entryMode : entryMode // ignore: cast_nullable_to_non_nullable
as String,defaultServingId: null == defaultServingId ? _self.defaultServingId : defaultServingId // ignore: cast_nullable_to_non_nullable
as String,sourceTier: null == sourceTier ? _self.sourceTier : sourceTier // ignore: cast_nullable_to_non_nullable
as int,tieGroup: freezed == tieGroup ? _self.tieGroup : tieGroup // ignore: cast_nullable_to_non_nullable
as String?,statisticRatio: freezed == statisticRatio ? _self.statisticRatio : statisticRatio // ignore: cast_nullable_to_non_nullable
as double?,medianKgCo2ePerKg: freezed == medianKgCo2ePerKg ? _self.medianKgCo2ePerKg : medianKgCo2ePerKg // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [FoodItem].
extension FoodItemPatterns on FoodItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FoodItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FoodItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FoodItem value)  $default,){
final _that = this;
switch (_that) {
case _FoodItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FoodItem value)?  $default,){
final _that = this;
switch (_that) {
case _FoodItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String group,  String nameEn,  String nameJa,  String nameEs,  double kgCo2ePerKg,  List<ServingPreset> servings,  List<String> searchTermsEn,  List<String> searchTermsJa,  List<String> searchTermsEs,  String about,  String aboutJa,  String aboutEs,  String calculationNotes,  String calculationNotesJa,  String calculationNotesEs,  List<EmissionSource> sources,  String weightBasis,  String entryMode,  String defaultServingId,  int sourceTier,  String? tieGroup,  double? statisticRatio,  double? medianKgCo2ePerKg)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FoodItem() when $default != null:
return $default(_that.id,_that.group,_that.nameEn,_that.nameJa,_that.nameEs,_that.kgCo2ePerKg,_that.servings,_that.searchTermsEn,_that.searchTermsJa,_that.searchTermsEs,_that.about,_that.aboutJa,_that.aboutEs,_that.calculationNotes,_that.calculationNotesJa,_that.calculationNotesEs,_that.sources,_that.weightBasis,_that.entryMode,_that.defaultServingId,_that.sourceTier,_that.tieGroup,_that.statisticRatio,_that.medianKgCo2ePerKg);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String group,  String nameEn,  String nameJa,  String nameEs,  double kgCo2ePerKg,  List<ServingPreset> servings,  List<String> searchTermsEn,  List<String> searchTermsJa,  List<String> searchTermsEs,  String about,  String aboutJa,  String aboutEs,  String calculationNotes,  String calculationNotesJa,  String calculationNotesEs,  List<EmissionSource> sources,  String weightBasis,  String entryMode,  String defaultServingId,  int sourceTier,  String? tieGroup,  double? statisticRatio,  double? medianKgCo2ePerKg)  $default,) {final _that = this;
switch (_that) {
case _FoodItem():
return $default(_that.id,_that.group,_that.nameEn,_that.nameJa,_that.nameEs,_that.kgCo2ePerKg,_that.servings,_that.searchTermsEn,_that.searchTermsJa,_that.searchTermsEs,_that.about,_that.aboutJa,_that.aboutEs,_that.calculationNotes,_that.calculationNotesJa,_that.calculationNotesEs,_that.sources,_that.weightBasis,_that.entryMode,_that.defaultServingId,_that.sourceTier,_that.tieGroup,_that.statisticRatio,_that.medianKgCo2ePerKg);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String group,  String nameEn,  String nameJa,  String nameEs,  double kgCo2ePerKg,  List<ServingPreset> servings,  List<String> searchTermsEn,  List<String> searchTermsJa,  List<String> searchTermsEs,  String about,  String aboutJa,  String aboutEs,  String calculationNotes,  String calculationNotesJa,  String calculationNotesEs,  List<EmissionSource> sources,  String weightBasis,  String entryMode,  String defaultServingId,  int sourceTier,  String? tieGroup,  double? statisticRatio,  double? medianKgCo2ePerKg)?  $default,) {final _that = this;
switch (_that) {
case _FoodItem() when $default != null:
return $default(_that.id,_that.group,_that.nameEn,_that.nameJa,_that.nameEs,_that.kgCo2ePerKg,_that.servings,_that.searchTermsEn,_that.searchTermsJa,_that.searchTermsEs,_that.about,_that.aboutJa,_that.aboutEs,_that.calculationNotes,_that.calculationNotesJa,_that.calculationNotesEs,_that.sources,_that.weightBasis,_that.entryMode,_that.defaultServingId,_that.sourceTier,_that.tieGroup,_that.statisticRatio,_that.medianKgCo2ePerKg);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _FoodItem extends FoodItem {
  const _FoodItem({required this.id, required this.group, required this.nameEn, required this.nameJa, required this.nameEs, required this.kgCo2ePerKg,  List<ServingPreset> servings = const [],  List<String> searchTermsEn = const [],  List<String> searchTermsJa = const [],  List<String> searchTermsEs = const [], this.about = '', this.aboutJa = '', this.aboutEs = '', this.calculationNotes = '', this.calculationNotesJa = '', this.calculationNotesEs = '',  List<EmissionSource> sources = const [], this.weightBasis = 'as_purchased', this.entryMode = 'grams', this.defaultServingId = '', this.sourceTier = 1, this.tieGroup, this.statisticRatio, this.medianKgCo2ePerKg}): _servings = servings,_searchTermsEn = searchTermsEn,_searchTermsJa = searchTermsJa,_searchTermsEs = searchTermsEs,_sources = sources,super._();
  factory _FoodItem.fromJson(Map<String, dynamic> json) => _$FoodItemFromJson(json);

@override final  String id;
@override final  String group;
@override final  String nameEn;
@override final  String nameJa;
@override final  String nameEs;
@override final  double kgCo2ePerKg;
 final  List<ServingPreset> _servings;
@override@JsonKey() List<ServingPreset> get servings {
  if (_servings is EqualUnmodifiableListView) return _servings;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_servings);
}

 final  List<String> _searchTermsEn;
@override@JsonKey() List<String> get searchTermsEn {
  if (_searchTermsEn is EqualUnmodifiableListView) return _searchTermsEn;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_searchTermsEn);
}

 final  List<String> _searchTermsJa;
@override@JsonKey() List<String> get searchTermsJa {
  if (_searchTermsJa is EqualUnmodifiableListView) return _searchTermsJa;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_searchTermsJa);
}

 final  List<String> _searchTermsEs;
@override@JsonKey() List<String> get searchTermsEs {
  if (_searchTermsEs is EqualUnmodifiableListView) return _searchTermsEs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_searchTermsEs);
}

/// What a less familiar food is and where it comes from. Empty for
/// foods that need no introduction.
@override@JsonKey() final  String about;
@override@JsonKey() final  String aboutJa;
@override@JsonKey() final  String aboutEs;
@override@JsonKey() final  String calculationNotes;
@override@JsonKey() final  String calculationNotesJa;
@override@JsonKey() final  String calculationNotesEs;
 final  List<EmissionSource> _sources;
@override@JsonKey() List<EmissionSource> get sources {
  if (_sources is EqualUnmodifiableListView) return _sources;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sources);
}

@override@JsonKey() final  String weightBasis;
@override@JsonKey() final  String entryMode;
@override@JsonKey() final  String defaultServingId;
/// System boundary of the value: 1 is the dataset's cradle-to-retail
/// boundary, including values derived from it; 2 is any other.
@override@JsonKey() final  int sourceTier;
@override final  String? tieGroup;
/// This item's mean over its median, from the source or derived from
/// it. Null when no median is published, which counts as 1.
///
/// The calculator re-totals each meal on medians (mean / ratio) and
/// names no winner that loses or ties there.
@override final  double? statisticRatio;
/// The published median itself, for a median of zero or below that
/// a positive ratio cannot express. Takes precedence over the ratio.
@override final  double? medianKgCo2ePerKg;

/// Create a copy of FoodItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FoodItemCopyWith<_FoodItem> get copyWith => __$FoodItemCopyWithImpl<_FoodItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FoodItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FoodItem&&(identical(other.id, id) || other.id == id)&&(identical(other.group, group) || other.group == group)&&(identical(other.nameEn, nameEn) || other.nameEn == nameEn)&&(identical(other.nameJa, nameJa) || other.nameJa == nameJa)&&(identical(other.nameEs, nameEs) || other.nameEs == nameEs)&&(identical(other.kgCo2ePerKg, kgCo2ePerKg) || other.kgCo2ePerKg == kgCo2ePerKg)&&const DeepCollectionEquality().equals(other.servings, _servings)&&const DeepCollectionEquality().equals(other.searchTermsEn, _searchTermsEn)&&const DeepCollectionEquality().equals(other.searchTermsJa, _searchTermsJa)&&const DeepCollectionEquality().equals(other.searchTermsEs, _searchTermsEs)&&(identical(other.about, about) || other.about == about)&&(identical(other.aboutJa, aboutJa) || other.aboutJa == aboutJa)&&(identical(other.aboutEs, aboutEs) || other.aboutEs == aboutEs)&&(identical(other.calculationNotes, calculationNotes) || other.calculationNotes == calculationNotes)&&(identical(other.calculationNotesJa, calculationNotesJa) || other.calculationNotesJa == calculationNotesJa)&&(identical(other.calculationNotesEs, calculationNotesEs) || other.calculationNotesEs == calculationNotesEs)&&const DeepCollectionEquality().equals(other.sources, _sources)&&(identical(other.weightBasis, weightBasis) || other.weightBasis == weightBasis)&&(identical(other.entryMode, entryMode) || other.entryMode == entryMode)&&(identical(other.defaultServingId, defaultServingId) || other.defaultServingId == defaultServingId)&&(identical(other.sourceTier, sourceTier) || other.sourceTier == sourceTier)&&(identical(other.tieGroup, tieGroup) || other.tieGroup == tieGroup)&&(identical(other.statisticRatio, statisticRatio) || other.statisticRatio == statisticRatio)&&(identical(other.medianKgCo2ePerKg, medianKgCo2ePerKg) || other.medianKgCo2ePerKg == medianKgCo2ePerKg));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,group,nameEn,nameJa,nameEs,kgCo2ePerKg,const DeepCollectionEquality().hash(_servings),const DeepCollectionEquality().hash(_searchTermsEn),const DeepCollectionEquality().hash(_searchTermsJa),const DeepCollectionEquality().hash(_searchTermsEs),about,aboutJa,aboutEs,calculationNotes,calculationNotesJa,calculationNotesEs,const DeepCollectionEquality().hash(_sources),weightBasis,entryMode,defaultServingId,sourceTier,tieGroup,statisticRatio,medianKgCo2ePerKg]);
}

@override
String toString() {
    return 'FoodItem(id: $id, group: $group, nameEn: $nameEn, nameJa: $nameJa, nameEs: $nameEs, kgCo2ePerKg: $kgCo2ePerKg, servings: $servings, searchTermsEn: $searchTermsEn, searchTermsJa: $searchTermsJa, searchTermsEs: $searchTermsEs, about: $about, aboutJa: $aboutJa, aboutEs: $aboutEs, calculationNotes: $calculationNotes, calculationNotesJa: $calculationNotesJa, calculationNotesEs: $calculationNotesEs, sources: $sources, weightBasis: $weightBasis, entryMode: $entryMode, defaultServingId: $defaultServingId, sourceTier: $sourceTier, tieGroup: $tieGroup, statisticRatio: $statisticRatio, medianKgCo2ePerKg: $medianKgCo2ePerKg)';
}


}

/// @nodoc
abstract mixin class _$FoodItemCopyWith<$Res> implements $FoodItemCopyWith<$Res> {
  factory _$FoodItemCopyWith(_FoodItem value, $Res Function(_FoodItem) _then) = __$FoodItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String group, String nameEn, String nameJa, String nameEs, double kgCo2ePerKg, List<ServingPreset> servings, List<String> searchTermsEn, List<String> searchTermsJa, List<String> searchTermsEs, String about, String aboutJa, String aboutEs, String calculationNotes, String calculationNotesJa, String calculationNotesEs, List<EmissionSource> sources, String weightBasis, String entryMode, String defaultServingId, int sourceTier, String? tieGroup, double? statisticRatio, double? medianKgCo2ePerKg
});




}
/// @nodoc
class __$FoodItemCopyWithImpl<$Res>
    implements _$FoodItemCopyWith<$Res> {
  __$FoodItemCopyWithImpl(this._self, this._then);

  final _FoodItem _self;
  final $Res Function(_FoodItem) _then;

/// Create a copy of FoodItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? group = null,Object? nameEn = null,Object? nameJa = null,Object? nameEs = null,Object? kgCo2ePerKg = null,Object? servings = null,Object? searchTermsEn = null,Object? searchTermsJa = null,Object? searchTermsEs = null,Object? about = null,Object? aboutJa = null,Object? aboutEs = null,Object? calculationNotes = null,Object? calculationNotesJa = null,Object? calculationNotesEs = null,Object? sources = null,Object? weightBasis = null,Object? entryMode = null,Object? defaultServingId = null,Object? sourceTier = null,Object? tieGroup = freezed,Object? statisticRatio = freezed,Object? medianKgCo2ePerKg = freezed,}) {
  return _then(_FoodItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,group: null == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as String,nameEn: null == nameEn ? _self.nameEn : nameEn // ignore: cast_nullable_to_non_nullable
as String,nameJa: null == nameJa ? _self.nameJa : nameJa // ignore: cast_nullable_to_non_nullable
as String,nameEs: null == nameEs ? _self.nameEs : nameEs // ignore: cast_nullable_to_non_nullable
as String,kgCo2ePerKg: null == kgCo2ePerKg ? _self.kgCo2ePerKg : kgCo2ePerKg // ignore: cast_nullable_to_non_nullable
as double,servings: null == servings ? _self._servings : servings // ignore: cast_nullable_to_non_nullable
as List<ServingPreset>,searchTermsEn: null == searchTermsEn ? _self._searchTermsEn : searchTermsEn // ignore: cast_nullable_to_non_nullable
as List<String>,searchTermsJa: null == searchTermsJa ? _self._searchTermsJa : searchTermsJa // ignore: cast_nullable_to_non_nullable
as List<String>,searchTermsEs: null == searchTermsEs ? _self._searchTermsEs : searchTermsEs // ignore: cast_nullable_to_non_nullable
as List<String>,about: null == about ? _self.about : about // ignore: cast_nullable_to_non_nullable
as String,aboutJa: null == aboutJa ? _self.aboutJa : aboutJa // ignore: cast_nullable_to_non_nullable
as String,aboutEs: null == aboutEs ? _self.aboutEs : aboutEs // ignore: cast_nullable_to_non_nullable
as String,calculationNotes: null == calculationNotes ? _self.calculationNotes : calculationNotes // ignore: cast_nullable_to_non_nullable
as String,calculationNotesJa: null == calculationNotesJa ? _self.calculationNotesJa : calculationNotesJa // ignore: cast_nullable_to_non_nullable
as String,calculationNotesEs: null == calculationNotesEs ? _self.calculationNotesEs : calculationNotesEs // ignore: cast_nullable_to_non_nullable
as String,sources: null == sources ? _self._sources : sources // ignore: cast_nullable_to_non_nullable
as List<EmissionSource>,weightBasis: null == weightBasis ? _self.weightBasis : weightBasis // ignore: cast_nullable_to_non_nullable
as String,entryMode: null == entryMode ? _self.entryMode : entryMode // ignore: cast_nullable_to_non_nullable
as String,defaultServingId: null == defaultServingId ? _self.defaultServingId : defaultServingId // ignore: cast_nullable_to_non_nullable
as String,sourceTier: null == sourceTier ? _self.sourceTier : sourceTier // ignore: cast_nullable_to_non_nullable
as int,tieGroup: freezed == tieGroup ? _self.tieGroup : tieGroup // ignore: cast_nullable_to_non_nullable
as String?,statisticRatio: freezed == statisticRatio ? _self.statisticRatio : statisticRatio // ignore: cast_nullable_to_non_nullable
as double?,medianKgCo2ePerKg: freezed == medianKgCo2ePerKg ? _self.medianKgCo2ePerKg : medianKgCo2ePerKg // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}

// dart format on
