// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'word_box.dart';

// **************************************************************************
// IsarEmbeddedGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types, experimental_member_use

const WordBoxSchema = Schema(
  name: r'WordBox',
  id: 5885477624951141016,
  properties: {
    r'box': PropertySchema(
      id: 0,
      name: r'box',
      type: IsarType.long,
    ),
    r'difficulty': PropertySchema(
      id: 1,
      name: r'difficulty',
      type: IsarType.double,
    ),
    r'dueAt': PropertySchema(
      id: 2,
      name: r'dueAt',
      type: IsarType.dateTime,
    ),
    r'fsrsState': PropertySchema(
      id: 3,
      name: r'fsrsState',
      type: IsarType.long,
    ),
    r'fullyLearnedAt': PropertySchema(
      id: 4,
      name: r'fullyLearnedAt',
      type: IsarType.dateTime,
    ),
    r'historyAt': PropertySchema(
      id: 5,
      name: r'historyAt',
      type: IsarType.dateTimeList,
    ),
    r'historyRatings': PropertySchema(
      id: 6,
      name: r'historyRatings',
      type: IsarType.longList,
    ),
    r'lapses': PropertySchema(
      id: 7,
      name: r'lapses',
      type: IsarType.long,
    ),
    r'lastCheckSide': PropertySchema(
      id: 8,
      name: r'lastCheckSide',
      type: IsarType.string,
    ),
    r'lastRating': PropertySchema(
      id: 9,
      name: r'lastRating',
      type: IsarType.string,
    ),
    r'lastReviewAt': PropertySchema(
      id: 10,
      name: r'lastReviewAt',
      type: IsarType.dateTime,
    ),
    r'lastUpDay': PropertySchema(
      id: 11,
      name: r'lastUpDay',
      type: IsarType.string,
    ),
    r'masteredAt': PropertySchema(
      id: 12,
      name: r'masteredAt',
      type: IsarType.dateTime,
    ),
    r'reps': PropertySchema(
      id: 13,
      name: r'reps',
      type: IsarType.long,
    ),
    r'rowId': PropertySchema(
      id: 14,
      name: r'rowId',
      type: IsarType.string,
    ),
    r'stability': PropertySchema(
      id: 15,
      name: r'stability',
      type: IsarType.double,
    ),
    r'status': PropertySchema(
      id: 16,
      name: r'status',
      type: IsarType.string,
      enumMap: _WordBoxstatusEnumValueMap,
    ),
    r'step': PropertySchema(
      id: 17,
      name: r'step',
      type: IsarType.long,
    ),
    r'word': PropertySchema(
      id: 18,
      name: r'word',
      type: IsarType.string,
    )
  },
  estimateSize: _wordBoxEstimateSize,
  serialize: _wordBoxSerialize,
  deserialize: _wordBoxDeserialize,
  deserializeProp: _wordBoxDeserializeProp,
);

int _wordBoxEstimateSize(
  WordBox object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.historyAt.length * 8;
  bytesCount += 3 + object.historyRatings.length * 8;
  bytesCount += 3 + object.lastCheckSide.length * 3;
  bytesCount += 3 + object.lastRating.length * 3;
  bytesCount += 3 + object.lastUpDay.length * 3;
  bytesCount += 3 + object.rowId.length * 3;
  bytesCount += 3 + object.status.name.length * 3;
  bytesCount += 3 + object.word.length * 3;
  return bytesCount;
}

void _wordBoxSerialize(
  WordBox object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeLong(offsets[0], object.box);
  writer.writeDouble(offsets[1], object.difficulty);
  writer.writeDateTime(offsets[2], object.dueAt);
  writer.writeLong(offsets[3], object.fsrsState);
  writer.writeDateTime(offsets[4], object.fullyLearnedAt);
  writer.writeDateTimeList(offsets[5], object.historyAt);
  writer.writeLongList(offsets[6], object.historyRatings);
  writer.writeLong(offsets[7], object.lapses);
  writer.writeString(offsets[8], object.lastCheckSide);
  writer.writeString(offsets[9], object.lastRating);
  writer.writeDateTime(offsets[10], object.lastReviewAt);
  writer.writeString(offsets[11], object.lastUpDay);
  writer.writeDateTime(offsets[12], object.masteredAt);
  writer.writeLong(offsets[13], object.reps);
  writer.writeString(offsets[14], object.rowId);
  writer.writeDouble(offsets[15], object.stability);
  writer.writeString(offsets[16], object.status.name);
  writer.writeLong(offsets[17], object.step);
  writer.writeString(offsets[18], object.word);
}

