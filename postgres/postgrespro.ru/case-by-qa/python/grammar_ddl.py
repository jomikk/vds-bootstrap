
"""
CREATE [ UNIQUE ] INDEX [ CONCURRENTLY ] [ [ IF NOT EXISTS ] name ] ON [ ONLY ] table_name [ USING method ]
    ( { column_name | ( expression ) } [ COLLATE collation ] [ opclass [ ( opclass_parameter = value [, ... ] ) ] ] [ ASC | DESC ] [ NULLS { FIRST | LAST } ] [, ...] )
    [ INCLUDE ( column_name [, ...] ) ]
    [ NULLS [ NOT ] DISTINCT ]
    [ WITH ( storage_parameter [= value] [, ... ] ) ]
    [ TABLESPACE tablespace_name ]
    [ WHERE predicate ]
"""
create_index = {
    # Корневое правило
    "stmt": [
        ["CREATE", "unique", "INDEX", "concurrently", "naming", "ON", "only", "using", "(","brackets",")"]
    ],

    "unique" : [
        [""], ["UNIQUE"]
    ],

    "concurrently" : [
        [""], ["CONCURRENTLY"]
    ],

    "existing" : [
        [""], ["IF NOT EXISTS"]
    ],

    "name" : [
        ["index_1"],
        ["index_2"],
    ],

    "naming" :  [
        ["existing", "name" ]
    ],

    "only" : [
        [""], ["ONLY"],
    ],

    "table_name" : [
        ["table_1"],
        ["table_2"],
    ],

    "method" : [
        ["btree"],
        ["gbtree"],
    ],

    "using" : [
        [""], ["USING", "method"],
    ],

    "brackets" : [
        ["column_name", "collate_clause"],
    ],

    "column_name": [
        ["id"],
        ["name"],
        ["created_at"],
        ["updated_at"],
        ["data"],
        ["amount"]
    ],

    "data_type": [
        ["INTEGER"],
        ["BIGINT"],
        ["TEXT"],
        ["VARCHAR", "(", "255", ")"],
        ["DATE"],
        ["TIMESTAMP"],
        ["BOOLEAN"],
        ["NUMERIC", "(", "10", ",", "2", ")"],
        ["JSONB"]
    ],

    "collate_clause": [
        [""], ["COLLATE", "collation_name"]
    ],

    "collation_name": [
        ["C"],
        ["POSIX"],
        ["UTF8"]
    ],
}



# Пример простой грамматики для SQL-подобных выражений
grammar = {
    "stmt": [["SELECT", "expr", "FROM", "table"]],
    "expr": [["*"], ["column"], ["column", ",", "expr"]],
    "column": [["id"], ["name"], ["age"]],
    "table": [["users"], ["orders"], ["products"]]
}


grammar2 = {
    # Корневое правило
    "stmt": [
        ["CREATE TABLE", "existing", "sharded_table"]
    ],

    "existing" : [
        [""], ["IF NOT EXISTS"]
    ],

    # Сегментированная таблица
    "sharded_table": [
        ["table_name", "table_elements", "table_options"]
    ],

    "table_name": [
        ["identifier"]
    ],

    "identifier": [
        ["table_1"],
        ["table_2"],
    ],

    # Элементы таблицы: столбцы, ограничения, LIKE
    "table_elements": [
        ["(", "table_element_list", ")"],
        ["(", ")"]
    ],

    "table_element_list": [
        ["table_element"],
        ["table_element", ",", "table_element_list"]
    ],

    "table_element": [
        ["column_definition"], ["column_definition"],["column_definition"],["column_definition"],["column_definition"],["column_definition"],
        ["sharded_table_constraint"],
        ["like_clause"]
    ],

    # Определение столбца
    "column_definition": [
        ["column_name", "data_type"],
        ["column_name", "data_type", "collate_clause"],
        ["column_name", "data_type", "column_constraint"],
        ["column_name", "data_type", "collate_clause", "column_constraint"]
    ],

    "column_name": [
        ["id"],
        ["name"],
        ["created_at"],
        ["updated_at"],
        ["data"],
        ["amount"]
    ],

    "data_type": [
        ["INTEGER"],
        ["BIGINT"],
        ["TEXT"],
        ["VARCHAR", "(", "255", ")"],
        ["DATE"],
        ["TIMESTAMP"],
        ["BOOLEAN"],
        ["NUMERIC", "(", "10", ",", "2", ")"],
        ["JSONB"]
    ],

    "collate_clause": [
        ["COLLATE", "collation_name"]
    ],

    "collation_name": [
        ["C"],
        ["POSIX"],
        ["UTF8"]
    ],
}
