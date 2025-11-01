import sys, os, subprocess, logging, random, uuid, PgPro, shutil, upgrade_paths
from datetime import datetime
from time import sleep


# https://postgrespro.ru/docs/postgresql/current/extend-extensions#EXTEND-EXTENSIONS-UPDATES

# python3 TestingPageInspect.py

# python3
# >>> import os
# >>> _ = os.system('clear')
# >>> _ = os.system('pwd')
# >>> exec(open('TestingExt.py').read())

# ss -xlp | grep .s.PGSQL.
# kill -9 <pid>

def count_branch():
    # $(wc -l < ~/${BRANCHES}))
    return 30

def check_env():

    if not os.environ.get("WORK_DIR"):
        print(f"WORK_DIR not found! Run the environment initialization script using 'source setup_env.sh'.")
        exit(1)

    if not os.environ.get("PROC_DIR"):
        print(f"PROC_DIR not found! Run the environment initialization script using 'source setup_env.sh'.")
        exit(1)

    logger = logging.getLogger()

    for ent_version in range(1, count_branch() + 1):
        if os.environ.get(f"PG{ent_version}"):
            PgPro.CommandManager(ent_version,logger).config()
        else:
            print(f"PG{ent_version} not found! Run the environment initialization script using 'source setup_env.sh'.")
            exit(1)

def get_available_extension_versions():
    print(f"-- Get available extension versions --")
    logger = logging.getLogger()

    for version in list(range(1, count_branch() + 1)):
        print(f"\nEnt-{version}")

        console = PgPro.CommandManager(version, logger).start().sleep(2)

        (
            console
                .psql_x(PgPro.Queries.Version).print()
                .psql_t(PgPro.Queries.PageInspectVersion).print("Installed version of the pageinspect extension")
                .psql_t(PgPro.Queries.PageInspectDefault).print("Default version of the pageinspect extension")
                .psql_t(PgPro.Queries.PageInspectAvailable).print("Available versions of the extension for installation")
                .psql_t(PgPro.Queries.PageInspectAvailable2).print("Available ... 2").write('available_versions.txt', 'a+')
        )

        if version == count_branch():
            console.psql_x(PgPro.Queries.PageInspectTargetFunc).write('target_func_min.txt')

        console.stop()

    print(f"\n-- End --")

def get_target_func_extension():
    print(f"\n-- The target functionally of the extension --")
    logger = logging.getLogger()

    if os.environ.get("PROC_DIR"):
        result = PgPro.bash(f"rm -rf {os.environ.get("PROC_DIR")}/*")
        if not result.returncode == 0:
            logger.info(f"STDERR: {result.stderr}")
            exit(1)

    current_entity = PgPro.Entity(('e', 18, '1.13'))

    console = PgPro.CommandManager(current_entity.folder, logger).setup().switch('proc')

    (
        console
        .start().sleep(2)
        .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *before* the change")
        .psql_t(PgPro.Queries.PageInspectCreate(current_entity.extension))
        .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *after* the change")
        .psql_x(PgPro.Queries.PageInspectTargetFunc).write(f"target_func_extension_{current_entity.extension}.txt")
        .psql_t(PgPro.Queries.PageInspectDrop)
        .psql_t(PgPro.Queries.PageInspectCreate('1.13.1'))
        .psql_t(PgPro.Queries.PageInspectVersion).print("The version of the pageinspect extension *after* the change")
        .psql_x(PgPro.Queries.PageInspectTargetFunc).write('target_func_extension_1.13.1.txt')
    )

    console.stop()

    print(f"\n-- End --")