WordBox _wordBoxDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = WordBox();
  object.box = reader.readLong(offsets[0]);
  object.difficulty = reader.readDouble(offsets[1]);
  object.dueAt = reader.readDateTime(offsets[2]);
  object.fsrsState = reader.readLong(offsets[3]);
  object.fullyLearnedAt = reader.readDateTimeOrNull(offsets[4]);
  object.historyAt = reader.readDateTimeList(offsets[5]) ?? [];
  object.historyRatings = reader.readLongList(offsets[6]) ?? [];
  object.lapses = reader.readLong(offsets[7]);
  object.lastCheckSide = reader.readString(offsets[8]);
  object.lastRating = reader.readString(offsets[9]);
  object.lastReviewAt = reader.readDateTimeOrNull(offsets[10]);
  object.lastUpDay = reader.readString(offsets[11]);
  object.masteredAt = reader.readDateTimeOrNull(offsets[12]);
  object.reps = reader.readLong(offsets[13]);
  object.rowId = reader.readString(offsets[14]);
  object.stability = reader.readDouble(offsets[15]);
  object.status =
      _WordBoxstatusValueEnumMap[reader.readStringOrNull(offsets[16])] ??
          WordStatus.newWord;
  object.step = reader.readLong(offsets[17]);
  object.word = reader.readString(offsets[18]);
  return object;
}

P _wordBoxDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readLong(offset)) as P;
    case 1:
      return (reader.readDouble(offset)) as P;
    case 2:
      return (reader.readDateTime(offset)) as P;
    case 3:
      return (reader.readLong(offset)) as P;
    case 4:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 5:
      return (reader.readDateTimeList(offset) ?? []) as P;
    case 6:
      return (reader.readLongList(offset) ?? []) as P;
    case 7:
      return (reader.readLong(offset)) as P;
    case 8:
      return (reader.readString(offset)) as P;
    case 9:
      return (reader.readString(offset)) as P;
    case 10:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 11:
      return (reader.readString(offset)) as P;
    case 12:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 13:
      return (reader.readLong(offset)) as P;
    case 14:
      return (reader.readString(offset)) as P;
    case 15:
      return (reader.readDouble(offset)) as P;
    case 16:
      return (_WordBoxstatusValueEnumMap[reader.readStringOrNull(offset)] ??
          WordStatus.newWord) as P;
    case 17:
      return (reader.readLong(offset)) as P;
    case 18:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

const _WordBoxstatusEnumValueMap = {
  r'newWord': r'newWord',
  r'notLearned': r'notLearned',
  r'learned': r'learned',
  r'fullyLearned': r'fullyLearned',
  r'mastered': r'mastered',
};
const _WordBoxstatusValueEnumMap = {
  r'newWord': WordStatus.newWord,
  r'notLearned': WordStatus.notLearned,
  r'learned': WordStatus.learned,
  r'fullyLearned': WordStatus.fullyLearned,
  r'mastered': WordStatus.mastered,
};

