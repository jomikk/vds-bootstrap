import subprocess, os, time

# python3 test_with_ext.py

def parse_versions(curr_ext, next_ext):
    curr_parts = [int(x) for x in curr_ext.split('.')]
    next_parts = [int(x) for x in next_ext.split('.')]
    
    #добавляем нули к версиям из 2-цх чисел 
    max_len = max(len(curr_parts), len(next_parts))
    curr_parts.extend([0] * (max_len - len(curr_parts)))
    next_parts.extend([0] * (max_len - len(next_parts)))
    
    return curr_parts, next_parts

def can_upgrade_ext(curr_ext, next_ext):
    if curr_ext == next_ext:
        return True #сменить на False, если надо пропускать мажоры, если у них одинаковые версии pageinspect
    
    curr_parts, next_parts = parse_versions(curr_ext, next_ext)
    for cp, np in zip(curr_parts, next_parts):
        if np > cp:
            return True
        elif np < cp:
            return False
    return False

def add_path(start_ent, start_ext, target, available_versions):
    if start_ent == target:
        return [[(start_ent, start_ext)]]
    
    paths = []
    
    #закомменчено на время тестов
    ext_versions = {
        9  : ['1.5', '1.6'],
        10 : ['1.5', '1.6', '1.7'],
        11 : ['1.5', '1.6', '1.7', '1.8'],
        12 : ['1.5', '1.6', '1.7', '1.8', '1.9'],
        13 : ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1'],
        14 : ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1', '1.9.2', '1.9.3'],
        15 : ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1', '1.9.2', '1.9.3', '1.10', '1.10.1', '1.11', '1.11.1', '1.11.2'],
        16 : ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1', '1.9.2', '1.9.3', '1.10', '1.10.1', '1.11', '1.11.1', '1.11.2', '1.12', '1.12.1', '1.12.2'],
        17 : ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1', '1.9.2', '1.9.3', '1.10', '1.10.1', '1.11', '1.11.1', '1.11.2', '1.12', '1.12.1', '1.12.2'],
        18 : ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1', '1.9.2', '1.9.3', '1.10', '1.10.1', '1.11', '1.11.1', '1.11.2', '1.12', '1.12.1', '1.12.2'],
    }
    # ext_versions = {
    #             9: ['1.6'],
    #             10: ['1.6', '1.7'],
    #             11: ['1.7', '1.8'],
    #             12: ['1.8', '1.9'],
    #             13: ['1.9', '1.9.1'],
    #             14: ['1.9.2', '1.9.3'],
    #             15: ['1.11.1', '1.11.2'],
    #             16: ['1.12.1', '1.12.2'],
    #             17: ['1.12.1', '1.12.2'],
    #             18: ['1.12.1', '1.12.2'],
    #         }
    for next_ent in available_versions:
        if next_ent > start_ent:
            for next_ext in ext_versions[next_ent]:
                if can_upgrade_ext(start_ext, next_ext):
                    sub_paths = add_path(next_ent, next_ext, target, available_versions)
                    for path in sub_paths: #вершины путей организованы как (мажор ent'a, 'версия pageinspect')
                        paths.append([(start_ent, start_ext)] + path)
    
    return paths

def generate_paths():
    target = 18
    start_versions = list(range(9, 18))
    available_versions = list(range(9, 19))  # Версии с 9 до 18
    total_paths = []
    counter = 0
    total_updates = 0
    with open('upgrade_paths.txt', 'w', encoding='utf-8') as f:      
        for start_ent in start_versions:
            
            #закомменчено на время тестов
            # ext_versions = {
            #      9: ['1.5', '1.6'],
            #     10: ['1.5', '1.6', '1.7'],
            #     11: ['1.5', '1.6', '1.7', '1.8'],
            #     12: ['1.5', '1.6', '1.7', '1.8', '1.9'],
            #     13: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1'],
            #     14: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1', '1.9.2', '1.9.3'],
            #     15: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1', '1.9.2', '1.9.3', '1.10', '1.10.1', '1.11', '1.11.1', '1.11.2'],
            #     16: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1', '1.9.2', '1.9.3', '1.10', '1.10.1', '1.11', '1.11.1', '1.11.2', '1.12', '1.12.1', '1.12.2'],
            #     17: ['1.5', '1.6', '1.7', '1.8', '1.9', '1.9.1', '1.9.2', '1.9.3', '1.10', '1.10.1', '1.11', '1.11.1', '1.11.2', '1.12', '1.12.1', '1.12.2'],
            # }
            ext_versions = {
                9: ['1.6'],
                10: ['1.6', '1.7'],
                11: ['1.7', '1.8'],
                12: ['1.8', '1.9'],
                13: ['1.9', '1.9.1'],
                14: ['1.9.2', '1.9.3'],
                15: ['1.11.1', '1.11.2'],
                16: ['1.12.1', '1.12.2'],
                17: ['1.12.1', '1.12.2'],
            }
            for start_ext in ext_versions[start_ent]:
                paths = add_path(start_ent, start_ext, target, available_versions) 
                f.write(f"С версии ent {start_ent} (pageinspect{start_ext}) до {target}:\n")
                for path in paths:
                    path_str = " -> ".join([f"ent {v}({e})" for v, e in path])
                    f.write(f"{path_str}\n")
                    counter += 1
                    total_paths.append(path) 
                f.write("\n")
    #print(total_paths)
    print(f"Общее кол-во путей: {counter}")
    # for sub in total_paths:
    #     total_updates += len(sub) - 1
    # print("Общее кол-во обновлений:", total_updates)
    return total_paths
 
