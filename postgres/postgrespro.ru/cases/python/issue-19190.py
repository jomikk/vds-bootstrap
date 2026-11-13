#!/usr/bin/env python3
"""
Генератор DDL файла со всеми вариантами CREATE TABLE с атрибутом a int
С вставкой одного тупла после каждого создания
Имена таблиц: p_<номер>
"""

import random
import re
from typing import List, Tuple, Optional

class PgTableDDLGenerator:
    """Генератор DDL всех вариантов CREATE TABLE с одним атрибутом"""

    def __init__(self):
        # Опции из грамматики PostgreSQL
        self.temp_options = [
            '',
            'TEMPORARY',
            'TEMP',
            'GLOBAL TEMPORARY',
            'LOCAL TEMPORARY',
            'GLOBAL TEMP',
            'LOCAL TEMP'
        ]

        self.persistence_options = ['', 'UNLOGGED']
        self.constant_option = ['', 'CONSTANT']
        self.if_not_exists = ['', 'IF NOT EXISTS']

        self.storage_options = ['PLAIN', 'EXTERNAL', 'EXTENDED', 'MAIN', 'DEFAULT']
        self.default_values = ['', 'DEFAULT 0', 'DEFAULT 1', 'DEFAULT NULL', 'DEFAULT (random() * 100)::int']
        self.constraints = ['', 'NOT NULL', 'UNIQUE', 'PRIMARY KEY', 'NOT NULL UNIQUE', 'CHECK (a > 0)']

        self.with_options = [
            '',
            'WITH OIDS',
            'WITHOUT OIDS',
            'WITH (fillfactor=70)',
            'WITH (autovacuum_enabled=false)',
            'WITH (fillfactor=80, toast_tuple_target=128)',
            'WITH (OIDS=true, fillfactor=90)'
        ]

        self.on_commit_options = ['', 'ON COMMIT PRESERVE ROWS', 'ON COMMIT DELETE ROWS', 'ON COMMIT DROP']
        self.tablespace_options = ['', 'TABLESPACE pg_default', 'TABLESPACE pg_global']

        self.insert_value_options = [0, 1, 42, 100, 999, -1, 10, 5]

    def generate_column_def(self, include_storage: bool = True) -> str:
        """Генерация определения колонки"""
        column = "a int"

        if include_storage and random.random() > 0.6:
            storage = random.choice(self.storage_options)
            column += f" STORAGE {storage}"

        if random.random() > 0.5:
            default = random.choice(self.default_values)
            if default:
                column += f" {default}"

        if random.random() > 0.4:
            constraint = random.choice(self.constraints)
            if constraint:
                column += f" {constraint}"

        return column

    def generate_table_name(self, number: int) -> str:
        """Генерация имени таблицы p_<номер>"""
        return f"p_{number}"

    def generate_create_table(self, table_name: str) -> str:
        """Генерация CREATE TABLE с одним атрибутом"""
        temp = random.choice(self.temp_options)
        persistence = random.choice(self.persistence_options)
        constant = random.choice(self.constant_option)
        if_not_exists = random.choice(self.if_not_exists)

        if temp and persistence:
            persistence = ''
        if temp and constant:
            constant = ''
        if persistence and constant:
            constant = ''

        with_clause = random.choice(self.with_options)
        on_commit = random.choice(self.on_commit_options) if temp else ''
        tablespace = random.choice(self.tablespace_options)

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

        column_def = f"    {self.generate_column_def()}"
        parts.append(column_def)

        parts.append(")")

        if with_clause:
            parts.append(with_clause)

        if on_commit:
            parts.append(on_commit)

        if tablespace:
            parts.append(tablespace)

        parts.append(";")

        return " ".join(parts)

    def generate_insert(self, table_name: str) -> str:
        """Генерация INSERT INTO с одним туплом"""
        value = random.choice(self.insert_value_options)
        return f"INSERT INTO {table_name} (a) VALUES ({value});"

    def generate_all_variants(self) -> List[Tuple[int, str, str]]:
        """Генерация всех вариантов"""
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

                                                table_name = self.generate_table_name(counter)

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

                                                create_sql = " ".join(parts)
                                                insert_sql = f"INSERT INTO {table_name} (a) VALUES ({random.choice([0, 1, 42, 100])});"

                                                variants.append((counter, create_sql, insert_sql))
                                                counter += 1

        return variants

    def generate_random_variants(self, count: int = 50) -> List[Tuple[int, str, str]]:
        """Генерация случайных вариантов"""
        variants = []

        for i in range(1, count + 1):
            table_name = self.generate_table_name(i)
            create_sql = self.generate_create_table(table_name)
            insert_sql = self.generate_insert(table_name)
            variants.append((i, create_sql, insert_sql))

        return variants

    def generate_interesting_variants(self) -> List[Tuple[int, str, str]]:
        """Генерация интересных вариантов"""
        variants = []
        counter = 1

        # Только валидные синтаксические конструкции
        variants_list = [
            ("CREATE TABLE {table} (a int);", 0),
            ("CREATE TABLE {table} (a int NOT NULL);", 42),
            ("CREATE TABLE {table} (a int UNIQUE);", 1),
            ("CREATE TABLE {table} (a int PRIMARY KEY);", 10),
            ("CREATE TABLE {table} (a int DEFAULT 0);", 5),
            ("CREATE TABLE {table} (a int STORAGE PLAIN);", 100),
            ("CREATE TABLE {table} (a int STORAGE EXTERNAL);", 7),
            ("CREATE TABLE {table} (a int NOT NULL UNIQUE);", 42),
            ("CREATE TABLE {table} (a int CHECK (a > 0));", 50),
            ("CREATE TEMP TABLE {table} (a int);", 42),
            ("CREATE TEMPORARY TABLE {table} (a int);", 1),
            ("CREATE UNLOGGED TABLE {table} (a int);", 99),
            ("CREATE UNLOGGED TEMP TABLE {table} (a int);", 77),
            ("CREATE TABLE IF NOT EXISTS {table} (a int);", 0),
            ("CREATE TABLE {table} (a int) WITH (fillfactor=70);", 15),
            ("CREATE TABLE {table} (a int) TABLESPACE pg_default;", 8),
            ("CREATE TEMP TABLE {table} (a int) ON COMMIT PRESERVE ROWS;", 77),
            ("CREATE TEMP TABLE {table} (a int) ON COMMIT DELETE ROWS;", 88),
            ("CREATE TEMP TABLE {table} (a int) ON COMMIT DROP;", 55),
            ("CREATE UNLOGGED TABLE {table} (a int NOT NULL) WITH (fillfactor=80);", 3),
            ("CREATE TEMP TABLE IF NOT EXISTS {table} (a int UNIQUE);", 13),
            ("CREATE TABLE {table} (a int DEFAULT 1 NOT NULL) TABLESPACE pg_default;", 6),
            ("CREATE TABLE {table} (a int STORAGE EXTENDED DEFAULT 0);", 22),
            ("CREATE TABLE {table} (a int UNIQUE NOT NULL) WITH (autovacuum_enabled=false);", 33),
        ]

        for create_template, value in variants_list:
            table_name = self.generate_table_name(counter)
            create_sql = create_template.format(table=table_name)
            insert_sql = f"INSERT INTO {table_name} (a) VALUES ({value});"
            variants.append((counter, create_sql, insert_sql))
            counter += 1

        return variants


