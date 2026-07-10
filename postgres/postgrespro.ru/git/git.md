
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
# Копирование файла pgpro-build.sh с хоста на ВМ
sshpass -p 'packer' scp ${notes}/git/diff-cherry.sh packer@10.5.56.57:~/upload
sshpass -p 'packer' scp ${notes}/bash/func-pg.sh packer@10.5.56.57:~/upload

# Делаем файл pgpro-build.sh на ВМ исполняемым 
sshpass -p 'packer' ssh -T packer@10.5.56.57 "chmod +x ~/upload/diff-cherry.sh; chmod +x ~/upload/func-pg.sh; ls -la ~/upload;"
```


```bash
# Новая сессия:
tmux new-session -d -s jmk
tmux new-session -s jmk

# Подключится к сессии:
tmux attach -t <имя>
tmux a -t <имя>
```

















