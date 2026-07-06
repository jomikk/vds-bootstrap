
def gen():
    variants = []
    counter = 1

    for temp in ['', 'TEMPORARY', 'TEMP']:
        for persistence in ['', 'UNLOGGED']:
            for constant in ['', 'CONSTANT']:
                for if_not_exists in ['', 'IF NOT EXISTS']:
                    for storage in ['', ' STORAGE PLAIN', ' STORAGE EXTERNAL', ' STORAGE EXTENDED', ' STORAGE MAIN']:
                        for default in ['', ' DEFAULT 0', ' DEFAULT 1']:
                            for constraint in ['', ' NOT NULL', ' UNIQUE', ' PRIMARY KEY']:
                                for with_clause in ['', ' WITH OIDS', ' WITHOUT OIDS']:
                                    for on_commit in ['', ' ON COMMIT PRESERVE ROWS', ' ON COMMIT DELETE ROWS']:
                                        for tablespace in ['', ' TABLESPACE pg_default']:
                                            if temp and persistence:
                                                continue
                                            if temp and constant:
                                                continue
                                            if persistence and constant:
                                                continue
                                            if not temp and on_commit:
                                                continue

                                            table_name = "test"

                                            parts = ["CREATE"]
                                            if temp:
                                                parts.append(temp)
                                            if persistence:
                                                parts.append(persistence)
                                            if constant:
                                                parts.append(constant)
                                            parts.append("TABLE")
                                            if if_not_exists:
                                                parts.append(if_not_exists)
                                            parts.append(table_name)
                                            parts.append("(")
                                            parts.append(f"    a int{storage}{default}{constraint}")
                                            parts.append(")")
                                            if with_clause:
                                                parts.append(with_clause)
                                            if on_commit:
                                                parts.append(on_commit)
                                            if tablespace:
                                                parts.append(tablespace)
                                            parts.append(";")
                                            sql = ' '.join(parts)
                                            print(sql)


from itertools import product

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
from itertools import product

# def generate_all(grammar, symbol, max_depth):
#     if max_depth == 0:
#         return []
#
#     # Если символ — терминал (нет в грамматике)
#     if symbol not in grammar:
#         return [[symbol]]
#
#     results = []
#     for rule in grammar[symbol]:
#         # Рекурсивно генерируем для каждого символа в правиле
#         parts = []
#         for sym in rule:
#             parts.append(generate_all(grammar, sym, max_depth - 1))
#
#         # Декартово произведение для комбинации всех частей
#         # Каждая часть — это список вариантов
#         for combination in product(*parts):
#             # Склеиваем плоский список
#             flat = []
#             for item in combination:
#                 # Если item — список, расширяем; иначе добавляем
#                 if isinstance(item, list):
#                     flat.extend(item)
#                 else:
#                     flat.append(item)
#             results.append(flat)
#
#     return results

def generate_all_iterative(grammar, start_symbol, max_depth):
    """
    Генерирует все возможные строки из грамматики до заданной глубины.
    Без рекурсии — используется стек.
    """
    # Стек: (символ, оставшаяся_глубина, текущий_путь)
    # Вместо рекурсии используем явный стек для обхода
    results = []

    # Начальное состояние: строка состоит из одного стартового символа
    # Каждый элемент стека: (список_символов_для_обработки, глубина)
    stack = [([start_symbol], max_depth)]

    while stack:
        symbols, depth = stack.pop()

        # Если глубина 0 — ничего не генерируем
        if depth == 0:
            continue

        # Проверяем, все ли символы — терминалы
        all_terminal = True
        for sym in symbols:
            if sym in grammar:
                all_terminal = False
                break

        if all_terminal:
            # Все символы — терминалы, сохраняем результат
            results.append([str(s) for s in symbols])
            continue

        # Ищем первый нетерминал в списке
        for i, sym in enumerate(symbols):
            if sym in grammar:
                # Заменяем этот нетерминал на все его альтернативы
                new_symbols_list = []
                for rule in grammar[sym]:
                    # Создаём новую последовательность: левая часть + правило + правая часть
                    new_seq = symbols[:i] + rule + symbols[i+1:]
                    new_symbols_list.append(new_seq)

                # Кладём все варианты в стек для дальнейшей обработки
                for new_seq in new_symbols_list:
                    stack.append((new_seq, depth - 1))

                # Прерываем цикл, т.к. мы уже развернули один нетерминал
                break

    return results

def generate_all_iterative2 (grammar, start_symbol, max_depth):
    """
    Генератор всех возможных строк из грамматики до заданной глубины.
    Без рекурсии — используется стек.
    Выдаёт по одному готовому выражению через yield.
    """
    # Стек: (список_символов_для_обработки, глубина)
    stack = [([start_symbol], max_depth)]

    while stack:
        symbols, depth = stack.pop()

        # Если глубина 0 — ничего не генерируем
        if depth == 0:
            continue

        # Проверяем, все ли символы — терминалы
        all_terminal = True
        for sym in symbols:
            if sym in grammar:
                all_terminal = False
                break

        if all_terminal:
            # Все символы — терминалы, выдаём результат
            yield [str(s) for s in symbols]
            continue

        # Ищем первый нетерминал в списке
        for i, sym in enumerate(symbols):
            if sym in grammar:
                # Заменяем этот нетерминал на все его альтернативы
                new_symbols_list = []
                for rule in grammar[sym]:
                    # Создаём новую последовательность: левая часть + правило + правая часть
                    new_seq = symbols[:i] + rule + symbols[i+1:]
                    new_symbols_list.append(new_seq)

                # Кладём все варианты в стек для дальнейшей обработки
                for new_seq in new_symbols_list:
                    stack.append((new_seq, depth - 1))

                # Прерываем цикл, т.к. мы уже развернули один нетерминал
                break


def main():
    print('gen ... ')
    # gen()
    # Использование
    gen = generate_all_iterative2(grammar2, "stmt", 8)
    for expr in gen:
       print(" ".join(expr))
    # all_expr = generate_all_iterative(grammar2, "stmt", 12)
    # for expr in all_expr:
    #     print(" ".join(expr))

if __name__ == "__main__":
    main()
