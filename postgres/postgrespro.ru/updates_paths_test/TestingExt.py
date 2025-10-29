import random, os, subprocess, sympy, uuid, PgPro, upgrade_paths, folder_map
from datetime import datetime


from operator import truediv



from PgPro import EntVersion

# from scipy.special import result


# https://postgrespro.ru/docs/postgresql/current/extend-extensions#EXTEND-EXTENSIONS-UPDATES

# python3 TestingExt.py
# >>> import os
# >>> _ = os.system('clear')
# >>> _ = os.system('pwd')
# >>> exec(open('TestingExt.py').read())

# ss -xlp | grep .s.PGSQL.
# kill -9 <pid>

# Get from available_versions.txt by get_available_extension_versions()
# ext_versions_by_pg_folder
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
    # print(upgrade_paths.thread[2])
    # print(folder_map.pg_entity[('v', 13)])

    if not os.environ.get("WORK_DIR"):
        print(f"WORK_DIR not found! Run the environment initialization script using 'source setup_env.sh'.")
        exit(1)

    if not os.environ.get("PROC_DIR"):
        print(f"PROC_DIR not found! Run the environment initialization script using 'source setup_env.sh'.")
        exit(1)

    for ent_version in range(PgPro.EntVersion.MIN, PgPro.EntVersion.MAX + 1):
        if os.environ.get(f"PG{ent_version}"):
            PgPro.CommandManager(ent_version).config()
        else:
            print(f"PG{ent_version} not found! Run the environment initialization script using 'source setup_env.sh'.")
            exit(1)

def get_available_extension_versions():
    print(f"-- Get available extension versions --")

    for ent_version in list(range(1, 30 + 1)): #list(range(PgPro.EntVersion.MIN, PgPro.EntVersion.REF + 1)):
        print(f"\nEnt-{ent_version}")

        console = PgPro.CommandManager(ent_version).start().sleep(2)

        (
            console
                .psql_x(PgPro.Queries.Version).print()
                .psql_t(PgPro.Queries.PageInspectVersion).print("Installed version of the pageinspect extension")
                .psql_t(PgPro.Queries.PageInspectDefault).print("Default version of the pageinspect extension")
                .psql_t(PgPro.Queries.PageInspectAvailable).print("Available versions of the extension for installation")
                .psql_t(PgPro.Queries.PageInspectAvailable2).print("Available ... 2").write('available_versions.txt', 'a+')
                # .psql_x(PgPro.Queries.PageInspectFuncs).write(f"func_ent_{ent_version}.txt")
        )

        if ent_version == PgPro.EntVersion.MAX:
            console.psql_x(PgPro.Queries.PageInspectTargetFunc).write('target_func_min.txt')

        console.stop()

    print(f"\n-- End --")

def setup_on_pg_base_min_ver_extension():
    print(f"\n-- setup the minimum version of the extension --")

    for ent_version in list(range(PgPro.EntVersion.MIN, PgPro.EntVersion.MAX + 1)):
        print(f"\n\nEnt-{ent_version}")
        (
            PgPro.CommandManager(ent_version)
                .start().sleep(2).print(" ! ")
                .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *before* the change")
                .psql_t(PgPro.Queries.PageInspectCreate(ext_versions[ent_version][0])).print()
                .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *after* the change")
                .stop()
        )

    # Для версии 18 нельзя перейти из 1.13 -> 1.6, можно перейти 1.6 -> 1.13

    # function of the target extension function target extension
    # print(f"\n\nEnt-{PgPro.EntVersion.MAX}")
    # # Для версии 18 нельзя перейти из 1.13 -> 1.6, можно перейти 1.6 -> 1.13
    # (
    #     PgPro.CommandManager(PgPro.EntVersion.MAX)
    #         .start().sleep(2)
    #         .psql_t(PgPro.Queries.PageInspectVersion).print("Installed version of the pageinspect extension")
    #         .psql(PgPro.Queries.PageInspectUpdatePath).print("Possible updates to the minimum and full versions of the extension")
    #         .stop()
    # )

    print(f"\n-- End --")

def get_target_func_extension():
    print(f"\n-- get the target functionally of the extension --")

    ext_target = {
        1: '1.13',
        2: '1.13.1'
    }
    print(f"\n\nEnt-{PgPro.EntVersion.REF} with extension version target '{ext_target}'")

    console = PgPro.CommandManager(PgPro.EntVersion.REF)

    (
        console
        .start().sleep(2)
        .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *before* the change")
        .psql_t(PgPro.Queries.PageInspectCreate(ext_target[1]))
        .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *after* the change")
        .psql_x(PgPro.Queries.PageInspectTargetFunc).write('target_func_extension_1.13.txt')
        .psql_t(PgPro.Queries.PageInspectDrop)
        .psql_t(PgPro.Queries.PageInspectCreate(ext_target[2]))
        .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *after* the change")
        .psql_x(PgPro.Queries.PageInspectTargetFunc).write('target_func_extension_1.13.1.txt')
    )

    console.stop()

    print(f"\n-- End --")

