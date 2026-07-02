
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


def main():
    gen()

if __name__ == "__main__":
    main()
