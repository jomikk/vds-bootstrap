#!/usr/bin/env python3
"""
В каждый .sql файл папки добавляет EXPLAIN (ANALYZE) перед операторами,
начинающимися с SELECT / INSERT / UPDATE / DELETE.

Обрабатывает файлы на месте. Бэкапы не создаёт.
"""

import sys
from pathlib import Path
import sqlparse
from sqlparse import tokens as T


PREFIX_KEYWORDS = {"SELECT", "INSERT", "UPDATE", "DELETE"}
PREFIX = "EXPLAIN (ANALYZE)\n"


def first_keyword(sql):
    """Первое значимое слово оператора, без комментариев и пробелов."""
    if not sql.strip():
        return ""
    for token in sqlparse.parse(sql)[0].tokens:
        if token.is_whitespace:
            continue
        if token.ttype in T.Comment:
            continue
        text = token.value.strip()
        if text:
            # берём первое слово (например, 'SELECT')
            return text.split()[0].upper()
    return ""


def process_file(path):
    try :
        content = path.read_text(encoding="utf-8")
        statements = sqlparse.parse(content)

        out = []
        for stmt in statements:
            original = str(stmt).strip()
            if not original:
                continue

            if first_keyword(original) in PREFIX_KEYWORDS:
                out.append(PREFIX + original)
            else:
                out.append(original)

        # Склеиваем, гарантируя перевод строки между операторами
        path.write_text("\n\n".join(out) + "\n", encoding="utf-8")
    except (AttributeError, ValueError, UnicodeDecodeError):
        print("Error, skep ...")


def main(folder):
    folder = Path(folder)
    if not folder.is_dir():
        print(f"Not folder : {folder}")
        sys.exit(1)

    sql_files = sorted(folder.glob("*.sql"))
    if not sql_files:
        print("Not found .sql files")
        return

    for sql_file in sql_files:
        print(f"in progress : {sql_file}")
        process_file(sql_file)
        print(f"done : {sql_file.name}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")