def test_k():

    logger = logging.getLogger()

    logger.info("-- Test K --")

    on_debug = False

    # Debugging
    test_thread = 1
    for item in range(test_thread, test_thread + 638):
    # Release
    # for item in range(1, len(upgrade_paths)):

        if os.environ.get("PROC_DIR") :
            for folder in range(1, count_branch() + 1):
                dat_proc = f"{os.environ.get("PROC_DIR")}/data{folder}"
                if os.path.exists(dat_proc):
                    # print(f"rm {dat_proc}")
                    shutil.rmtree(dat_proc)

        # print("Pause 10 sec, check PROC_DIR")
        # sleep(10)

        tp = datetime.now().strftime('%Y%m%d_%H%M%S_%f')

        thread = upgrade_paths.thread[item]
        count_points = len(thread)

        logger.info(f"thread : {item} -> count points = {count_points}")

        for point in range(0, count_points):

            current_entity = PgPro.Entity(thread[point])

            console = PgPro.CommandManager(current_entity.folder, logger)

            if point == 0:
                logger.info(f"Trek:\n  * {current_entity.label}")
                console.setup()
            # else:
            #     logger.info(f"  * [{point}] ->  {current_entity.label}")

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
                logger.info(f"\nLaunching a faulty version as :\n{cmd_start}\n")
                logger.info(f"Error by extension - - - - - - - - - - - - - - - - - - - - - - - - - -\n")
                break

            if on_debug:
                console.psql_t(PgPro.Queries.PageInspectVersion).print("[DEBUG], Version after change :")


            if current_entity.edition == 'e' and current_entity.major == 18 and current_entity.extension in ('1.13', '1.13.1'):
                target_func_by_thread = f"target_func_extension_by_thread_{item}_ext_{current_entity.extension}_tp_{tp}.txt"
                (
                    console
                        .psql_x(PgPro.Queries.PageInspectTargetFunc).write(target_func_by_thread)
                        .diff(f"target_func_extension_{current_entity.extension}.txt", target_func_by_thread)
                )

            console.stop()

            # Next version
            if point + 1 < count_points:
                next_entity = PgPro.Entity(thread[point+1])
            else:
                next_entity = PgPro.Entity(thread[point])

            try:
                if not current_entity.folder == next_entity.folder:
                    logger.info(f"  * [{point+1}] ->  {next_entity.label}")
                    console.upgrade(next_entity.folder) #.print_command().print("[Pg] Upgrade")
            except Exception:
                logger.info(f"\nLaunching a faulty version as :\n{cmd_start}\n")
                logger.info(f"Error by upgrade - - - - - - - - - - - - - - - - - - - - - - - - - -\n")
                break

    logger.info(f"\n-- End --")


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

def test():
    # -------------------------------------------------------------------------
    # !!! Need to be rewriting
    # -------------------------------------------------------------------------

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

    key: bool = True
    init: bool = True
    logger = logging.getLogger()
    while key:

        print(f"ent, ext : ", current_ent_version, current_ext_version)

        console = PgPro.CommandManager(current_ent_version, logger)

        if init:
            console.setup()
            ext_install = True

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
            ext_install = False
        else:
            (
                console
                    .psql_t(PgPro.Queries.PageInspectUpdate(current_ext_version)) #.print("[3] Update ext")
                    .psql_t(PgPro.Queries.PageInspectVersion) # .print("[3] Version of the pageinspect extension")
            )


        if current_ent_version == 18 and current_ext_version in ('1.13', '1.13.1'):
            (

                console
                    .psql_x(PgPro.Queries.PageInspectTargetFunc).write(f"target_func_extension_{tp}.txt")
                    .diff(f"target_func_extension_{current_ext_version}.txt", f"target_func_extension_{tp}.txt")
            )
            key = False

        console.stop()

        # Next version ent
        if current_ent_version < 18:
            next_ent_version = 15 # random.randint(current_ent_version, 18)
        else:
            next_ent_version = 18

        print("         * ",current_ent_version, ' -> ', next_ent_version)

        # cp -r  ~/work_dir/pg16/data16 ~/work_dir/process_dir/data16
        # cp -r  ~/work_dir/pg17/data17 ~/work_dir/process_dir/data17
        # cp -r  ~/work_dir/pg18/data18 ~/work_dir/process_dir/data18
        # ~/work_dir/pg18/bin/pg_upgrade -D ~/work_dir/process_dir/data18 -d ~/work_dir/process_dir/data17 -B ~/work_dir/pg18/bin -b ~/work_dir/pg17/bin
        # ~/work_dir/pg18/bin/pg_upgrade -D ~/work_dir/process_dir/data18 -d ~/work_dir/process_dir/data16 -B ~/work_dir/pg18/bin -b ~/work_dir/pg16/bin

        if not current_ent_version == next_ent_version:
            console.upgrade(next_ent_version) # .print("[4.1] Upgrade")
            ext_install = True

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

def main():
    check_env()
    logging.basicConfig(
        level=logging.INFO,
        format='%(message)s',
        handlers=[
            logging.FileHandler(f"{os.environ.get("WORK_DIR")}/testing.log", encoding='utf-8'),
            logging.StreamHandler(sys.stdout)
        ]
    )

    # get_target_func_extension()
    test_k()

    # get_available_extension_versions()
    # setup_minimum_version_extension()
    # for i in range(50):
    #     test()
    # setup_ext_min()

if __name__ == "__main__":
    main()

# Из 532 цепочек, ошибочны - 368
# 56 : function hash_bitmap_info(regclass, bigint) does not exist
# 30 : function page_checksum(bytea, integer) does not exist
# 118 : function bt_page_items(bytea) does not exist
# 164 : Restoring database schemas in the new cluster # *failure*
#
# На цепочке 126, расхождение между функционалом с эталонной версии
# (эталон версия это версия с origin/12968-ent-master-3 и 1.13 для расширения)
# thread : 126 -> count points = 2
# Trek:
#   * v-18(1.13)
#   * [1] ->  e-18(1.13)


