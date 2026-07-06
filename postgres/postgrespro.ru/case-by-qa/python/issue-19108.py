
import grammar_ddl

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

# def generate_all_iterative(grammar, start_symbol, max_depth):
#     """
#     Генерирует все возможные строки из грамматики до заданной глубины.
#     Без рекурсии — используется стек.
#     """
#     # Стек: (символ, оставшаяся_глубина, текущий_путь)
#     # Вместо рекурсии используем явный стек для обхода
#     results = []
#
#     # Начальное состояние: строка состоит из одного стартового символа
#     # Каждый элемент стека: (список_символов_для_обработки, глубина)
#     stack = [([start_symbol], max_depth)]
#
#     while stack:
#         symbols, depth = stack.pop()
#
#         # Если глубина 0 — ничего не генерируем
#         if depth == 0:
#             continue
#
#         # Проверяем, все ли символы — терминалы
#         all_terminal = True
#         for sym in symbols:
#             if sym in grammar:
#                 all_terminal = False
#                 break
#
#         if all_terminal:
#             # Все символы — терминалы, сохраняем результат
#             results.append([str(s) for s in symbols])
#             continue
#
#         # Ищем первый нетерминал в списке
#         for i, sym in enumerate(symbols):
#             if sym in grammar:
#                 # Заменяем этот нетерминал на все его альтернативы
#                 new_symbols_list = []
#                 for rule in grammar[sym]:
#                     # Создаём новую последовательность: левая часть + правило + правая часть
#                     new_seq = symbols[:i] + rule + symbols[i+1:]
#                     new_symbols_list.append(new_seq)
#
#                 # Кладём все варианты в стек для дальнейшей обработки
#                 for new_seq in new_symbols_list:
#                     stack.append((new_seq, depth - 1))
#
#                 # Прерываем цикл, т.к. мы уже развернули один нетерминал
#                 break
#
#     return results

def generate_all_iterative (grammar, start_symbol, max_depth):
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
    gen = generate_all_iterative(grammar_ddl.create_index, "stmt", 20)
    for expr in gen:
       print(" ".join(expr))
    # all_expr = generate_all_iterative(grammar2, "stmt", 12)
    # for expr in all_expr:
    #     print(" ".join(expr))

if __name__ == "__main__":
    main()
