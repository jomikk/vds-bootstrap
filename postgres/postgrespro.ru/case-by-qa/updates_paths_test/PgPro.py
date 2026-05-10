import sys, os, subprocess, shlex, time, logging, folder_map
from logging import Logger

from types import SimpleNamespace
from typing import Self, Literal

# python3 pg_subprocess.py

# ss -xlp | grep .s.PGSQL.
# kill -9 <pid>


def bash(command):
    try:
        result = subprocess.run(
            shlex.split(command),
            capture_output=True,
            encoding='utf-8',
            text=True,
            check=True
        )
        return result
    except subprocess.CalledProcessError as ex:
        return ex

Queries = SimpleNamespace(
    Version = "select version();",
    ExtVersion = lambda extname : f"select * from pg_extension where extname = '{extname}';",
    PageInspectVersion = "select extversion from pg_extension where extname = 'pageinspect';",
    PageInspectDefault = '''
        select default_version 
          from pg_available_extensions 
         where name = 'pageinspect';   
    ''',
    PageInspectUpdatePath = "SELECT * FROM pg_extension_update_paths('pageinspect') where source in ('1.6','1.13');",
    PageInspectAvailable = '''
        select array_agg(version order by 
                                 (string_to_array(version, '.'))[1]::int,
                                 (string_to_array(version, '.'))[2]::int NULLS FIRST,
                                 (string_to_array(version, '.'))[3]::int NULLS FIRST
                        ) as versions_array
         from pg_available_extension_versions 
        where name = 'pageinspect';
    ''',
    PageInspectAvailable2 = '''
        select (select current_setting('server_version_num')::int / 10000)::text || 
                ' : [' || string_agg(quote_literal(version), ', ' 
                                     order by 
                                       (string_to_array(version, '.'))[1]::int,
                                       (string_to_array(version, '.'))[2]::int nulls first,
                                       (string_to_array(version, '.'))[3]::int nulls first
                       ) || '],' as versions_array
         from pg_available_extension_versions 
        where name = 'pageinspect';
    ''',
    # create extension pageinspect version '1.6';
    PageInspectCreate = lambda extversion : f"create extension if not exists pageinspect version '{extversion}';",
    PageInspectUpdate = lambda extversion : f"alter extension pageinspect update to '{extversion}';",
    PageInspectDrop = f"drop extension if exists pageinspect;",
    PageInspectFuncs = '''
            SELECT p.proname as function_name,
                   pg_get_function_arguments(p.oid) as arguments,
                   pg_get_function_result(p.oid) as return_type
              FROM pg_proc p
              JOIN pg_depend d ON p.oid = d.objid
              JOIN pg_extension e ON d.refobjid = e.oid
             WHERE e.extname =  'pageinspect'
               AND d.deptype = 'e'
             ORDER BY p.proname, pg_get_function_arguments(p.oid);
    ''',
    # Карина: Чтобы результат был читаемым, полезно перед ним \x сделать. Я у себя вот как-то так делаю ручками, но ты в скрипте делай, как тебе удобно
    # bin/psql postgres -c '\x' -c "SELECT ... "  > ../pageinspect_1_13_1_functions_18_new.txt
    PageInspectTargetFunc = '''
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
             ORDER BY proname, pronargs;
    '''
)

class Entity:
    def __init__(self, values):
        self.edition = values[0]
        self.major = values[1]
        self.extension = values[2]
        self.folder = folder_map.pg_entity[(self.edition, self.major)]
        self.label = f"{self.edition}-{self.major}({self.extension})"

