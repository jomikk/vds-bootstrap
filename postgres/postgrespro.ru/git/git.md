
## Info

```bash
# Предыдущий коммит на ветке origin/19370-ent-master
git rev-parse origin/19370-ent-master~1; 
```



Ветка ванилы в pgpro - origin/master

```bash
# Что надо добавить из origin/master в origin/18335-std-18
git cherry -v origin/std-18 origin/master | grep +

git cherry -v origin/std-18 origin/master | grep + | wc -l
```


```bash
export commit=9a60f295bcb186a729d04e76377b7f122b2a1dd9
export tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
git --no-pager log -n 1 ${commit} --date=iso --pretty=format:"${tpl_msg}"
```

```bash
export commit=9a60f295bcb186a729d04e76377b7f122b2a1dd9

# показывает все ветки (включая удалённые), которые содержат указанный коммит
git branch -r --contains ${commit}

# Проверить, есть ли коммит в ветке (по SHA)
git log origin/std-18 --oneline | grep ${commit:0:7}

# Или по сообщению
git log origin/std-18 --oneline --grep="часть_сообщения_коммита"

# Проверить, является ли коммит предком origin/std-18
git merge-base --is-ancestor ${commit} origin/std-18 && echo "Есть" || echo "Нет"
```

git diff van-base...1c/std/ent-17.6.1-rel --shortstat



причем у меня на федоре такой же компилятор теперь как в убунте 15.2, но
getconf GNU_LIBC_VERSION

```text
A...B  =  разница между merge-base(A,B) и B
```


## Metric space of source code (метрическое пространство исходного кода)

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/merge;
  export branch=origin/ent-master;
  
  export commit=$(git -C ${repo} rev-parse ${branch}~0);
}

env-pg ${repo}
git-pg ${commit}
ins-pg 5432

init-pg
start-pg

psql-c "select * from pg_config;"

cd ${repo}

```


```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/ent-master; 
}
env-pg ${repo}
git-pg ${branch}

git-pg $(commit 100) -
# Количество коммитов, которые надо добавить из origin/master в HEAD
# или в коммит на который HEAD указывает 
git -C ${repo} cherry -v HEAD origin/master | grep + | wc -l

git-pg $(commit) -
# Количество коммитов, которые надо добавить из origin/master в указанный коммит на ветке 
# когда HEAD установлена на ветку или на последний коммит
git -C ${repo} cherry -v ${branch}~100 origin/master | grep + | wc -l

# Количество всех коммитов на ветке
commit_count=$(git -C "${repo}" rev-list --count "${branch}")
echo -e "\U1F5F8 commit_count : ${commit_count}"


git-pg $(commit) -

# Расхождение все время растет так как чем глубже в прошлое ent тем меньше коммитов ванильных в нем от текущего мастера
# for (( i = 0; i < 200; i++ )); do
#   echo "$i, $(git -C ${repo} cherry -v ${branch}~${i} origin/master | grep + | wc -l)"  
# done

# Расхождение будет иметь минимум равный 0 так как чем глубже в прошлое ваниллы 
# тем ближе к точке которая последней влита в ent
# for (( i = 0; i < 4000; i+=40 )); do
#   echo "$i, $(git -C ${repo} cherry -v HEAD origin/master~${i} | grep + | wc -l)"
# done

: >/tmp/cherry3D.txt
for (( ent = 0; ent < 5000; ent+=5 )); do
  for (( vanilla = 0; vanilla < 5000; vanilla+=40 )); do
    diff=$(git -C ${repo} cherry -v ${branch}~${ent} origin/master~${vanilla} | grep + | wc -l)
    {
      echo "${ent} ${vanilla} ${diff}"
    } | tee -a ${notes}/git/diff-cherry-3D-1000000point.txt
  done
done

cd ${home}
```





```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/ent-master; 
}
env-pg ${repo}

# Количество всех коммитов на ветке
commit_count=$(git -C "${repo}" rev-list --count "${branch}")
echo -e "\U1F5F8 commit_count : ${commit_count}"

# на утро 2026-07-10 - 🗸 commit_count : 79605
```


```bash
for (( c = 0; c < 5000; c += 1 )); do
    # 1. Вычисляем w = floor((sqrt(8c + 1) - 1) / 2)
    # Используем bc для вычислений с плавающей точкой и целочисленного корня
    w=$(echo "scale=0; (sqrt(8*$c + 1) - 1) / 2" | bc -l | cut -d. -f1)
    # 2. t = c - w*(w+1)/2
    t=$((c - w * (w + 1) / 2))
    # 3. Получаем x и y
    y=$t
    x=$((w - t))
    echo "c=$c -> x=$x, y=$y"
    # Дальше — ваш расчёт diff для этой пары (x, y)
done
```


```bash
sshpass -p 'packer' ssh packer@10.5.56.57
```

```bash
# Копирование файла pgpro-build.sh с хоста на ВМ
sshpass -p 'packer' scp ${notes}/git/diff-cherry.sh packer@10.5.56.57:~/upload
sshpass -p 'packer' scp ${notes}/bash/func-pg.sh packer@10.5.56.57:~/upload

