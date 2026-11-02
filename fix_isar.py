import re

def fix_isar_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # قائمة بجميع أنواع Isar التي يجب إضافة prefix لها
    # استخدام word boundaries للتأكد من عدم استبدال جزء من كلمة
    replacements = [
        (r'\bIsar\b(?!Collection)', 'isar.Isar'),
        (r'\bIsarCollection\b', 'isar.IsarCollection'),
        (r'\bCollectionSchema\b', 'isar.CollectionSchema'),
        (r'\bPropertySchema\b', 'isar.PropertySchema'),
        (r'\bIsarType\b', 'isar.IsarType'),
        (r'\bIndexSchema\b', 'isar.IndexSchema'),
        (r'\bSort\b', 'isar.Sort'),
        (r'\bIndexType\b', 'isar.IndexType'),
        (r'\bQueryBuilder\b', 'isar.QueryBuilder'),
        (r'\bQAfterSortBy\b', 'isar.QAfterSortBy'),
        (r'\bQDistinct\b', 'isar.QDistinct'),
        (r'\bQQueryProperty\b', 'isar.QQueryProperty'),
        (r'\bQQueryOperations\b', 'isar.QQueryOperations'),
        (r'\bFilterCondition\b', 'isar.FilterCondition'),
        (r'\bQAfterFilterCondition\b', 'isar.QAfterFilterCondition'),
        (r'\bQWhereClause\b', 'isar.QWhereClause'),
        (r'\bQFilterCondition\b', 'isar.QFilterCondition'),
        (r'\bQueryIntegerProperty\b', 'isar.QueryIntegerProperty'),
        (r'\bQueryDoubleProperty\b', 'isar.QueryDoubleProperty'),
        (r'\bQueryBoolProperty\b', 'isar.QueryBoolProperty'),
        (r'\bQueryStringProperty\b', 'isar.QueryStringProperty'),
        (r'\bQueryDateTimeProperty\b', 'isar.QueryDateTimeProperty'),
        (r'\bQAfterWhereClause\b', 'isar.QAfterWhereClause'),
        (r'\bQWhereFilterCondition\b', 'isar.QWhereFilterCondition'),
        (r'\bIndexedDBQuery\b', 'isar.IndexedDBQuery'),
        (r'\bEqualCondition\b', 'isar.EqualCondition'),
        (r'\bIndexPropertySchema\b', 'isar.IndexPropertySchema'),
        (r'\bIsarWriter\b', 'isar.IsarWriter'),
        (r'\bIsarReader\b', 'isar.IsarReader'),
        (r'\bIsarError\b', 'isar.IsarError'),
        (r'\bIsarLinkBase\b', 'isar.IsarLinkBase'),
        (r'\bIdWhereClause\b', 'isar.IdWhereClause'),
        (r'\bIndexWhereClause\b', 'isar.IndexWhereClause'),
        (r'\bQWhere\b', 'isar.QWhere'),
        (r'\bQAfterWhere\b', 'isar.QAfterWhere'),
    ]
    
    for pattern, replacement in replacements:
        content = re.sub(pattern, replacement, content)
    
    # تنظيف التكرارات
    content = re.sub(r'isar\.isar\.', 'isar.', content)
    
    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(content)

# Fix both files
fix_isar_file('lib/features/attendance/data/models/attendance_record_model.g.dart')
fix_isar_file('lib/features/attendance/data/models/attendance_session_model.g.dart')

print("Fixed both files successfully")