class CommandManager:
    def __init__(self, entity : int, logger : Logger):
        pg_base = os.environ.get(f"PG{entity}")
        if not pg_base:
            raise ValueError(f"Environment variable PG{entity} not found.")

        pg_proc = os.environ.get("PROC_DIR")
        if not pg_proc:
            raise ValueError(f"Environment variable PROC_DIR not found.")

        self.layer: Literal['base', 'proc'] = 'base'

        self.path = {
                # Edition
                "pg_base": pg_base,
                "pg_proc": pg_proc,
                # Bin
                "pg_bin": os.path.join(pg_base, "bin"),
                "pg_ctl": os.path.join(pg_base, "bin", "pg_ctl"),
                "initdb": os.path.join(pg_base, "bin", "initdb"),
                "psql": os.path.join(pg_base, "bin", "psql"),
                "pg_config" : os.path.join(pg_base, "bin", "pg_config"),
                # Directory of data
                "dat_base": os.path.join(pg_base, f"data{entity}"),
                "dat_proc": os.path.join(pg_proc, f"data{entity}")
        }

        self.logger = logger

        self.command = []
        self.stdout = ""


    def switch(self, layer: Literal['base', 'proc'] = 'base') -> "CommandManager":
        self.layer = layer
        return self

    def setup(self) -> "CommandManager":
        self.command = [
            "cp", "-r", self.path['dat_base'], self.path['pg_proc']
        ]
        return self.__execute()

    def upgrade(self, next_entity) -> "CommandManager":
        next_pg_base = os.environ.get(f"PG{next_entity}")
        next_dat_base = os.path.join(next_pg_base, f"data{next_entity}")
        self.command = [
            "cp", "-r", f"{next_dat_base}", self.path['pg_proc']
        ]
        self.__execute()

        next_pg_bin = os.path.join(next_pg_base, "bin")
        next_pg_upgrade = os.path.join(next_pg_base, "bin", "pg_upgrade")
        next_dat_proc = os.path.join(self.path['pg_proc'], f"data{next_entity}")
        self.command = [
            next_pg_upgrade, "-D", next_dat_proc, "-d", self.path['dat_proc'], "-B", next_pg_bin, "-b", self.path['pg_bin']
        ]

        return self.__execute()

    def start(self) -> "CommandManager":
        if self.layer == 'base':
            self.command = [
                self.path['pg_ctl'], "-D", self.path['dat_base'], "-l", self.path['dat_base'] + "/logfile", "start"
            ]
        if self.layer == 'proc':
            self.command = [
                self.path['pg_ctl'], "-D", self.path['dat_proc'], "-l", self.path['dat_base'] + "/logfile", "start"
            ]
        return self.__execute()

    def stop(self) -> "CommandManager":
        if self.layer == 'base':
            self.command = [
                self.path['pg_ctl'], "-D", self.path['dat_base'], "-l", self.path['dat_base'] + "/logfile", "stop"
            ]
        if self.layer == 'proc':
            self.command = [
                self.path['pg_ctl'], "-D", self.path['dat_proc'], "-l", self.path['dat_base'] + "/logfile", "stop"
            ]

        return self.__execute()

    def __stop_by_error(self) -> "CommandManager":
        if self.layer == 'base':
            self.command = [
                self.path['pg_ctl'], "-D", self.path['dat_base'], "-l", self.path['dat_base'] + "/logfile", "stop"
            ]
        if self.layer == 'proc':
            self.command = [
                self.path['pg_ctl'], "-D", self.path['dat_proc'], "-l", self.path['dat_base'] + "/logfile", "stop"
            ]

        try:
            subprocess.run(
                self.command,
                timeout=120,
                capture_output=True,  # Захватывает stdout и stderr
                text=True,            # Возвращает строки вместо bytes
                encoding='utf-8',     # Кодировка (опционально с text=True)
                check=True
            )
        except subprocess.CalledProcessError as ex:
            self.logger.info(f"Unexpected error: {type(ex).__name__} \n")
            self.logger.info(f"Command:\n{ex.cmd}\nOutput:\n{ex.output}\n")

        return self

    def psql(self, sql_command: str) -> "CommandManager":
        self.command = [
            self.path['psql'], "--pset=pager=off", "-d", "postgres", "-c", sql_command
        ]
        return self.__execute()

    def psql_x(self, sql_command: str) -> "CommandManager":
        self.command = [
            self.path['psql'], "--pset=pager=off", "-d", "postgres", "-xc", sql_command
        ]
        return self.__execute()

    def psql_t(self, sql_command: str) -> "CommandManager":
        self.command = [
            self.path['psql'], "--pset=pager=off", "-d", "postgres", "-tAc", sql_command
        ]
        return self.__execute()

    def config(self) -> "CommandManager":
        self.command = [
            self.path['pg_config'], '--bindir', '--version'
        ]
        return self.__execute()

    def __execute(self) -> "CommandManager":
        try:
            result = subprocess.run(
                self.command,
                timeout=120,
                capture_output=True,  # Захватывает stdout и stderr
                text=True,            # Возвращает строки вместо bytes
                encoding='utf-8',     # Кодировка (опционально с text=True)
                check=True
            )
            self.stdout = result.stdout
        except subprocess.CalledProcessError as ex:
            self.logger.info(f"Unexpected error: {type(ex).__name__}\n")
            self.logger.info(f"Command:\n{ex.cmd}\n\nOutput:\n : {ex.output}\n : {ex.stderr}\n")
            # print(f"Command:\n{ex.cmd}\n\nOutput:\n : {ex.output}\n : {ex.stderr}\n")
            self.logger.info("The server was stopped by error or is was not running.")
            self.__stop_by_error()
            raise
        except subprocess.TimeoutExpired as ex:
            self.logger.info(f"Unexpected error: {type(ex).__name__}\n")
            self.logger.info(f"Command:\n{ex.cmd}\nOutput:\n : {ex.output}\n : {ex.stderr}\n")
            # print(f"Print - Command:\n{ex.cmd}\nOutput:\n : {ex.output}\n : {ex.stderr}\n")
            self.logger.info("Waiting timeout expired")
            self.logger.info("The server was stopped by error or is was not running.")
            self.__stop_by_error()
            raise
        return self

    def sleep(self, seconds: int) -> "CommandManager":
        time.sleep(seconds)
        return self

    def print(self, message: str = "") -> "CommandManager":
        print(f"{message}\nSTDOUT:\n{self.stdout}")
        return self

    def print_command(self, message: str = "") -> "CommandManager":
        print(f"{message}\nCommand:\n{" ".join(self.command)}")
        return self

    def write(self, file: str = "", mode: Literal['w', 'a+'] = 'w') -> "CommandManager":
        with open(file, mode, encoding='utf-8') as f:
            f.write(self.stdout)
        return self

    def diff(self, file1, file2):
        try:
            result = subprocess.run(
                ['diff', file1, file2],
                capture_output=True,
                text=True,
                check=False
            )

            if result.returncode == 0:
                self.logger.info("✅ The files are identical")
            elif result.returncode == 1:
                self.logger.info("❌ Differences found:")
                self.logger.info(result.stdout)
            else:
                self.logger.info(f"Runtime error - diff: {result.stderr}")

        except FileNotFoundError:
            self.logger.info("The diff utility was not found.")
        except Exception as e:
            self.logger.info(f"Error: {e}")

        return self


