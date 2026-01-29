

### Error pg_upgrade ent-17 -> ent-18 ...

```bash
cd ~/pgpro && git remote -v && git --no-pager tag | grep -E 'REL_17_[0-9]$'; cd -
```

```bash
cd ~/pgpro && gitk origin/ent-17
```


```bash
cd ./bash && chmod +x *.sh
```

```bash
./bash/hypothesis_error_upgrade-env.sh
```

```bash
./bash/hypothesis_error_upgrade-test.sh
```

```bash
BRANCHES=~/.branchs_upgrade

cd ~/pgpro

{
#git --no-pager tag | grep -E 'REL_17_[0-9]$';
git --no-pager branch -r | grep -E 'origin/ent-16.[1-9][0-9]?$';
git --no-pager branch -r | grep -E 'origin/ent-17.[1-9]$';
git --no-pager branch -r | grep -E 'origin/16357-ent-18$';
} | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | tee ${BRANCHES}

cat ~/.branchs_upgrade


for version in $(seq $(wc -l < ${BRANCHES})); do

  branch=$(sed -n ${version}p  ${BRANCHES})
  echo -e "Create: version - ${version}; branch - \033[35m${branch}\033[0m"; echo;
  
  git clean -dfxq
  git reset --hard
  git fetch --all
  git checkout ${branch}
  echo; 

  git --no-pager log -n 1 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  echo -e "\033[96m--# - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - #--\033[0m\n"
done;
```


```bash
{
  echo "test string 1"; pwd
  ls -la  
} | tee ~/temp.log

```



