import random, subprocess, os, PgPro

from PgPro import EntVersion

# from scipy.special import result


# https://postgrespro.ru/docs/postgresql/current/extend-extensions#EXTEND-EXTENSIONS-UPDATES

# python3 TestingExt.py

# ss -xlp | grep .s.PGSQL.
# kill -9 <pid>

# Get from available_versions.txt by get_available_extension_versions()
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
    18: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.2', '1.10', '1.10.1', '1.11', '1.11.1', '1.12', '1.12.1', '1.13', '1.13.1'],
    19: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.2', '1.10', '1.10.1', '1.11', '1.11.1', '1.12', '1.12.1', '1.13', '1.13.1']
}

counts = {ent_version: len(versions) for ent_version, versions in ext_versions.items()}

def check_env():
    if not os.environ.get("WORK_DIR"):
        print(f"WORK_DIR not found! Run the environment initialization script using 'source setup_env.sh'.")
        exit(1)

    for ent_version in range(PgPro.EntVersion.MIN, PgPro.EntVersion.MAX + 1):
        if os.environ.get(f"PG{ent_version}"):
            PgPro.CommandManager(ent_version, 0).config()
        else:
            print(f"PG{ent_version} not found! Run the environment initialization script using 'source setup_env.sh'.")
            exit(1)

def get_available_extension_versions():
    print(f"-- Get available extension versions --")

    for ent_version in list(range(PgPro.EntVersion.MIN, PgPro.EntVersion.REF + 1)):
        print(f"\nEnt-{ent_version}")

        console = PgPro.CommandManager(ent_version, 0).start().sleep(2)

        (
            console
                .psql_x(PgPro.Queries.Version).print()
                .psql_t(PgPro.Queries.PageInspectVersion).print("Installed version of the pageinspect extension")
                .psql_t(PgPro.Queries.PageInspectDefault).print("Default version of the pageinspect extension")
                .psql_t(PgPro.Queries.PageInspectAvailable).print("Available versions of the extension for installation")
                .psql_t(PgPro.Queries.PageInspectAvailable2).print("Available ... 2").write('available_versions.txt', 'a+')
                .psql_x(PgPro.Queries.PageInspectFuncs).write(f"func_ent_{ent_version}.txt")
        )

        if ent_version == PgPro.EntVersion.MAX:
            console.psql_x(PgPro.Queries.PageInspectTargetFunc).write('target_func_min.txt')

        console.stop()

    print(f"\n-- End --")

def setup_minimum_version_extension():
    print(f"\n-- setup the minimum version of the extension --")

    for ent_version in list(range(PgPro.EntVersion.MIN, PgPro.EntVersion.MAX + 1)):
        print(f"\n\nEnt-{ent_version}")
        (
            PgPro.CommandManager(ent_version, 0)
                .start().sleep(2).print(" ! ")
                .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *before* the change")
                .psql_t(PgPro.Queries.PageInspectCreate(ext_versions[ent_version][0])).print()
                .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *after* the change")
                .stop()
        )

    # Для версии 18 нельзя перейти из 1.13 -> 1.6, можно перейти 1.6 -> 1.13

    ext_target = '1.13'
    print(f"\n\nEnt-{PgPro.EntVersion.REF} with extension version target '{ext_target}'")
    (
        PgPro.CommandManager(PgPro.EntVersion.REF, 0)
        .start().sleep(2)
        .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *before* the change")
        .psql_t(PgPro.Queries.PageInspectCreate(ext_target)).print()
        .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *after* the change")
        .psql_x(PgPro.Queries.PageInspectTargetFunc).write('target_func_extension_1v13.txt')
        .stop()
    )

    # function of the target extension function target extension
    # print(f"\n\nEnt-{PgPro.EntVersion.MAX}")
    # # Для версии 18 нельзя перейти из 1.13 -> 1.6, можно перейти 1.6 -> 1.13
    # (
    #     PgPro.CommandManager(PgPro.EntVersion.MAX, 0)
    #         .start().sleep(2)
    #         .psql_t(PgPro.Queries.PageInspectVersion).print("Installed version of the pageinspect extension")
    #         .psql(PgPro.Queries.PageInspectUpdatePath).print("Possible updates to the minimum and full versions of the extension")
    #         .stop()
    # )

    print(f"\n-- End --")

def simple_test():
    print(f"\n-- simple test --")

    ent_version = 18

    ext_target = '1.13'

    # метод set(ent_version) - на базовую версию с которой начинаем,
    # добавить метод switch(term-guid) - делаем копию, переключаемся на нее
    # добавить метода update(ent_version) - обновить копию, по терму это фактически одна папка
    console = PgPro.CommandManager(ent_version, 0).start().sleep(2)

    install_ext_version = (
         console.psql_t(PgPro.Queries.PageInspectVersion).stdout.strip()
    )

    index_ext_version = ext_versions[ent_version].index(install_ext_version)
    index_ext_target = ext_versions[ent_version].index(ext_target)
    count_ext_version = counts[ent_version]

    # if not index_version == index_target:
    #     (
    #         console
    #            .psql_t(PgPro.Queries.PageInspectUpdate("'1.13'"))
    #            .psql_x(PgPro.Queries.PageInspectKarina).write('target_func.txt')
    #            .psql_t(PgPro.Queries.PageInspectUpdate(f"'{install_version}'"))
    #     )

    print(f"count_ext_version = {count_ext_version}; install_ext_version = {install_ext_version};", index_ext_version)

    while index_ext_version < index_ext_target:
        index_next_ext_version = random.randint(index_ext_version, index_ext_target)
        next_ext_version = ext_versions[ent_version][index_next_ext_version]
        console.psql_t(PgPro.Queries.PageInspectUpdate(next_ext_version))
        print(f"next : index; version = ", index_next_ext_version, "; ", next_ext_version)
        index_ext_version = index_next_ext_version

    console.psql_x(PgPro.Queries.PageInspectTargetFunc).write('target_func_extension_path.txt')

    console.stop()

    print(f"\n-- End --")

def main():
    check_env()
    # get_available_extension_versions()
    # setup_minimum_version_extension()
    simple_test()
    # setup_ext_min()

if __name__ == "__main__":
    main()
