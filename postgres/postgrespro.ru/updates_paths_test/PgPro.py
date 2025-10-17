import sys, os, subprocess, time

from types import SimpleNamespace
from typing import Self, Literal
from enum import IntEnum

# python3 pg_subprocess.py

# ss -xlp | grep .s.PGSQL.
# kill -9 <pid>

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
    PageInspectCreate = lambda extversion : f"create extension if not exists pageinspect version '{extversion}'",
    PageInspectUpdate = lambda extversion : f"alter extension pageinspect update to '{extversion}'",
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
             ORDER BY proname;
    '''
)

class EntVersion(IntEnum):
    MIN = 9
    MAX = 18
    REF = 19 # Эталонная весия, по факту совпадает с MAX

class CommandManager:
    def __init__(self, ent_version : int, ext_version : int):
        pg_base = os.environ.get(f"PG{ent_version}")
        if not pg_base:
            raise ValueError(f"Environment variable PG{ent_version} not found.")

        self.path = {
                "pg": pg_base,
                "pg_ctl": os.path.join(pg_base, "bin", "pg_ctl"),
                "psql": os.path.join(pg_base, "bin", "psql"),
                "initdb": os.path.join(pg_base, "bin", "initdb"),
                "pg_config" : os.path.join(os.environ.get(f"PG{ent_version}"), "bin", "pg_config"),
                # Поменяется после копирования, сделать
                "dat": os.path.join(pg_base, f"data{ent_version}"),
        }

        self.command = []
        self.stdout = ""

    def start(self) -> "CommandManager":
        self.command = [
            self.path['pg_ctl'], "-D", self.path['dat'], "-l", self.path['dat'] + "/logfile", "start"
        ]
        return self.__execute()

    def stop(self) -> "CommandManager":
        self.command = [
            self.path['pg_ctl'], "-D", self.path['dat'], "-l", self.path['dat'] + "/logfile", "stop"
        ]
        return self.__execute()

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
                timeout=30,
                capture_output=True,  # Захватывает stdout и stderr
                text=True,            # Возвращает строки вместо bytes
                encoding='utf-8',     # Кодировка (опционально с text=True)
                check=True
            )
            # print(f"STDOUT: {result.stdout}")
            self.stdout = result.stdout
        except subprocess.CalledProcessError as ex:
            self.stop().print("The server was stopped by error.")
            print(f"STDERR: {ex.stderr}")
            if ex.process:
                ex.process.kill()
            exit(1)
        except subprocess.TimeoutExpired as ex:
            self.stop().print("The server was stopped by error.")
            print("Waiting timeout expired")
            print(f"STDERR: {ex.stderr}")
            if ex.process:
                ex.process.kill()
            exit(1)
        return self

    def sleep(self, seconds: int) -> "CommandManager":
        time.sleep(seconds)
        return self

    def print(self, message: str = "") -> "CommandManager":
        print(f"{message}\nSTDOUT:\n{self.stdout}")
        return self

    def print(self, message: str = "") -> "CommandManager":
        print(f"{message}\nSTDOUT:\n{self.stdout}")
        return self

    def write(self, file: str = "", mode: Literal['w', 'a+'] = 'w') -> "CommandManager":
        with open(file, mode, encoding='utf-8') as f:
            f.write(self.stdout)
        return self