def test_k():
    print(f"\n-- Test K --")

    on_debug = sympy.false

    try:
        if os.environ.get("WORK_DIR"):
            result = subprocess.run(
                [f"rm -rf {os.environ.get("PROC_DIR")}/*"],
                shell=True,
                timeout=30,
                capture_output=True,
                text=True,
                encoding='utf-8',
                check=True
            )
            # print(f"STDOUT: {result.stdout}")
    except subprocess.CalledProcessError as ex:
        print(f"STDERR: {ex.stderr}")
        exit(1)

    tp = datetime.now().strftime('%Y%m%d_%H%M%S_%f')

    # Debugging
    test_thread = 1174 #1174 # 1038 #1023 #32092
    for item in range(test_thread, test_thread + 1):
    # Release
    # for item in range(1, len(upgrade_paths)):

        thread = upgrade_paths.thread[item]
        count_points = len(thread)

        print(f"thread : {item} -> count points = {count_points}")

        for point in range(0, count_points):

            current_entity = PgPro.Entity(thread[point])

            console = PgPro.CommandManager(current_entity.folder)

            if point == 0:
                print(f"Trek:\n  * {current_entity.label}")
                console.setup()
            else:
                print(f"  * [{point}] ->  {current_entity.label}")

            cmd_start = " ".join(console.switch('proc').start().command)

            console.sleep(2)

            if on_debug:
                (
                    console
                        .psql_t(PgPro.Queries.PageInspectVersion).print("[DEBUG], Version before change :")
                        .psql_t(PgPro.Queries.PageInspectAvailable2).print("[DEBUG], Available 2 :")
                )

            try:
                if point == 0:
                    console.psql_t(PgPro.Queries.PageInspectCreate(current_entity.extension)) #.print_command().print("[Install ext], Create :")
                else:
                    console.psql_t(PgPro.Queries.PageInspectUpdate(current_entity.extension)) #.print_command().print("[Update ext], Update :")
            except Exception:
                print(f"\nLaunching a faulty version as :\n{cmd_start}\n")
                print("Error by extension - - - - - - - - - - - - - - - - - - - - - - - - - -")
                break

            if on_debug:
                console.psql_t(PgPro.Queries.PageInspectVersion).print("[DEBUG], Version after change :")


            if current_entity.edition == 'e' and current_entity.major == 18 and current_entity.extension in ('1.13', '1.13.1'):
                (
                    console
                        .psql_x(PgPro.Queries.PageInspectTargetFunc).write(f"target_func_extension_{tp}.txt")
                        .diff(f"target_func_extension_{current_entity.extension}.txt", f"target_func_extension_{tp}.txt")
                )

            console.stop()

            # Next version
            if point + 1 < count_points:
                next_entity = PgPro.Entity(thread[point+1])
            else:
                next_entity = PgPro.Entity(thread[point])

            try:
                if not current_entity.folder == next_entity.folder:
                    console.upgrade(next_entity.folder) #.print_command().print("[Pg] Upgrade")
            except Exception:
                print(f"\nLaunching a faulty version as :\n{cmd_start}\n")
                print("Error by upgrade - - - - - - - - - - - - - - - - - - - - - - - - - -")
                break

    # test_thread = 5 :
    # Neither PostgresPro Standard nor PostgreSQL can be upgraded to Enterprise Edition with the major version less than 12.
    # Consider upgrading to EE 12+.
    # Failure, exiting

    # thread 1174 -> len = 5
    # Trek:
    #   * e-9(1.6)
    #   * [1] ->  e-11(1.8)
    #   * [2] ->  e-12(1.9)
    #   * [3] ->  e-14(1.9.2)
    #   * [4] ->  e-18(1.13)
    # Unexpected error: CalledProcessError
    #
    # Command:
    # ['/home/jomikk/work_dir/pg30/bin/psql', '--pset=pager=off', '-d', 'postgres', '-tAc', "alter extension pageinspect update to '1.13';"]
    # Output:
    #
    # ERROR:  extension "pageinspect" has no update path from version "1.9.2" to version "1.13"
    #
    #
    # The server was stopped by error or is was not running.
    # Error - - - - - - - - - - - - - - - - - - - - - - - - - -
    # thread 1175 -> len = 7
    # Trek:
    #   * e-9(1.6)
    #   * [1] ->  e-11(1.8)
    #   * [2] ->  e-12(1.9)
    #   * [3] ->  e-15(1.11.1)
    # Unexpected error: CalledProcessError
    #
    # Command:
    # ['/home/jomikk/work_dir/pg27/bin/psql', '--pset=pager=off', '-d', 'postgres', '-tAc', "alter extension pageinspect update to '1.11.1';"]
    # Output:
    #
    # ERROR:  function hash_bitmap_info(regclass, bigint) does not exist
    #
    #
    # The server was stopped by error or is was not running.
    # Error - - - - - - - - - - - - - - - - - - - - - - - - - -

    print(f"\n-- End --")

