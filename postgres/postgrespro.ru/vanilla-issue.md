

## Environment

### .bashrc

```bash
cp -f ${PPG_NOTES}/bash/.bashrc_postgres ~/.bashrc_postgres 
grep -qxF "source .bashrc_postgres" ~/.bashrc || echo "source .bashrc_postgres" >> ~/.bashrc
source ~/.bashrc
```


## Build

```bash
  vanilla-git \
&&  cat > .commits << EOF
https://github.com/postgres/postgres/commit/5e2f3df49d4298c6097789364a5a53be172f6e85
https://github.com/postgres/postgres/commit/ce13bb96fbcc3d3dd93b398fba2acf1e70a2080b
https://github.com/postgres/postgres/commit/42625ecda28458e7446a83130135fdd061f21832
https://github.com/postgres/postgres/commit/2d756ebbe857e3d395d18350bf232300ebd23981
EOF
```

```bash
 vanilla-git \
&&  cat > .patches << EOF
/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/vanilla/0001-Improve-prep_buildtree.patch
EOF
```


```bash
vanilla-git

  copy-m
  
    up-node COMMIT=1 NODE=master       PORT=51002 PATCH=1
    up-node COMMIT=1 NODE=slave        PORT=51003 PATCH=1
    up-node COMMIT=2 NODE=candidat-v18 PORT=51005 PATCH=1
  
    go-node COMMIT=1 NODE=master

      node-m prefix all \
        INITDB_PARAMS='--wal-segsize=1'
      
    go-node COMMIT=2 NODE=candidat-v18

      node-m prefix stop delete all install init start status \
        INITDB_PARAMS='--wal-segsize=16'      
      
echo '> jomik'
```


## Task

Edit sql console 
```bash
vanilla-git

go-node COMMIT=2 NODE=candidat-v18
  
node-cat > bin/.sql_vanilla \
&& echo 'save ...' \
&& node-m psql-f FILENAME=".sql_vanilla" \
&& echo '> jomik'
```


```bash
vanilla-git

go-node COMMIT=2 NODE=candidat-v18
  
node-cat > bin/.sql_vanilla << EOF
  
select version();

drop table if exists query_filter_varchar;

CREATE TABLE query_filter_varchar(a VARCHAR, b VARCHAR);
INSERT INTO query_filter_varchar VALUES ('t1', 't%'), ('t2', '%%'), ('t1', '');
INSERT INTO query_filter_varchar VALUES ('at1'), ('btt'), ('%t%t%t%'), ('_t_t_t_');

SELECT a FROM query_filter_varchar WHERE upper(a) < 'B';

SELECT a FROM query_filter_varchar WHERE upper(a)  COLLATE "C" < 'B' COLLATE "C";

SHOW lc_collate;


SELECT
current_setting('lc_ctype') as lc_ctype,
current_setting('server_encoding') as encoding;


SELECT name, setting
FROM pg_settings
WHERE name LIKE '%lc%';


SELECT a FROM query_filter_varchar WHERE upper(a)  COLLATE "default" < 'B' COLLATE "default";



--SELECT * FROM pg_collation;

SELECT
datname as database_name,
datcollate as database_collation,
datctype as database_ctype
FROM pg_database
WHERE datname = current_database();
EOF

node-m psql-f FILENAME=".sql_vanilla"
  
echo '> jomik'
```


```bash
vanilla-git
  go-node COMMIT=2 NODE=candidat-v18
    node-m psql \
      COMMAND+="select version();" \
      COMMAND+="select version();" \
      COMMAND+=";"
```

?
```bash
vanilla-git
  go-node COMMIT=2 NODE=candidat-v18
    node-m prefix stop delete
      
echo '> jomik'
```



