def setup_pg(step):
    print("Установка постгреса ent", step)
    pg_dir = os.environ.get(f"PG{step[0]}")
    data_dir = pg_dir + f"/data{step[0]}" 
    print(data_dir)
    proc_dir = os.environ.get("PROC_DIR")
    print(proc_dir) 
    try:
        subprocess.run(["cp", "-r", data_dir, proc_dir])
    except subprocess.CalledProcessError:
        print("Ошибка копирования чистого кластера:", step)
        exit(1)
    pg_ctl_path = pg_dir + "/bin/pg_ctl"
    
    try:
        subprocess.run([pg_ctl_path, "-D", f"{proc_dir}/data{step[0]}", "-l", data_dir + "/logfile", "start"])
    except subprocess.CalledProcessError:
        print("Ошибка pg_ctl:", step)
        exit(1)
        
    time.sleep(1)   
     
    psql_path = pg_dir + "/bin/psql"
    try:
        subprocess.run([psql_path, "-d", "postgres" ,"-c", f"create extension pageinspect version \"{step[1]}\";"], check=True)
    except subprocess.CalledProcessError:
        print("Ошибка установки pageinspect:", step)
        exit(1)
    
    try:
        subprocess.run([pg_ctl_path, "-D", f"{proc_dir}/data{step[0]}", "-l", data_dir + "/logfile", "stop"])
    except subprocess.CalledProcessError:
        print("Ошибка остановки pg_ctl:", step)
        exit(1)
    
def upgrade_pg(prev_step ,step):
    print(f"Апгрейд постгреса c ent{prev_step[0]} на ent{step[0]}")
    
    proc_dir = os.environ.get("PROC_DIR")
    pg_dir = os.environ.get(f"PG{step[0]}")
    
    try:
        subprocess.run(["cp", "-r", f"{pg_dir}/data{step[0]}", proc_dir])
    except subprocess.CalledProcessError:
        print("Ошибка копирования кластера:", step)
        exit(1)
    
    old_data_dir=f"{proc_dir}/data{prev_step[0]}"
    new_data_dir=f"{proc_dir}/data{step[0]}"
    
    old_bin_dir=os.environ.get(f"PG{prev_step[0]}")+"/bin"
    new_bin_dir=os.environ.get(f"PG{step[0]}")+"/bin"
    
    try:
        subprocess.run([f"{new_bin_dir}/pg_upgrade", "-D", new_data_dir, "-d", old_data_dir, "-B", new_bin_dir, "-b", old_bin_dir])
    except subprocess.CalledProcessError:
        print("Ошибка копирования кластера:", step)
        exit(1)
    
    
