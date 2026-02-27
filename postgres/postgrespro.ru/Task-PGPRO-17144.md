



```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/17144/
mkdir -p ${task} ${task}/patch/ ${task}/tmp/

test -d ${task}/patch/ && (test -f ${task}/patch/empty.patch || touch ${task}/patch/empty.patch)

export patch1=${task}/patch/empty.patch

export pg=ent-master
# Vanilla for Ent
# export up=origin/master
export up=origin/ent-18.3

cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"

  test -d ${pg} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pg}
  
  cd ${pg} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up}
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    # git --no-pager tag | grep 'REL_18'
    
    git apply --check --allow-empty ${patch1} && (
      git apply --allow-empty ${patch1} 
      echo -e "\033[32m[Ok] git apply patch1:\033[0m${patch1}" 
       
      mkdir -p build
      cd build && (
        echo "configure ..."
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
          --enable-debug --enable-tap-tests --enable-cassert \
          --quiet --prefix=$(pwd)/install
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
        # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        #   --enable-debug --enable-tap-tests \
        #   --without-readline --without-zlib --without-icu \
        #   --quiet --prefix=$(pwd)/install
        
        echo "install ..."
        make -sj$(nproc) install-world-bin
        
        cd install && (
          ./bin/initdb -D ./data -k
     
          export LOG=./data/postgresql.logfile
          export CONF=./data/postgresql.conf
          # sed -i "s/^#\?unix_socket_directories = .*$/unix_socket_directories = '\/home\/jomikk\/task\/jmk-1\/tmp'/" ${CONF} 
          # sed -n '/^unix_socket_directories/{=;p}' ${CONF}
                    
          ./bin/pg_ctl start -D ./data -l ${LOG}
          ./bin/psql --pset=pager=off \
                      -d 'postgres' \
                      -c "select pg_backend_pid(), version(); "
          # Не останавливаем для проведения installcheck
          # ./bin/pg_ctl stop -D ./data
        )
        # cd ..
        # make -s -C src/test/modules/test_autovacuum installcheck PROVE_TESTS=t/001_basic.pl PG_TEST_NOCLEAN=1 TAB_COUNT=1500 TEST_LOOP=10 || echo "-- [TAP ERR] --"
      ) 
    )
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
export task=~/task/17144/
export pg=ent-master

cd ${task}/${pg} && (
  git branch -r | grep '\/ent-18\.'
)
cd -
```

```text
Ошибка could not find block containing chunk в PostgreSQL напрямую указывает на проблему с управлением памятью или повреждением данных. 
«Чанк» (chunk) в этом контексте — это блок памяти, который был выделен внутренним механизмом PostgreSQL (аллокатором AllocSet). 
Сообщение означает, что подсистема пыталась освободить (pfree) или иным образом обратиться к области памяти, 
которая не была ей выделена ранее, либо ссылается на уже освобождённый блок .

```

```sql
-- Table #1 - person_fl
-- ---------------------------------------------------------------------------------------------------------------------
drop table if exists person_fl cascade ;
create table person_fl(
                          id                       bigint                      not null,
                          id_ern                   character varying(100),
                          tech_date_to             timestamp without time zone          default '2999-12-31 23:59:59'::timestamp without time zone,
                          tech_date_from           timestamp without time zone          default now(),
                          tech_date_create         timestamp without time zone          default now(),
                          tech_date_update         timestamp without time zone,
                          st_etalon                integer                     not null default 1,
                          master_id                bigint,
                          st_active                integer                     not null default 1,
                          st_closed                integer                     not null default 1,
                          id_ern_date              timestamp without time zone,
                          history_line_etalon      bigint,
                          history_line_cancel      bigint,
                          gismu_person_id          character varying,
                          pre_etalon_date          timestamp without time zone,
                          history_line_pre_etalon  bigint,
                          has_ident_doc_hist       boolean                              default false,
                          constraint pk_person_fl primary key (id)
);
create index ix_person_fl_id_ern on person_fl using btree (id_ern);
create index idx_person_fl_gismu_person_id on person_fl using btree(gismu_person_id);
create index idx_person_fl_tech_date_update on person_fl using btree(tech_date_update);
create index idx_person_fl_tech_date_update_etalon on person_fl using btree(tech_date_update) where st_etalon <> 3;

create unique index ux_person_fl_id_ern on person_fl using btree (id_ern) where st_etalon = 2;
```