def generate_ddl_file(filename: str, variants: List[Tuple[int, str, str]], description: str = ""):
    """Генерация DDL файла"""
    with open(filename, 'w') as f:
        f.write("-- ============================================================\n")
        f.write("-- DDL GENERATOR: CREATE TABLE с атрибутом a int\n")
        f.write("-- ============================================================\n")
        f.write("-- Описание: все варианты CREATE TABLE с одним атрибутом\n")
        f.write("-- Схема: CREATE [ [ GLOBAL | LOCAL ] { TEMPORARY | TEMP } | UNLOGGED | CONSTANT ]\n")
        f.write("--        TABLE [ IF NOT EXISTS ] table_name (\n")
        f.write("--            a int [ STORAGE { PLAIN | EXTERNAL | EXTENDED | MAIN | DEFAULT } ]\n")
        f.write("--            [ DEFAULT default_expr ]\n")
        f.write("--            [ { NOT NULL | NULL | UNIQUE | PRIMARY KEY | CHECK } ]\n")
        f.write("--        )\n")
        f.write("--        [ WITH ( storage_parameter = value [, ... ] ) | WITH OIDS | WITHOUT OIDS ]\n")
        f.write("--        [ ON COMMIT { PRESERVE ROWS | DELETE ROWS | DROP } ]\n")
        f.write("--        [ TABLESPACE tablespace_name ];\n")
        f.write("-- ============================================================\n")
        f.write("\n")

        if description:
            f.write(f"-- {description}\n")

        f.write(f"-- Таблица отчет: {len(variants)}\n")
        f.write("-- ============================================================\n\n")
        f.write("create table report (stmt text, is_valid bool);\n\n")
        f.write("""create or replace function is_valid(create_sql text, insert_sql text)
                       returns boolean as $$
                   begin
                       -- пытаемся выполнить explain
                       execute create_sql;
                       execute insert_sql;
                       execute 'insert into report select ''' || create_sql || ' '', true';                      
                       return true;
                   exception
                       when others then
                           execute 'insert into report select ''' || create_sql || ' ' || insert_sql || ' '', false';
                           return false;
                   end;
                   $$ language plpgsql;""")

        f.write(f"-- Всего вариантов: {len(variants)}\n")
        f.write("-- ============================================================\n\n")

        for idx, (table_num, create_sql, insert_sql) in enumerate(variants, 1):
            f.write(f"select is_valid('{create_sql}', '{insert_sql}');\n\n")
            # f.write(f"{create_sql}\n\n")
            # f.write(f"{insert_sql}\n\n")

        # f.write("-- ============================================================\n")
        # f.write("-- Статистика\n")
        # f.write("-- ============================================================\n\n")
        # f.write("-- Список созданных таблиц:\n")
        #
        # for idx, (_, create_sql, _) in enumerate(variants, 1):
        #     match = re.search(r'TABLE\s+(IF NOT EXISTS\s+)?([^\s(;]+)', create_sql)
        #     if match:
        #         table_name = match.group(2)
        #         f.write(f"-- {idx}. {table_name}\n")


