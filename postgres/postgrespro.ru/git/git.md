
## Link

[PostgresPro git-flow](https://confluence.postgrespro.ru/spaces/DEV/pages/43123269/PostgresPro+git-flow)
[Инструкция по мёрджу задач и ваниллы](https://confluence.postgrespro.ru/spaces/DEV/pages/131203192)
[GitLab CI в Postgres Pro](https://git.postgrespro.ru/pgpro-dev/ci)
[Как найти коммиты, относящиеся к фиче](https://git.postgrespro.ru/a.kuzmenkov/docs)
[Инструкция по вливанию ванильного master](https://confluence.postgrespro.ru/spaces/DEV/pages/366646179)

[Compare your trees with ease](https://tree-edit-distance.dbresearch.uni-salzburg.at/)

## Emoji

```bash
echo -e "\U0001F914, \U0001F615, \U0001F928, \U0001F635, \U0001F92F, \U0001F937, \U0001F937\u200D\u2642\uFE0F, \
         \U0001F937\u200D\u2640\uFE0F, \U0001F610, \U0001F641, \U0001FAE0, \u2753, \u2754, \u2049"
# 🤔, 😕, 🤨, 😵, 🤯, 🤷, 🤷‍♂️, 🤷‍♀️, 😐, 🙁, 🫠, ❓, ❔, ⁉
```

## Как upstream PostgreSQL попадает в Pro репозиторий

```bash
# для git subtree pull требуется установить
sudo dnf install git-subtree -y
```

```bash
{
  # Повторим на локальной машине.
  {
    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
  
    # hub1='git@github.com:postgres/postgres.git'
    # hub2='https://github.com/postgres/postgres.git'
    #   
    # hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
    # hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
    
    # row_mirror_repo === repo_mirror_up, normal_repo === repo_normal_up
    
    cd ~/sandbox/merge/
    repo_mirror_up=~/sandbox/merge/upstream_mirror
    repo_normal_up=~/sandbox/merge/upstream_normal
    repo_mirror_pro=~/sandbox/merge/pgpro_mirror
    repo_normal_pro=~/sandbox/merge/pgpro_normal
  }
  
  # source === upstream
  source='git@github.com:postgres/postgres.git'
  git clone --mirror "${source}" ${repo_mirror_up}
  git clone ${repo_mirror_up} ${repo_normal_up}
  
  echo "repo : ${repo_normal_up}" | tee -a ~/sandbox/merge/log
  git --no-pager -C "${repo_normal_up}" log -n 5 --date=iso --pretty=format:"${gitmsg}" origin/master | tee -a ~/sandbox/merge/log
  
  # target === pgpro
  target='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  git clone --mirror "${target}" ${repo_mirror_pro}
  git clone ${repo_mirror_pro} ${repo_normal_pro}
  
  echo "repo : ${repo_normal_pro}" | tee -a ~/sandbox/merge/log
  git --no-pager -C "${repo_normal_pro}" log -n 5 --date=iso --pretty=format:"${gitmsg}" origin/master | tee -a ~/sandbox/merge/log
  
  git -C ${repo_mirror_up} remote add --mirror=fetch mirrorrepo "${repo_normal_pro}"
  
  cd ${repo_mirror_up}
  for reftype in remotes merge-requests pipelines; do
    sed -i "/refs\\/$reftype\\//d" packed-refs
    for remote in refs/$reftype/*; do
      rm -rf "$remote"
    done
  done

  git -C ${repo_mirror_up}  push mirrorrepo --mirror
  git --no-pager -C "${repo_normal_pro}" fetch --all
  
  echo "repo : ${repo_normal_pro}" | tee -a ~/sandbox/merge/log
  git --no-pager -C "${repo_normal_pro}" log -n 5 --date=iso --pretty=format:"${gitmsg}" origin/master | tee -a ~/sandbox/merge/log

  {
    echo "fetch, upstream, begin"
    git --no-pager -C "${repo_normal_up}" log --since="40 minutes ago"  --date=iso --pretty=format:"${gitmsg}"
    
    git --no-pager -C "${repo_normal_up}" log -n 5 --date=iso --pretty=format:"${gitmsg}" origin/master
    git --no-pager -C "${repo_mirror_up}" fetch origin
    git --no-pager -C "${repo_normal_up}" fetch --all
    echo "fetch, upstream, end"
    git --no-pager -C "${repo_normal_up}" log -n 5 --date=iso --pretty=format:"${gitmsg}" origin/master
    
    for branch in $(git -C "${repo_normal_up}" branch -r); do
      git --no-pager -C "${repo_normal_up}" log -n 1 --date=iso --pretty=format:"${gitmsg}" "$branch"
    done
    
    date -d "2026-09-11 13:42:45 +0200" +%s
    
    TZ='Europe/Moscow' date -d @1789126965
    
    TZ='Europe/Moscow' date -d @$(date -d "2026-09-11 13:42:45 +0200" +%s)
  }

}

{
  {
    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    
    cd ~/sandbox/merge/
    repo_mirror_up=~/sandbox/merge/upstream_mirror
    repo_normal_up=~/sandbox/merge/upstream_normal
    repo_mirror_pro=~/sandbox/merge/pgpro_mirror
    repo_normal_pro=~/sandbox/merge/pgpro_normal
  }
  
  cd ${repo_normal_pro}
  for c in $(git --no-pager log -n 5 --date=iso --pretty=format:"%H"); do
    echo "commit ${c}"
    git cat-file -p ${c}
  done
  
  
}
```

#### Пример мерджа

С помощью команды:

```bash
git --no-pager -C "${repo_normal_pro}" log -n 65 --date=iso --pretty=format:"${gitmsg}" ${c} --graph
```

Получаем граф от коммита на основной ветке ent-master, на котором хорошо видно
процесс мерджа комиттов из upstream.

```text
* | | | | | | | | | | | 61629cb98dc6e996d313b73aa86c28c4e2ff8fc2  (tag: MM-ent-master-01.09.2026-36f7330b)
| | | | | | | | | | | |    --> commit date: 2026-09-01 13:58:54 +0300, author date: 2026-07-29 17:12:46 +0300
| | | | | | | | | | | |    --> Sofia Kopikova: PGPRO-20119, PGPRO-20662, PGPRO-19592 change injection point in gbtree tests following vanilla
| | | | | | | | | | | | 
* | | | | | | | | | | | fe252e02954522db971fb4520571843196f31fd0 
|\| | | | | | | | | | |    --> commit date: 2026-09-01 13:52:19 +0300, author date: 2026-09-01 13:51:13 +0300
| | | | | | | | | | | |    --> Marina Polyakova: Merge tag 'MM-std-master-01.09.2026-36f7330b' into 20119-ent-master
| | | | | | | | | | | | 
| * | | | | | | | | | | a659038e7ca91517a92d0c475d2225aa58e14950  (tag: MM-std-master-01.09.2026-36f7330b)
| |\| | | | | | | | | |    --> commit date: 2026-09-01 09:32:54 +0300, author date: 2026-09-01 09:32:54 +0300
| | | | | | | | | | | |    --> Karina Litskevich: Merge tag 'MM-1c-master-28.08.2026-36f7330b' into 20119-std-master
| | | | | | | | | | | | 
| | * | | | | | | | | | 39f27b0dbb551ce196d2da2766ae22609e82ea73  (tag: MM-1c-master-28.08.2026-36f7330b)
| | |\| | | | | | | | |    --> commit date: 2026-08-28 10:36:20 +0300, author date: 2026-08-28 10:36:20 +0300
| | | | | | | | | | | |    --> Karina Litskevich: Merge commit '36f7330b' into 20119-1c-master
| | | | | | | | | | | | 
| | | * | | | | | | | | 36f7330b8b2238c2093d7eac521f996b33e66121 
| | | | | | | | | | | |    --> commit date: 2026-08-03 13:52:41 +0200, author date: 2026-08-03 13:52:41 +0200
| | | | | | | | | | | |    --> Álvaro Herrera: Remove unused arg and dead code in set_attnotnull()
| | | | | | | | | | | | 
| | | * | | | | | | | | 762e329e83f2194969a6ea859ddd08361a18ac98 
| | | | | | | | | | | |    --> commit date: 2026-08-03 20:05:23 +0900, author date: 2026-08-03 20:05:23 +0900
| | | | | | | | | | | |    --> Michael Paquier: Add dshash_get_dsa_area(), able to retrieve the DSA area of a dshash table
| | | | | | | | | | | | 
| | | * | | | | | | | | f4898759c5c311b7a3d2801e6363a62f51cd8671 
| | | | | | | | | | | |    --> commit date: 2026-08-03 19:03:40 +0900, author date: 2026-08-03 19:03:40 +0900
| | | | | | | | | | | |    --> Fujii Masao: doc: Clarify VERBOSE output for ANALYZE and VACUUM
| | | | | | | | | | | | 
| | | * | | | | | | | | 780fa49746d57403b871f4ef4c92499b324df32c 
| | | | | | | | | | | |    --> commit date: 2026-08-03 10:20:43 +0200, author date: 2026-08-03 10:14:30 +0200
| | | | | | | | | | | |    --> Peter Eisentraut: Fix missing space before WHERE in GRAPH_TABLE deparse
| | | | | | | | | | | | 
| | | * | | | | | | | | 0d99579320d075eba5733517463d81a2231e373b 
| | | | | | | | | | | |    --> commit date: 2026-08-03 15:51:59 +0900, author date: 2026-08-03 15:51:59 +0900
| | | | | | | | | | | |    --> Richard Guo: Fix nullability check for a sub-select's upper-level Vars
| | | | | | | | | | | | 
| | | * | | | | | | | | 4e68b7e291d39bc778f867e08f2741e63417fc2e 
| | | | | | | | | | | |    --> commit date: 2026-08-02 16:49:17 -0400, author date: 2026-08-02 16:49:17 -0400
| | | | | | | | | | | |    --> Tom Lane: Tighten up TS dictionary cache entry creation.
| | | | | | | | | | | | 
| | | * | | | | | | | | 330a72052cd166894557eff8b4e30e96174b205f 
| | | | | | | | | | | |    --> commit date: 2026-08-02 13:22:39 -0400, author date: 2026-08-02 13:22:39 -0400
| | | | | | | | | | | |    --> Tom Lane: Fix memory-safety bugs in the ispell/hunspell dictionary loader.
| | | | | | | | | | | | 
| | | * | | | | | | | | 6ca405938d4d65d1979460421ac3327a98a42d44 
| | | | | | | | | | | |    --> commit date: 2026-08-02 11:26:30 -0400, author date: 2026-08-02 11:26:30 -0400
| | | | | | | | | | | |    --> Tom Lane: Update time zone data files to tzdata release 2026c.
| | | | | | | | | | | | 
| | | * | | | | | | | | 7a0299a1348b563c72a57a2a40462e90af9dfbac 
| | | | | | | | | | | |    --> commit date: 2026-08-01 21:35:51 +0200, author date: 2026-08-01 21:35:51 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: Add a comment to distinguish backend types
| | | | | | | | | | | | 
| | | * | | | | | | | | c5ad377da7437f44628e3c4cc2e6fceb98cdcec5 
| | | | | | | | | | | |    --> commit date: 2026-08-01 21:35:19 +0200, author date: 2026-08-01 21:35:19 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: doc: Fix glossary entry for data checksums workers
| | | | | | | | | | | | 
| | | * | | | | | | | | 355814931141537e51418a276c74e91283da9631 
| | | | | | | | | | | |    --> commit date: 2026-08-01 19:21:46 +0900, author date: 2026-08-01 19:21:46 +0900
| | | | | | | | | | | |    --> Michael Paquier: pg_verifybackup: Improve some error handling around strtoul() calls
| | | | | | | | | | | | 
| | | * | | | | | | | | c9a669492719db2fe45cd17259ae0fc3bc4d91c5 
| | | | | | | | | | | |    --> commit date: 2026-07-31 17:46:36 -0400, author date: 2026-07-31 17:45:45 -0400
| | | | | | | | | | | |    --> Melanie Plageman: Allow IO time to be counted without a matching IO operation in pg_stat_io
| | | | | | | | | | | | 
| | | * | | | | | | | | 481052c7754013d44a89f50912ba6845398f88df 
| | | | | | | | | | | |    --> commit date: 2026-07-31 14:39:37 -0400, author date: 2026-07-31 14:39:29 -0400
| | | | | | | | | | | |    --> Tom Lane: On Windows, make link(2) report ENOTSUP when appropriate.
| | | | | | | | | | | | 
| | | * | | | | | | | | b738f7b679672ced054efc36e8da21c24d3a033b 
| | | | | | | | | | | |    --> commit date: 2026-07-31 11:08:23 -0700, author date: 2026-07-31 11:08:23 -0700
| | | | | | | | | | | |    --> Jacob Champion: libpq-oauth: Avoid overflow for very large intervals
| | | | | | | | | | | | 
| | | * | | | | | | | | 3e8a0c1b02c3d8b96cd5febacab8aaba4869431f 
| | | | | | | | | | | |    --> commit date: 2026-07-31 11:55:54 -0400, author date: 2026-07-31 11:55:54 -0400
| | | | | | | | | | | |    --> Robert Haas: Prevent walsummarizer from getting stuck at a timeline switch.
| | | | | | | | | | | | 
| | | * | | | | | | | | baab3268cc275277ee923c0d2fcaf62a61707eea 
| | | | | | | | | | | |    --> commit date: 2026-07-31 10:34:40 -0500, author date: 2026-07-31 10:34:40 -0500
| | | | | | | | | | | |    --> Nathan Bossart: Fix autovacuum's database sorting.
| | | | | | | | | | | | 
| | | * | | | | | | | | a71825973acddde12c24501d5fe203d8214e82fa 
| | | | | | | | | | | |    --> commit date: 2026-07-31 09:57:24 -0500, author date: 2026-07-31 09:57:24 -0500
| | | | | | | | | | | |    --> Nathan Bossart: Remove code for pre-v10 servers from AdjustUpgrade.pm.
| | | | | | | | | | | | 
| | | * | | | | | | | | 60826a352d497b15a30de29b7796d0c2d097a0e3 
| | | | | | | | | | | |    --> commit date: 2026-07-31 23:23:21 +1200, author date: 2026-07-31 23:23:21 +1200
| | | | | | | | | | | |    --> David Rowley: Fix Hash Join performance issue when hashing NULL values
| | | | | | | | | | | | 
| | | * | | | | | | | | 00b3e50054dad648e74d19cc199555381ab366d2 
| | | | | | | | | | | |    --> commit date: 2026-07-31 09:58:46 +0530, author date: 2026-07-31 09:58:46 +0530
| | | | | | | | | | | |    --> Amit Kapila: Improve wording of sequence origin warning in logical replication.
| | | | | | | | | | | | 
| | | * | | | | | | | | 745becce3321267a4530af286433d1dc6f043360 
| | | | | | | | | | | |    --> commit date: 2026-07-31 12:44:51 +0900, author date: 2026-07-31 12:44:51 +0900
| | | | | | | | | | | |    --> Michael Paquier: Fix error handling in port's getopt_long() for missing argument
| | | | | | | | | | | | 
| | | * | | | | | | | | 709dfd27f14f07ee87fd9707dc765d0338752b5a 
| | | | | | | | | | | |    --> commit date: 2026-07-31 15:36:31 +1200, author date: 2026-07-31 15:36:31 +1200
| | | | | | | | | | | |    --> David Rowley: Fix issue with RANGE's DEFAULT partition pruning
| | | | | | | | | | | | 
| | | * | | | | | | | | d64c805dea27d189904394ece7576762bece278c 
| | | | | | | | | | | |    --> commit date: 2026-07-31 11:48:18 +0900, author date: 2026-07-31 11:48:18 +0900
| | | | | | | | | | | |    --> Michael Paquier: Use [re]palloc_array() in buffile.c and fd.c
| | | | | | | | | | | | 
| | | * | | | | | | | | d6eac691747499645f21398c9e305d7a671e0229 
| | | | | | | | | | | |    --> commit date: 2026-07-31 13:15:52 +1200, author date: 2026-07-31 13:15:52 +1200
| | | | | | | | | | | |    --> David Rowley: Fix incorrect Result node flattening logic
| | | | | | | | | | | | 
| | | * | | | | | | | | 18f9785e0b3aa75b5c61fb3dd35d9f4fd6723d49 
| | | | | | | | | | | |    --> commit date: 2026-07-30 16:17:10 -0700, author date: 2026-07-30 16:17:10 -0700
| | | | | | | | | | | |    --> Masahiko Sawada: Fix background psql session cleanup in 051_effective_wal_level.pl.
| | | | | | | | | | | | 
| | | * | | | | | | | | 6aba42c660cc6634c1c49197b0730f5343ff2589 
| | | | | | | | | | | |    --> commit date: 2026-07-30 12:47:06 -0700, author date: 2026-07-30 12:47:06 -0700
| | | | | | | | | | | |    --> Masahiko Sawada: Fix races between deactivation of logical decoding and slot creation.
| | | | | | | | | | | | 
| | | * | | | | | | | | 7cb9060dcde08ca63df1f0d701b0674e0e8ae811 
| | | | | | | | | | | |    --> commit date: 2026-07-30 16:33:24 +0200, author date: 2026-07-30 15:30:19 +0200
| | | | | | | | | | | |    --> Tomas Vondra: Reject non-finite reltuples when restoring stats
| | | | | | | | | | | | 
| | | * | | | | | | | | 1232f7a08365619a720dd4c9f35a8fb299b5ea08 
| | | | | | | | | | | |    --> commit date: 2026-07-30 14:59:12 +0200, author date: 2026-07-30 14:06:20 +0200
| | | | | | | | | | | |    --> Tomas Vondra: Initialize bs_reltuples in parallel GIN builds
| | | | | | | | | | | | 
| | | * | | | | | | | | ca7709f78f205d9e6685dee47b92dfadbc1b0ac7 
| | | | | | | | | | | |    --> commit date: 2026-07-30 12:41:40 +0200, author date: 2026-07-30 12:41:40 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: Make sure to detach injection points for re-attaching
| | | | | | | | | | | | 
| | | * | | | | | | | | 28511528aea3cc319c72a59b559a0d3a06fe061b 
| | | | | | | | | | | |    --> commit date: 2026-07-30 09:21:31 +0200, author date: 2026-07-30 09:21:31 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: Add a couple of commits to .git-blame-ignore-revs
| | | | | | | | | | | | 
| | | * | | | | | | | | 02decf9a9abc76f04a8117aba524dbe561cb720e 
| | | | | | | | | | | |    --> commit date: 2026-07-30 11:53:06 +0530, author date: 2026-07-30 11:53:06 +0530
| | | | | | | | | | | |    --> Amit Kapila: Skip SUBSCRIPTION TABLE TOC entries with --no-subscriptions.
| | | | | | | | | | | | 
| | | * | | | | | | | | 8f191a79617d906e34d041382e6ecfbf78166a65 
| | | | | | | | | | | |    --> commit date: 2026-07-29 20:25:54 -0400, author date: 2026-07-29 20:25:54 -0400
| | | | | | | | | | | |    --> Tom Lane: Fix SystemTap dtrace warning about smgr probe argument types.
| | | | | | | | | | | | 
| | | * | | | | | | | | b43e8f4b3dc5b361e78f237b136c9c1f817e13c4 
| | | | | | | | | | | |    --> commit date: 2026-07-29 22:02:57 +0200, author date: 2026-07-29 22:02:57 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: pgindent fix for a84eca6627f
| | | | | | | | | | | | 
| | | * | | | | | | | | 1ce49fab6026ba53dbe29576a53e67fe9e1557f7 
| | | | | | | | | | | |    --> commit date: 2026-07-29 21:14:31 +0200, author date: 2026-07-29 21:14:31 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: ssl: Use the correct feature macros for TLS protocol support
| | | | | | | | | | | | 
| | | * | | | | | | | | 54dee94e6a71817877dfdeb2c2c811330e58e754 
| | | | | | | | | | | |    --> commit date: 2026-07-29 21:14:18 +0200, author date: 2026-07-29 21:14:18 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: ssl: Replace deprecated API to get commonName
| | | | | | | | | | | | 
| | | * | | | | | | | | 05d6b5afdf0fbd0b114534081f05f072584bec8c 
| | | | | | | | | | | |    --> commit date: 2026-07-29 21:14:08 +0200, author date: 2026-07-29 21:14:08 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: ssl: Use TLS_method instead of deprecated SSLv23_method
| | | | | | | | | | | | 
| | | * | | | | | | | | 9e526a14d7cb36c24d6faebf32df31251a97edc9 
| | | | | | | | | | | |    --> commit date: 2026-07-29 21:13:25 +0200, author date: 2026-07-29 21:13:25 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: ssl: Remove static var tracking tls_init_hook warnings
| | | | | | | | | | | | 
| | | * | | | | | | | | 07374f7fa1a0b1ee09c5ec91d7dc8b2732f330bf 
| | | | | | | | | | | |    --> commit date: 2026-07-29 14:20:35 -0400, author date: 2026-07-29 14:20:35 -0400
| | | | | | | | | | | |    --> Bruce Momjian: doc:  remove added space within synopsis replaceable tags
| | | | | | | | | | | | 
| | | * | | | | | | | | a84eca6627fe02d1e299b9a80dc4cb82a0b557ff 
| | | | | | | | | | | |    --> commit date: 2026-07-29 09:52:07 -0700, author date: 2026-07-29 09:52:07 -0700
| | | | | | | | | | | |    --> Masahiko Sawada: Fix stale comment in parallel_vacuum_main().
| | | | | | | | | | | | 
| | | * | | | | | | | | 23a6e25593729feaafb6f3491a1222247f6e0125 
| | | | | | | | | | | |    --> commit date: 2026-07-29 11:17:32 -0400, author date: 2026-07-29 11:17:32 -0400
| | | | | | | | | | | |    --> Peter Geoghegan: Fix autovacuum-induced flakiness in backwards scan test.
| | | | | | | | | | | | 
| | | * | | | | | | | | b614de4876bb4e4264a99ec4c6f2582ad4e0ca8d 
| | | | | | | | | | | |    --> commit date: 2026-07-29 17:15:45 +0200, author date: 2026-07-29 17:15:45 +0200
| | | | | | | | | | | |    --> Álvaro Herrera: Fix cascading standby reconnect failure after archive fallback
| | | | | | | | | | | | 
| | | * | | | | | | | | 9fa2c1ebd1757db6032cf81b53f973941be77747 
| | | | | | | | | | | |    --> commit date: 2026-07-29 12:37:02 +0200, author date: 2026-07-29 12:37:02 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: doc: Add getdatabaseencoding to function docs
| | | | | | | | | | | | 
| | | * | | | | | | | | 33b392eaabdd1c563d40388784df051821e03c6b 
| | | | | | | | | | | |    --> commit date: 2026-07-29 17:39:37 +0900, author date: 2026-07-29 17:39:37 +0900
| | | | | | | | | | | |    --> Michael Paquier: Protect PGPROC lookup when terminating background workers
| | | | | | | | | | | | 
| | | * | | | | | | | | c12c101b0846b1e6488f2dc986a852fbc6bf2e3b 
| | | | | | | | | | | |    --> commit date: 2026-07-29 09:46:53 +0530, author date: 2026-07-29 09:46:53 +0530
| | | | | | | | | | | |    --> Amit Kapila: Avoid accumulating relation locks during sequence synchronization.
| | | | | | | | | | | | 
| | | * | | | | | | | | dd50eb9145eead17ebd62db2e43a6de7c53102c0 
| | | | | | | | | | | |    --> commit date: 2026-07-29 08:54:11 +0900, author date: 2026-07-29 08:54:11 +0900
| | | | | | | | | | | |    --> Michael Paquier: Use more strlcpy() in two-phase transaction code
| | | | | | | | | | | | 
| | | * | | | | | | | | 239eabda41e39de73c376000ba74bbeb8fe32a5c 
| | | | | | | | | | | |    --> commit date: 2026-07-28 16:09:03 -0400, author date: 2026-07-28 16:08:46 -0400
| | | | | | | | | | | |    --> Tom Lane: Fix planner's nullability/strictness logic for ScalarArrayOpExpr.
| | | | | | | | | | | | 
| | | * | | | | | | | | 51f55b13a4d3621244b3645a506b006decca0ec2 
| | | | | | | | | | | |    --> commit date: 2026-07-28 21:52:27 +0200, author date: 2026-07-28 21:52:27 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: Handle invalid and dropped databases during checksum enable
| | | | | | | | | | | | 
| | | * | | | | | | | | 153ca22a3a71ccaa55f27a4686202bce8f8de759 
| | | | | | | | | | | |    --> commit date: 2026-07-28 21:52:24 +0200, author date: 2026-07-28 21:52:24 +0200
| | | | | | | | | | | |    --> Daniel Gustafsson: Recheck checksum state before file_copy during CREATE DATABASE
| | | | | | | | | | | | 
| | | * | | | | | | | | acaa100f9a0c8dbd20ef48b3ce8b94bb773d6acc 
| | | | | | | | | | | |    --> commit date: 2026-07-28 12:33:28 -0700, author date: 2026-07-28 12:33:28 -0700
| | | | | | | | | | | |    --> Masahiko Sawada: Fix logical decoding of empty prepared transactions.
| | | | | | | | | | | | 
| | | * | | | | | | | | 63e7a0d2c3c7f80e52ddf216707ccc1d466453a4 
| | | | | | | | | | | |    --> commit date: 2026-07-28 10:39:36 -0700, author date: 2026-07-28 10:39:36 -0700
| | | | | | | | | | | |    --> Masahiko Sawada: Fix pg_get_publication_tables() failure with concurrent DROP TABLE.
| | | | | | | | | | | | 
| | | * | | | | | | | | 8a045f760f67c8aa72881511add869d3d275a431 
| | | | | | | | | | | |    --> commit date: 2026-07-28 10:50:22 +0200, author date: 2026-07-28 10:50:13 +0200
| | | | | | | | | | | |    --> Alexander Korotkov: Restore vacuum_delay_point() in GIN posting-tree leaf vacuum
| | | | | | | | | | | | 
| | | * | | | | | | | | 62d1a5f8be836faa5547789fe19d34bac1b908f4 
| | | | | | | | | | | |    --> commit date: 2026-07-28 09:44:23 +0100, author date: 2026-07-28 09:44:23 +0100
| | | | | | | | | | | |    --> Dean Rasheed: Avoid RETURNING side effects for FOR PORTION OF leftovers.
| | | | | | | | | | | | 
| | | * | | | | | | | | 5713b437abed7085e7d59849c6e9e0f4f469633d 
| | | | | | | | | | | |    --> commit date: 2026-07-28 10:49:26 +0900, author date: 2026-07-28 10:49:26 +0900
| | | | | | | | | | | |    --> Michael Paquier: Fix portability issue in authentication test 003_peer
| | | | | | | | | | | | 
| | | * | | | | | | | | 74276e685dd01a8834f05f7d8b29a140a264e127 
| | | | | | | | | | | |    --> commit date: 2026-07-28 08:33:23 +0900, author date: 2026-07-28 08:33:23 +0900
| | | | | | | | | | | |    --> Michael Paquier: Fix propagation of indimmediate flag in index_create_copy()
| | | | | | | | | | | | 
| | | * | | | | | | | | 5a3b22eb304806d5e492e6b62a34e77d6e060573 
| | | | | | | | | | | |    --> commit date: 2026-07-27 16:19:24 -0400, author date: 2026-07-27 16:19:24 -0400
| | | | | | | | | | | |    --> Tom Lane: Further improve the names generated for indexes on expressions.
| | | | | | | | | | | | 
| | | * | | | | | | | | 0fd30e2119ede879080cef426abf4f9b304e3f51 
| | | | | | | | | | | |    --> commit date: 2026-07-27 09:10:45 -0700, author date: 2026-07-27 09:10:45 -0700
| | | | | | | | | | | |    --> Masahiko Sawada: Fix race condition when enabling logical decoding concurrently.
| | | | | | | | | | | | 
| | | * | | | | | | | | 7090c696cc9ea96a278e679e8bbfe9b051740105 
| | | | | | | | | | | |    --> commit date: 2026-07-27 09:37:04 -0400, author date: 2026-07-27 09:37:04 -0400
| | | | | | | | | | | |    --> Tom Lane: Deparse FOR PORTION OF using the range column's current name.
| | | | | | | | | | | | 
| | | * | | | | | | | | 2cad308cb8f1c88f97f617ef9281f08c2f722277 
| | | | | | | | | | | |    --> commit date: 2026-07-27 15:29:51 +0300, author date: 2026-07-27 15:29:51 +0300
| | | | | | | | | | | |    --> Heikki Linnakangas: pg_resetwal: do not allow zero next multixact offset
| | | | | | | | | | | | 
* | | | | | | | | | | | 83c19ecefde7d9f4480d3f9684ad4c47450df61b 
| | | | | | | | | | | |    --> commit date: 2026-09-01 12:58:27 +0300, author date: 2026-08-31 15:43:21 +0300
| | | | | | | | | | | |    --> e.karavaeva: [DOC][PGPRO-20565] Add --list-cfm-orphans flag for pgpro_validate
| | | | | | | | | | | |
```

Можно увидеть, что на ветке upstream произошли значительные изменения, которые необходимо влить
в основную ветку ent-master.

Количество изменений между двумя коммитами upstream, которые требуется влить в основную ветку ent-master

```bash
git --no-pager diff 36f7330b8b2238c2093d7eac521f996b33e66121 2cad308cb8f1c88f97f617ef9281f08c2f722277 | wc -l
# -> 5375
```

Финальные изменения, которые произошли между двумя коммитами на основной ветке ent-master

```bash
git --no-pager diff 61629cb98dc6e996d313b73aa86c28c4e2ff8fc2 83c19ecefde7d9f4480d3f9684ad4c47450df61b | wc -l
# -> 5409
```

Соль мерджа в том, чтобы изменения из upstream оказались в ent-master, следующим коммитом,
после 83c19ecefde7d9f4480d3f9684ad4c47450df61b, сейчас это уже свершившийся процесс
зафиксированный в коммите 61629cb98dc6e996d313b73aa86c28c4e2ff8fc2

Если найти разницу в коде между коммитом 83c19ecefde7d9f4480d3f9684ad4c47450df61b
и 36f7330b8b2238c2093d7eac521f996b33e66121, возникнет удивление от количества строк
```bash
git --no-pager diff 83c19ecefde7d9f4480d3f9684ad4c47450df61b 36f7330b8b2238c2093d7eac521f996b33e66121 | wc -l
# -> 1922863
```
Такоая разница, объясняется тем, что код ветки ent-master очень далеко ушел от исходного кода upstream

Посмотреть содержимое всех мердж клммитов
git --no-pager log --merges 83c19ecefde7d9f4480d3f9684ad4c47450df61b..fe252e02954522db971fb4520571843196f31fd0

На одной ветке, и на ней есть мердж-коммит fe252e02954522db971fb4520571843196f31fd0 
и предшествующий ему коммит (до вливания 83c19ecefde7d9f4480d3f9684ad4c47450df61b), 
то посмотреть коммиты, которые пришли из влитой ветки.
git --no-pager log --oneline 83c19ecefde7d9f4480d3f9684ad4c47450df61b..fe252e02954522db971fb4520571843196f31fd0^2

Диапазон A..B означает: все коммиты, достижимые из B, но не из A.

В этом случае интерпретация команд ниже будет - покажут коммиты еще не влитые из origin/master в origin/ent-master
git --no-pager log --oneline origin/ent-master..origin/master
git --no-pager log --oneline origin/ent-master..origin/master | wc -l
git --no-pager log --date=iso --pretty=format:"${gitmsg}" origin/ent-master..origin/master

git --no-pager log -n 200 --date=iso --pretty=format:"${gitmsg}" origin/master

узнать, достижим ли конкретный коммит из вершины ветки, так как он может быть не влит в ветку но достижим.
git merge-base --is-ancestor 5313fc415d90d435b91f7c0786a1630e05440759 origin/ent-master && echo "Достижим" || echo "Не достижим"

Показать ветки, содержащие коммит
git branch --contains 5313fc415d90d435b91f7c0786a1630e05440759

Количество родителей
git cat-file -p <хеш> | grep -c "^parent"
git rev-parse <хеш>^@ | wc -l
git rev-parse <хеш>^@

git --no-pager -C "${repo_normal_pro}" log -n 500 --date=iso --pretty=format:"${gitmsg}" ${c} --graph

```bash
# Находим коммиты upstream недостижимые с вершмны origin/ent-master
git --no-pager log --oneline origin/ent-master..origin/master | wc -l
  #> 108

# И последний недостижимый коммит 2a2dab67dc40a41a003545308423c1d3def02dea из origin/ent-master
git --no-pager log --date=iso --pretty=format:"${gitmsg}" origin/ent-master..origin/master
  #> 2a2dab67dc40a41a003545308423c1d3def02dea 
  #>   --> commit date: 2026-09-01 12:05:01 +0200, author date: 2026-09-01 11:58:20 +0200
  #>   --> Peter Eisentraut: Fix memset invocation
# Т.е. его родитель 5313fc415d90d435b91f7c0786a1630e05440759 из ветки upstream уже достижим...
git cat-file -p 2a2dab67dc40a41a003545308423c1d3def02dea
  #> tree 32ba182e696c9545578fab8138d57661ad3f3b24
  #> parent 5313fc415d90d435b91f7c0786a1630e05440759

# Хотим, узнать два подряд идущих коммита на origin/ent-master 
# таких, что какой то указанный коммит на одном достижим а на другом родителе еще нет

# 1. Получить все коммиты ветки в порядке от старых к новым на первородной ветке
# Почему на первородной ветке - трудность так как на пути встают еще мердж коммиты с других веток,
# которые в силу мерджа ( как второй родитель в коммите) доступны из origin/ent-master
git rev-list --first-parent --reverse origin/ent-master > /tmp/commits.txt

# 2. Пройти по ним и найти первый, из которого X достижим
c=5313fc415d90d435b91f7c0786a1630e05440759
i=0
while read -r commit; do
    i=$((i + 1))
    printf "\r${i}"
    if git merge-base --is-ancestor ${c} "${commit}"; then
      if [ "${c}" != "${commit}" ]; then
        echo "commit ${commit}"
        echo "parent $(git rev-parse ${commit}^)"
        break
      fi
    fi
done < /tmp/commits.txt

Но если посмотереть на граф от ветки ent-master
git --no-pager log -n 200 --date=iso --pretty=format:"${gitmsg}" origin/ent-master --graph
git --no-pager log -n 200 --date=iso --pretty=format:"${gitmsg}" origin/master

```


```bash
{
  {
    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    
    cd ~/sandbox/merge/
    repo_mirror_up=~/sandbox/merge/upstream_mirror
    repo_normal_up=~/sandbox/merge/upstream_normal
    repo_mirror_pro=~/sandbox/merge/pgpro_mirror
    repo_normal_pro=~/sandbox/merge/pgpro_normal
  }
  
  cd ${repo_normal_pro}

  commits=(
61629cb98dc6e996d313b73aa86c28c4e2ff8fc2 
fe252e02954522db971fb4520571843196f31fd0  
a659038e7ca91517a92d0c475d2225aa58e14950  
39f27b0dbb551ce196d2da2766ae22609e82ea73  
36f7330b8b2238c2093d7eac521f996b33e66121 
762e329e83f2194969a6ea859ddd08361a18ac98 
f4898759c5c311b7a3d2801e6363a62f51cd8671 
780fa49746d57403b871f4ef4c92499b324df32c 
0d99579320d075eba5733517463d81a2231e373b 
4e68b7e291d39bc778f867e08f2741e63417fc2e 
330a72052cd166894557eff8b4e30e96174b205f 
6ca405938d4d65d1979460421ac3327a98a42d44 
7a0299a1348b563c72a57a2a40462e90af9dfbac 
c5ad377da7437f44628e3c4cc2e6fceb98cdcec5 
355814931141537e51418a276c74e91283da9631 
c9a669492719db2fe45cd17259ae0fc3bc4d91c5 
481052c7754013d44a89f50912ba6845398f88df 
b738f7b679672ced054efc36e8da21c24d3a033b 
3e8a0c1b02c3d8b96cd5febacab8aaba4869431f 
baab3268cc275277ee923c0d2fcaf62a61707eea 
a71825973acddde12c24501d5fe203d8214e82fa 
60826a352d497b15a30de29b7796d0c2d097a0e3 
00b3e50054dad648e74d19cc199555381ab366d2 
745becce3321267a4530af286433d1dc6f043360 
709dfd27f14f07ee87fd9707dc765d0338752b5a 
d64c805dea27d189904394ece7576762bece278c 
d6eac691747499645f21398c9e305d7a671e0229 
18f9785e0b3aa75b5c61fb3dd35d9f4fd6723d49 
6aba42c660cc6634c1c49197b0730f5343ff2589 
7cb9060dcde08ca63df1f0d701b0674e0e8ae811 
1232f7a08365619a720dd4c9f35a8fb299b5ea08 
ca7709f78f205d9e6685dee47b92dfadbc1b0ac7 
28511528aea3cc319c72a59b559a0d3a06fe061b 
02decf9a9abc76f04a8117aba524dbe561cb720e 
8f191a79617d906e34d041382e6ecfbf78166a65 
b43e8f4b3dc5b361e78f237b136c9c1f817e13c4 
1ce49fab6026ba53dbe29576a53e67fe9e1557f7 
54dee94e6a71817877dfdeb2c2c811330e58e754 
05d6b5afdf0fbd0b114534081f05f072584bec8c 
9e526a14d7cb36c24d6faebf32df31251a97edc9 
07374f7fa1a0b1ee09c5ec91d7dc8b2732f330bf 
a84eca6627fe02d1e299b9a80dc4cb82a0b557ff 
23a6e25593729feaafb6f3491a1222247f6e0125 
b614de4876bb4e4264a99ec4c6f2582ad4e0ca8d 
9fa2c1ebd1757db6032cf81b53f973941be77747 
33b392eaabdd1c563d40388784df051821e03c6b 
c12c101b0846b1e6488f2dc986a852fbc6bf2e3b 
dd50eb9145eead17ebd62db2e43a6de7c53102c0 
239eabda41e39de73c376000ba74bbeb8fe32a5c 
51f55b13a4d3621244b3645a506b006decca0ec2 
153ca22a3a71ccaa55f27a4686202bce8f8de759 
acaa100f9a0c8dbd20ef48b3ce8b94bb773d6acc 
63e7a0d2c3c7f80e52ddf216707ccc1d466453a4 
8a045f760f67c8aa72881511add869d3d275a431 
62d1a5f8be836faa5547789fe19d34bac1b908f4 
5713b437abed7085e7d59849c6e9e0f4f469633d 
74276e685dd01a8834f05f7d8b29a140a264e127 
5a3b22eb304806d5e492e6b62a34e77d6e060573 
0fd30e2119ede879080cef426abf4f9b304e3f51 
7090c696cc9ea96a278e679e8bbfe9b051740105 
2cad308cb8f1c88f97f617ef9281f08c2f722277 
83c19ecefde7d9f4480d3f9684ad4c47450df61b      
  )
  for c1 in "${commits[@]}"; do
    echo "--- [${c1}] ------------------------------------------"
    for c2 in "${commits[@]}"; do
      echo "${c1} vs ${c2}: $(git --no-pager diff ${c1} ${c2} | wc -l)"
    done
  done

}
```

```bash
{
  {
    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    
    cd ~/sandbox/merge/
    repo_mirror_up=~/sandbox/merge/upstream_mirror
    repo_normal_up=~/sandbox/merge/upstream_normal
    repo_mirror_pro=~/sandbox/merge/pgpro_mirror
    repo_normal_pro=~/sandbox/merge/pgpro_normal
  }
  
  cd ${repo_normal_pro}
  {
    c=61629cb98dc6e996d313b73aa86c28c4e2ff8fc2
    git --no-pager -C "${repo_normal_pro}" log -n 65 --date=iso --pretty=format:"${gitmsg}" ${c} --graph
  # tree ec593e067e3ac39bb0a0e4ec64406501eb237546
  # parent fe252e02954522db971fb4520571843196f31fd0
  # author Sofia Kopikova <s.kopikova@postgrespro.ru> 1785334366 +0300
  }
  {
    git cat-file -p fe252e02954522db971fb4520571843196f31fd0
      #> tree 3cb5df41b503159d88f4503191805a5e4541ae1a
      #> parent 83c19ecefde7d9f4480d3f9684ad4c47450df61b
      #> parent a659038e7ca91517a92d0c475d2225aa58e14950
      #> author Marina Polyakova <m.polyakova@postgrespro.ru> 1788259873 +0300
    git cat-file -p 83c19ecefde7d9f4480d3f9684ad4c47450df61b 
      #> tree a11e221bf231a5822f85ea6548f9507679d81240
      #> parent 1ca775521bfd6708769be563add4b5c530f08d92
      #> author e.karavaeva <e.karavaeva@postgrespro.ru> 1788180201 +0300

    # Коммиты влитые/вливаемые из upstream - origin/master
    git cat-file -p  36f7330b8b2238c2093d7eac521f996b33e66121
      #> tree 1c1289afed067159572cdd69114ffc7ad3896e76
      #> parent 762e329e83f2194969a6ea859ddd08361a18ac98
      #> author Álvaro Herrera <alvherre@kurilemu.de> 1785757961 +0200
      #> committer Álvaro Herrera <alvherre@kurilemu.de> 1785757961 +0200
    git cat-file -p  2cad308cb8f1c88f97f617ef9281f08c2f722277
      #> tree 3aba94161f2fb881fe9b111a55a7dd6160094ae7
      #> parent b8d9cf512c1259f97f9896593cc1c8352c1118ac
      #> author Heikki Linnakangas <heikki.linnakangas@iki.fi> 1785155391 +0300
      #> committer Heikki Linnakangas <heikki.linnakangas@iki.fi> 1785155391 +0300
  }
  
  # Получается интересны TED для файлов с кодом, которые изменились в двух коммитах:
  # 36f7330b8b2238c2093d7eac521f996b33e66121 vs 2cad308cb8f1c88f97f617ef9281f08c2f722277
  
  
}

# Можно ли считать основной разработкой ent-master, 
# историю только по основным родителям (first-parent), исключая коммиты из влитых веток
# git --no-pager log -n 65 --date=iso --pretty=format:"${gitmsg}" --graph --first-parent origin/ent-master



git diff ec593e067e3ac39bb0a0e4ec64406501eb237546 3cb5df41b503159d88f4503191805a5e4541ae1a 



git --no-pager diff 1c1289afed067159572cdd69114ffc7ad3896e76 3aba94161f2fb881fe9b111a55a7dd6160094ae7 | wc -l
git --no-pager diff 3cb5df41b503159d88f4503191805a5e4541ae1a a11e221bf231a5822f85ea6548f9507679d81240 | wc -l

git --no-pager diff 1c1289afed067159572cdd69114ffc7ad3896e76 3aba94161f2fb881fe9b111a55a7dd6160094ae7 > ~/diff-master
git --no-pager diff 3cb5df41b503159d88f4503191805a5e4541ae1a a11e221bf231a5822f85ea6548f9507679d81240 > ~/diff-ent

diff ~/diff-master ~/diff-ent


git cat-file -p 83c19ecefde7d9f4480d3f9684ad4c47450df61b
tree a11e221bf231a5822f85ea6548f9507679d81240
parent 1ca775521bfd6708769be563add4b5c530f08d92
author e.karavaeva <e.karavaeva@postgrespro.ru> 1788180201 +0300
committer e.karavaeva <e.karavaeva@postgrespro.ru> 1788256707 +0300

[DOC][PGPRO-20565] Add --list-cfm-orphans flag for pgpro_validate

git --no-pager diff 3cb5df41b503159d88f4503191805a5e4541ae1a a11e221bf231a5822f85ea6548f9507679d81240 > ~/compare-trees-2

git --no-pager diff 3cb5df41b503159d88f4503191805a5e4541ae1a a11e221bf231a5822f85ea6548f9507679d81240 | wc -l


git --no-pager diff 2cad308cb8f1c88f97f617ef9281f08c2f722277 7090c696cc9ea96a278e679e8bbfe9b051740105 | wc -l


```

```bash
{
  {
    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    
    cd ~/sandbox/merge/
    repo_mirror_up=~/sandbox/merge/upstream_mirror
    repo_normal_up=~/sandbox/merge/upstream_normal
    repo_mirror_pro=~/sandbox/merge/pgpro_mirror
    repo_normal_pro=~/sandbox/merge/pgpro_normal
  }
  {
    echo -e "\U0001F4E6 Ent ... "
    cd ${repo_normal_pro}
    
    commits=(
      '36f7330b8b2238c2093d7eac521f996b33e66121'
      '2cad308cb8f1c88f97f617ef9281f08c2f722277'
    )

    trees=($(for c in "${commits[@]}"; do git rev-parse "${c}^{tree}"; done))

    echo -e "\U00025C6 commits : ${commits[@]}."
    echo -e "\U0002387 trees   : ${trees[@]}."
    
    # Version #1
    declare -A tree1
    while read -r mode type hash path; do
        tree1["$path"]="$hash"
    done < <(git ls-tree -t -r "${trees[0]}")
    
    declare -A tree2
    while read -r mode type hash path; do
        tree2["$path"]="$hash"
    done < <(git ls-tree -t -r "${trees[1]}")
    
    for path in "${!tree1[@]}"; do
        if [[ -n "${tree2[$path]}" ]]; then
            if [[ "${tree1[$path]}" != "${tree2[$path]}" ]]; then
                echo "$path"
                # echo "   🔖 ${tree1[$path]:0:8} → ${tree2[$path]:0:8}"
            fi
        else
            echo "$path"
        fi
    done
    
    for path in "${!tree2[@]}"; do
        if [[ -z "${tree1[$path]}" ]]; then
          echo "$path"
            # echo "$path (${tree2[$path]:0:8})"
        fi
    done
    
    # Version #2
    git diff --no-renames --raw "${trees[0]}" "${trees[1]}" | while read -r line; do
      echo "$line"
    done
  }
}
```
```bash
{
  {
    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    
    cd ~/sandbox/merge/
    repo_mirror_up=~/sandbox/merge/upstream_mirror
    repo_normal_up=~/sandbox/merge/upstream_normal
    repo_mirror_pro=~/sandbox/merge/pgpro_mirror
    repo_normal_pro=~/sandbox/merge/pgpro_normal
    cd ${repo_normal_pro}
  }
  {
    code1=~/code1.c
    code2=~/code2.c
    code3=~/code3.c
    code4=~/code4.c
    # git cat-file -p 3da2a90417f > ${code1}
    # git cat-file -p f2cffce3ff6 > ${code2}
    # 1->2
    git cat-file -p $(git rev-parse 2cad308cb8f1c88f97f617ef9281f08c2f722277:src/backend/postmaster/bgworker.c) > ${code1}
    git cat-file -p $(git rev-parse 36f7330b8b2238c2093d7eac521f996b33e66121:src/backend/postmaster/bgworker.c) > ${code2}
    # 3->4
    git cat-file -p $(git rev-parse 83c19ecefde7d9f4480d3f9684ad4c47450df61b:src/backend/postmaster/bgworker.c) > ${code3}
    git cat-file -p $(git rev-parse fe252e02954522db971fb4520571843196f31fd0:src/backend/postmaster/bgworker.c) > ${code4}
  
     gumtree=/home/jomikk/repo/github.com/GumTreeDiff/gumtree/dist/build/install/gumtree/bin/
    cd ${gumtree} && (
    # Available Options:
    # -C <2>  Set system property (-c property value). 
    # -v      Verbose mode
    # --help  Display help (this screen).
    # 
    # Available Commands:
    # * webdiff: Web diff client
    # * cluster: Extract action clusters
    # * dotdiff: A dot diff client
    # * htmldiff: Dump diff as HTML in stdout
    # * list: List matchers, generators, clients and properties
    # * parse: Parse file and dump result.
    # * swingdiff: A swing diff client
    # * textdiff: Dump actions in a textual format.
    # * axmldiff: Dump annotated xml tree
    
    # Делаем дерево изменений 3->1 и 3->2 а затем отбрасываем общие изменения деревьев и оставляем только различия и именно они и применяются к 3
    # ./gumtree webdiff ${code3} ${code1}
    # ./gumtree webdiff ${code3} ${code2}
    ./gumtree webdiff ${code3} ~/output.c
    
    #./gumtree webdiff ${code3} ${code4}
    #./gumtree webdiff ${code1} ${code2}
    # ./gumtree swingdiff ${code1} ${code2}
    #./gumtree textdiff ${code1} ${code2} > ~/textdiff.txt
    # ./gumtree axmldiff ${code1} ${code2} > ~/axmldiff.xml
    
    # ./gumtree textdiff ${code3} ${code1} -f XML > ~/textdiff31.txt
    # ./gumtree textdiff ${code3} ${code2} -f XML > ~/textdiff32.txt
    # ./gumtree textdiff ${code3} ${code4} -f XML > ~/textdiff34.txt
    
    #echo "dump-file : ${code1}" >> ~/metric.txt
    #echo "diff-file : ${file}" >> ~/metric.txt
    #
    #last_line=$(grep -n "^match$" ~/textdiff.txt | tail -1 | cut -d: -f1)
    #
    #if [[ -n "$last_line" ]]; then
    #  tail -n +$((last_line + 1)) ~/textdiff.txt | tee -a ~/metric.txt
    #fi
  
    # sed -n '/match/h; ${g; s/.*match//; p}' ~/textdiff.txt
    )
  }
}
```
```bash
python3 ./../bash/clean_diff.py ~/textdiff31.txt ~/textdiff32.txt
```


```text
<!-- 3->2 -->
<actions>
  <move-tree tree=",: , [5262,5263]" parent="initializer_list [5044,5978]" at="7"/>
  <move-tree tree=",: , [5346,5347]" parent="initializer_list [5044,5978]" at="9"/>
  <move-tree tree=",: , [5420,5421]" parent="initializer_list [5044,5978]" at="13"/>
  <move-tree tree=",: , [5494,5495]" parent="initializer_list [5044,5978]" at="17"/>
  <move-tree tree=",: , [5564,5565]" parent="initializer_list [5044,5978]" at="19"/>
  <move-tree tree=",: , [5634,5635]" parent="initializer_list [5044,5978]" at="21"/>
  <insert-node tree="declaration [42997,43013]" parent="compound_statement [43482,43768]" at="1"/>
  <insert-tree tree="expression_statement [43045,43085]" parent="compound_statement [43482,43768]" at="3"/>
  <insert-tree tree="expression_statement [43089,43127]" parent="compound_statement [43482,43768]" at="4"/>
  <insert-tree tree="expression_statement [43354,43383]" parent="compound_statement [43482,43768]" at="6"/>
  <insert-node tree="type_identifier: PGPROC [42997,43003]" parent="declaration [42997,43013]" at="0"/>
  <move-tree tree="pointer_declarator [43497,43502]" parent="declaration [42997,43013]" at="1"/>
  <insert-node tree=";: ; [43012,43013]" parent="declaration [42997,43013]" at="2"/>
  <update-node tree="type_identifier: PGPROC [43487,43493]" label="pid_t"/>
  <insert-node tree="identifier: pid [43024,43027]" parent="init_declarator [43497,43533]" at="0"/>
  <move-tree tree="field_expression [43523,43532]" parent="init_declarator [43497,43533]" at="2"/>
  <insert-node tree="identifier: pid [43328,43331]" parent="cast_expression [43730,43745]" at="3"/>
  <delete-tree tree="preproc_include [471,494]"/>
  <delete-tree tree="preproc_include [764,802]"/>
  <delete-tree tree="preproc_include [1028,1053]"/>
  <delete-tree tree="preproc_include [1053,1080]"/>
  <delete-tree tree="initializer_list [5187,5262]"/>
  <delete-tree tree="initializer_list [5423,5494]"/>
  <delete-tree tree="initializer_list [5567,5634]"/>
  <delete-node tree=",: , [5716,5717]"/>
  <delete-node tree=",: , [5792,5793]"/>
  <delete-node tree=",: , [5892,5893]"/>
  <delete-tree tree="expression_statement [23282,23308]"/>
  <delete-tree tree="expression_statement [23311,23339]"/>
  <delete-tree tree="if_statement [24266,24358]"/>
  <delete-node tree="identifier: BackendPidGetProc [43505,43522]"/>
  <delete-node tree="(: ( [43522,43523]"/>
  <delete-node tree="): ) [43532,43533]"/>
  <delete-node tree="argument_list [43522,43533]"/>
  <delete-node tree="call_expression [43505,43533]"/>
  <delete-tree tree="field_expression [43736,43745]"/>
</actions>

<!-- 3->1 -->
<actions>
  <move-tree tree=",: , [5262,5263]" parent="initializer_list [5044,5978]" at="7"/>
  <move-tree tree=",: , [5346,5347]" parent="initializer_list [5044,5978]" at="9"/>
  <move-tree tree=",: , [5420,5421]" parent="initializer_list [5044,5978]" at="13"/>
  <move-tree tree=",: , [5494,5495]" parent="initializer_list [5044,5978]" at="17"/>
  <move-tree tree=",: , [5564,5565]" parent="initializer_list [5044,5978]" at="19"/>
  <move-tree tree=",: , [5634,5635]" parent="initializer_list [5044,5978]" at="21"/>
  <delete-tree tree="preproc_include [471,494]"/>
  <delete-tree tree="preproc_include [764,802]"/>
  <delete-tree tree="preproc_include [1028,1053]"/>
  <delete-tree tree="preproc_include [1053,1080]"/>
  <delete-tree tree="initializer_list [5187,5262]"/>
  <delete-tree tree="initializer_list [5423,5494]"/>
  <delete-tree tree="initializer_list [5567,5634]"/>
  <delete-node tree=",: , [5716,5717]"/>
  <delete-node tree=",: , [5792,5793]"/>
  <delete-node tree=",: , [5892,5893]"/>
  <delete-tree tree="expression_statement [23282,23308]"/>
  <delete-tree tree="expression_statement [23311,23339]"/>
  <delete-tree tree="if_statement [24266,24358]"/>
</actions>

<!-- 3->1/2 топологическая разность (то чего нет в первом) -->
<actions>
  <insert-node tree="declaration [42997,43013]" parent="compound_statement [43482,43768]" at="1"/>
  <insert-tree tree="expression_statement [43045,43085]" parent="compound_statement [43482,43768]" at="3"/>
  <insert-tree tree="expression_statement [43089,43127]" parent="compound_statement [43482,43768]" at="4"/>
  <insert-tree tree="expression_statement [43354,43383]" parent="compound_statement [43482,43768]" at="6"/>
  <insert-node tree="type_identifier: PGPROC [42997,43003]" parent="declaration [42997,43013]" at="0"/>
  <move-tree tree="pointer_declarator [43497,43502]" parent="declaration [42997,43013]" at="1"/>
  <insert-node tree=";: ; [43012,43013]" parent="declaration [42997,43013]" at="2"/>
  <update-node tree="type_identifier: PGPROC [43487,43493]" label="pid_t"/>
  <insert-node tree="identifier: pid [43024,43027]" parent="init_declarator [43497,43533]" at="0"/>
  <move-tree tree="field_expression [43523,43532]" parent="init_declarator [43497,43533]" at="2"/>
  <insert-node tree="identifier: pid [43328,43331]" parent="cast_expression [43730,43745]" at="3"/>
  <delete-node tree="identifier: BackendPidGetProc [43505,43522]"/>
  <delete-node tree="(: ( [43522,43523]"/>
  <delete-node tree="): ) [43532,43533]"/>
  <delete-node tree="argument_list [43522,43533]"/>
  <delete-node tree="call_expression [43505,43533]"/>
  <delete-tree tree="field_expression [43736,43745]"/>
<actions>

<!-- 3->4 сравним с итоговым -->
<actions>
  <insert-node tree="declaration [43487,43503]" parent="compound_statement [43482,43768]" at="1"/>
  <insert-tree tree="expression_statement [43535,43575]" parent="compound_statement [43482,43768]" at="3"/>
  <insert-tree tree="expression_statement [43579,43617]" parent="compound_statement [43482,43768]" at="4"/>
  <insert-tree tree="expression_statement [43844,43873]" parent="compound_statement [43482,43768]" at="6"/>
  <insert-node tree="type_identifier: PGPROC [43487,43493]" parent="declaration [43487,43503]" at="0"/>
  <move-tree tree="pointer_declarator [43497,43502]" parent="declaration [43487,43503]" at="1"/>
  <insert-node tree=";: ; [43502,43503]" parent="declaration [43487,43503]" at="2"/>
  <update-node tree="type_identifier: PGPROC [43487,43493]" label="pid_t"/>
  <insert-node tree="identifier: pid [43514,43517]" parent="init_declarator [43497,43533]" at="0"/>
  <move-tree tree="field_expression [43523,43532]" parent="init_declarator [43497,43533]" at="2"/>
  <insert-node tree="identifier: pid [43818,43821]" parent="cast_expression [43730,43745]" at="3"/>
  <delete-node tree="identifier: BackendPidGetProc [43505,43522]"/>
  <delete-node tree="(: ( [43522,43523]"/>
  <delete-node tree="): ) [43532,43533]"/>
  <delete-node tree="argument_list [43522,43533]"/>
  <delete-node tree="call_expression [43505,43533]"/>
  <delete-tree tree="field_expression [43736,43745]"/>
</actions>

  
Применяем
postgres/postgrespro.ru/git/gumtree-actions.py



и сравниваем дифы.

diff ~/code3.c ~/code2.c >  ~/diff1.txt
diff ~/code3.c ~/output.c >  ~/diff2.txt

diff ~/diff1.txt ~/diff2.txt
```

```markdown

GumTree строит AST, это можно считать TED?

Да, можно. GumTree — это **практическая реализация вычисления Tree Edit Distance (TED)** для AST, но с важными оговорками.

### 🧠 Что такое TED

**Tree Edit Distance** — это минимальное количество операций (insert, delete, update), 
необходимое для превращения одного дерева в другое. Классический TED (алгоритм Чжана-Шаши) 
имеет сложность **O(n³)** и требует выполнения **метрических условий** (например, неравенства треугольника).

### 🔧 Что делает GumTree

GumTree **не вычисляет чистый TED**. Он использует **эвристический алгоритм**, который:

1. **Строит AST** для двух файлов.
2. **Находит соответствия (mappings)** между узлами — через комбинацию:
   - Поиска **top-down** (по хешам поддеревьев).
   - Поиска **bottom-up** (по структуре и позициям).
   - **Recovery-фазы** для неоднозначных случаев.
3. **Генерирует edit script** — список действий (insert, delete, move, update).

Этот edit script **аппроксимирует TED**, но **не гарантирует минимальность**, потому что:
- Задача поиска оптимального TED для больших деревьев — **NP-сложная**.
- GumTree использует эвристики для скорости.
- Метрические условия (неравенство треугольника) **не выполняются**.

### 📊 Сравнение

| Характеристика | Классический TED | GumTree |
|----------------|------------------|---------|
| **Цель** | Минимальное число операций | Похожий edit script, но не обязательно минимальный |
| **Сложность** | O(n³) | ~O(n²) на практике |
| **Метрика** | ✅ Да | ❌ Нет |
| **Гарантия минимальности** | ✅ Да | ❌ Нет |
| **Операции** | insert, delete, update | insert, delete, update, **move** |
| **Применение** | Теория, малые деревья | Анализ кода, большие AST |

### 🎯 Что это значит на практике

GumTree можно рассматривать как **«TED-подобный» инструмент**, потому что он:
- Работает с деревьями (AST).
- Выдаёт список операций редактирования.
- Используется для тех же задач (diff, анализ изменений).

Но **формально это не TED**, потому что:
- Нет гарантии минимальности.
- Нет метрических свойств.
- Добавлена операция `move`, которой нет в классическом TED.

### 💡 Почему это важно

Если вам нужна **метрика** (например, «насколько два дерева далеки друг от друга» в смысле расстояния), 
GumTree **не подходит** — он не даёт метрического расстояния.

Если вам нужен **edit script** для анализа изменений — GumTree **отлично подходит**, потому что он быстрее и работает с `move`, что важно для реального кода.

### 📌 Итог

**GumTree — это не TED, а эвристический алгоритм, аппроксимирующий TED.** Он строит AST, 
находит соответствия и генерирует edit script, но **не гарантирует минимальность** и **не является метрикой**. 
Для практических задач анализа кода это **лучше**, чем классический TED, 
потому что работает быстрее и поддерживает `move`.
```
```bash
{
  # ===========================================================================
  # https://github.com/GumTreeDiff/gumtree
  # ===========================================================================
  
  # 1. Перейдите в корневую директорию репозитория GumTree
  cd ~/repo/github.com/GumTreeDiff/gumtree/ && (
    # 2. Скачайте все актуальные теги с удаленного сервера (на всякий случай)
    git fetch --all
    git fetch --tags
    
    # 3. Переключитесь на конкретный тег v4.0.0
    git checkout v4.0.0
    
    # 4. Пересоберите локальный дистрибутив GumTree, чтобы обновить ваш gumtree.jar
    ./gradlew build
    # ./gradlew installDist
  )
}
{
  cd ${notes}/git/gumtree-patcher && (
    ./gradlew clean build
  )
  java -jar build/libs/gumtree-patcher-1.0.jar /home/jomikk/code3.c /home/jomikk/actions.xml /home/jomikk/output.c
  java -Djava.library.path="/home/jomikk/repo/github.com/GumTreeDiff/gumtree/dist/build/install/gumtree/lib" \
     -cp "build/libs/gumtree-patcher-1.0.jar:/home/jomikk/repo/://github.com*" \
     com.example.gumtree.GumTreePatcher /home/jomikk/code3.c patch.xml utput.c
./gradlew run
}

найти точное имя класса
jar tf /home/jomikk/repo/github.com/GumTreeDiff/gumtree/dist/build/install/gumtree/lib/gumtree.jar | grep treesitterng







```

Вот ваш файл:
Внутри архива находится готовый Java-проект, структурированный под автоматическую сборку Gradle. Программа использует официальное Java API GumTree для разбора вашего XML, сопоставления AST-нод по исходным смещениям байт [start, end] и корректного применения операций в памяти.
## Как собрать и запустить проект:

1. Распакуйте архив в удобную директорию.
2. Откройте терминал в папке проекта и скомпилируйте исполняемый JAR-файл:

./gradlew build

(Команда сама загрузит нужный Gradle-wrapper, зависимости GumTree Core и парсеры кода Tree-sitter).
3. Запустите утилиту с вашими аргументами из собранной папки build/libs:

java -jar build/libs/gumtree-patcher-1.0.jar <исходный_код.c> <patch.xml> <выходной_код.c>


## Особенности логики патчера:

*
* Адаптивность атрибутов: Код парсит как атрибуты at="...", так и position="..." (встречающиеся в разных версиях вывода GumTree XML).
* Безопасность индексов: Операции Insert, Move, Update и Delete выполняются прямо над коллекцией объектов Tree в памяти, за счет чего динамические сдвиги веток дерева рассчитываются нативно и не ломают соседние элементы.
*

Если при выполнении ./gradlew build возникнут конфликты сборки, напишите:

*
* Какая версия JDK установлена в вашей системе (java -version)?
* Требуется ли сгенерировать скрипты автоматического запуска (например, .sh или .bat файлы) прямо внутри архива?
*






```markdown
Теперь понял задачу! Вам нужна **топологическая разность** — то, что изменилось между `c1` и `c2`, но **спроецированное на состояние `c3`**. То есть: какие изменения из `c1 → c2` **применимы к `c3`**, и какие из них **уже есть в `c3`** (общие, неинтересные).

## 🧠 Формализация

Дано:
- `c1`, `c2`, `c3` — три коммита.
- `diff31 = git diff c3 c1` — изменения от `c3` к `c1`.
- `diff32 = git diff c3 c2` — изменения от `c3` к `c2`.

Нужно:
- **Топологическая разность** — изменения, которые есть в `diff32`, но которых нет в `diff31` (или наоборот).
- Или: изменения `c1 → c2`, **отфильтрованные** по тому, что уже учтено в `diff31`.

## 📌 Ключевая идея

`diff31` и `diff32` — это **два независимых взгляда** на `c3`. Общие фрагменты в них — это то, что **уже есть в `c3`** (или то, что не изменилось относительно `c3`). Различающиеся фрагменты — это то, что **уникально для `c1` или `c2`**.

**Топологическая разность** = фрагменты `diff32`, которых **нет** в `diff31`.

## 🛠️ Решение

### Шаг 1: Получить diff'ы
```bash
git diff c3 c1 > diff31.txt
git diff c3 c2 > diff32.txt
```

### Шаг 2: Найти топологическую разность

Нужно найти **строки/блоки**, которые есть в `diff32`, но отсутствуют в `diff31`. Но просто `comm` или `diff` не сработают, потому что diff'ы структурированы (заголовки, ханки, контекст).

**Правильный подход** — разбить diff'ы на **отдельные изменения** (hunks) и сравнивать их.

## 🐍 Python-скрипт для топологической разности

```python
#!/usr/bin/env python3
"""
Топологическая разность двух diff-файлов.
Находит изменения, которые есть в diff32, но отсутствуют в diff31.
"""

import sys
import re

def parse_diff(text):
    """
    Разбирает unified diff на отдельные изменения (hunks).
    Возвращает список hunks, каждый hunk — это словарь:
    {
        'header': заголовок @@ ... @@,
        'lines': список строк (включая +, -, пробел),
        'file': имя файла
    }
    """
    hunks = []
    current_file = None
    current_hunk = None
    
    for line in text.split('\n'):
        # Заголовок файла: diff --git a/... b/...
        if line.startswith('diff --git'):
            match = re.search(r'b/(.+)$', line)
            if match:
                current_file = match.group(1)
        # Заголовок hunk: @@ -N,M +N,M @@
        elif line.startswith('@@'):
            if current_hunk:
                hunks.append(current_hunk)
            current_hunk = {
                'file': current_file,
                'header': line,
                'lines': []
            }
        # Строки внутри hunk
        elif current_hunk is not None and (line.startswith('+') or line.startswith('-') or line.startswith(' ')):
            current_hunk['lines'].append(line)
        # Пустая строка или конец hunk
        elif current_hunk is not None and line == '':
            pass
    
    if current_hunk:
        hunks.append(current_hunk)
    
    return hunks

def normalize_hunk(hunk):
    """
    Нормализует hunk для сравнения — убирает позиции строк,
    оставляя только файл и содержимое изменений.
    """
    # Убираем заголовок @@ (позиции строк), оставляем только файл и строки
    return (hunk['file'], tuple(hunk['lines']))

def topological_difference(diff31_text, diff32_text):
    """
    Возвращает hunks из diff32, которых нет в diff31.
    """
    hunks31 = parse_diff(diff31_text)
    hunks32 = parse_diff(diff32_text)
    
    # Нормализуем для сравнения
    set31 = set(normalize_hunk(h) for h in hunks31)
    
    # Находим hunks из diff32, которых нет в diff31
    unique_hunks = []
    for hunk in hunks32:
        norm = normalize_hunk(hunk)
        if norm not in set31:
            unique_hunks.append(hunk)
    
    return unique_hunks

def format_diff(hunks):
    """
    Форматирует hunks обратно в unified diff.
    """
    result = []
    current_file = None
    for hunk in hunks:
        if hunk['file'] != current_file:
            current_file = hunk['file']
            result.append(f"diff --git a/{current_file} b/{current_file}")
            result.append(f"--- a/{current_file}")
            result.append(f"+++ b/{current_file}")
        result.append(hunk['header'])
        result.extend(hunk['lines'])
    return '\n'.join(result)

def main():
    if len(sys.argv) != 3:
        print(f"Использование: {sys.argv[0]} diff31.txt diff32.txt")
        sys.exit(1)
    
    diff31_file, diff32_file = sys.argv[1], sys.argv[2]
    
    with open(diff31_file) as f:
        diff31_text = f.read()
    with open(diff32_file) as f:
        diff32_text = f.read()
    
    hunks31 = parse_diff(diff31_text)
    hunks32 = parse_diff(diff32_text)
    
    print(f"diff31: {len(hunks31)} hunks")
    print(f"diff32: {len(hunks32)} hunks")
    
    unique = topological_difference(diff31_text, diff32_text)
    
    print(f"\nУникальных hunks (есть в diff32, нет в diff31): {len(unique)}")
    
    # Сохраняем результат
    output = format_diff(unique)
    with open('topological_diff.txt', 'w') as f:
        f.write(output)
    
    print("Результат записан в topological_diff.txt")
    
    # Показываем примеры
    print("\nПримеры уникальных hunks:")
    for i, hunk in enumerate(unique[:5]):
        print(f"\n--- Hunk {i+1} (файл: {hunk['file']}) ---")
        print(hunk['header'])
        for line in hunk['lines'][:5]:
            print(line)

if __name__ == "__main__":
    main()
```

## 🚀 Использование

```bash
# 1. Создать diff'ы
git diff c3 c1 > diff31.txt
git diff c3 c2 > diff32.txt

# 2. Найти топологическую разность
python3 topo_diff.py diff31.txt diff32.txt

# 3. Посмотреть результат
cat topological_diff.txt
```

## 📊 Что получится

- **Hunks, которые есть в обоих diff'ах** — это «общие изменения», они **неинтересны** (уже учтены в `c3`).
- **Hunks, которые есть только в `diff32`** — это **топологическая разность** (изменения, уникальные для `c2` относительно `c1` через призму `c3`).

## 🔍 Альтернативный подход через `git range-diff`

Если ваша цель — **сравнить два набора изменений** (например, две ветки), используйте `git range-diff`:

```bash
# Сравнить два набора изменений
git range-diff c3..c1 c3..c2
```

`range-diff` показывает:
- Какие коммиты **соответствуют** друг другу.
- Какие **уникальны** для каждого набора.
- Какие **изменились**.

Это **встроенный** инструмент Git для именно таких задач!

### Пример

```bash
git range-diff c3..c1 c3..c2
```

**Вывод:**
```
1:  abc1234 ! 1:  def5678 Some commit
    @@ ...
2:  ghi9012 = 2:  jkl3456 Another commit
3:  mno3456 < -:  ------- Unique to c1
-:  ------- > 3:  pqr6789 Unique to c2
```

Где:
- `!` — коммит изменился.
- `=` — коммит идентичен.
- `<` — только в первом наборе.
- `>` — только во втором наборе.

## 💡 Краткий ответ

**Для топологической разности diff'ов:**

```bash
# Вариант 1: Через range-diff (встроенный Git)
git range-diff c3..c1 c3..c2

# Вариант 2: Через Python-скрипт (если нужен именно diff-файл)
python3 topo_diff.py diff31.txt diff32.txt
```

**`git range-diff`** — это **правильный инструмент** для вашей задачи. Он создан именно для сравнения двух наборов изменений и показывает, что уникально для каждого.
```



## Версии Postgres:

PostgreSQL - созданная в 1996 году СУБД с открытым исходным кодом 
(https://git.postgresql.org/gitweb/, https://github.com/postgres).

Версии PostgreSQL нумеруются в формате <мажорная версия>.<минорная версия>
Новые мажорные версии выходят примерно раз в год
Мажорные версии - версии, добавляющие новую функциональность, несовместимы с другими мажорными версиями
Минорные версии - обновления уже вышедших версий, совместимые между собой
Старые мажорные версии имели двойную нумерацию (пример: PostgreSQL 8.1)
Начиная с версии PostgreSQL 10, мажорная версия задаётся одним номером
(последняя версия с двойной нумерацией - 9.6, список версий можно найти здесь: https://www.postgresql.org/docs/release/)
Внутри компании (на профессиональном сленге) PostgreSQL часто называют "ванильной версией" или просто "ваниллой".

Компания Postgres Professional с 2015 года создаёт свои СУБД на основе PostgreSQL, 
добавляя проприетарную функциональность и осуществляя поддержку продуктов.

В Postgres Pro входят три основных продукта:

> PostgreSQL для 1C - сборка PostgreSQL с патчами ядра и расширениями для работы с 1С, распространяется бесплатно,
(подробнее о продукте: https://1c.postgres.ru/)

> Postgres Pro Standard - "стандартная версия" СУБД с множеством доработок от компании
наследует все добавления версии для 1C (подробнее о продукте: https://postgrespro.ru/products/postgrespro/standard),
внутри компании часто сокращается STD


> Postgres Pro Enterprise - "максимальная версия" СУБД с гораздо большими возможностями,
увеличение производительности и масштабируемости, наследует все добавления версий 1C и Standard
(подробнее о продукте: https://postgrespro.ru/products/postgrespro/enterprise)
внутри компании часто сокращается как EE / ENT

> Certified-версии этих продуктов (версии с повышенной безопасностью, сертифицированные ФСТЭК), 
а также версии для конкретных заказчиков и партнёров.

Нумерация [https://confluence.postgrespro.ru/spaces/DEV/pages/82313836/%D0%9F%D0%B0%D0%BC%D1%8F%D1%82%D0%BA%D0%B0+%D0%B4%D0%BB%D1%8F+%D1%81%D1%82%D0%B0%D0%B6%D1%91%D1%80%D0%BE%D0%B2+%D0%B8+%D0%BD%D0%B0%D1%87%D0%B8%D0%BD%D0%B0%D1%8E%D1%89%D0%B8%D1%85+%D1%80%D0%B0%D0%B7%D1%80%D0%B0%D0%B1%D0%BE%D1%82%D1%87%D0%B8%D0%BA%D0%BE%D0%B2]:

Нумерация сборок для 1C совпадает с нумерацией PostgreSQL
Каждая мажорная версия Postgres Pro основывается на соответствующей мажорной версии PostgreSQL
Первая версия Postgres Pro основывалась на мажорной версии 9.5 (уже не поддерживается)
Нумерация версий Postgres Pro имеет формат <ванильная версия>.<наш минорный релиз> или
<ванильная мажорная версия>.<ванильная минорная версия>.<наш минорный релиз> 
(пример: 9.6.14.1, 11.12.1, основанные на версиях postgresql 9.6.14 и 11.12 соответственно)
"ванильная версия" - последняя версия PostgreSQL, вошедшая в текущий релиз

## релизы

Будущие мажорные релизы и ветки *-master

В ванилле для каждой мажорной версии есть ветка REL_XX_STABLE.
Фиксация новой функциональности будущих мажорных версий производится в ветке master. 
Каждый год примерно в конце июня от ветки master ответвляется очередная REL_XX_STABLE, 
а в самом master появляется коммит вида "Stamp HEAD as YYdevel.".

```bash
git branch -r | grep -E 'cloud/REL_[0-9]+_STABLE$' | sed 's/^[[:space:]]*//' | xargs -n1 git log -n 1 --pretty=oneline

# Каждый год примерно в конце июня от master ответвляется очередная REL_XX_STABLE, 
# а в самом master появляется коммит вида "Stamp HEAD as YYdevel."
# Найти на cloud/master сообщение об ответвлении мажерной версии ванилы 
git log cloud/master --grep="Stamp HEAD as [0-9]\+devel" --oneline
# >
# a281a3e6dbb Stamp HEAD as 20devel.
# 2652835d3ef Stamp HEAD as 19devel.
# e26810d01d4 (cloud/11367-master) Stamp HEAD as 18devel.
# 5bcc7e6dc8c Stamp HEAD as 17devel.
# d31d30973a1 Stamp HEAD as 16devel.
# 596b5af1d36 Stamp HEAD as 15devel.
# d10b19e224c Stamp HEAD as 14devel.
# 615cebc94b5 Stamp HEAD as 13devel.
# feced1387f0 Stamp HEAD as 12devel
# 9f14dc393bd Stamp HEAD as 11devel.
# ca9112a424f Stamp HEAD as 10devel.

# Найти на cloud/REL_16_STABLE сообщение об ответвлении мажерной версии ванилы 
git log cloud/REL_16_STABLE --grep="Stamp HEAD as [0-9]\+devel" --oneline
# >
# d31d30973a1 Stamp HEAD as 16devel.
# 596b5af1d36 Stamp HEAD as 15devel.
# d10b19e224c Stamp HEAD as 14devel.
# 615cebc94b5 Stamp HEAD as 13devel.
# feced1387f0 Stamp HEAD as 12devel
# 9f14dc393bd Stamp HEAD as 11devel.
# ca9112a424f Stamp HEAD as 10devel.
```

Про понятия старшинства/меньшинства для версий и редакций 
[https://confluence.postgrespro.ru/spaces/DEV/pages/131203192/%D0%98%D0%BD%D1%81%D1%82%D1%80%D1%83%D0%BA%D1%86%D0%B8%D1%8F+%D0%BF%D0%BE+%D0%BC%D1%91%D1%80%D0%B4%D0%B6%D1%83+%D0%B7%D0%B0%D0%B4%D0%B0%D1%87+%D0%B8+%D0%B2%D0%B0%D0%BD%D0%B8%D0%BB%D0%BB%D1%8B#id-%D0%98%D0%BD%D1%81%D1%82%D1%80%D1%83%D0%BA%D1%86%D0%B8%D1%8F%D0%BF%D0%BE%D0%BC%D1%91%D1%80%D0%B4%D0%B6%D1%83%D0%B7%D0%B0%D0%B4%D0%B0%D1%87%D0%B8%D0%B2%D0%B0%D0%BD%D0%B8%D0%BB%D0%BB%D1%8B-%D0%9F%D1%80%D0%BE%D0%BF%D0%BE%D0%BD%D1%8F%D1%82%D0%B8%D1%8F%D1%81%D1%82%D0%B0%D1%80%D1%88%D0%B8%D0%BD%D1%81%D1%82%D0%B2%D0%B0%2F%D0%BC%D0%B5%D0%BD%D1%8C%D1%88%D0%B8%D0%BD%D1%81%D1%82%D0%B2%D0%B0%D0%B4%D0%BB%D1%8F%D0%B2%D0%B5%D1%80%D1%81%D0%B8%D0%B9%D0%B8%D1%80%D0%B5%D0%B4%D0%B0%D0%BA%D1%86%D0%B8%D0%B9]

Версия A старше версии B, если A > B. Например, 14.3 > 11.5 и 16devel (в *-master, например) > 15.2.
Уточнение: 

Редакция A старше редакции B, если в A вливаются все изменения из B (в рамках одной и той же версии). 
Т.е. последовательность редакций по возрастанию старшинства такая: ванилла → 1C → Std → EE.

но косвенно речь идет о том что возьми ветку А и ветку В и сравни,
являются ли patch_id одной ветки подмножеством для другой буквально математически, 
а учитывая, что ветка это просто указатель на коммит то речь идет о включении одной 
истории коммитов в другую как подмножествах с patch_id (или есть понятие такое покрытие множеств). или нет?!

Ну в общем да, в смысле, все коммиты из одной ветки влиты в другую. 
PGPRO-16976 "При возможности перевести репозиторий postgrespro с мерджей на rebases" 
еще не делали в смысле изменения ветвления в этом плане.

У нас есть ветки будущих мажорных релизов, в которые вливается master:

master → 1c-master → std-master → ent-master

```bash
git branch -r | grep -E 'cloud/(|1c|std|ent)[-]*master$'
```

Версия YY в поле Fix Version/s (Исправить в версиях) соответствует тому, что задачу надо мерджить в *-master.



## Internal

```text
branch — это просто файл с хешем коммита.

Ветка это направленный ациклический граф (DAG).

Идентичность объекта: Когда вы создаете ветку, Git просто создает новый файл 
в .git/refs/heads/ с именем вашей ветки и записывает туда хеш коммита, на котором вы находитесь.

Движение ветки: Когда вы делаете новый коммит, Git не копирует всю папку проекта. 
Он создает новый объект коммита (с хешем) и просто перезаписывает хеш в файле вашей ветки на хеш этого нового коммита. 
Ветка "перемещается" вперед, обновляя свой указатель.

HEAD — это указатель на указатель: Специальный указатель HEAD — это файлик .git/HEAD. 
Обычно он содержит не хеш, а ссылку на другую ветку: ref: refs/heads/master. Это говорит Git: "Текущая ветка — это master".
Создание ветки (git branch feature) — это просто запись нового файла (около 41 байта). Это занимает миллисекунды.

Переключение между ветками (git checkout feature) — это обновление файла .git/HEAD 
и обновление рабочей директории файлами из этого коммита.

Ветка не "знает" свою историю: История не принадлежит ветке. Ветка просто указывает на коммит. 
Вся история (цепочка родительских коммитов) ведет от этого коммита в прошлое. 
Поэтому, когда вы вливаете ветку (merge), вы просто добавляете новый коммит, 
который указывает на два родительских коммита, а указатели веток просто перемещаются на этот новый коммит.

Проще говоря, ветка в Git — это не контейнер для изменений, 
а просто стикер на определенном коммите в графе изменений. 
Это делает управление версиями невероятно легким.

Если на ветке куда вливают вершина - коммит А и во вливаемой ветке вершина коммит В, 
то для нового коммита - мержа родителем один стане А а родителем два станет В и никак иначе?
Да, абсолютно верно! Порядок родителей у merge-коммита строго определён и не случаен:

Первый родитель (^1) — всегда будет коммит A (вершина ветки, в которую вы вливаете, 
то есть ваша текущая ветка master на момент выполнения git merge).

Второй родитель (^2) — всегда будет коммит B (вершина ветки, которую вы вливаете, то есть коммит, на который указывала ветка feature).

🧠 Почему это так
Это сделано не случайно, а для того, чтобы история была предсказуемой. 
Git всегда записывает родителей в том порядке, в котором они были переданы команде git merge:

bash
# Вы находитесь на ветке master (коммит A)
git checkout master
# Вы вливаете ветку feature (коммит B)
git merge feature

В момент создания merge-коммита M:
Текущий коммит (он же первый родитель) — это HEAD на момент запуска git merge, то есть A.
Второй родитель — это коммит, который был передан как аргумент git merge, то есть B
```

Внутри git-репозитория существует папка .git, в которой хранится вся связанная с git информация: 
коммиты, ветки, HEAD (текущий коммит, также обозначаемый @)
Пока .git остаётся нетронутой, любые изменения можно отменить, 
если удалить все файлы кроме этой папки, каждый из них можно восстановить до состояния текущего коммита 
(команда git reset --hard ).

## origin

origin — это просто имя (alias) для URL удалённого репозитория, это имя можно изменить, а просмотреть - git remote -v.
```bash
# Переименовать origin в cloud
git remote rename origin cloud

# Теперь ваши команды будут выглядеть так:
git fetch cloud
git checkout cloud/master    # ❌ Всё ещё detached HEAD!

# Проверить
git remote -v
# cloud  git@github.com:user/repo.git (fetch)
# cloud  git@github.com:user/repo.git (push)
```

## Info

```bash
# Предыдущий коммит на ветке origin/19370-ent-master
git rev-parse origin/19370-ent-master~1; 
```

```bash
# создать ветку от текущего HEAD
git checkout -b test
git branch --set-upstream-to=cloud/master test   # настроить upstream
# или
git checkout -b test cloud/master

# Меняет коммит, на который указывает ветка но не меняется отслеживаемая ветка
git reset --hard cloud/ent-master

# убедиться, что у вас есть актуальная информация о cloud/master
git fetch cloud

# посмотреть текущее состояние
git branch -vv
# * test  abc1234 [cloud/master] Last commit

# переключить test на cloud/ent-master
git checkout -B test cloud/ent-master

# проверить результат
git branch -vv
# * test  def5678 [cloud/ent-master] Latest ent-master commit

# Проверить результат
git branch -vv
# * test  fc6425fbe7a [cloud/master] ccc   ← теперь правильно!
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
ins-pg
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
{
  # Поместиь в БД историю (git log) master и ent-master 
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    kill-pg
    env-pg ~/sandbox/merge/compare
    git-pg origin/ent-master
    install-pg
    init-pg
    start-pg
    time { 
      psql-c "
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
        create index idx_patch on commits (patch);"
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
  }
}
```


```text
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

       <rev>^[<n>], e.g. HEAD^, v1.5.1^0
           A suffix ^ to a revision parameter means the first parent of that commit object.  ^<n> means the <n>th parent (i.e.  <rev>^ is
           equivalent to <rev>^1). As a special rule, <rev>^0 means the commit itself and is used when <rev> is the object name of a tag
           object that refers to a commit object.

       <rev>~[<n>], e.g. HEAD~, master~3
           A suffix ~ to a revision parameter means the first parent of that commit object. A suffix ~<n> to a revision parameter means the
           commit object that is the <n>th generation ancestor of the named commit object, following only the first parents. I.e.  <rev>~3
           is equivalent to <rev>^^^ which is equivalent to <rev>^1^1^1. See below for an illustration of the usage of this form.

NAME
       git-rev-parse - Pick out and massage parameters

SYNOPSIS
       git rev-parse [<options>] <arg>...

DESCRIPTION
       Many Git porcelainish commands take a mixture of flags (i.e. parameters that begin with a dash -) and parameters meant for the
       underlying git rev-list command they use internally and flags and parameters for the other commands they use downstream of git
       rev-list. The primary purpose of this command is to allow calling programs to distinguish between them. There are a few other
       operation modes that have nothing to do with the above "help parse command line options".

       Unless otherwise specified, most of the options and operation modes require you to run this command inside a git repository or a
       working tree that is under the control of a git repository, and will give you a fatal error otherwise.


       Here is an illustration, by Jon Loeliger. Both commit nodes B and C are parents of commit node A. Parent commits are ordered
       left-to-right.

           G   H   I   J
            \ /     \ /
             D   E   F
              \  |  / \
               \ | /   |
                \|/    |
                 B     C
                  \   /
                   \ /
                    A

           A =      = A^0
           B = A^   = A^1     = A~1
           C =      = A^2
           D = A^^  = A^1^1   = A~2
           E = B^2  = A^^2
           F = B^3  = A^^3x
           G = A^^^ = A^1^1^1 = A~3
           H = D^2  = B^^2    = A^^^2  = A~2^2
           I = F^   = B^3^    = A^^3^
           J = F^2  = B^3^2   = A^^3^2

```


```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/ent-master;
}
env-pg ${repo}
start-pg

commit-diff
```

```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/ent-master;
}
env-pg ${repo}
start-pg

git-log 20

for i in {0..10}; do git --no-pager -C "${repo}" show 64b0e195afaa83470c5bca741e25be760d7662b6~$i | head --lines=2; done
for i in {0..10}; do git --no-pager -C "${repo}" show df59a1f10dfe8126380ab1eeebe9fcbe48dac3a2~$i | head --lines=2; done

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


```text
Как объяснить разницу в происходящем от git log на ветке и то что от коммита 
 64b0e195afaa83470c5bca741e25be760d7662b6~$i не попадаю во все последующие, 
такое же поведение и при ${branch}~$i и требуется изыскивать ещи и от df59a1f10dfe8126380ab1eeebe9fcbe48dac3a2~$i
и т.д. почему нет движение по ветке и совпадения с гит логом
$ git-log 20
64b0e195afaa83470c5bca741e25be760d7662b6 +X <----
   --> commit date: 2026-07-10 12:31:14 +0700, author date: 2026-06-19 15:54:19 +0700

ce8a4749f6fc3a457e2b3ed33ac5b78643315195 +X
   --> commit date: 2026-07-10 12:31:04 +0700, author date: 2026-04-13 11:05:29 +0700

565d9b0e624829f3f457ea7c44bc5cd449838386 +X
   --> commit date: 2026-07-09 18:07:03 +0300, author date: 2026-07-09 18:07:03 +0300

df59a1f10dfe8126380ab1eeebe9fcbe48dac3a2 +X+X <----
   --> commit date: 2026-07-09 17:40:58 +0300, author date: 2026-07-01 17:46:14 +0300

3d5daf90e33abb7aed12e06b936b9d2be9318200 +X
   --> commit date: 2026-07-09 09:54:28 +0300, author date: 2026-07-09 09:54:28 +0300

e11a896958e2497640342d09595e65437441ec8a +X
   --> commit date: 2026-07-09 09:54:05 +0300, author date: 2026-07-09 09:54:05 +0300

660e6f02d1a10291a73cde24d792909082b033e0 +X+X 
   --> commit date: 2026-07-09 09:51:50 +0300, author date: 2026-07-09 09:51:50 +0300

2d89a64ce775370ea4df6a6740cd72775f4c1e8a +X+X 
   --> commit date: 2026-07-09 09:45:50 +0300, author date: 2026-07-06 11:02:05 +0300

3484cf89c007d39beaaf4e990488fbe7483967d4
   --> commit date: 2026-07-08 12:52:07 +0300, author date: 2026-06-26 12:16:44 +0300

1f9ad08102191b5392338c9273a2be1ce6bb3b1a
   --> commit date: 2026-07-07 13:11:00 +0300, author date: 2026-07-07 13:11:00 +0300

1c33e467c904bc84f19f4c36dc9c1a66001d0294
   --> commit date: 2026-07-07 13:10:48 +0300, author date: 2026-07-07 13:10:48 +0300

6b21491920f0f38781c0c74d9f82f67bb9782d32
   --> commit date: 2026-07-07 13:09:23 +0300, author date: 2026-07-07 13:09:23 +0300

26f880fb833aa9ce204fdebc981405e49b1ea66a
   --> commit date: 2026-07-07 13:09:11 +0300, author date: 2026-07-07 13:09:11 +0300

7c09d3f0bc0387cf4433040e47fe8125081c49f9
   --> commit date: 2026-07-07 13:04:58 +0300, author date: 2026-07-07 13:04:58 +0300

ebf0c9b0b73566e6185a57ddc1f15df8d1a99cf4 +X
   --> commit date: 2026-07-06 15:04:17 +0300, author date: 2026-07-06 15:04:17 +0300

2552da48f14367f09762b2efb88e227daf260d0e +X
   --> commit date: 2026-07-06 15:04:16 +0300, author date: 2026-07-06 15:04:16 +0300

80adf855e2504ace4bb2eb6c83519f14f6016407 +X+X 
   --> commit date: 2026-07-06 11:00:18 +0300, author date: 2026-07-06 11:00:18 +0300

978bdd04b8072a90a4337a50cefe2db79556bde9 +X
   --> commit date: 2026-07-03 16:40:29 +0300, author date: 2026-07-03 16:38:54 +0300

816b5e0ad5b4f92353bb23e6abe01b7f9c957c93 +X
   --> commit date: 2026-07-03 13:40:57 +0300, author date: 2026-07-03 13:40:57 +0300

1e68742bc5ee0990ddf41997c1a3f8e356444fff
   --> commit date: 2026-07-03 12:32:15 +0300, author date: 2026-07-03 12:20:41 +0300


$ for i in {0..10}; do git --no-pager -C "${repo}" show 64b0e195afaa83470c5bca741e25be760d7662b6~$i | head --lines=2; done
commit 64b0e195afaa83470c5bca741e25be760d7662b6
Author: Zharkov Roman <r.zharkov@postgrespro.ru>
commit ce8a4749f6fc3a457e2b3ed33ac5b78643315195
Author: Alexandra Bondar <a.bondar@postgrespro.ru>
commit 565d9b0e624829f3f457ea7c44bc5cd449838386
Merge: 3d5daf90e33 df59a1f10df
commit 3d5daf90e33abb7aed12e06b936b9d2be9318200
Merge: e11a896958e 660e6f02d1a
commit e11a896958e2497640342d09595e65437441ec8a
Merge: ebf0c9b0b73 3484cf89c00
commit ebf0c9b0b73566e6185a57ddc1f15df8d1a99cf4
Merge: 2552da48f14 15f1feeb9d4
commit 2552da48f14367f09762b2efb88e227daf260d0e
Merge: 978bdd04b80 13d65860573
commit 978bdd04b8072a90a4337a50cefe2db79556bde9
commit 816b5e0ad5b4f92353bb23e6abe01b7f9c957c93
Merge: 7938efe8112 1e68742bc5e
commit 7938efe8112b2a2c91c7f768db3bf5313e106e44
Merge: 1dc39882684 94ba854e5c3
commit 1dc39882684d24c8df31adace1bd22fd354c2fc9
Merge: c168cd0b5bb 7de8ea2ef4a
$ for i in {0..10}; do git --no-pager -C "${repo}" show df59a1f10dfe8126380ab1eeebe9fcbe48dac3a2~$i | head --lines=2; done
commit df59a1f10dfe8126380ab1eeebe9fcbe48dac3a2
commit 660e6f02d1a10291a73cde24d792909082b033e0
Merge: 2d89a64ce77 6b21491920f
commit 2d89a64ce775370ea4df6a6740cd72775f4c1e8a
Merge: 80adf855e25 fb51e4476d3
commit 80adf855e2504ace4bb2eb6c83519f14f6016407
Merge: 94ba854e5c3 152419d0786
commit 94ba854e5c3951c59a64c8c4b4f015d3422e9558
Merge: b80acc66ea7 598bb15b1b4
commit b80acc66ea727311c1fe65c439cfb4d81f3a7413
Merge: b437d99f2ef b546d307fd0
commit b437d99f2ef1ba3d9399a053172918bb86897117
commit e2cb6bcb0dd48c48b98b787571fe0e352267f1ab
Merge: 9a11b7b7df8 958ee3d58b4
commit 9a11b7b7df8cc4f60da9df05c4c1e042a7ed04ae
commit bab5a998f1aee01dabf7a3fbf21c112cd972e63e
commit bd0d90f8ce7ca7b0c5cd9e5621c056269933f9a3
Merge: 77cd1df7535 4ac73cee317


```

```bash
Почему git log показывает не то же самое
git log не идёт по первому родителю — он обходит весь граф (всех родителей всех мерджей) и выводит коммиты в порядке дат.

Пример: 565d9b0e — это мердж-коммит (Merge: 3d5daf90 e33 df59a1f10df).

По ~ вы идёте в 3d5daf90 (первый родитель)

По git log вы также увидите df59a1f10 (второй родитель) где-то рядом по дате

Ваш git log показывает и первый, и второй родители, а ~ — только первый.



# Первый родитель коммита
git --no-pager -C "${repo}"  rev-parse 565d9b0e^1   # 3d5daf90

# Второй родитель коммита
git --no-pager -C "${repo}"  rev-parse 565d9b0e^2   # df59a1f1

# Все родители коммита
# Ключ -s в команде git show — это сокращение от --no-patch. 
# Его основная задача — полностью подавить вывод самого изменения (diff)[citation:1].
git --no-pager -C "${repo}"  show --format=%P -s 565d9b0e   # 3d5daf90e33 df59a1f10df

#Как обойти эту проблему
#1. Использовать git rev-list вместо ~

# Получить все коммиты в порядке от начального (по графу)
git rev-list --first-parent 64b0e195 | head -11

# 2. Использовать git log --first-parent
git log --first-parent --oneline -10 64b0e195
#Это покажет только первый родитель (то же, что и ~).

# 3. Получить коммит по порядку в git log
# Получить 10-й коммит из git log
git log --format=%H 64b0e195 | sed -n '10p'

Разница между rev-list и git log
Команда                 Что показывает                                Порядок
git log                 Коммиты в хронологическом порядке             По дате коммита (сортировка по времени)
git rev-list ${branch}  Коммиты в топологическом порядке (по графу)   Сначала последний коммит, затем его родители, затем родители родителей...
```



```bash
hash1='fe8f541bdd0a50ffacd50946064ccd1869ad02dc'
hash2='298bdd379552148f6043b4595374a7a6fbdd13c3'

# Временные файлы для diff'ов
diff1=$(mktemp)
diff2=$(mktemp)

# Извлекаем diff'ы
git -C "${repo}" show --format="" "$hash1" > "$diff1"
git -C "${repo}" show --format="" "$hash2" > "$diff2"

echo "📊 Сравнение diff'ов:"
echo "  Коммит 1: $hash1 (${#diff1} байт)"
echo "  Коммит 2: $hash2 (${#diff2} байт)"
echo ""

# Сравниваем
if cmp -s "${diff1}" "${diff2}"; then
  echo "✅ Diff'ы идентичны!"
else
  echo "❌ Diff'ы различаются:"
  echo ""
  diff -u "${diff1}" "${diff2}" | head -100
  echo ""
  echo "📌 Адаптированное сравнения diff -u -b -B -w ${diff1} ${diff2}"
  diff -u -b -B -w "${diff1}" "${diff2}"
fi

# Очистка
rm -f "${diff1}" "${diff2}"

```


Антон, привет еще раз. 
У меня вопрос по теме влива ванилы, увидел, что есть в ent-master наш коммит, но принятый позже сообществом и получается
мы такой коммит не меняем на тот что из сообщества или до него еще дело не дошло, вообще какая тут будет история, если катко: 

commit_branch ,    commit_hash,                              patch_id,                                 commit_date,                       commit_author
origin/ent-master, fe8f541bdd0a50ffacd50946064ccd1869ad02dc, 5ec8b557b7747f264bd9b2436f7bd5f18e141b5d, 2026-03-05 09:05:19.000000 +00:00, Maksim Melnikov, [PGPRO-17287] Dump statistic issue with index on expressions., 
origin/master,     298bdd379552148f6043b4595374a7a6fbdd13c3, 5ec8b557b7747f264bd9b2436f7bd5f18e141b5d, 2026-06-03 10:01:26.000000 +00:00, Alexander Korotkov,pg_dump: scope indAttNames per index in getIndexes(),        

Ответ: Мы наш патч поменяем на ванильный, когда дойдем до вливания этой даты



```bash
# Ветки где есть этот коммит.
commit_hash='8e2acda'
git --no-pager -C "${repo}" branch -a --contains "${commit_hash}"
# output
#  master
#  remotes/origin/18042-master
#  remotes/origin/HEAD -> origin/master
#  remotes/origin/REL_19_STABLE
#  remotes/origin/master

# Подвопрос - т.е. буквально или через patch_id?

commit_branch='origin/master'
git -C ${repo} rev-list ${commit_branch} | grep "${commit_hash}"

# Ответ - буквально существуют коммит

```


## Metrics of code

```text
Привет!

Вот два варианта патча, переделанных под ванильный мастер.

Их надо накладывыать на коммит мастера 8e2acda.

git checkout 8e2acda
git checkout -b patch-base
git checkout -b var-1
git am 0002-first-variant-van.patch
git checkout patch-base
git checkout -b var-2
git am 0001-second-variant-van.patch

Получатся две ветки var-1 и var-2 с двумя варинтами патча,
которые можно сравнить с исходной patch-base.


-- 
Anton A. Melnikov
```


```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/ent-master;
}
env-pg ${repo}
git-pg 'origin/master'

# сбросил HEAD и текущую ветку до origin/master
git -C "${repo}" reset --hard origin/master
# сбросил HEAD и текущую ветку до origin/ent-master
git -C "${repo}" reset --hard origin/ent-master
# Удалить конкретные, локальные ветки
git -C "${repo}" branch -D var-1 var-2 patch-base

# Найти нужный коммит в reflog
git -C "${repo}" reflog
# Вернуться к нему
git -C "${repo}" reset --hard HEAD@{n}

# Сначала отменить предыдущую операцию
git -C "${repo}" am --abort
# Теперь можно применить новый патч
git -C "${repo}" am ${notes}/patch/metrics/0002-first-variant-van.patch

# Патчи, переделанных под ванильный мастер.
git -C "${repo}" checkout -b patch-base 8e2acda
git -C "${repo}" checkout -b var-1 8e2acda
git -C "${repo}" am ${notes}/patch/metrics/0002-first-variant-van.patch
git -C "${repo}" checkout -b var-2 8e2acda
git -C "${repo}" am ${notes}/patch/metrics/0001-second-variant-van.patch

# Получатся две ветки var-1 и var-2 с двумя варинтами патча,
# которые можно сравнить с исходной patch-base.

```

```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/ent-master;
  export patch1=${notes}/patch/metrics/0001-first-variant-van.patch
  export patch2=${notes}/patch/metrics/0002-second-variant-van.patch
}
env-pg ${repo}
git-pg ${branch}
git-reset

git -C "${repo}" checkout -b patch-base 8e2acda
git-log

git -C "${repo}" checkout -b var-1 8e2acda && (
  git-apply ${patch1} && (
    git -C "${repo}" add -A && git -C "${repo}" commit -am  "Test commit by $(basename ${patch1})"
    git-log
  )
)
  
git -C "${repo}" checkout -b var-2 8e2acda && (
  git-apply ${patch2} && (
    git -C "${repo}" add -A && git -C "${repo}" commit -am  "Test commit by $(basename ${patch2})"
    git-log
  )
)
```




```bash
home=$(pwd)

# https://github.com/Etamin/TSED
tsed=~/repo/github.com/Etamin/TSED
mkdir -p ${tsed}
cd ${tsed}
hub1='git@github.com:Etamin/TSED.git'
hub2='https://github.com/Etamin/TSED.git'
(ls -A . 1>/dev/null 2>&1) && (
  test -z "$(ls -A . )" && (
    git clone ${hub1} . || git clone ${hub2} .
  )
)

cd ${home}
echo ".venv/" >> ./../../../.gitignore
```

```bash
tsed=~/repo/github.com/Etamin/TSED
{
  echo "python venv, pwd : $(pwd)";
  python -m venv .venv;
  source .venv/bin/activate;
  pip install -r ${tsed}/requirements.txt; 
}
```

```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/master;
}
env-pg ${repo}

git -C "${repo}" checkout patch-base
git-log

git -C "${repo}" checkout var-1
git-log

git -C "${repo}" checkout var-2
git-log

```


```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/master;
}
env-pg ${repo}


# git -C "${repo}" diff patch-base...var-1 --shortstat
# git -C "${repo}" diff patch-base...var-2 --shortstat

hash1='8e2acda2b098bf53120721e16a7b1055c4e5b3a6'
hash2='77a2bdc79d96a3c670b9f62d1c3704c30794dce1'

base='8e2acda2b098bf53120721e16a7b1055c4e5b3a6'
var1='55a759f7c6d0e8f2247d7bd51c1a4369626d7a3e'
var2='1f8c98d7877fc4c7ef3f131e445d00fd96fffaff'

rm ~/metric.txt

# Список измененнных файлов.
git --no-pager -C "${repo}" show --name-only --format="" "${hash2}" | grep -E '\.(c|h)$' | while read file; do

# Временные файлы для файлов с коммитов, gumtree требует чтобы было расширение, по ниму определяется язык программирования.
code1="$(mktemp -t code_XXX_$(basename ${file}))"
code2=$(mktemp -t code_XXX_$(basename ${file}))

# git -C "${repo}" show "${commit_hash}:${file}"
git -C "${repo}" show "${hash1}:${file}" > ${code1}
git -C "${repo}" show "${hash2}:${file}" > ${code2}

echo "code1 : ${code1}"
echo "code1 : ${code2}"

gumtree=/home/jomikk/repo/github.com/GumTreeDiff/gumtree/dist/build/install/gumtree/bin/
cd ${gumtree} && (
  # Available Options:
  # -C <2>  Set system property (-c property value). 
  # -v      Verbose mode
  # --help  Display help (this screen).
  # 
  # Available Commands:
  # * webdiff: Web diff client
  # * cluster: Extract action clusters
  # * dotdiff: A dot diff client
  # * htmldiff: Dump diff as HTML in stdout
  # * list: List matchers, generators, clients and properties
  # * parse: Parse file and dump result.
  # * swingdiff: A swing diff client
  # * textdiff: Dump actions in a textual format.
  # * axmldiff: Dump annotated xml tree

  # ./gumtree webdiff ${code1} ${code2}
  # ./gumtree swingdiff ${code1} ${code2}
  ./gumtree textdiff ${code1} ${code2} > ~/textdiff.txt
  # ./gumtree axmldiff ${code1} ${code2} > ~/axmldiff.xml
  
  echo "dump-file : ${code1}" >> ~/metric.txt
  echo "diff-file : ${file}" >> ~/metric.txt
  
  last_line=$(grep -n "^match$" ~/textdiff.txt | tail -1 | cut -d: -f1)

  if [[ -n "$last_line" ]]; then
    tail -n +$((last_line + 1)) ~/textdiff.txt | tee -a ~/metric.txt
  fi

  # sed -n '/match/h; ${g; s/.*match//; p}' ~/textdiff.txt
)
done

```



```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/master;
}
env-pg ${repo}

hash1='77a2bdc79d96a3c670b9f62d1c3704c30794dce1'
hash2='8e2acda2b098bf53120721e16a7b1055c4e5b3a6'

# Список измененнных файлов.
git --no-pager -C "${repo}" show --name-only --format="" "${hash1}"

file='src/backend/access/heap/vacuumlazy.c'

# Временные файлы для diff'ов
# code1=$(mktemp)
# code2=$(mktemp)

# git -C "${repo}" show "${commit_hash}:${file}"
code1="$(git -C "${repo}" show "${hash1}:${file}")"
code2="$(git -C "${repo}" show "${hash2}:${file}")"

# Активируем виртуальное окружение
source .venv/bin/activate

# Указываем путь к TSED
tsed_path=~/repo/github.com/Etamin/TSED

python3 <<PYTHON
import sys
sys.path.insert(0, "${tsed_path}")

import TSED

code1 = """${code1}"""
code2 = """${code2}"""

# Вычисляем TSED
ts_score = TSED.Calculate("C", code1, code2, 1.0, 0.8, 1.0)
print(f"TSED score: {ts_score}")
PYTHON


```


```bash

# git -C "${repo}" show "${commit_hash}:${file}"
code1='int main(){ printf("hello"); return 0;}'
code2='int main(){ printf("good by"); return 1;}'

# Активируем виртуальное окружение
source .venv/bin/activate

# Указываем путь к TSED
tsed_path=~/repo/github.com/Etamin/TSED

python3 <<PYTHON
import sys
sys.path.insert(0, "${tsed_path}")

import TSED

code1 = """${code1}"""
code2 = """${code2}"""

# Вычисляем TSED
ts_score = TSED.Calculate("C", code1, code2, 1.0, 0.8, 1.0)
print(f"TSED score: {ts_score}")
PYTHON
```



# Перейти в папку TSED
cd ~/repo/github.com/Etamin/TSED

# Установить в режиме разработки (editable install)
pip install -e .

# Или просто установить
pip install .

```bash
tsed=~/repo/github.com/Etamin/TSED
cat ${tsed}/requirements.txt
```




# Найти нужный коммит в reflog
git -C "${repo}" reflog

# Вернуться к нему
git -C "${repo}" reset --hard HEAD@{n}

```bash
# Поиск, воспроизведение для https://jira.postgrespro.ru/browse/PGPRO-19650
{
  export branch='origin/ent-master';
  export repo=/tmp/ent-master;
  export result=~/result3.log

  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  export home=$(pwd);
  
  mkdir -p ${repo};
}
# Свободное место на tmpfs
df -h /tmp
# Клонирование репозитория исходного кода
(ls -A -C ${repo} 1>/dev/null 2>&1) && (
  test -z "$(ls -A -C ${repo} )" && (
    hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
    hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
    git -C ${repo} clone ${hub1} . || git -C ${repo} clone ${hub2} .
  )
)
git -C ${repo} clean -dfxq
git -C ${repo} reset --hard
git -C ${repo} fetch --all
# Переключение репозитория на ${branch}
git -C ${repo} checkout -f "${branch}"
# Находим все коммиты и выполняем на каждом их них тест
: > ${result}
item=0
git -C ${repo} rev-list ${branch} | tail -n +1 | while read -r commit_hash; do
  item=$((item + 1))
  token_time=$(date +%s.%6N)
  git -C ${repo} clean -dfxq
  git -C ${repo} reset --hard
  git -C ${repo} checkout -f "${commit_hash}"
  # Конфигурация и сборка на ${commit_hash}
  mkdir -p ${build};
  cd ${build} && (
    # Чтобы эффективно использовать ccache gcc надо не делать git -C ${repo} clean -dfxq
    # git -C ${repo} reset --hard, но тогда не работает правильно логер.
    CC="ccache gcc" \
    CFLAGS="-std=gnu17 -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes " \
    CPPFLAGS="-DUSE_VALGRIND" \
    $(realpath --relative-to=$(pwd) ${repo})/configure --prefix="${install}" --quiet
    make -sj$(nproc) install
  )
  cd ${home}
  # Инициализация и запуск Postgres под Valgrind
  ${install}/bin/initdb -D ${data} -k 2> ${install}/initdb.log
  valgrind \
      --error-limit=no \
      --error-markers=VALGRINDERROR-BEGIN,VALGRINDERROR-END \
      --gen-suppressions=all \
      --leak-check=no \
      --num-callers=50 \
      --quiet \
      --read-var-info=yes \
      --suppressions="${repo}/src/tools/valgrind.supp" \
      --trace-children=yes \
      --track-origins=yes \
      ${install}/bin/pg_ctl start -D "${data}" -l "${data}/postgresql.log"
  wait
  # Данные для файла результата.
  {
    echo "[INFO] ======================================================================="
    echo "item : ${item}"
    test -f ${install}/bin/initdb && (
      test -f ${data}/postmaster.pid && (
        # Тестовый запрос
        ${install}/bin/psql --pset=pager=off --quiet -d postgres -c "select * from pg_config;" >/dev/null 2>&1;
        retval=$?;
        test ${retval} -eq 0 && (
          [[ $(grep 'VALGRINDERROR' ${data}/postgresql.log | wc -l) -eq 0 ]] && (
            echo "[Status] this is good commit : ";
          ) || echo "[Status] this is bad commit : ";
        ) || echo "[Status] error psql : ";
        # Сначала перенаправляем stdout в /dev/null, потом stderr в stdout
        ${install}/bin/pg_ctl stop -D "${data}" >/dev/null 2>&1;
        wait
      ) || echo "[Status] error running : ";
    ) || echo "[Status] error build : ";
    git -C "${repo}" --no-pager log -n 1 \
      --date=iso --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
    echo "[Elapsed,sec]:$(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)"
  } >> ${result}
done

cd ${home}
```


```bash
{
  export branch='origin/ent-master';
  export repo=/tmp/ent-master;
  
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  export gitmsg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%n"
  
  mkdir -p ${repo};
}
# Свободное место на tmpfs
df -h /tmp
# Клонирование репозитория исходного кода
(ls -A -C ${repo} 1>/dev/null 2>&1) && (
  test -z "$(ls -A -C ${repo} )" && (
    hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
    hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
    git -C ${repo} clone ${hub1} . || git -C ${repo} clone ${hub2} .
  )
)
git -C ${repo} clean -dfxq
git -C ${repo} reset --hard
git -C ${repo} fetch --all
# Переключение репозитория на ${branch}
git -C ${repo} checkout -f "${branch}"
# Счетчик типов коммитов
counter=$(mktemp)
# Сканер
git -C ${repo} rev-list ${branch} | tail -n +1 | while read -r commit_hash; do
  git -C ${repo} ls-tree -d --name-only "${commit_hash}" | grep -qE "^(src|doc|contrib)$" && (
    printf 'P' >> "${counter}"
  ) || (
    printf 'S' >> "${counter}"
    # This is probably a subtree commit:
    git -C "${repo}" --no-pager log "${commit_hash}" -n 1 --date=iso --pretty=format:"${gitmsg}"
  )
done;
# Показания счетчика
postgres=$(tr -dc 'P' < "${counter}" | wc -c)
subtree=$(tr -dc 'S' < "${counter}" | wc -c)
# Отчет
echo "postgres : ${postgres}, probably a subtree : ${subtree}"
```

```bash
# refs/heads/19468-ent-master	Ветка 19468-ent-master на сервере (в удалённом репозитории)
# refs/tags/v1.0.0	Тег v1.0.0 на сервере
# refs/remotes/*	НЕ ПОЯВЛЯЕТСЯ в ls-remote, потому что это локальный кеш
# Важно: git ls-remote cloud показывает то, что есть на удалённом сервере, а не то, что у вас локально.


git -C ${repo} ls-remote cloud

git -C ${repo} for-each-ref --format='%(refname:short) %(objectname) %(objecttype) %(committerdate) %(subject)' refs/remotes/
git -C ${repo} for-each-ref  --date=iso --format='%(refname:short) %(objectname) %(objecttype) %(committerdate) %(subject)' refs/tags/

git -C ${repo} for-each-ref \
    --sort=-committerdate \
    --format='%(refname:short) %(objectname:short) %(committerdate:format:%Y-%m-%d %H:%M) %(subject)' \
    refs/tags/

git -C ${repo} for-each-ref \
    --sort=-committerdate \
    --format='%(align:left,20)%(refname:short)%(end) %(align:left,10)%(objectname:short)%(end) %(align:left,18)%(committerdate:format:%Y-%m-%d %H:%M)%(end) %(subject)' \
    refs/tags/

git -C ${repo} ls-remote cloud | grep refs/heads/ |  


git help -a
```


## География коммитов

`git branch -vv`

```bash
{
  source ${notes}/bash/func-pg.sh;
  export repo=~/merge;
  export branch=cloud/ent-master;
}
env-pg ${repo};
git-pg ${branch}
```

```text
В PostgreSQL создание новой стабильной ветки и переключение разработки — это согласованный двухэтапный процесс, 
который можно увидеть в архивах коммитов.

Создание стабильной ветки: 
Сначала создается ветка REL_XX_STABLE (например, REL_17_STABLE). 
В этот момент она указывает на текущее состояние master. 
Это фиксирует код, который станет мажорным релизом. 
Также выполняются адаптационные изменения для превращения master в стабильную ветку.

Переключение master на новую разработку: 
Сразу после этого или даже в том же наборе изменений в master делается коммит Stamp HEAD as (YY+1)devel. 
Он меняет номер версии в master на следующую (например, с 17 на 18), чтобы разработка продолжилась

т.е. сначала создание ветки REL_17_STABLE, так как где то в прошлом можно найти коммит 
Stamp HEAD as 17devel и этим завершается разработка мажорной версии 17, 
далее мастер переключается на Stamp HEAD as 18devel и на нем продолжается разработка уже для следующей мажорной версии. 

В ванильной редакции Postgres, ветка мажорной версии - REL_XX_STABLE создается от ветки master.
Каждый год, примерно в конце июня, от master ответвляется очередная REL_XX_STABLE, 
а в самом master появляется коммит вида "Stamp HEAD as YYdevel."
```

```bash
# Коммит с которого начинается разработка указанной мажорной версии.
git -C ${repo}  log origin/master --grep="Stamp HEAD as [0-9]\+devel" --oneline

# git for-each-ref использует для фильтрации функцию fnmatch, 
# которая работает по правилам glob (как в оболочке), 
# а не регулярных выражений. Из-за этого есть важные ограничения.
# В fnmatch * не может перешагивать через /
#
# Ветки релизов сообщества в репозитории ППГ
git -C ${repo} for-each-ref \
    --sort=-committerdate \
    --format='%(refname:short) %(objectname) %(committerdate:format:%Y-%m-%d %H:%M) %(subject)' \
    "refs/remotes/origin/REL_[0-9]*_STABLE"
    


# общий предок веток
git -C ${repo} merge-base origin/master origin/REL_17_STABLE
```

баги для конкретной мажорной версии которые войдут в следующую минорную версию исправляются в соответствующей стабильной ветке (REL_XX_STABLE).

Этот процесс называется бэкпортированием (backpatching). Когда в основной ветке разработки (master) появляется исправление, которое должно попасть в уже выпущенные версии, 
мейнтейнеры выборочно переносят (cherry-pick) этот коммит в стабильные ветки (REL_19_STABLE, REL_18_STABLE и т.д.). В коммитах в эти ветки часто можно увидеть упоминание о бэкпорте.

🏷️ Коммиты выпуска: теги на стабильных ветках
И здесь вы тоже правы: конкретные выпуски (мажорные и минорные) отмечаются тегами на соответствующих коммитах в стабильных ветках.

Соглашение об именах: Существует четкое правило, чтобы не путать ветки и теги. 
Ветка для разработки стабильной версии называется, например, REL_17_STABLE. 
А тег, отмечающий конкретный выпуск, выглядит как REL_17_0, REL_17_1 и т.д.. 
Как объяснял Том Лейн (Tom Lane), один из ключевых мейнтейнеров PostgreSQL: "правило должно быть таким: REL_xx — это ветка, REL_xx_yy — это тег выпуска". 
Это позволяет легко различать их по названию.

История выпусков: Это соглашение действительно для всех современных версий PostgreSQL.

Таким образом, разработка выглядит так: основная работа ведется в master, исправления для старых версий переносятся в ветки REL_XX_STABLE, 
а каждый новый релиз (например, 18.4) отмечается тегом REL_18_4 на соответствующем коммите в ветке REL_18_STABLE.


**Абсолютно верно!** Вы очень точно сформулировали основной принцип разработки PostgreSQL. Давайте закрепим это понимание.

---

## 🎯 **Коротко и ясно**

| Тип изменения | Куда идёт | Почему |
|---------------|-----------|--------|
| **Новая функциональность** | ✅ Только в `master` (новая версия) | Нельзя менять поведение в стабильных версиях |
| **Улучшение/оптимизация** | ✅ Только в `master` (новая версия) | Может изменить план выполнения или поведение |
| **Исправление бага** | ✅ В `master` (новая) + ✅ В `REL_XX_STABLE` (старые) | Если баг есть в старых версиях, его нужно исправить |

---

## 📝 **Развёрнутое объяснение**

### **1. Новые возможности → только в новую версию**

Если вы хотите добавить новую фичу — это **всегда** идёт в `master` и появится только в следующей мажорной версии. Это сделано специально, чтобы:

- Не нарушать работу существующих приложений
- Не создавать новых багов в стабильных версиях
- Пользователи могли планировать обновление

**Пример:** Новая функция `CREATE INDEX CONCURRENTLY` для выражений — добавляется только в `master`.

---

### **2. Баги → все поддерживаемые версии**

Если баг воспроизводится в старых версиях (независимо от того, обнаружен он в старой или новой), его фикс:

1. Сначала делается в `master`
2. Затем бэкпортируется во все поддерживаемые `REL_XX_STABLE` ветки

**Пример:** Ошибка `memory leak in hash join` — если она есть в версиях 14, 15, 16 и 17, фикс пойдёт во все ветки.

---

## 🧠 **Почему так важно различать "баг" и "улучшение"**

| Критерий | Баг | Улучшение |
|----------|-----|-----------|
| **Поведение** | Работает не так, как задумано | Работает так, как задумано, но можно сделать лучше |
| **Бэкпорт** | ✅ Да, если баг в старой версии | ❌ Нет, только в новую |
| **Пример** | `VACUUM` не освобождает место | Добавить новую статистику для VACUUM |

---

## 📊 **Процесс принятия решения**

```
Обнаружена проблема в старой версии (например, 14.5)
│
├── Это баг? (неправильное поведение)
│   ├── ✅ Да → Фикс в master → Бэкпорт в REL_14_STABLE → Новый минорный релиз
│   └── ❌ Нет (это улучшение) → Фикс только в master → Следующий мажорный релиз
│
└── Это баг, но он уже исправлен в новой версии?
    └── ✅ Да → Бэкпорт в старые версии
```

---

## 💡 **Примеры из реальной жизни**

### **Баг → бэкпорт**
```
Обнаружено: SELECT ... FOR UPDATE может deadlock в 14.5
Фикс: Исправлен в master → бэкпорт в 14, 15, 16
Результат: Минорный релиз 14.6, 15.4, 16.2
```

### **Улучшение → только новая версия**
```
Обнаружено: VACUUM медленный на больших таблицах
Улучшение: Добавлен параллельный VACUUM
Результат: Только в PostgreSQL 17 (master)
```

---

## 🎯 **Итог**

Ваше понимание **абсолютно правильное**:

1. **Улучшения и новые фичи** → только в `master` (новая мажорная версия)
2. **Исправления багов** → в `master` (на будущее) + во все поддерживаемые старые версии (если баг там есть)

Это основа политики стабильности PostgreSQL: **старые версии получают только исправления ошибок, а не новые возможности**.


```bash
git -C ${repo} for-each-ref \
    --sort=-committerdate \
    --format='%(refname:short) %(objectname) %(committerdate:format:%Y-%m-%d %H:%M) %(subject)' \
    "refs/tags/" 

```


| grep -E '/REL_[0-9]+_STABLE\s+'
# посмотреть тег на коммите
git -C ${repo} tag --points-at 665bf40a132a857f1790de2aebffb14f85da7b6a




## Git internals


```bash
{  
  # Ent : *.pack -> .git/objects/*
  # ---------------------------------------------------------------------------
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "ent ... "
    env-pg ~/sandbox/merge/ent
    git-pg origin/ent-master
  }
  {
    git-unpack
    
    f1=~/git-objects
    f2=~/git-objects-names
    find ${repo}/.git/objects -type f | sed 's#.git/objects/\(..\)/\([^/]*\)#\1\2#' | grep -E '^[0-9a-f]{40}$' > ${f1}
    git cat-file --batch-check='%(objectname) %(objecttype)' < ${f1} > ${f2}
    {
      echo "All: $(wc -l < ${f2})"
      echo "blob:  $(grep -c "blob$" ${f2})"
      echo "tree:  $(grep -c "tree$" ${f2})"
      echo "commit: $(grep -c "commit$" ${f2})"
      echo "tag:   $(grep -c "tag$" ${f2})"
    }
  }
  cd ${home}
}
# 64K     .git/hooks/
# 1.9M    .git/info/
# 7.1M    .git/logs/
# 22G     .git/objects/
# 4.0K    .git/refs/

# All: 2442668
# blob:  765649
# tree:  1429623
# commit: 247369
# tag:   27
```


```bash
{  
  # Vanilla
  # ---------------------------------------------------------------------------
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "vanilla ... "
    env-pg ~/sandbox/merge/vanilla
    git-vanilla origin/master
  }
  {
    git-unpack
  
    f1=~/git-objects
    f2=~/git-objects-names
    find .git/objects -type f | sed 's#.git/objects/\(..\)/\([^/]*\)#\1\2#' | grep -E '^[0-9a-f]{40}$' > ${f1}
    git cat-file --batch-check='%(objectname) %(objecttype)' < ${f1} > ${f2}
    {
      echo "All: $(wc -l < ${f2})"
      echo "blob:  $(grep -c "blob$" ${f2})"
      echo "tree:  $(grep -c "tree$" ${f2})"
      echo "commit: $(grep -c "commit$" ${f2})"
      echo "tag:   $(grep -c "tag$" ${f2})"
    }
  }
  cd ${home}
}
# 64K     .git/hooks/
# 4.0K    .git/info/
# 12K     .git/logs/
# 10G     .git/objects/
# 8.0K    .git/refs/

# All: 1149521
# blob:  397104
# tree:  647858
# commit: 104559
# tag:   0

```

```bash
{  
  # ent : Автоматическое загрузка всех веток и тегов.
  # ---------------------------------------------------------------------------
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "ent ... "
    env-pg ~/sandbox/merge/ent
    
    # echo "vanilla ... "
    # env-pg ~/sandbox/merge/vanilla
  }
  {
    cd ${repo}
    wc -l .git/packed-refs
    git fetch --force origin
    git fetch --tags --force origin
      # Когда тегов или веток становится много, 
      # Git в целях производительности объединяет их в один текстовый файл. 
      # Вместо сотен мелких файлов в .git/refs/tags/ он создает один файл.
    wc -l .git/packed-refs
  }

  # vanilla
  # 771 .git/packed-refs
  # 771 .git/packed-refs
  # 
  # ent
  # 51675 .git/packed-refs
  # 51675 .git/packed-refs
}
```

```bash
{  
  # ent : Автоматическое создание локальных веток для всех удалённых (без переключения)
  # ---------------------------------------------------------------------------
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    # echo "ent ... "
    # env-pg ~/sandbox/merge/ent
    
    echo "vanilla ... "
    env-pg ~/sandbox/merge/vanilla
  }
  {
    # Фактически клонируем ветки удаленного репозитория в локальные метки удалённых веток (origin/* в refs/remotes/origin/)
    #  Что делает скрипт:
    #  Получает список веток с сервера
    #  Для каждой ветки создаёт локальную ветку с тем же именем, настроенную на отслеживание origin/ветка
    #  Если ветка уже существует, команда игнорируется (2>/dev/null || true)
    cd ${repo}
    for branch in $(git ls-remote --heads origin | sed -n 's#^[0-9a-f]*\trefs/heads/##p'); do
      git branch --track "$branch" "origin/$branch" 2>/dev/null || true
    done
  }
}
```

```bash
{
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "vanilla ... "
    env-pg ~/sandbox/merge/vanilla
  }
  {
    cd ${repo}
  }

}
```

```bash
{
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "ent ... "
    env-pg ~/sandbox/merge/ent
  }
  {
    cd ${repo}
    echo "--- [page 1] ---"
    grep '20740' .git/packed-refs
      # 981c11fa1edbeab0892df0721a60d8b1863b766d refs/remotes/origin/20740-ent-17
      # 51f7c264c6913b7271f97e66597c0521ba5e9d64 refs/remotes/origin/20740-ent-18
    echo "--- [page 2] ---"
    git cat-file -p 981c11fa1edbeab0892df0721a60d8b1863b766d
      # tree aa8553b84a9d2b8c1e249b0f389623e27688ff8c
      # parent 87e5272014efbdf3bc923389bc852fd6212f4021
      # author Koval Dmitry <d.koval@postgrespro.ru> 1788780452 +0300
      # ...
    echo "--- [page 3] ---"
    git cat-file -p aa8553b84a9d2b8c1e249b0f389623e27688ff8c
    git cat-file -p 87e5272014efbdf3bc923389bc852fd6212f4021
      # 100644 blob 7053a4efb2e9677920342ae1ebf895bb36b4be4e    .abi-compliance-history
      # 040000 tree 2cb36a571dd746d41ff0f2d7f4cdce76fa3aa6b9    .ci
      # 100644 blob 9018ad1e484622284047e150137512667aeb856b    .cirrus.star
      # 100644 blob c0eb3afe78f4ae50ba26ae2774e36e4a6fc3ad28    .cirrus.tasks.yml
      # 100644 blob f270f61241f81d5ef4fe39145e09bdf6aa505efe    .cirrus.yml
      # 100644 blob ab6208b6983a5c58557c89076a30e396fb2800d0    .dir-locals.el
      # 100644 blob 2d3f81fb89e7f4e52a6317d62d02f26473272363    .dockerignore
      # 100644 blob d69a3d1dc4e0a4df6623348f92c81bdd93917dec    .editorconfig
      # 100644 blob f7fa2b8a3e7f850cbdde707e5acffbcdc6782e8c    .git-blame-ignore-revs
      # 100644 blob f300229d1459b68947b0566abb2efe7594808f00    .gitattributes
      # 100644 blob c7cf9d8a5ebb6fd1234ae3277aa86935fd253d2d    .gitignore
      # 100644 blob 340f53b6edc884159f4bf71537a4d583f2508cd3    COPYRIGHT
      # 100644 blob 64beda10dce91656b06004b887f614aae175379c    COPYRIGHT.ru
      # 100644 blob bbb3cd2d513799cea05e421487318bff505d45b2    Dockerfile
      # 100644 blob 880210c5e305930492560b8983d3c78fda43f4fb    GNUmakefile.in
      # 100644 blob b87be55abf4fb188fa15fa725fb57a66fb150cfd    HISTORY
      # 100644 blob 7c53ef6518413faace6e65437b87f12a10496bca    Makefile
      # 100644 blob 834ddb85c71b3d28f8df9cba89524c119b841ebd    README.md
      # 100644 blob d05f8f9e3a80a38218f4e16e3dfe11037a34d0f9    aclocal.m4
      # 040000 tree 3af2fabc42c293a9d2807f9c0f2f381cb33f923f    config
      # 100755 blob 5d1142e08d47198d41af09365ba7181a8cf4e17f    configure
      # 100644 blob 75ed5525f2b31dde3f20a12423bf4ab602cb4d3f    configure.ac
      # 040000 tree 45133123820834e31623a5c5ca099aa92a4d6a7f    contrib
      # 040000 tree 1d55af4f149c1fad9c10e4e5e0fdfc74121f8968    doc
      # 100644 blob 1e787b4b5bf51a9fa3d77c198746af0396e9fbc4    meson.build
      # 100644 blob a16a304191cdcc3b145c3b713aa6579405278bb4    meson_options.txt
      # 040000 tree 5df82faa5967328f58f9a91492cfba965e2074e6    src
      # tree a9cded780846c84105ff99beb846a84c37ba3456
      # parent 2c9f7e7dfb3bce089082f360ee2cf8777e5a9672
      # parent b1c102306f2e550d439b69b25ede634b791ba84b
      # author Marina Polyakova <m.polyakova@postgrespro.ru> 1788453123 +0300
    echo "--- [page 4] ---"
    git cat-file -p a9cded780846c84105ff99beb846a84c37ba3456
      # 100644 blob 7053a4efb2e9677920342ae1ebf895bb36b4be4e    .abi-compliance-history
      # 040000 tree 2cb36a571dd746d41ff0f2d7f4cdce76fa3aa6b9    .ci
      # 100644 blob 9018ad1e484622284047e150137512667aeb856b    .cirrus.star
      # 100644 blob c0eb3afe78f4ae50ba26ae2774e36e4a6fc3ad28    .cirrus.tasks.yml
      # 100644 blob f270f61241f81d5ef4fe39145e09bdf6aa505efe    .cirrus.yml
      # 100644 blob ab6208b6983a5c58557c89076a30e396fb2800d0    .dir-locals.el
      # 100644 blob 2d3f81fb89e7f4e52a6317d62d02f26473272363    .dockerignore
      # 100644 blob d69a3d1dc4e0a4df6623348f92c81bdd93917dec    .editorconfig
      # 100644 blob f7fa2b8a3e7f850cbdde707e5acffbcdc6782e8c    .git-blame-ignore-revs
      # 100644 blob f300229d1459b68947b0566abb2efe7594808f00    .gitattributes
      # 100644 blob c7cf9d8a5ebb6fd1234ae3277aa86935fd253d2d    .gitignore
      # 100644 blob 340f53b6edc884159f4bf71537a4d583f2508cd3    COPYRIGHT
      # 100644 blob 64beda10dce91656b06004b887f614aae175379c    COPYRIGHT.ru
      # 100644 blob bbb3cd2d513799cea05e421487318bff505d45b2    Dockerfile
      # 100644 blob 880210c5e305930492560b8983d3c78fda43f4fb    GNUmakefile.in
      # 100644 blob b87be55abf4fb188fa15fa725fb57a66fb150cfd    HISTORY
      # 100644 blob 7c53ef6518413faace6e65437b87f12a10496bca    Makefile
      # 100644 blob 834ddb85c71b3d28f8df9cba89524c119b841ebd    README.md
      # 100644 blob d05f8f9e3a80a38218f4e16e3dfe11037a34d0f9    aclocal.m4
      # 040000 tree 3af2fabc42c293a9d2807f9c0f2f381cb33f923f    config
      # 100755 blob 5d1142e08d47198d41af09365ba7181a8cf4e17f    configure
      # 100644 blob 75ed5525f2b31dde3f20a12423bf4ab602cb4d3f    configure.ac
      # 040000 tree 45133123820834e31623a5c5ca099aa92a4d6a7f    contrib
      # 040000 tree 1d55af4f149c1fad9c10e4e5e0fdfc74121f8968    doc
      # 100644 blob 1e787b4b5bf51a9fa3d77c198746af0396e9fbc4    meson.build
      # 100644 blob a16a304191cdcc3b145c3b713aa6579405278bb4    meson_options.txt
      # 040000 tree bd21bf4ee117788cb2409f8338e19196aa52d55a    src
      # Одинаковые записи например для 
      # 100644 blob 340f53b6edc884159f4bf71537a4d583f2508cd3    COPYRIGHT
      # разные только хэши для дерева 
      # 040000 tree bd21bf4ee117788cb2409f8338e19196aa52d55a    src
      # 040000 tree 5df82faa5967328f58f9a91492cfba965e2074e6    src
  }
  cd ${home}
}
```

```bash
{
  # ts - timestamp (метка времени)
  ts=1711975468
  date -d @${ts} +'%Y-%m-%d %H:%M:%S' 
}

# 1. Проверяем, находится ли скрипт внутри Git-репозитория
if ! git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    echo "Ошибка: Текущая директория не является Git-репозиторием."
    exit 1
fi
```

```bash
{
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "ent ... "
    env-pg ~/sandbox/merge/ent
    cd ${repo}
  }
  {
    echo "Test with tag"
    hash=$(echo "my pub key1 123456789-123456789" | git hash-object --stdin -w)
    echo "hash : ${hash}"
    git update-ref refs/tags/jmk-pub-key1 ${hash}
    git cat-file blob jmk-pub-key1
  }
  {
    echo "Test with branch"
    hash=$(echo "my pub key2 123456789-123456789" | git hash-object --stdin -w)
    echo "hash : ${hash}"
    git update-ref refs/heads/jmk-pub-key2 ${hash}
    git cat-file blob jmk-pub-key2
  }
  cd ${home}
}
```

```bash
# -----------------------------------------------------------------------------
# *.pack -> .git/objects/*
# -----------------------------------------------------------------------------
find . -type f
# ...
# ./.git/objects/pack/pack-6b7c17ee0b726e9efcc005b7ce292b3939f63599.pack
# ./.git/objects/pack/pack-6b7c17ee0b726e9efcc005b7ce292b3939f63599.rev
# ./.git/objects/pack/pack-6b7c17ee0b726e9efcc005b7ce292b3939f63599.idx
# ./.git/objects/info/packs
# ...

mkdir -p /tmp/pack
mv .git/objects/pack/*.pack /tmp/pack/
mv .git/objects/pack/*.idx /tmp/pack/
find . -type f
# ...
# ./.git/objects/pack/pack-6b7c17ee0b726e9efcc005b7ce292b3939f63599.rev
# ./.git/objects/info/packs
# ...

cat /tmp/pack/*.pack | git unpack-objects
# Unpacking objects: 100% (7/7), 445 bytes | 445.00 KiB/s, done.

find . -type f
# ...
# ./.git/objects/1d/0ca01122dd97abecb57266d26912132fc4bd3a
# ./.git/objects/a1/054efb78abd810c39d9d708cec7c6f4ba0d23c
# ./.git/objects/5c/5aac4677e78c8ef1c1630ad99c241753e17c70
# ./.git/objects/34/043c2c0d792f505827d2bc395e1fcee4693efb
# ./.git/objects/57/b2f61a30ac9d8b867095f674cd93cb9b71ae51
# ./.git/objects/19/426eaf20f9ef6f0942ade236234080da190d7f
# ./.git/objects/74/689c87fb53b6d666de95efea667d99ba2fa52a
# ...

```

```bash
# -----------------------------------------------------------------------------
# Postgres : *.pack -> .git/objects/*
# -----------------------------------------------------------------------------
cd ~/merge
ls -la .git/objects/
# total 0
# drwxr-xr-x 1 jomikk jomikk   16 Sep  4 11:55 .
# drwxr-xr-x 1 jomikk jomikk  188 Sep  4 11:55 ..
# drwxr-xr-x 1 jomikk jomikk   36 Jul 24 15:55 info
# drwxr-xr-x 1 jomikk jomikk 1216 Sep  4 11:55 pack

ls -la .git/objects/pack
# total 1582824
# drwxr-xr-x 1 jomikk jomikk       1216 Sep  4 11:55 .
# drwxr-xr-x 1 jomikk jomikk         16 Sep  4 11:55 ..
# -rw-r--r-- 1 jomikk jomikk   66798740 Jul 24 15:55 multi-pack-index
# -r--r--r-- 1 jomikk jomikk   66255288 Jul 13 23:02 pack-2b3294f5271c7811292138bc20fe2f2fdc9b975c.idx
# -r--r--r-- 1 jomikk jomikk 1275543809 Jul 14 20:41 pack-2b3294f5271c7811292138bc20fe2f2fdc9b975c.pack
# -r--r--r-- 1 jomikk jomikk    9464940 Jul 13 23:02 pack-2b3294f5271c7811292138bc20fe2f2fdc9b975c.rev
# -r--r--r-- 1 jomikk jomikk     174532 Jul 24 15:55 pack-44c309e68e5dcb2d9195d6e68b79ab815754364c.idx
# -r--r--r-- 1 jomikk jomikk   37408619 Jul 24 15:55 pack-44c309e68e5dcb2d9195d6e68b79ab815754364c.pack
# -r--r--r-- 1 jomikk jomikk      24832 Jul 24 15:55 pack-44c309e68e5dcb2d9195d6e68b79ab815754364c.rev
# -r--r--r-- 1 jomikk jomikk     415304 Jul 23 08:38 pack-60365e1b6e817cc38f66514eef69b7f62eb1aaae.idx
# -r--r--r-- 1 jomikk jomikk   37513396 Jul 23 08:38 pack-60365e1b6e817cc38f66514eef69b7f62eb1aaae.pack
# -r--r--r-- 1 jomikk jomikk      59228 Jul 23 08:38 pack-60365e1b6e817cc38f66514eef69b7f62eb1aaae.rev
# -r--r--r-- 1 jomikk jomikk    1959336 Sep  4 11:55 pack-df5d7a867e6b7d40671ac250f47d3dfc1354c969.idx
# -r--r--r-- 1 jomikk jomikk  124884052 Sep  4 11:55 pack-df5d7a867e6b7d40671ac250f47d3dfc1354c969.pack
# -r--r--r-- 1 jomikk jomikk     279804 Sep  4 11:55 pack-df5d7a867e6b7d40671ac250f47d3dfc1354c969.rev

mkdir -p /tmp/merge-pack
mv .git/objects/pack/*.pack /tmp/merge-pack
mv .git/objects/pack/*.idx /tmp/merge-pack

cat /tmp/merge-pack/*.pack | git unpack-objects
# Unpacking objects: 100% (2366222/2366222), 1.18 GiB | 1.08 MiB/s, done.

du -sh .git/*/
# 64K     .git/hooks/
# 1.9M    .git/info/
# 7.1M    .git/logs/
# 22G     .git/objects/
# 4.0K    .git/refs/

# Посчитать количество - blob|tree|commit|tag
# ? git verify-pack -v /tmp/merge-pack/*.idx | grep -E "^(blob|tree|commit|tag)" | wc -l


find .git/objects -type f | head | sed 's#.git/objects/\(..\)/\([^/]*\)#\1\2#' | grep -E '^[0-9a-f]{40}$' > ~/merge-objects

find .git/objects -type f | sed 's#.git/objects/\(..\)/\([^/]*\)#\1\2#' | grep -E '^[0-9a-f]{40}$' > ~/merge-objects
git cat-file --batch-check='%(objectname) %(objecttype)' < ~/merge-objects > ~/merge-objects-names

wc -l ~/merge-objects
# 2366222 /home/jomikk/merge-objects

{
  echo "All: $(wc -l < ~/merge-objects-names)"
  echo "blob:  $(grep -c "blob$" ~/merge-objects-names)"
  echo "tree:  $(grep -c "tree$" ~/merge-objects-names)"
  echo "commit: $(grep -c "commit$" ~/merge-objects-names)"
  echo "tag:   $(grep -c "tag$" ~/merge-objects-names)"
}
# All: 2366222
# blob:  745505
# tree:  1381871
# commit: 238820
```


```bash
{
  # Найти коммиты содержащие указанный хэш blob 
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "ent ... "
    env-pg ~/sandbox/merge/ent
  }
  {
    BLOB_HASH="340f53b6edc884159f4bf71537a4d583f2508cd3"

    cd ${repo}
    git rev-list --all | while read commit; do
      # Получить хеш дерева для этого коммита
      tree_hash=$(git rev-parse ${commit}^{tree} 2>/dev/null)
      if [ -n "$tree_hash" ]; then
        # Искать blob в дереве (рекурсивно)
        if git ls-tree -r $tree_hash | grep -q $BLOB_HASH; then
          echo "Found in commit: $commit"
          # Показать путь, по которому встречается blob
          # git ls-tree -r $tree_hash | grep $BLOB_HASH
        fi
      fi
    done
  }
  cd ${home}
}
```

```bash
{
  # БД истории (git log) master и ent-master 
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    env-pg ~/sandbox/merge/compare
    start-pg
  }
}
```

```bash
# Показать корень (файлы и папки т.е. blob и tree на 1 уровне)
git ls-tree $TREE
# Все файлы дерева рекурсивно (без папок)
git ls-tree -r $TREE
# Все объекты рекурсивно (и файлы, и папки)
git ls-tree -t -r $TREE
# Извлечь файлы снепшота коммита
git archive --format=tar "a44b8bd714896bf06fc0180f83f07e3147637ab9" | tar -x -C ~/output

