
`git init`
Если переменная среды GIT_DIR установлена, то она задаёт путь, 
который будет использоваться вместо .git в качестве базового пути для создания репозитория.

```bash
# 
unset GIT_DIR

# Сброс переменных git для текущей сессии терминала, 
# метод рекомендуется сообществом Git для предотвращения ошибок при работе с чужими репозиториями в хуках или скриптах.
unset $(git rev-parse --local-env-vars)
```


```bash
cd ~/sandbox/git/test-2/
unset $(git rev-parse --local-env-vars)

git init --initial-branch=test

git branch --show-current

# накопировали кода в инициализированный репозиторий, можно было и наоборот, инициализировать папку с кодом
git add .

git commit -m "add code to repo"


```

```bash
cd ~/sandbox/git/
git clone --no-local --no-hardlinks ~/sandbox/git/test-2/ test-3

cd test-3
echo "test str" >> README.md
git status
git add .

git commit -m "add code 2 to repo"

# Сделать 2 "голым" (это удалит рабочую директорию, но сохранит историю) git config core.bare true
# Примечание: Если вы только создаёте такой репозиторий, правильнее сразу использовать git init --bare.
cd ~/sandbox/git/test-2/
git config core.bare true

cd ~/sandbox/git/test-3/
git push


cd ~/sandbox/git/
git clone --no-local --no-hardlinks ~/sandbox/git/test-2/ test-4
 
cd test-4
git log --oneline
echo "test str 2" >> README.md
git status
git add .

git commit -m "add code 2 to repo"
git commit --amend -m "add code 3 to repo"
```


```bash
cd ~/sandbox/git/
# Создаем голый локальный репозиторий из удаленного pgpro
unset $(git rev-parse --local-env-vars)
git clone --no-local --no-hardlinks --bare git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro.bare
cd pgpro.bare/
git rev-parse --is-bare-repository
```