def upgrade_ext(step):
    #запускать кластер будем только при апдейте расширения
    print("Апгрейд pageinspect", step[1])
    
    bin_path = os.environ.get(f"PG{step[0]}") + "/bin"
    data_dir = os.environ.get("PROC_DIR")+f"/data{step[0]}"
    
    try:
        # ./pg_ctl start -D ./../data17 -l ./../data17/logfile
        subprocess.run([f"{bin_path}/pg_ctl", "-D", data_dir, "-l", f"{data_dir}/logfile", "start"])
    except subprocess.CalledProcessError:
        print("Ошибка запуска кластера:", step)
        exit(1)
        # ./psql --pset=pager=off -d postgres

        # postgres=# SELECT name, default_version, comment FROM pg_available_extensions where name = 'pageinspect';
        #     name     | default_version |                        comment
        # -------------+-----------------+-------------------------------------------------------
        #  pageinspect | 1.12.2          | inspect the contents of database pages at a low level
        # (1 row)

        # postgres=# SELECT * FROM pg_available_extension_versions WHERE name = 'pageinspect' ORDER BY
        #     (string_to_array(version, '.'))[1]::int,
        #     (string_to_array(version, '.'))[2]::int NULLS FIRST,
        #     (string_to_array(version, '.'))[3]::int NULLS FIRST;
        #     name     | version | installed | superuser | trusted | relocatable | schema | requires |                        comment
        # -------------+---------+-----------+-----------+---------+-------------+--------+----------+-------------------------------------------------------
        #  pageinspect | 1.5     | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.6     | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.7     | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.8     | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.9     | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.9.2   | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.10    | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.10.1  | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.11    | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.11.1  | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.12    | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.12.1  | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        #  pageinspect | 1.12.2  | f         | t         | f       | t           |        |          | inspect the contents of database pages at a low level
        # (13 rows)

        # postgres =  # create extension pageinspect version "1.7";
        # CREATE EXTENSION

        # postgres =  # select * from pg_extension;
        #   oid  |   extname   | extowner | extnamespace | extrelocatable | extversion | extconfig | extcondition
        # -------+-------------+----------+--------------+----------------+------------+-----------+--------------
        #  14682 | plpgsql     |       10 |           11 | f              | 1.0.1      |           |
        #  16444 | pageinspect |       10 |         2200 | t              | 1.7        |           |
        # (2 rows)

        # postgres=# SELECT * FROM pg_extension_update_paths('pageinspect') where source='1.7';
        #  source | target |                        path
        # --------+--------+-----------------------------------------------------
        #  1.7    | 1.12.1 | 1.7--1.8--1.9--1.10--1.10.1--1.11.1--1.12.1
        #  1.7    | 1.12.2 | 1.7--1.8--1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.7    | 1.11.2 |
        #  1.7    | 1.12   | 1.7--1.8--1.9--1.10--1.11--1.12
        #  1.7    | 1.11.1 | 1.7--1.8--1.9--1.10--1.10.1--1.11.1
        #  1.7    | 1.9.3  |
        #  1.7    | 1.11   | 1.7--1.8--1.9--1.10--1.11
        #  1.7    | 1.10.1 | 1.7--1.8--1.9--1.10--1.10.1
        #  1.7    | 1.10   | 1.7--1.8--1.9--1.10
        #  1.7    | 1.9.2  | 1.7--1.8--1.9--1.9.2
        #  1.7    | 1.9    | 1.7--1.8--1.9
        #  1.7    | 1.9.1  |
        #  1.7    | 1.8    | 1.7--1.8
        #  1.7    | 1.6    |
        #  1.7    | 1.5    |
        #  1.7    | 1.4    |
        #  1.7    | 1.3    |
        #  1.7    | 1.2    |
        #  1.7    | 1.1    |
        #  1.7    | 1.0    |
        # (20 rows)

        # postgres=# SELECT * FROM pg_extension_update_paths('pageinspect') where target='1.12.2';
        #  source | target |                                          path
        # --------+--------+----------------------------------------------------------------------------------------
        #  1.12.1 | 1.12.2 | 1.12.1--1.12.2
        #  1.11.2 | 1.12.2 | 1.11.2--1.12.2
        #  1.12   | 1.12.2 | 1.12--1.12.1--1.12.2
        #  1.11.1 | 1.12.2 | 1.11.1--1.12.1--1.12.2
        #  1.9.3  | 1.12.2 | 1.9.3--1.11.2--1.12.2
        #  1.11   | 1.12.2 | 1.11--1.11.1--1.12.1--1.12.2
        #  1.10.1 | 1.12.2 | 1.10.1--1.11.1--1.12.1--1.12.2
        #  1.10   | 1.12.2 | 1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.9.2  | 1.12.2 | 1.9.2--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.9    | 1.12.2 | 1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.9.1  | 1.12.2 | 1.9.1--1.9.2--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.8    | 1.12.2 | 1.8--1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.7    | 1.12.2 | 1.7--1.8--1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.6v    | 1.12.2 | 1.6--1.7--1.8--1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.5    | 1.12.2 | 1.5--1.6--1.7--1.8--1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.4    | 1.12.2 | 1.4--1.5--1.6--1.7--1.8--1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.3    | 1.12.2 | 1.3--1.4--1.5--1.6--1.7--1.8--1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.2    | 1.12.2 | 1.2--1.3--1.4--1.5--1.6--1.7--1.8--1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.1    | 1.12.2 | 1.1--1.2--1.3--1.4--1.5--1.6--1.7--1.8--1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        #  1.0    | 1.12.2 | 1.0--1.1--1.2--1.3--1.4--1.5--1.6--1.7--1.8--1.9--1.10--1.10.1--1.11.1--1.12.1--1.12.2
        # (20 rows)

        # postgres=# create extension pageinspect version '1.0';
        # ERROR:  extension "pageinspect" has no installation script nor update path for version "1.0"
        # postgres=# create extension pageinspect version '1.1';
        # ERROR:  extension "pageinspect" has no installation script nor update path for version "1.1"
        # скрипт есть только с версии 1.5
        # postgres=# create extension pageinspect version '1.5';
        # CREATE EXTENSION
        # postgres=#
        # postgres=#
        # postgres=# alter extension pageinspect update to '1.12.2';
        # ALTER EXTENSION
        # postgres=# select * from pg_extension;
        #   oid  |   extname   | extowner | extnamespace | extrelocatable | extversion | extconfig | extcondition
        # -------+-------------+----------+--------------+----------------+------------+-----------+--------------
        #  14682 | plpgsql     |       10 |           11 | f              | 1.0.1      |           |
        #  16472 | pageinspect |       10 |         2200 | t              | 1.12.2     |           |
        # (2 rows)
        #
        # postgres=#

    try:
        subprocess.run([f"{bin_path}/psql", "-d", "postgres", "-c", f"alter extension pageinspect update to \"{step[1]}\""], check=True)
    except subprocess.CalledProcessError:
        print("Ошибка апдейта pageinspect в шаге", step)
        exit(1) #todo: добавить обработку ошибок
        
    try:
        subprocess.run([f"{bin_path}/pg_ctl", "-D", data_dir, "-l", f"{data_dir}/logfile", "stop"])
    except subprocess.CalledProcessError:
        print("Ошибка запуска кластера:", step)
        exit(1)
    
