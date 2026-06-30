

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19468/ent;
  export branch=origin/ent-14;
  export script=${notes}/bash/19468-v3-test2_pkey.sh
}

env-pg ${repo}
git-pg ${branch}
ins-pg 5432

init-pg
start-pg

{
  chmod +x ${script}
  ${script}
}

cd ${home}
```


 