# Делаем файл pgpro-build.sh на ВМ исполняемым 
sshpass -p 'packer' ssh -T packer@10.5.56.57 "chmod +x ~/upload/diff-cherry.sh; chmod +x ~/upload/func-pg.sh; ls -la ~/upload;"
```

```bash
# Копирование файла с ВМ на хост
sshpass -p 'packer' scp packer@10.5.56.57:~/upload/diff-cherry.txt ${notes}/git/
```



```bash
# Новая сессия:
tmux new-session -d -s jmk
tmux new-session -s jmk

# Подключится к сессии:
tmux attach -t <имя>
tmux a -t <имя>
```

```text
Да, абсолютно верно! Git не хранит patch ID в репозитории. 
Он вычисляет его на лету каждый раз, когда это нужно 
(например, при выполнении команд git cherry, git patch-id или при сравнении веток).
```

```bash
# Общее количество коммитов во всём репозитории, включая все ветки, все теги и все удалённые ветки.
git -C ${repo} rev-list --all | wc -l

# Список всех Hash коммитов во всём репозитории, включая все ветки, все теги и все удалённые ветки.
git -C ${repo} rev-list --all

# Список всех Hash коммитов конкретной ветки
git -C ${repo} rev-list ${branch}

# Количество всех Hash коммитов конкретной ветки
git -C ${repo} rev-list --count ${branch}


# Команда diff | patch-id конкретного Hash коммита (может быть не единичное значение, нулевые коммиты)
git --no-pager -C "${repo}" show ${hash} | git -C ${repo} patch-id

```




```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/ent-master; 
}
env-pg ${repo}
git-pg ${branch}

git -C ${repo} rev-list ${branch} | while read hash; do
  echo
  echo "frame patch-id ------------------------  -------------------"
  echo "hash : ${hash}"
  echo "patch-id, hash : "
  git --no-pager -C "${repo}" show ${hash} | git -C ${repo} patch-id | 
  echo "info : "
  git --no-pager -C "${repo}" log ${hash} -n 1 --date=iso --pretty=format:"${gitmsg}" 
  echo "---------------------------------------  -------------------"
done
```



```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/ent-master;
}
env-pg ${repo}
stop-pg
git-pg ${branch}
ins-pg
init-pg
start-pg

time {
  psql-h <<SQL
create table commits (
    commit_branch text not null,
    commit_hash text not null,
    commit_date timestamp with time zone,
    commit_author text,
    commit_info text,
    patch text,
    hash text
);

create index idx_commit_branch on commits (commit_branch);
create index idx_commit_date on commits (commit_date);
create index idx_patch on commits (patch);
SQL
}


for commit_branch in 'origin/ent-master' 'origin/master'; do
  count=$(git -C ${repo} rev-list --count ${commit_branch})
  time {
  echo "commit_branch : ${commit_branch}"
  git -C ${repo} rev-list ${commit_branch} | while read commit_hash; do
    commit_date="$(git --no-pager -C "${repo}" log ${commit_hash} -n 1 --date=iso --pretty=format:"%cd")"
    commit_author="$(git --no-pager -C "${repo}" log ${commit_hash} -n 1 --date=iso --pretty=format:"%an")"
    commit_info="$(git --no-pager -C "${repo}" log ${commit_hash} -n 1 --date=iso --pretty=format:"%s")"
    git --no-pager -C "${repo}" show ${commit_hash} | git -C ${repo} patch-id | while read patch hash; do
      # output : patch-id, commit_hash
      stmt="
            insert into commits (commit_branch, commit_hash, commit_date, commit_author, commit_info, patch, hash ) 
            values ('${commit_branch}','${commit_hash}','${commit_date}','${commit_author//\'/\'\'}','${commit_info//\'/\'\'}','${patch}','${hash}');
           "
      # echo "stmt : ${stmt}"
      psql-c "${stmt}"
    done
    count=$((count - 1))
    echo -ne "\rto do list : ${count}"
    # [[ ${count} -gt 25 ]] && break
  done
  }
done
```

```text
commit_branch : origin/ent-master
to do list : 00000
real    25m55.043s
user    8m3.564s
sys     14m7.190s
commit_branch : origin/master
to do list : 00000
real    20m26.074s
user    6m3.084s
sys     11m29.191s
```

```sql

select * from commits m left join commits v on m.patch = v.patch
where m.commit_branch = 'origin/ent-master'
and v.commit_branch = 'origin/master'
and m.commit_date < v.commit_date
order by v.commit_date desc;

select * from commits v
 where v.commit_date > '2026-07-03 07:49:57.000000 +00:00'::timestamp
   and v.commit_branch = 'origin/master'
```



```text
можете отправить процессу тот же сигнал, что и Ctrl+Z, используя команду kill с сигналом SIGTSTP (или его номером 20).
kill -TSTP <PID>

# 1. Запускаем долгий процесс
{ while true; do echo "look : $(date)"; sleep 5; done; } &

# 2. Находим PID
pid=$!

# 3. Приостанавливаем (как Ctrl+Z)
kill -TSTP "$pid"

# 4. Проверяем состояние
ps -o pid,stat,cmd -p "$pid"
# STAT: T (остановлен)

# 5. Возобновляем (как fg/bg)
kill -CONT "$pid"
```