extension WordBoxQueryFilter
    on QueryBuilder<WordBox, WordBox, QFilterCondition> {
  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> boxEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'box',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> boxGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'box',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> boxLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'box',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> boxBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'box',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> difficultyEqualTo(
    double value, {
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'difficulty',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> difficultyGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'difficulty',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> difficultyLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'difficulty',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> difficultyBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'difficulty',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> dueAtEqualTo(
      DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'dueAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> dueAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'dueAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> dueAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'dueAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> dueAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'dueAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> fsrsStateEqualTo(
      int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'fsrsState',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> fsrsStateGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'fsrsState',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> fsrsStateLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'fsrsState',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> fsrsStateBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'fsrsState',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> fullyLearnedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'fullyLearnedAt',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      fullyLearnedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'fullyLearnedAt',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> fullyLearnedAtEqualTo(
      DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'fullyLearnedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      fullyLearnedAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'fullyLearnedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> fullyLearnedAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'fullyLearnedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> fullyLearnedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'fullyLearnedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> historyAtElementEqualTo(
      DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'historyAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyAtElementGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'historyAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyAtElementLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'historyAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> historyAtElementBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'historyAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> historyAtLengthEqualTo(
      int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyAt',
        length,
        true,
        length,
        true,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> historyAtIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyAt',
        0,
        true,
        0,
        true,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> historyAtIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyAt',
        0,
        false,
        999999,
        true,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> historyAtLengthLessThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyAt',
        0,
        true,
        length,
        include,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyAtLengthGreaterThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyAt',
        length,
        include,
        999999,
        true,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> historyAtLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyAt',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyRatingsElementEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'historyRatings',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyRatingsElementGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'historyRatings',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyRatingsElementLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'historyRatings',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyRatingsElementBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'historyRatings',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyRatingsLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyRatings',
        length,
        true,
        length,
        true,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyRatingsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyRatings',
        0,
        true,
        0,
        true,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyRatingsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyRatings',
        0,
        false,
        999999,
        true,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyRatingsLengthLessThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyRatings',
        0,
        true,
        length,
        include,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyRatingsLengthGreaterThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyRatings',
        length,
        include,
        999999,
        true,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      historyRatingsLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'historyRatings',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lapsesEqualTo(
      int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lapses',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lapsesGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lapses',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lapsesLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lapses',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lapsesBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lapses',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastCheckSideEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastCheckSide',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      lastCheckSideGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastCheckSide',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastCheckSideLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastCheckSide',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastCheckSideBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastCheckSide',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastCheckSideStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'lastCheckSide',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastCheckSideEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'lastCheckSide',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastCheckSideContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'lastCheckSide',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastCheckSideMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'lastCheckSide',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastCheckSideIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastCheckSide',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      lastCheckSideIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'lastCheckSide',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastRatingEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastRating',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastRatingGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastRating',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastRatingLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastRating',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastRatingBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastRating',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastRatingStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'lastRating',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastRatingEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'lastRating',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastRatingContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'lastRating',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastRatingMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'lastRating',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastRatingIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastRating',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastRatingIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'lastRating',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastReviewAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'lastReviewAt',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition>
      lastReviewAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'lastReviewAt',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastReviewAtEqualTo(
      DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastReviewAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastReviewAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastReviewAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastReviewAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastReviewAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastReviewAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastReviewAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastUpDayEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastUpDay',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastUpDayGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastUpDay',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastUpDayLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastUpDay',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastUpDayBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastUpDay',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastUpDayStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'lastUpDay',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastUpDayEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'lastUpDay',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastUpDayContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'lastUpDay',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastUpDayMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'lastUpDay',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastUpDayIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastUpDay',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> lastUpDayIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'lastUpDay',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> masteredAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'masteredAt',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> masteredAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'masteredAt',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> masteredAtEqualTo(
      DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'masteredAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> masteredAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'masteredAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> masteredAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'masteredAt',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> masteredAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'masteredAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> repsEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'reps',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> repsGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'reps',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> repsLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'reps',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> repsBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'reps',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> rowIdEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'rowId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> rowIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'rowId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> rowIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'rowId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> rowIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'rowId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> rowIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'rowId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> rowIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'rowId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> rowIdContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'rowId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> rowIdMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'rowId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> rowIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'rowId',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> rowIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'rowId',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> stabilityEqualTo(
    double value, {
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'stability',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> stabilityGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'stability',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> stabilityLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'stability',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> stabilityBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'stability',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> statusEqualTo(
    WordStatus value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'status',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> statusGreaterThan(
    WordStatus value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'status',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> statusLessThan(
    WordStatus value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'status',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> statusBetween(
    WordStatus lower,
    WordStatus upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'status',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> statusStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'status',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> statusEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'status',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> statusContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'status',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> statusMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'status',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> statusIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'status',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> statusIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'status',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> stepEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'step',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> stepGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'step',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> stepLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'step',
        value: value,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> stepBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'step',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> wordEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'word',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> wordGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'word',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> wordLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'word',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> wordBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'word',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> wordStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'word',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> wordEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'word',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> wordContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'word',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> wordMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'word',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> wordIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'word',
        value: '',
      ));
    });
  }

  QueryBuilder<WordBox, WordBox, QAfterFilterCondition> wordIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'word',
        value: '',
      ));
    });
  }
}

extension WordBoxQueryObject
    on QueryBuilder<WordBox, WordBox, QFilterCondition> {}
