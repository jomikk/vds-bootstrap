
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
        ["CREATE", "unique", "INDEX", "concurrently", "naming", "ON", "only", "table_name", "using", "(", "column_element_list", ")",";","test_type", ";", "test_type", ";" ]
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
        ["orders_gidx"],
    ],

    "naming" :  [
        ["existing", "name" ]
    ],

    "only" : [
        [""], ["ONLY"],
    ],

    "table_name" : [
        ["orders"],
    ],

    "method" : [
        ["btree"],
        ["gbtree"],
    ],

    "using" : [
        [""], ["USING", "method"],
    ],

    "column_element_list": [
        ["column_element"],
        ["column_element", ",", "column_element_list"]
    ],

    "column_element" : [
        ["column_name", "collate_clause", "opclass", "order", "nulls"],
    ],

    "column_name" : [
        ["order_id"],
    ],

    "test_type" : [
        ["integer"],
        ["bigint"],
        ["text"],
        ["varchar", "(", "255", ")"],
        ["varchar", "(", "2", ")"],
        ["date"],
        ["timestamp"],
        ["boolean"],
        ["numeric", "(", "10", ",", "2", ")"],
        ["jsonb"]
    ],

    "collate_clause" : [
        [""], ["COLLATE", "collation_name"]
    ],

    "collation_name": [
        ["C"],
        ["POSIX"],
        ["UTF8"]
    ],

    "opclass" : [
        [""]
    ],

    "order" : [
        [""], ["ASC"], ["DESC"],
    ],

    "arg" : [
        ["FIRST"],
        ["LAST"],
    ],

    "nulls" : [
        [""], ["NULLS", "arg"],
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
