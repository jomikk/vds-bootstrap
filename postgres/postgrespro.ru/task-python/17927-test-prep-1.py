#!/usr/bin/env python3

import sys
from pathlib import Path
import sqlparse
from sqlparse import tokens as T


WRAPPER = "pgpro_multiplan_register_query"


def strip_statement(stmt):
    """Вернуть текст оператора без завершающей ';' и лишних пробелов.

    sqlparse обычно не включает ';' в statement, но на всякий случай
    снимаем хвостовые ';' и пробелы/переводы строк.
    """
    text = str(stmt).strip()
    # снимаем возможные завершающие ';' (иногда sqlparse включает их)
    while text.endswith(";"):
        text = text[:-1].rstrip()
    return text


def process_file(path):
    try:
        content = path.read_text(encoding="utf-8")
    except (UnicodeDecodeError, OSError) as e:
        print(f"  skip {path}: {e}")
        return

    statements = sqlparse.parse(content)

    out = []
    for stmt in statements:
        original = strip_statement(stmt)
        if not original:
            continue

        # Пропускаем чисто комментарийные "операторы"
        if all(t.ttype in T.Comment or t.is_whitespace for t in stmt.tokens):
            continue

        # Обёртка идёт ПЕРЕД оригиналом
        out.append(f"SELECT FROM {WRAPPER}({original});")
        out.append(f"{original};")

    if not out:
        print(f"  no statements in {path.name}")
        return

    path.write_text("\n".join(out) + "\n", encoding="utf-8")


def main(folder):
    folder = Path(folder)
    if not folder.is_dir():
        print(f"Not folder : {folder}")
        sys.exit(1)

    # рекурсивно; если нужен только текущий уровень — замените на folder.glob("*.sql")
    sql_files = sorted(folder.rglob("*.sql"))
    if not sql_files:
        print("Not found .sql files")
        return

    for i, sql_file in enumerate(sql_files, 1):
        print(f"\r[{i}/{len(sql_files)}] in progress : {sql_file}", end="", flush=True)
        process_file(sql_file)
        print(f"\rdone : {len(sql_files)} files processed" + " " * 20)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")