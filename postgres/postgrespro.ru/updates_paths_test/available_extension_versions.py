import random, subprocess, os, PgPro


# from scipy.special import result


# https://postgrespro.ru/docs/postgresql/current/extend-extensions#EXTEND-EXTENSIONS-UPDATES

# python3 available_extension_versions.py

# ss -xlp | grep .s.PGSQL.
# kill -9 <pid>
ext_versions = {
    9: ['1.6'],
    10: ['1.5', '1.6', '1.7'],
    11: ['1.5', '1.6', '1.7', '1.8'],
    12: ['1.5', '1.6', '1.7', '1.8', '1.9'],
    13: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1'],
    14: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.2', '1.9.3'],
    15: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.2', '1.10', '1.10.1', '1.11', '1.11.1', '1.11.2'],
    16: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.2', '1.10', '1.10.1', '1.11', '1.11.1', '1.12', '1.12.1', '1.12.2'],
    17: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.2', '1.10', '1.10.1', '1.11', '1.11.1', '1.12', '1.12.1', '1.12.2'],
    18: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.2', '1.10', '1.10.1', '1.11', '1.11.1', '1.12', '1.12.1', '1.13', '1.13.1']
}

counts = {ent_version: len(versions) for ent_version, versions in ext_versions.items()}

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

        create = f"create extension pageinspect version '1.6';"

        console = PgPro.CommandManager(ent_version, 0).start().sleep(2)

        (
            console
                .psql_x(PgPro.Queries.Version).print()
                .psql_t(PgPro.Queries.PageInspectVersion).print("Installed version of the pageinspect extension")
                .psql_t(PgPro.Queries.PageInspectDefault).print("Default version of the pageinspect extension")
                .psql_t(PgPro.Queries.PageInspectAvailable).print("Available versions of the extension for installation")
                .psql_t(PgPro.Queries.PageInspectAvailable2).print("Available ... 2").write('output.txt', 'a+')
                .psql_x(PgPro.Queries.PageInspectFuncs).write(f"func_ent_{ent_version}.txt")
        )

        if ent_version == 17:
            console.psql_x(PgPro.Queries.PageInspectKarina).write('karina.txt')

        console.stop()

    print(f"\n-- End --")

def setup_ext_min():
    print(f"\n-- Begin : setup_ext_min --")

    for ent_version in list(range(9, 18)):
        print(f"\n\nEnt version: {ent_version}")
        (
            PgPro.CommandManager(ent_version, 0)
                .start().sleep(2)
                .psql_t(PgPro.Queries.PageInspectVersion).print("before")
                .psql_t(PgPro.Queries.PageInspectUpdate("'1.6'")).print()
                .psql_t(PgPro.Queries.PageInspectVersion).print("after")
                .stop()
        )

    # Для версии 18 нельзя перейти из 1.13 -> 1.6, можно перейти 1.6 -> 1.13
    (
        PgPro.CommandManager(18, 0)
            .start().sleep(2)
            .psql_t(PgPro.Queries.PageInspectVersion).print(f"\n\nEnt version: 18")
            .psql(PgPro.Queries.PageInspectUpdatePath).print("UpdatePath")
            .stop()
    )

    print(f"\n-- End --")

def simple_test():
    print(f"\n-- Begin --")

    console = PgPro.CommandManager(18, 0).start().sleep(2)

    install_version = (
         console.psql_t(PgPro.Queries.PageInspectVersion).stdout.strip()
    )

    index_version = ext_versions[18].index(install_version)
    index_target = ext_versions[18].index('1.13')
    count_version = counts[18]

    if not index_version == index_target:
        (
            console
               .psql_t(PgPro.Queries.PageInspectUpdate("'1.13'"))
               .psql_x(PgPro.Queries.PageInspectKarina).write('target_func.txt')
               .psql_t(PgPro.Queries.PageInspectUpdate(f"'{install_version}'"))
        )


    if index_version < index_target:
        for step in list(range(1, 10 + 1)):
            next_version = random.randint(index_version, index_target)
            print(f"install_version = {install_version}; (i,c,n) : ", index_version, count_version, next_version)
            index_version = next_version

    console.stop()

    print(f"\n-- End --")

def main():
    check_env()
    # get_available_extension_versions()
    # simple_test()
    setup_ext_min()

if __name__ == "__main__":
    main()