```sql
-- Table #2 - person_base_data_minor
-- ---------------------------------------------------------------------------------------------------------------------
create sequence person_base_data_minor_id_seq
    increment by 1
        minvalue 1
        maxvalue 9223372036854775807  -- максимум для bigint
        start with 1
        cache 1
        no cycle;

drop table if exists person_base_data_minor cascade ;
create table person_base_data_minor(
  id                        bigint                      not null default nextval('person_base_data_minor_id_seq'::regclass),
  person_fl_id              bigint                      not null,
  history_line              bigint                      not null,
  history_line_minor        bigint                      not null,
  type_code                 character varying           not null,
  st_active                 integer                              default 1,
  tech_date_create          timestamp without time zone          default now(),
  ern_record_id             character varying,
  doc_date                  date,
  d_data_event_type_id      integer                              default 1,
  d_tech_data_event_type_id integer,
  fl_version_minor          integer,
  st_actual                 integer                     not null default 1,
  constraint person_base_data_minor_person_fl_fk foreign key (person_fl_id) references person_fl(id)
) partition by range (person_fl_id);

create index idx_person_base_data_minor_ern_record_id on person_base_data_minor using btree (ern_record_id);
create index idx_person_base_data_minor_fl_id on person_base_data_minor using btree (person_fl_id);
create index idx_person_base_data_minor_type_code on person_base_data_minor using btree (type_code);
create unique index ux_person_fl_id_history_line_person_base_data_minor on person_base_data_minor using btree (person_fl_id, history_line_minor);

CREATE TABLE person_base_data_minor_1  PARTITION OF person_base_data_minor FOR VALUES FROM ('0') TO ('12500000');
CREATE TABLE person_base_data_minor_2  PARTITION OF person_base_data_minor FOR VALUES FROM ('12500000') TO ('25000000');
CREATE TABLE person_base_data_minor_3  PARTITION OF person_base_data_minor FOR VALUES FROM ('25000000') TO ('37500000');
CREATE TABLE person_base_data_minor_4  PARTITION OF person_base_data_minor FOR VALUES FROM ('37500000') TO ('50000000');
CREATE TABLE person_base_data_minor_5  PARTITION OF person_base_data_minor FOR VALUES FROM ('50000000') TO ('62500000');
CREATE TABLE person_base_data_minor_6  PARTITION OF person_base_data_minor FOR VALUES FROM ('62500000') TO ('75000000');
CREATE TABLE person_base_data_minor_7  PARTITION OF person_base_data_minor FOR VALUES FROM ('75000000') TO ('87500000');
CREATE TABLE person_base_data_minor_8  PARTITION OF person_base_data_minor FOR VALUES FROM ('87500000') TO ('100000000');
CREATE TABLE person_base_data_minor_9  PARTITION OF person_base_data_minor FOR VALUES FROM ('100000000') TO ('112500000');
CREATE TABLE person_base_data_minor_10 PARTITION OF person_base_data_minor FOR VALUES FROM ('112500000') TO ('125000000');
CREATE TABLE person_base_data_minor_11 PARTITION OF person_base_data_minor FOR VALUES FROM ('125000000') TO ('137500000');
CREATE TABLE person_base_data_minor_12 PARTITION OF person_base_data_minor FOR VALUES FROM ('137500000') TO ('150000000');
CREATE TABLE person_base_data_minor_13 PARTITION OF person_base_data_minor FOR VALUES FROM ('150000000') TO ('200000000');
CREATE TABLE person_base_data_minor_14 PARTITION OF person_base_data_minor FOR VALUES FROM ('200000000') TO ('250000000');
CREATE TABLE person_base_data_minor_15 PARTITION OF person_base_data_minor FOR VALUES FROM ('250000000') TO ('300000000');
CREATE TABLE person_base_data_minor_16 PARTITION OF person_base_data_minor FOR VALUES FROM ('300000000') TO ('350000000');
CREATE TABLE person_base_data_minor_17 PARTITION OF person_base_data_minor FOR VALUES FROM ('350000000') TO ('400000000');
CREATE TABLE person_base_data_minor_18 PARTITION OF person_base_data_minor FOR VALUES FROM ('400000000') TO ('450000000');
CREATE TABLE person_base_data_minor_19 PARTITION OF person_base_data_minor FOR VALUES FROM ('450000000') TO ('500000000');
CREATE TABLE person_base_data_minor_20 PARTITION OF person_base_data_minor FOR VALUES FROM ('500000000') TO ('550000000');
CREATE TABLE person_base_data_minor_21 PARTITION OF person_base_data_minor FOR VALUES FROM ('550000000') TO ('600000000');
CREATE TABLE person_base_data_minor_22 PARTITION OF person_base_data_minor FOR VALUES FROM ('600000000') TO ('650000000');
CREATE TABLE person_base_data_minor_23 PARTITION OF person_base_data_minor FOR VALUES FROM ('650000000') TO ('700000000');
CREATE TABLE person_base_data_minor_24 PARTITION OF person_base_data_minor FOR VALUES FROM ('700000000') TO ('750000000');
CREATE TABLE person_base_data_minor_25 PARTITION OF person_base_data_minor FOR VALUES FROM ('750000000') TO ('800000000');
CREATE TABLE person_base_data_minor_26 PARTITION OF person_base_data_minor FOR VALUES FROM ('800000000') TO ('850000000');
CREATE TABLE person_base_data_minor_27 PARTITION OF person_base_data_minor FOR VALUES FROM ('850000000') TO ('900000000');
CREATE TABLE person_base_data_minor_28 PARTITION OF person_base_data_minor FOR VALUES FROM ('900000000') TO ('950000000');
CREATE TABLE person_base_data_minor_29 PARTITION OF person_base_data_minor FOR VALUES FROM ('950000000') TO ('1000000000');
CREATE TABLE person_base_data_minor_30 PARTITION OF person_base_data_minor FOR VALUES FROM ('1000000000') TO ('1050000000');
CREATE TABLE person_base_data_minor_31 PARTITION OF person_base_data_minor FOR VALUES FROM ('1050000000') TO ('1100000000');
CREATE TABLE person_base_data_minor_32 PARTITION OF person_base_data_minor FOR VALUES FROM ('1100000000') TO ('1150000000');
CREATE TABLE person_base_data_minor_33 PARTITION OF person_base_data_minor FOR VALUES FROM ('1150000000') TO ('1200000000');
CREATE TABLE person_base_data_minor_34 PARTITION OF person_base_data_minor FOR VALUES FROM ('1200000000') TO ('1250000000');
CREATE TABLE person_base_data_minor_35 PARTITION OF person_base_data_minor FOR VALUES FROM ('1250000000') TO ('1300000000');
CREATE TABLE person_base_data_minor_36 PARTITION OF person_base_data_minor FOR VALUES FROM ('1300000000') TO ('1350000000');
CREATE TABLE person_base_data_minor_37 PARTITION OF person_base_data_minor FOR VALUES FROM ('1350000000') TO ('1400000000');
CREATE TABLE person_base_data_minor_38 PARTITION OF person_base_data_minor FOR VALUES FROM ('1400000000') TO ('1450000000');
CREATE TABLE person_base_data_minor_39 PARTITION OF person_base_data_minor FOR VALUES FROM ('1450000000') TO ('1500000000');
CREATE TABLE person_base_data_minor_40 PARTITION OF person_base_data_minor FOR VALUES FROM ('1500000000') TO ('1550000000');
CREATE TABLE person_base_data_minor_41 PARTITION OF person_base_data_minor FOR VALUES FROM ('1550000000') TO ('1600000000');
CREATE TABLE person_base_data_minor_42 PARTITION OF person_base_data_minor FOR VALUES FROM ('1600000000') TO ('1650000000');
CREATE TABLE person_base_data_minor_43 PARTITION OF person_base_data_minor FOR VALUES FROM ('1650000000') TO ('1700000000');
CREATE TABLE person_base_data_minor_44 PARTITION OF person_base_data_minor FOR VALUES FROM ('1700000000') TO ('1750000000');
CREATE TABLE person_base_data_minor_45 PARTITION OF person_base_data_minor FOR VALUES FROM ('1750000000') TO ('1800000000');
CREATE TABLE person_base_data_minor_46 PARTITION OF person_base_data_minor FOR VALUES FROM ('1800000000') TO ('1850000000');
CREATE TABLE person_base_data_minor_47 PARTITION OF person_base_data_minor FOR VALUES FROM ('1850000000') TO ('1900000000');
CREATE TABLE person_base_data_minor_48 PARTITION OF person_base_data_minor FOR VALUES FROM ('1900000000') TO ('1950000000');
CREATE TABLE person_base_data_minor_49 PARTITION OF person_base_data_minor FOR VALUES FROM ('1950000000') TO ('2000000000');
CREATE TABLE person_base_data_minor_50 PARTITION OF person_base_data_minor FOR VALUES FROM ('2000000000') TO ('2050000000');
CREATE TABLE person_base_data_minor_51 PARTITION OF person_base_data_minor FOR VALUES FROM ('2050000000') TO ('2100000000');
```