def main():
    """Основная функция"""
    generator = PgTableDDLGenerator()

    print("=" * 80)
    print("ГЕНЕРАТОР DDL: CREATE TABLE с атрибутом a int")
    print("=" * 80)
    print()

    # Генерируем все варианты
    print("1. Генерация всех вариантов...")
    all_variants = generator.generate_all_variants()
    print(f"   Сгенерировано {len(all_variants)} вариантов")

    # Генерируем интересные варианты
    print("2. Генерация интересных вариантов...")
    interesting_variants = generator.generate_interesting_variants()
    print(f"   Сгенерировано {len(interesting_variants)} интересных вариантов")

    # Генерируем случайные варианты
    print("3. Генерация случайных вариантов...")
    random_variants = generator.generate_random_variants(20000)
    print(f"   Сгенерировано {len(random_variants)} случайных вариантов")

    # Объединяем все варианты
    all_variants_combined = all_variants + interesting_variants + random_variants

    # Генерируем DDL файл
    print("4. Генерация DDL файла...")
    generate_ddl_file(
        "create_table_all_variants.sql",
        all_variants_combined,
        "Полный набор вариантов CREATE TABLE с атрибутом a int"
    )

    # Создаем отдельные файлы
    print("5. Создание отдельных файлов...")

    # Все варианты
    generate_ddl_file(
        "create_table_all.sql",
        all_variants_combined,
        "Все варианты CREATE TABLE"
    )

    # Только интересные
    generate_ddl_file(
        "create_table_interesting.sql",
        interesting_variants,
        "Интересные варианты CREATE TABLE"
    )

    # Только случайные
    generate_ddl_file(
        "create_table_random.sql",
        random_variants,
        "Случайные варианты CREATE TABLE"
    )

    print()
    print("=" * 80)
    print("РЕЗУЛЬТАТЫ:")
    print("=" * 80)
    print(f"  Всего вариантов: {len(all_variants_combined)}")
    print(f"  Файлы созданы:")
    print(f"    - create_table_all_variants.sql")
    print(f"    - create_table_all.sql")
    print(f"    - create_table_interesting.sql")
    print(f"    - create_table_random.sql")
    print()
    print("  Для проверки на PostgreSQL:")
    print("    psql -d postgres -f create_table_all_variants.sql")
    print()
    print("=" * 80)


if __name__ == "__main__":
    random.seed(42)
    main()