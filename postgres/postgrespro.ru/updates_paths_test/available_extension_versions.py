import subprocess, os, PgPro

# from scipy.special import result


# https://postgrespro.ru/docs/postgresql/current/extend-extensions#EXTEND-EXTENSIONS-UPDATES

# python3 available_extension_versions.py

# ss -xlp | grep .s.PGSQL.
# kill -9 <pid>

def check_env():
    if not os.environ.get("WORK_DIR"):
        print(f"WORK_DIR not found! Run the environment initialization script using 'source setup_env.sh'.")
        exit(1)

    # проверка переменных рабочей директории
    if os.environ.get("PROC_DIR") == None:
        print("Не обнаружено PROC_DIR! Запустите скрипт инициализации окружения через 'source setup_env.sh'")
        exit(1)

    for i in range(9, 19):
        if os.environ.get(f"PG{i}") == None:
            print(f"Не обнаружено PG{i}! Запустите скрипт инициализации окружения через 'source setup_env.sh'")
            exit(1)

    # проверка бинарников
    for i in range(9, 19):
        path_to_pg_config = os.environ.get(f"PG{i}") + "/bin/pg_config"
        print(path_to_pg_config)
        subprocess.run([path_to_pg_config, '--bindir', '--version'], check=True)

def get_available_extension_versions():

    print(f"Get available extension versions")

    for ent_version in list(range(9, 18 + 1)):

        print(f"\n\nEnt version: {ent_version}  ==========================================================================")

        # Чтобы результат был читаемым, полезно перед ним \x сделать. Я у себя вот как-то так делаю ручками, но ты в скрипте делай, как тебе удобно
        # bin/psql postgres -c '\x' -c "SELECT p.proname, p.pronamespace, p.proowner, p.prolang, p.procost,
        #         p.prorows, p.provariadic, p.prosupport, p.prokind, p.prosecdef,
        #         p.proleakproof, p.proisstrict, p.proretset, p.provolatile,
        #         p.proparallel, p.pronargs, p.pronargdefaults, p.prorettype,
        #         p.proargtypes, p.proallargtypes, p.proargmodes, p.proargnames,
        #         p.proargdefaults, p.protrftypes, p.prosrc, p.probin,
        #         pg_get_functiondef(p.oid), p.proconfig, p.proacl
        #  FROM pg_catalog.pg_extension AS e INNER JOIN
        #       pg_catalog.pg_depend AS d ON (d.refobjid = e.oid) INNER JOIN
        #       pg_catalog.pg_proc AS p ON (p.oid = d.objid)
        #  WHERE d.deptype = 'e' AND e.extname = 'pageinspect' ORDER BY proname;"  > ../pageinspect_1_13_1_functions_18_new.txt

        ext_func_1 = '''
            SELECT p.proname, p.pronamespace, p.proowner, p.prolang, p.procost,
                   p.prorows, p.provariadic, p.prosupport, p.prokind, p.prosecdef,
                   p.proleakproof, p.proisstrict, p.proretset, p.provolatile,
                   p.proparallel, p.pronargs, p.pronargdefaults, p.prorettype,
                   p.proargtypes, p.proallargtypes, p.proargmodes, p.proargnames,
                   p.proargdefaults, p.protrftypes, p.prosrc, p.probin,
                   pg_get_functiondef(p.oid), p.proconfig, p.proacl
              FROM pg_catalog.pg_extension AS e 
             INNER JOIN pg_catalog.pg_depend AS d ON (d.refobjid = e.oid) 
             INNER JOIN pg_catalog.pg_proc AS p ON (p.oid = d.objid)
             WHERE d.deptype = 'e' 
               AND e.extname = 'pageinspect' 
             ORDER BY proname;
        '''

        create = f"create extension pageinspect version '1.6';"

        console = PgPro.CommandManager(ent_version, 0)

        (
            console
                .start().sleep(2)
                .psql_x(PgPro.Queries.Version).print().write('output.txt')
                .psql_t(PgPro.Queries.PageInspectVersion).print("Installed version of the pageinspect extension")
                .psql_t(PgPro.Queries.PageInspectDefault).print("Default version of the pageinspect extension")
                .psql_t(PgPro.Queries.PageInspectAvailable).print("Available versions of the extension for installation").write('output.txt')
                .psql_x(PgPro.Queries.PageInspectFuncs).write(f"func_ent_{ent_version}.txt")
                .stop()
        )

    print(f"\n-- END --")

def main():
    check_env()
    get_available_extension_versions()

if __name__ == "__main__":
    main()