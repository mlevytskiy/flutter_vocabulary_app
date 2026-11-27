// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_log.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types, experimental_member_use

extension GetReviewLogCollection on Isar {
  IsarCollection<ReviewLog> get reviewLogs => this.collection();
}

const ReviewLogSchema = CollectionSchema(
  name: r'ReviewLog',
  id: 8076174363960605985,
  properties: {
    r'before': PropertySchema(
      id: 0,
      name: r'before',
      type: IsarType.string,
    ),
    r'collectionId': PropertySchema(
      id: 1,
      name: r'collectionId',
      type: IsarType.string,
    ),
    r'durationMs': PropertySchema(
      id: 2,
      name: r'durationMs',
      type: IsarType.long,
    ),
    r'elapsedDays': PropertySchema(
      id: 3,
      name: r'elapsedDays',
      type: IsarType.long,
    ),
    r'imported': PropertySchema(
      id: 4,
      name: r'imported',
      type: IsarType.bool,
    ),
    r'rating': PropertySchema(
      id: 5,
      name: r'rating',
      type: IsarType.long,
    ),
    r'reviewedAt': PropertySchema(
      id: 6,
      name: r'reviewedAt',
      type: IsarType.dateTime,
    ),
    r'rowId': PropertySchema(
      id: 7,
      name: r'rowId',
      type: IsarType.string,
    ),
    r'scheduledDays': PropertySchema(
      id: 8,
      name: r'scheduledDays',
      type: IsarType.double,
    ),
    r'stateBefore': PropertySchema(
      id: 9,
      name: r'stateBefore',
      type: IsarType.long,
    ),
    r'word': PropertySchema(
      id: 10,
      name: r'word',
      type: IsarType.string,
    )
  },
  estimateSize: _reviewLogEstimateSize,
  serialize: _reviewLogSerialize,
  deserialize: _reviewLogDeserialize,
  deserializeProp: _reviewLogDeserializeProp,
  idName: r'id',
  indexes: {
    r'collectionId': IndexSchema(
      id: -7489395134515229581,
      name: r'collectionId',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'collectionId',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'reviewedAt': IndexSchema(
      id: 2320441059134539159,
      name: r'reviewedAt',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'reviewedAt',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _reviewLogGetId,
  getLinks: _reviewLogGetLinks,
  attach: _reviewLogAttach,
  version: '3.4.1',
);

int _reviewLogEstimateSize(
  ReviewLog object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.before.length * 3;
  bytesCount += 3 + object.collectionId.length * 3;
  bytesCount += 3 + object.rowId.length * 3;
  bytesCount += 3 + object.word.length * 3;
  return bytesCount;
}

void _reviewLogSerialize(
  ReviewLog object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.before);
  writer.writeString(offsets[1], object.collectionId);
  writer.writeLong(offsets[2], object.durationMs);
  writer.writeLong(offsets[3], object.elapsedDays);
  writer.writeBool(offsets[4], object.imported);
  writer.writeLong(offsets[5], object.rating);
  writer.writeDateTime(offsets[6], object.reviewedAt);
  writer.writeString(offsets[7], object.rowId);
  writer.writeDouble(offsets[8], object.scheduledDays);
  writer.writeLong(offsets[9], object.stateBefore);
  writer.writeString(offsets[10], object.word);
}

ReviewLog _reviewLogDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = ReviewLog();
  object.before = reader.readString(offsets[0]);
  object.collectionId = reader.readString(offsets[1]);
  object.durationMs = reader.readLong(offsets[2]);
  object.elapsedDays = reader.readLong(offsets[3]);
  object.id = id;
  object.imported = reader.readBool(offsets[4]);
  object.rating = reader.readLong(offsets[5]);
  object.reviewedAt = reader.readDateTime(offsets[6]);
  object.rowId = reader.readString(offsets[7]);
  object.scheduledDays = reader.readDouble(offsets[8]);
  object.stateBefore = reader.readLong(offsets[9]);
  object.word = reader.readString(offsets[10]);
  return object;
}

P _reviewLogDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readString(offset)) as P;
    case 1:
      return (reader.readString(offset)) as P;
    case 2:
      return (reader.readLong(offset)) as P;
    case 3:
      return (reader.readLong(offset)) as P;
    case 4:
      return (reader.readBool(offset)) as P;
    case 5:
      return (reader.readLong(offset)) as P;
    case 6:
      return (reader.readDateTime(offset)) as P;
    case 7:
      return (reader.readString(offset)) as P;
    case 8:
      return (reader.readDouble(offset)) as P;
    case 9:
      return (reader.readLong(offset)) as P;
    case 10:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _reviewLogGetId(ReviewLog object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _reviewLogGetLinks(ReviewLog object) {
  return [];
}

void _reviewLogAttach(IsarCollection<dynamic> col, Id id, ReviewLog object) {
  object.id = id;
}

extension ReviewLogQueryWhereSort
    on QueryBuilder<ReviewLog, ReviewLog, QWhere> {
  QueryBuilder<ReviewLog, ReviewLog, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhere> anyReviewedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'reviewedAt'),
      );
    });
  }
}

