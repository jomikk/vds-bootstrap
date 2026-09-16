#!/usr/bin/env python3
"""
Применяет действия GumTree к file1.c, используя file2.c как источник
текста для insert-tree и move-tree.

⚠️ Работает только для простых случаев (без вложенных перемещений).
"""

import re
import sys
import xml.etree.ElementTree as ET


def parse_actions(actions_file):
    tree = ET.parse(actions_file)
    root = tree.getroot()
    actions = []
    for action in root:
        tree_attr = action.get('tree', '')
        match = re.search(r'\[(\d+),(\d+)\]', tree_attr)
        if not match:
            continue
        actions.append({
            'type': action.tag,
            'start': int(match.group(1)),
            'end': int(match.group(2)),
            'label': action.get('label', ''),
            'tree': tree_attr,
            'at': action.get('at', ''),
        })
    return actions


def get_text(content: bytes, start: int, end: int) -> bytes:
    """Извлекает текст по байтовым позициям."""
    return content[start:end]


def apply_actions(file1: bytes, file2: bytes, actions: list) -> bytes:
    result = bytearray(file1)

    # Разделяем действия
    deletes = [a for a in actions if a['type'] in ('delete-node', 'delete-tree')]
    updates = [a for a in actions if a['type'] == 'update-node']
    inserts = [a for a in actions if a['type'] in ('insert-node', 'insert-tree')]
    moves = [a for a in actions if a['type'] == 'move-tree']

    # 1. DELETE — применяем с конца к началу
    for a in sorted(deletes, key=lambda x: x['start'], reverse=True):
        del result[a['start']:a['end']]

    # 2. UPDATE — применяем с конца к началу
    for a in sorted(updates, key=lambda x: x['start'], reverse=True):
        new = a['label'].encode('utf-8')
        result[a['start']:a['end']] = new

    # 3. INSERT — вставляем текст из file2
    # ⚠️ Позиция 'at' — это позиция среди дочерних узлов, а не байт.
    # Для простоты вставляем в конец файла (некорректно, но демонстративно).
    for a in inserts:
        text = get_text(file2, a['start'], a['end'])
        result.extend(text)

    # 4. MOVE — удаляем из старого места, вставляем в новое
    # ⚠️ Аналогично, требует полноценной работы с AST.
    for a in moves:
        text = get_text(file2, a['start'], a['end'])
        # Удаляем из file1 (если есть)
        # ... (сложная логика)
        result.extend(text)

    return bytes(result)


def main():
    file1_path, file2_path, actions_path, output_path = ["/home/jomikk/code3.c", "/home/jomikk/code2.c", "/home/jomikk/actions.xml", "/home/jomikk/output.c"]

    with open(file1_path, 'rb') as f:
        file1 = f.read()
    with open(file2_path, 'rb') as f:
        file2 = f.read()

    actions = parse_actions(actions_path)
    print(f"Действий: {len(actions)}", file=sys.stderr)

    result = apply_actions(file1, file2, actions)

    with open(output_path, 'wb') as f:
        f.write(result)

    print(f"✅ Записано в {output_path}", file=sys.stderr)


if __name__ == '__main__':
    main()