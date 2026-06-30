

```bash
source ${notes}/bash/func-pg.sh
# killall postgres
# kill-pg 5432

{
  export repo=~/issue/19468/ent;
  # export branch=origin/ent-14;
  export branch=3ca21756e81f04ed73c363f733d4da4675c899d9; # -n 100
  export script=${notes}/bash/19468-v3-test2_pkey.sh;
}

env-pg ${repo}; stop-pg;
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


 