git verify-pack -v .git/objects/pack/*.idx 2>/dev/null | grep "359e2c15264b2a979f1dd4612b70c84b0038997a" | head -1 | awk '{print $1}'

git cat-file -p "359e2c15264b2a979f1dd4612b70c84b0038997a" | git hash-object -w --stdin
```


```bash
{
    # Найти коммиты содержащие указанный хэш blob 
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "ent ... "
    env-pg ~/sandbox/merge/ent
  }
  cd ${repo}
  # git subtree add --prefix=. https://github.com/postgres/postgres.git master --squash
  echo -e "\U001F928"
}

```

... не плачь – все в порядке в тайге,
Выигран матч СССР-ФРГ,
Сто негодяев захвачены в плен,
И Магомаев поет в КВН.

Ну а действительность еще шикарней –
Два телевизора – крути-верти:
«А ну-ка, девушки!» – «А ну-ка, парни!»,–
За них не боязно с ума сойти! (с)

```bash
{
  # По двум коммитам, найти общую разницу в блобах.
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    env-pg ~/sandbox/merge/ent
  }
  {
    echo -e "\U0001F4E6 Ent ... "
    cd ${repo}
    
    commits=(
      "a44b8bd714896bf06fc0180f83f07e3147637ab9"
      "d0a3e45f24c9529a6b02450dd2ca3911d73dbd52"
    )

    trees=($(for c in "${commits[@]}"; do git rev-parse "${c}^{tree}"; done))

    echo -e "\U00025C6 commits : ${commits[@]}."
    echo -e "\U0002387 trees   : ${trees[@]}."
    
    # Version #1
    declare -A tree1
    while read -r mode type hash path; do
        tree1["$path"]="$hash"
    done < <(git ls-tree -t -r "${trees[0]}")
    
    declare -A tree2
    while read -r mode type hash path; do
        tree2["$path"]="$hash"
    done < <(git ls-tree -t -r "${trees[1]}")
    
    for path in "${!tree1[@]}"; do
        if [[ -n "${tree2[$path]}" ]]; then
            if [[ "${tree1[$path]}" != "${tree2[$path]}" ]]; then
                echo "$path"
                # echo "   🔖 ${tree1[$path]:0:8} → ${tree2[$path]:0:8}"
            fi
        else
            echo "$path"
        fi
    done
    
    for path in "${!tree2[@]}"; do
        if [[ -z "${tree1[$path]}" ]]; then
          echo "$path"
            # echo "$path (${tree2[$path]:0:8})"
        fi
    done
    
    # Version #2
    git diff --no-renames --raw "${trees[0]}" "${trees[1]}" | while read -r line; do
      echo "$line"
    done
  }
}

```





```bash
{
  # ? Создание репозитория снепшот по коммиту.
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "ent ... "
    env-pg ~/sandbox/merge/ent
  }
  {
    COMMIT_HASH=a44b8bd714896bf06fc0180f83f07e3147637ab9
    SNAPSHOT=~/sandbox/merge/snapshot

    echo -e "\U0001F4E6 Create repo by commit (${COMMIT_HASH}) as snapshot."

    # 1. Создаём новый пустой репозиторий
    # mkdir -p "${SNAPSHOT}"
    # cd ${SNAPSHOT}
    # --bare создание репозитория без рабочей директории
    # git init --bare
    
    cd ${repo}
    # Получаем дерево из исходного коммита
    TREE_HASH=$(git rev-parse "${COMMIT_HASH}^{tree}")
    echo -e "\U0002387 tree of commit (${TREE_HASH})."
    
    # 4. Копируем все объекты дерева рекурсивно
    git ls-tree -t -r "$TREE_HASH" | while read -r mode type hash path; do
       PREFIX="${hash:0:2}"
       SUFFIX="${hash:2}"
       mkdir -p "$SNAPSHOT/.git/objects/$PREFIX"
      if [ -f .git/objects/$PREFIX/$SUFFIX ]; then
        echo "t"
        cp ".git/objects/$PREFIX/$SUFFIX" "$SNAPSHOT/.git/objects/$PREFIX/$SUFFIX"
      else 
        echo "f"
        # не работает надо извлекать из архива.
        git cat-file ${type} ${hash} > "$SNAPSHOT/.git/objects/$PREFIX/$SUFFIX"
        # Извлекаем .git/objects/$PREFIX/$SUFFIX из pack и делаем cp
      fi
      
       echo "$mode $type $hash $path"
    done

  }
  
}




```


```bash
{
  # Создание репозитория снепшот по коммиту.
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "ent ... "
    env-pg ~/sandbox/merge/ent
  }
  {
    COMMIT_HASH=a44b8bd714896bf06fc0180f83f07e3147637ab9
    SNAPSHOT=~/sandbox/merge/snapshot

    echo -e "\U0001F4E6 Create repo by commit (${COMMIT_HASH}) as snapshot."

    # 1. Создаём новый пустой репозиторий
    # mkdir -p "${SNAPSHOT}"
    # cd ${SNAPSHOT}
    # --bare создание репозитория без рабочей директории
    # git init --bare

# 2. Копируем объекты коммита в новый репозиторий
# Получаем все объекты, достижимые из коммита
git cat-file --batch-check='%(objectname)' <<< "$COMMIT_HASH" | while read -r obj; do
    git cat-file -p "$obj" | git hash-object -w --stdin > /dev/null 2>&1
done

# 3. Создаём дерево и коммит в новом репозитории
# Получаем дерево из исходного коммита
TREE_HASH=$(git rev-parse "$COMMIT_HASH^{tree}")

# 4. Копируем все объекты дерева рекурсивно
git ls-tree -t -r "$TREE_HASH" | while read -r mode type hash path; do
    echo "$mode $type $hash $path"
    # Сохраняем blob в новый репозиторий
    git cat-file -p "$hash" | git hash-object -w --stdin > /dev/null
done

# 5. Создаём коммит в новом репозитории
COMMIT_MSG=$(git log -1 --format=%B "$COMMIT_HASH")
git commit-tree "$TREE_HASH" -m "$COMMIT_MSG" > /tmp/commit_hash

# 6. Обновляем ссылки
git update-ref refs/heads/main $(cat /tmp/commit_hash)

echo "✅ Готово! Репозиторий создан в $OUTPUT_DIR"
echo "📂 Перейдите в папку: cd $OUTPUT_DIR"
echo "🔗 Исходный коммит: $COMMIT_HASH"
  }
  
}




```




```bash
{
  # export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
  export gitmsg="%H, %cd"
  
  cd /home/jomikk/pgpro
  
  # Создаем временную папку для хранения в файлах - списков коммитов 
  dc=$(mktemp -d -p /tmp history.XXX)
  echo "Directory of Commits : ${dc}"
  
  # Получаем все коммиты ветки в порядке от старых к новым 
  # по истории первого родителя или на первородной ветке
  git rev-list --first-parent --reverse origin/ent-master > ${dc}/commits_master_ent.txt
  git rev-list --first-parent --reverse origin/master > ${dc}/commits_master_up.txt
  
  # mapfile — встроенная команда (builtin) Bash (с версии 4.0). 
  # Предназначена для эффективного чтения строк из стандартного ввода или файла в индексированный массив Bash, 
  # что позволяет избежать многократного чтения с диска и накладных расходов, связанных с циклами while read.
  mapfile -t list_e < "${dc}/commits_master_ent.txt"
  mapfile -t list_u < "${dc}/commits_master_up.txt"
  
  count_e=${#list_e[@]}
  count_u=${#list_u[@]}
  start=0

  for ((item_e=0; item_e<count_e; item_e++)); do
    commit_e=${list_e[$item_e]}
    for ((item_u=start; item_u<count_u; item_u++)); do
      commit_u=${list_u[$item_u]}
      printf "\r${item_e}    :    ${item_u}        "
      if ! git merge-base --is-ancestor ${commit_u} "${commit_e}" 2>/dev/null; then
        # {
        #   git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}" "${commit_e}"
        #   git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}" "$(git rev-parse ${commit_u}^)"
        #   echo "=== [${item_e}, $((item_u - 1))] === "
        #   echo "============================================================================================="
        # } >> ${dc}/result.txt
        {
          echo "${item_e},"
          git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}" "${commit_e}"
          echo ",$((item_u - 1 - start)),"
          git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}" "$(git rev-parse ${commit_u}^)"
        } | tr -d '\n' >> ${dc}/result.txt
        echo >> ${dc}/result.txt
        break
      fi
    done
    start=$((item_u - 1))
  done
}

```