```sql
-- Table #3 - person_base_data
-- ---------------------------------------------------------------------------------------------------------------------
drop table if exists person_base_data cascade;
create table person_base_data
(
    id                            bigint,
    firstname                     character varying,
    middlename                    character varying,
    lastname                      character varying,
    person_fl_id                  bigint                      not null,
    d_sex_type_id                 integer,
    birth_date                    date,
    doc_type_code                 character varying,
    type_code                     character varying           not null,
    history_line                  bigint                      not null,
    issue_date                    date,
    st_active                     integer                              default 1,
    tech_date_create              timestamp without time zone          default now(),
    ern_record_id                 character varying,
    hasno_firstname               boolean,
    hasno_middlename              boolean,
    hasno_lastname                boolean,
    hasno_birthdate               boolean,
    hasno_deathdate               boolean,
    st_fullbirthdate              character varying,
    st_fulldeathdate              character varying,
    deathdate                     date,
    doc_date                      date,
    actual_basedata_docdate       date,
    actual_basedata_ern_record_id character varying,
    update_actual_basedata        timestamp without time zone,
    actual_basedata_history_line  bigint,
    d_person_type_id              integer,
    actual_basedata_type_code     character varying,
    cancel_date                   timestamp without time zone,
    actual_d_person_type_id       integer,
    history_line_cancel           bigint,
    is_vip_show                   boolean                              default true,
    d_data_event_type_id          integer                              default 1,
    d_tech_data_event_type_id     integer,
    fl_version                    integer,
    fl_version_minor              integer,
    st_closed_code                character varying                    default 1,
    closed_reason_code            character varying,
    st_confirm                    integer                     not null default 1,
    st_actual                     integer                     not null default 1
) partition by range (person_fl_id);

create index idx_person_base_data_ern_record_id on person_base_data using btree (ern_record_id);
create index idx_person_base_data_fl_id_create_date on person_base_data using btree (person_fl_id, tech_date_create);
create index idx_person_base_data_type_code on person_base_data using btree (type_code);
create unique index ux_person_fl_id_history_line_person_base_data on person_base_data using btree (person_fl_id, history_line);



```






