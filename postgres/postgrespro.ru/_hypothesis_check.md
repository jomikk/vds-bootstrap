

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

cd -

cat ~/.branchs_upgrade


for version in $(seq $(wc -l < ${BRANCHES})); do

  branch=$(sed -n ${version}p  ${BRANCHES})

  make -s resetlog BRANCH=${branch}

done;
```