def test():
    print(f"\n-- Test --")

    try:
        result = subprocess.run(
            [f"rm -rf {os.environ.get("PROC_DIR")}/*"],
            shell=True,
            timeout=30,
            capture_output=True,
            text=True,
            encoding='utf-8',
            check=True
        )
        print(f"STDOUT: {result.stdout}")
    except subprocess.CalledProcessError as ex:
        print(f"STDERR: {ex.stderr}")
        exit(1)

    tp = datetime.now().strftime('%Y%m%d_%H%M%S_%f')
    ud = str(uuid.uuid4())

    print(f"{tp}; {ud}")

    current_ent_version = 9
    current_ext_version = '1.6'

    key: bool = sympy.true
    init: bool = sympy.true

    while key:

        print(f"ent, ext : ", current_ent_version, current_ext_version)

        console = PgPro.CommandManager(current_ent_version)

        if init:
            console.setup()
            ext_install = sympy.true

        (
            console
                .switch('proc')
                .start()
                .sleep(2)
                # .psql_t(PgPro.Queries.PageInspectVersion).print("[2] Version of the pageinspect extension")
        )

        if ext_install:
            (
                console
                    .psql_t(PgPro.Queries.PageInspectCreate(current_ext_version)) # .print("[3] Install ext")
                    .psql_t(PgPro.Queries.PageInspectVersion) # .print("[3] Version of the pageinspect extension")
            )
            ext_install = sympy.false
        else:
            (
                console
                    .psql_t(PgPro.Queries.PageInspectUpdate(current_ext_version)) #.print("[3] Update ext")
                    .psql_t(PgPro.Queries.PageInspectVersion) # .print("[3] Version of the pageinspect extension")
            )


        if current_ent_version == PgPro.EntVersion.MAX and current_ext_version in ('1.13', '1.13.1'):
            (

                console
                    .psql_x(PgPro.Queries.PageInspectTargetFunc).write(f"target_func_extension_{tp}.txt")
                    .diff(f"target_func_extension_{current_ext_version}.txt", f"target_func_extension_{tp}.txt")
            )
            key = sympy.false

        console.stop()

        # Next version ent
        if current_ent_version < PgPro.EntVersion.MAX:
            next_ent_version = 15 # random.randint(current_ent_version, PgPro.EntVersion.MAX)
        else:
            next_ent_version = PgPro.EntVersion.MAX

        print("         * ",current_ent_version, ' -> ', next_ent_version)

        # cp -r  ~/work_dir/pg16/data16 ~/work_dir/process_dir/data16
        # cp -r  ~/work_dir/pg17/data17 ~/work_dir/process_dir/data17
        # cp -r  ~/work_dir/pg18/data18 ~/work_dir/process_dir/data18
        # ~/work_dir/pg18/bin/pg_upgrade -D ~/work_dir/process_dir/data18 -d ~/work_dir/process_dir/data17 -B ~/work_dir/pg18/bin -b ~/work_dir/pg17/bin
        # ~/work_dir/pg18/bin/pg_upgrade -D ~/work_dir/process_dir/data18 -d ~/work_dir/process_dir/data16 -B ~/work_dir/pg18/bin -b ~/work_dir/pg16/bin

        if not current_ent_version == next_ent_version:
            console.upgrade(next_ent_version) # .print("[4.1] Upgrade")
            ext_install = sympy.true

        print("point exec 123456")

        index_current_ext_version = ext_versions[current_ent_version].index(current_ext_version) # by_next_ent_version
        count_next_ext_version = counts[next_ent_version]

        # Next version ext
        if index_current_ext_version < count_next_ext_version - 1:
            index_next_ext_version = random.randint(index_current_ext_version, count_next_ext_version - 1)
        else:
            index_next_ext_version = index_current_ext_version

        current_ent_version = next_ent_version
        current_ext_version = ext_versions[next_ent_version][index_next_ext_version]

    print(f"\n-- End --")

def simple_test():
    print(f"\n-- simple test --")

    ent_version = 18

    ext_target = '1.13'

    # метод set(ent_version) - на базовую версию с которой начинаем,
    # добавить метод switch(term-guid) - делаем копию, переключаемся на нее
    # добавить метода update(ent_version) - обновить копию, по терму это фактически одна папка
    console = PgPro.CommandManager(ent_version).start().sleep(2)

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
    test_k()
    # get_target_func_extension()
    # get_available_extension_versions()
    # setup_minimum_version_extension()
    # for i in range(50):
    #     test()
    # setup_ext_min()

if __name__ == "__main__":
    main()

