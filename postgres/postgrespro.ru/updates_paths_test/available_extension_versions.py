import subprocess, os, time, PgPro

# from scipy.special import result


# https://postgrespro.ru/docs/postgresql/current/extend-extensions#EXTEND-EXTENSIONS-UPDATES

# python3 available_extension_versions.py

# ss -xlp | grep .s.PGSQL.
# kill -9 <pid>

def check_env():
    # проверка переменных основной директории
    if not os.environ.get("WORK_DIR"):
        print(f"WORK_DIR not found! Run the environment initialization script using 'source setup_env.sh'.")
        exit(1)

    if os.environ.get("WORK_DIR") == None:
        print("Не обнаружено WORK_DIR! Запустите скрипт инициализации окружения через 'source setup_env.sh'")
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

        print(f"Ent version: {ent_version}  -->")

        pg_ver = f"select version();"

        pg_ext = f"select extversion from pg_extension  where extname = 'pageinspect';"

        ext_avail = f'''
            select name, default_version, comment 
              from pg_available_extensions 
             where name = 'pageinspect';
        '''

        ext_vers = f'''
            select array_agg(version order by 
                                     (string_to_array(version, '.'))[1]::int,
                                     (string_to_array(version, '.'))[2]::int NULLS FIRST,
                                     (string_to_array(version, '.'))[3]::int NULLS FIRST
                            ) as versions_array
             from pg_available_extension_versions 
            where name = 'pageinspect';
        '''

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

        ext_func_2 = '''
            SELECT p.proname as function_name,
                   pg_get_function_arguments(p.oid) as arguments,
                   pg_get_function_result(p.oid) as return_type
              FROM pg_proc p
              JOIN pg_depend d ON p.oid = d.objid
              JOIN pg_extension e ON d.refobjid = e.oid
             WHERE e.extname =  'pageinspect'
               AND d.deptype = 'e'
             ORDER BY p.proname, pg_get_function_arguments(p.oid);
        '''

        create = f"create extension pageinspect version '1.6';"


        (
            PgPro.CommandManager(ent_version, 0)
                .start()
                .sleep(2)
                .psql_x(pg_ver)
                .print("pg version")
                .psql_t(pg_ext)
                .print("Installed version of the pageinspect extension")
                .psql(ext_avail)
                .print()
                .psql_t(ext_vers)
                .print("Available versions of the extension for installation")
                # .psql_x(query_func_min)
                # .print()
                .stop()
        )

    print(f"\n-- END --")

def mini_test():
    ent_version = 16
    path = {
        "pg": os.environ.get(f"PG{ent_version}"),
        "dat": os.environ.get(f"PG{ent_version}") + f"/data{ent_version}",
        "pg_ctl": os.environ.get(f"PG{ent_version}") + "/bin/pg_ctl",

    }
    print(path["pg"], path["dat"])

def main():
    check_env()
    # mini_test()
    get_available_extension_versions()

if __name__ == "__main__":
    main()