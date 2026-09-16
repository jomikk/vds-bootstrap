import re
import sys
import xml.etree.ElementTree as ET
from tree_sitter import Language, Parser

# --- Настройка парсера Tree-sitter ---
# По умолчанию настроено на C. Если у вас C++, замените на tree_sitter_cpp
try:
    import tree_sitter_c as tsc
    C_LANGUAGE = Language(tsc.language())
    parser = Parser(C_LANGUAGE)
except ImportError:
    print("Ошибка: Установите tree-sitter-c (pip install tree-sitter-c)")
    sys.exit(1)

def parse_coords(tree_str):
    """Извлекает [start, end] из строк вида 'compound_statement [43482,43768]'"""
    if not tree_str:
        return None
    match = re.search(r'\[(\d+),\s*(\d+)\]', tree_str)
    if match:
        return int(match.group(1)), int(match.group(2))
    return None

def find_node_by_range(node, start, end):
    """Рекурсивный поиск узла по точным границам в байтах"""
    if node.start_byte == start and node.end_byte == end:
        return node
    for child in node.children:
        result = find_node_by_range(child, start, end)
        if result:
            return result
    return None

def apply_gumtree_patch(source_code, patch_xml_path):
    # Кодируем в байты, так как tree-sitter работает со смещениями в байтах
    source_bytes = bytearray(source_code.encode('utf-8'))

    # Строим дерево AST для исходного файла
    tree = parser.parse(source_bytes)
    root_node = tree.root_node

    # Парсим XML-файл с действиями
    patch_root = ET.parse(patch_xml_path).getroot()

    # Список для накопления атомарных правок: (start, end, new_text, priority_idx)
    # priority_idx нужен для сохранения правильного порядка последовательных вставок
    edits = []

    for action in patch_root:
        tag = action.tag

        if tag == 'update-node':
            coords = parse_coords(action.get('tree'))
            if coords:
                start, end = coords
                label = action.get('label') or ""
                edits.append((start, end, label, 0))

        elif tag in ('delete-node', 'delete-tree'):
            coords = parse_coords(action.get('tree'))
            if coords:
                start, end = coords
                # Удаление — это замена диапазона на пустую строку
                edits.append((start, end, "", 0))

        elif tag in ('insert-node', 'insert-tree'):
            parent_coords = parse_coords(action.get('parent'))
            if parent_coords:
                p_start, p_end = parent_coords
                parent_node = find_node_by_range(root_node, p_start, p_end)

                if parent_node:
                    # Извлекаем индекс 'at' или 'position'
                    idx = int(action.get('at') or action.get('position', 0))

                    # Извлекаем чистый текст/ноду для вставки
                    tree_attr = action.get('tree', '')
                    content_match = re.search(r':\s*(.*?)\s*\[', tree_attr)
                    if content_match:
                        content = content_match.group(1)
                    else:
                        # Если явного литерала нет, берем имя типа (например, declaration)
                        content = tree_attr.split('[')[0].strip()

                    # Вычисляем физическую позицию вставки относительно оригинальных детей
                    if idx < len(parent_node.children):
                        insert_pos = parent_node.children[idx].start_byte
                    else:
                        insert_pos = parent_node.end_byte

                    # Передаем idx последним элементом для корректной сортировки "очереди" вставок
                    edits.append((insert_pos, insert_pos, content + " ", idx))

        elif tag == 'move-tree':
            src_coords = parse_coords(action.get('tree'))
            parent_coords = parse_coords(action.get('parent'))

            if src_coords and parent_coords:
                s_start, s_end = src_coords
                # Извлекаем оригинальный текст перемещаемого узла
                moving_text = source_bytes[s_start:s_end].decode('utf-8')

                # 1. Удаляем со старого места
                edits.append((s_start, s_end, "", 0))

                # 2. Вставляем в новое место
                p_start, p_end = parent_coords
                parent_node = find_node_by_range(root_node, p_start, p_end)
                if parent_node:
                    idx = int(action.get('at') or action.get('position', 0))
                    if idx < len(parent_node.children):
                        insert_pos = parent_node.children[idx].start_byte
                    else:
                        insert_pos = parent_node.end_byte
                    edits.append((insert_pos, insert_pos, moving_text + " ", idx))

    # --- Двухфакторная сортировка правок ---
    # 1. Сортируем по 'start_byte' в обратном порядке (от конца файла к началу).
    #    Это гарантирует, что изменения в конце файла не сломают индексы для изменений в начале.
    # 2. Если 'start_byte' совпадает (последовательные вставки в одну точку),
    #    сортируем по 'idx' в обратном порядке. Таким образом, элемент с бóльшим индексом (например, at="3")
    #    запишется первым, а элемент с меньшим индексом (at="1") встанет строго *перед* ним.
    edits.sort(key=lambda x: (x[0], x[3]), reverse=True)

    # Применяем изменения к байтовому массиву
    for start, end, new_text, _ in edits:
        source_bytes[start:end] = bytearray(new_text.encode('utf-8'))

    return source_bytes.decode('utf-8')

if __name__ == "__main__":
    file1_path, file2_path, actions_path, output_path = [
        "/home/jomikk/code3.c", "/home/jomikk/code2.c", "/home/jomikk/actions.xml", "/home/jomikk/output.c"
    ]

    with open(file1_path, 'r', encoding='utf-8') as f:
        src = f.read()

    result_code = apply_gumtree_patch(src, actions_path)

    with open(output_path, 'w', encoding='utf-8') as f:
        f.write(result_code)
    print("Патч успешно применен!")
