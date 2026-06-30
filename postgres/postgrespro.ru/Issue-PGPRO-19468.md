

```bash
source ${notes}/bash/func-pg.sh
{
  export repo=~/issue/19468/ent;
  export branch=origin/ent-14;
}
env-pg ${repo}
stop-pg
git-pg ${branch}
cd ${repo}
git-info 819
cd ${home}
```


```bash
source ${notes}/bash/func-pg.sh
# killall postgres
# kill-pg 5432

{
  export repo=~/issue/19468/ent;
  # export branch=origin/ent-14;  # err -n 10 20 500 815 
  export branch=4a009c084ce56c2d359ef4fed343155d6b01a440; # -n 900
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