extension ReviewLogQueryWhere
    on QueryBuilder<ReviewLog, ReviewLog, QWhereClause> {
  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> idGreaterThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> idLessThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: lowerId,
        includeLower: includeLower,
        upper: upperId,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> collectionIdEqualTo(
      String collectionId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'collectionId',
        value: [collectionId],
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> collectionIdNotEqualTo(
      String collectionId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'collectionId',
              lower: [],
              upper: [collectionId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'collectionId',
              lower: [collectionId],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'collectionId',
              lower: [collectionId],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'collectionId',
              lower: [],
              upper: [collectionId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> reviewedAtEqualTo(
      DateTime reviewedAt) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'reviewedAt',
        value: [reviewedAt],
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> reviewedAtNotEqualTo(
      DateTime reviewedAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'reviewedAt',
              lower: [],
              upper: [reviewedAt],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'reviewedAt',
              lower: [reviewedAt],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'reviewedAt',
              lower: [reviewedAt],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'reviewedAt',
              lower: [],
              upper: [reviewedAt],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> reviewedAtGreaterThan(
    DateTime reviewedAt, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'reviewedAt',
        lower: [reviewedAt],
        includeLower: include,
        upper: [],
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> reviewedAtLessThan(
    DateTime reviewedAt, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'reviewedAt',
        lower: [],
        upper: [reviewedAt],
        includeUpper: include,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterWhereClause> reviewedAtBetween(
    DateTime lowerReviewedAt,
    DateTime upperReviewedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'reviewedAt',
        lower: [lowerReviewedAt],
        includeLower: includeLower,
        upper: [upperReviewedAt],
        includeUpper: includeUpper,
      ));
    });
  }
}

extension ReviewLogQueryFilter
    on QueryBuilder<ReviewLog, ReviewLog, QFilterCondition> {
  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> beforeEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'before',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> beforeGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'before',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> beforeLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'before',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> beforeBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'before',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> beforeStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'before',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> beforeEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'before',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> beforeContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'before',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> beforeMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'before',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> beforeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'before',
        value: '',
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> beforeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'before',
        value: '',
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> collectionIdEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'collectionId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      collectionIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'collectionId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      collectionIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'collectionId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> collectionIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'collectionId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      collectionIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'collectionId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      collectionIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'collectionId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      collectionIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'collectionId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> collectionIdMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'collectionId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      collectionIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'collectionId',
        value: '',
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      collectionIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'collectionId',
        value: '',
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> durationMsEqualTo(
      int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'durationMs',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      durationMsGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'durationMs',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> durationMsLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'durationMs',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> durationMsBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'durationMs',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> elapsedDaysEqualTo(
      int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'elapsedDays',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      elapsedDaysGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'elapsedDays',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> elapsedDaysLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'elapsedDays',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> elapsedDaysBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'elapsedDays',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> idEqualTo(
      Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> idGreaterThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> idLessThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'id',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> importedEqualTo(
      bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'imported',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> ratingEqualTo(
      int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'rating',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> ratingGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'rating',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> ratingLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'rating',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> ratingBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'rating',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> reviewedAtEqualTo(
      DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'reviewedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      reviewedAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'reviewedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> reviewedAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'reviewedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> reviewedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'reviewedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> rowIdEqualTo(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> rowIdGreaterThan(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> rowIdLessThan(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> rowIdBetween(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> rowIdStartsWith(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> rowIdEndsWith(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> rowIdContains(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> rowIdMatches(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> rowIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'rowId',
        value: '',
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> rowIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'rowId',
        value: '',
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      scheduledDaysEqualTo(
    double value, {
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'scheduledDays',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      scheduledDaysGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'scheduledDays',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      scheduledDaysLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'scheduledDays',
        value: value,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      scheduledDaysBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'scheduledDays',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        epsilon: epsilon,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> stateBeforeEqualTo(
      int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'stateBefore',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition>
      stateBeforeGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'stateBefore',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> stateBeforeLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'stateBefore',
        value: value,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> stateBeforeBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'stateBefore',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> wordEqualTo(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> wordGreaterThan(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> wordLessThan(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> wordBetween(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> wordStartsWith(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> wordEndsWith(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> wordContains(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> wordMatches(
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

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> wordIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'word',
        value: '',
      ));
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterFilterCondition> wordIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'word',
        value: '',
      ));
    });
  }
}

extension ReviewLogQueryObject
    on QueryBuilder<ReviewLog, ReviewLog, QFilterCondition> {}

extension ReviewLogQueryLinks
    on QueryBuilder<ReviewLog, ReviewLog, QFilterCondition> {}

extension ReviewLogQuerySortBy on QueryBuilder<ReviewLog, ReviewLog, QSortBy> {
  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByBefore() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'before', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByBeforeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'before', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByCollectionId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'collectionId', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByCollectionIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'collectionId', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByDurationMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'durationMs', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByDurationMsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'durationMs', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByElapsedDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'elapsedDays', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByElapsedDaysDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'elapsedDays', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByImported() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'imported', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByImportedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'imported', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByRating() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rating', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByRatingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rating', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByReviewedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reviewedAt', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByReviewedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reviewedAt', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByRowId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rowId', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByRowIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rowId', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByScheduledDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scheduledDays', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByScheduledDaysDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scheduledDays', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByStateBefore() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stateBefore', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByStateBeforeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stateBefore', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByWord() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'word', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> sortByWordDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'word', Sort.desc);
    });
  }
}

extension ReviewLogQuerySortThenBy
    on QueryBuilder<ReviewLog, ReviewLog, QSortThenBy> {
  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByBefore() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'before', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByBeforeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'before', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByCollectionId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'collectionId', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByCollectionIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'collectionId', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByDurationMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'durationMs', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByDurationMsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'durationMs', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByElapsedDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'elapsedDays', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByElapsedDaysDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'elapsedDays', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByImported() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'imported', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByImportedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'imported', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByRating() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rating', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByRatingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rating', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByReviewedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reviewedAt', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByReviewedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reviewedAt', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByRowId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rowId', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByRowIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rowId', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByScheduledDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scheduledDays', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByScheduledDaysDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scheduledDays', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByStateBefore() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stateBefore', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByStateBeforeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'stateBefore', Sort.desc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByWord() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'word', Sort.asc);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QAfterSortBy> thenByWordDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'word', Sort.desc);
    });
  }
}

extension ReviewLogQueryWhereDistinct
    on QueryBuilder<ReviewLog, ReviewLog, QDistinct> {
  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByBefore(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'before', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByCollectionId(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'collectionId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByDurationMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'durationMs');
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByElapsedDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'elapsedDays');
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByImported() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'imported');
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByRating() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rating');
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByReviewedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'reviewedAt');
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByRowId(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rowId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByScheduledDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'scheduledDays');
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByStateBefore() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'stateBefore');
    });
  }

  QueryBuilder<ReviewLog, ReviewLog, QDistinct> distinctByWord(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'word', caseSensitive: caseSensitive);
    });
  }
}

extension ReviewLogQueryProperty
    on QueryBuilder<ReviewLog, ReviewLog, QQueryProperty> {
  QueryBuilder<ReviewLog, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<ReviewLog, String, QQueryOperations> beforeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'before');
    });
  }

  QueryBuilder<ReviewLog, String, QQueryOperations> collectionIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'collectionId');
    });
  }

  QueryBuilder<ReviewLog, int, QQueryOperations> durationMsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'durationMs');
    });
  }

  QueryBuilder<ReviewLog, int, QQueryOperations> elapsedDaysProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'elapsedDays');
    });
  }

  QueryBuilder<ReviewLog, bool, QQueryOperations> importedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'imported');
    });
  }

  QueryBuilder<ReviewLog, int, QQueryOperations> ratingProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rating');
    });
  }

  QueryBuilder<ReviewLog, DateTime, QQueryOperations> reviewedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'reviewedAt');
    });
  }

  QueryBuilder<ReviewLog, String, QQueryOperations> rowIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rowId');
    });
  }

  QueryBuilder<ReviewLog, double, QQueryOperations> scheduledDaysProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'scheduledDays');
    });
  }

  QueryBuilder<ReviewLog, int, QQueryOperations> stateBeforeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'stateBefore');
    });
  }

  QueryBuilder<ReviewLog, String, QQueryOperations> wordProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'word');
    });
  }
}
