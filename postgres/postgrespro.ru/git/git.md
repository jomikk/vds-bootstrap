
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






