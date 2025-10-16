import subprocess, os, time
from types import SimpleNamespace

from typing import Self

# python3 pg_subprocess.py

# ss -xlp | grep .s.PGSQL.
# kill -9 <pid>

Queries = SimpleNamespace(
    Version = "select version();",
    ExtVersion = lambda extname : f"select * from pg_extension where extname = '{extname}';",
    PageInspectVersion = "select extversion from pg_extension where extname = 'pageinspect';",
    PageInspectDefault='''
        select default_version 
          from pg_available_extensions 
         where name = 'pageinspect';   
    ''',
    PageInspectAvailable='''
        select array_agg(version order by 
                                 (string_to_array(version, '.'))[1]::int,
                                 (string_to_array(version, '.'))[2]::int NULLS FIRST,
                                 (string_to_array(version, '.'))[3]::int NULLS FIRST
                        ) as versions_array
         from pg_available_extension_versions 
        where name = 'pageinspect';
    ''',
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
    '''

)


class CommandManager:
    def __init__(self, ent_version : int, ext_version : int):
        pg_base = os.environ.get(f"PG{ent_version}")
        if not pg_base:
            raise ValueError(f"Environment variable PG{ent_version} not found.")

        self.path = {
                "pg": pg_base,
                "dat": os.path.join(pg_base, f"data{ent_version}"),
                "pg_ctl": os.path.join(pg_base, "bin", "pg_ctl"),
                "psql": os.path.join(pg_base, "bin", "psql"),
                "initdb": os.path.join(pg_base, "bin", "initdb"),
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
            print(f"STDERR: {ex.stderr}")
            exit(1)
        except subprocess.TimeoutExpired as ex:
            print("Waiting timeout expired")
            exit(1)
        return self

    def sleep(self, seconds: int) -> "CommandManager":
        time.sleep(seconds)
        return self

    def print(self, message: str = "") -> "CommandManager":
        print(f"{message}\nSTDOUT:\n{self.stdout}")
        return self

    def write(self, file: str = "") -> "CommandManager":
        with open(file, 'a+', encoding='utf-8') as f:
            f.write(self.stdout)
        return self


