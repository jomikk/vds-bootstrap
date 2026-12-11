
```bash
{
  hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
  
  source "${ppg}/bash/func-pg.sh" || { echo "ERROR : not found file is <func-pg.sh>" >&2; }
  git-repo 'origin/master'
}
```

```bash
{
  # README группы https://git.postgrespro.ru/pgpro-dev/ci
  
  hub1='git@git.postgrespro.ru:pgpro-dev/ci/gitlab-profile.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/ci/gitlab-profile.git'
  
  source "${ppg}/bash/func-pg.sh"
  git-repo 'origin/main'
}
```

```bash
{
  hub1='git@git.postgrespro.ru:pgpro-dev/ci/pipelines.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/ci/pipelines.git'
  
  source "${ppg}/bash/func-pg.sh"
  git-repo 'origin/main'
}
```

```bash
{
  hub1='git@git.postgrespro.ru:pgpro-dev/ci/ansible.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/ci/ansible.git'
  
  source "${ppg}/bash/func-pg.sh"
  git-repo 'origin/main'
}
```

```bash
{
  hub1='git@git.postgrespro.ru:pgpro-dev/ci/scripts/postgrespro.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/ci/scripts/postgrespro.git'
  
  source "${ppg}/bash/func-pg.sh"
  git-repo 'origin/main'
}
```

```bash
{
  hub1='git@git.postgrespro.ru:pgpro-dev/ci/proxmox-templates.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/ci/proxmox-templates.git'
  
  source "${ppg}/bash/func-pg.sh"
  git-repo 'origin/main'
}
```

```bash
{
  # GDB dashboard
  hub1='git@github.com:cyrus-and/gdb-dashboard.git'
  hub2='https://github.com/cyrus-and/gdb-dashboard.git'
  
  source "${ppg}/bash/func-pg.sh"
  env-git ~/repo
  git-hubs 'origin/master'
}
```


```bash
{
  # GDB dashboard
  hub1='git@github.com:jomikk/vds-bootstrap.git'
  hub2='https://github.com/jomikk/vds-bootstrap.git'
  
  source "${ppg}/bash/func-pg.sh"
  env-git ~/repo
  git-hubs 'origin/main'
}
```




```bash
    git remote -v | echo "repo : $(cat)"
    git rev-parse HEAD | echo "commit : $(cat)"
```


```bash
export HUB=git.postgrespro.ru PROJECT=pgpro-dev/postgrespro
```

```bash
export HUB=git.postgrespro.ru PROJECT=automation/pg-tests
```

```bash
export HUB=git.postgrespro.ru PROJECT=qa/utils
```

```bash
export HUB=git.postgrespro.ru PROJECT=devops/public-tools/pronode
```

```bash
export HUB=git.postgrespro.ru PROJECT=devops/public-tools/proup
```

```bash
export HUB=git.postgrespro.ru PROJECT=test-automation/tests-common
```

```bash
export HUB=github.com PROJECT=torvalds/linux
```

```bash
export HUB=github.com PROJECT=ianlancetaylor/libbacktrace
```

```bash
export HUB=github.com PROJECT=postgres/postgres
```

```bash
export HUB=github.com PROJECT=PGBuildFarm/client-code

```

```bash
export HUB=github.com PROJECT=PGBuildFarm/server-code
```

```bash
export HUB=github.com PROJECT=gcc-mirror/gcc
```

```bash
export HUB=git.postgrespro.ru PROJECT=pgpro-pkg/makefiles
```

```bash
export HUB=git.postgrespro.ru PROJECT=pgpro-pkg/buildscripts
```

```bash
export HUB=github.com PROJECT=jomikk/notes-by
```

```bash
export HUB=git.postgrespro.ru PROJECT=pgpro-pkg/plv8
```

```bash
# Testing tools for 64xid
export HUB=git.postgrespro.ru PROJECT=pgpro-dev/xid_tools
```

```bash
export HUB=git.postgrespro.ru PROJECT=pgpro-dev/pgpro_stats
```

```bash
export HUB=git.postgrespro.ru PROJECT=pgpro-dev/ci/scripts/postgrespro
# https://git.postgrespro.ru/v.wagner/ci-scripts
```

```bash
export REPO=~/repo HUB=git.postgrespro.ru PROJECT=pgpro-dev/pgpro_stats

export SOURCE_CODE_TREE=${REPO}/${HUB}/${PROJECT}


cd ${REPO} && \
  test -d ${SOURCE_CODE_TREE} \
    && ( git -C ${SOURCE_CODE_TREE} remote -v | grep "git@${HUB}:${PROJECT}.git") \
	|| ( git clone git@${HUB}:${PROJECT}.git ${SOURCE_CODE_TREE})
```

```bash
echo "URL=https://${HUB}/${PROJECT}"

```


