def process_upgrade(paths):
    #todo: в качестве оптимизации можно пропускать мажоры если у них одинаковые версии pageinspect 
    # (можно сменить True на False в 16 строке)
    counter = 0
    for path in paths:
        path.append((18, "1.13"))
        counter += 1
        prev_step = []
        for step in path:
            if prev_step == []:
                setup_pg(step)
                prev_step = step
            else: 
                if (prev_step[0] != step[0]) and (prev_step[1] != step[1]):
                    upgrade_pg(prev_step, step)
                    upgrade_ext(step)
                    prev_step = step
                    continue
                if (prev_step[0] != step[0]) and (prev_step[1] == step[1]):
                    upgrade_pg(prev_step, step)
                    prev_step = step
                    continue
                if (prev_step[0] == step[0]) and (prev_step[1] != step[1]):
                    upgrade_ext(step)
                    prev_step = step
                    continue
                if (prev_step[0] == step[0]) and (prev_step[1] == step[1]):
                    print(f"Ошибка в пути обновления\n\tидентичные вершины в №: {counter} - {step}")
                    exit(1)
        #todo: в конце проверки пути сделать sql-запрос на соответсвие функциям и очистку process_dir

def check_env():
    #проверка переменных основной директории
    if os.environ.get("WORK_DIR") == None:
        print("Не обнаружено WORK_DIR! Запустите скрипт инициализации окружения через 'source setup_env.sh'")   
        exit(1)
    
    #проверка переменных рабочей директории
    if os.environ.get("PROC_DIR") == None:
        print("Не обнаружено PROC_DIR! Запустите скрипт инициализации окружения через 'source setup_env.sh'")   
        exit(1)
        
    for i in range(9, 19):
        if os.environ.get(f"PG{i}") == None:
            print(f"Не обнаружено PG{i}! Запустите скрипт инициализации окружения через 'source setup_env.sh'")
            exit(1)

    #проверка бинарников
    for i in range(9, 19):
        path_to_pg_config = os.environ.get(f"PG{i}") + "/bin/pg_config"
        print(path_to_pg_config)
        subprocess.run([path_to_pg_config, '--bindir', '--version'], check=True)
          
def main():
    check_env()
    paths = generate_paths()
    # process_upgrade(paths)
    
if __name__ == "__main__":
    main()
