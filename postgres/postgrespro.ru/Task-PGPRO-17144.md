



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

create table person_base_data_minor_1  partition of person_base_data_minor for values from ('0') to ('12500000');
create table person_base_data_minor_2  partition of person_base_data_minor for values from ('12500000') to ('25000000');
create table person_base_data_minor_3  partition of person_base_data_minor for values from ('25000000') to ('37500000');
create table person_base_data_minor_4  partition of person_base_data_minor for values from ('37500000') to ('50000000');
create table person_base_data_minor_5  partition of person_base_data_minor for values from ('50000000') to ('62500000');
create table person_base_data_minor_6  partition of person_base_data_minor for values from ('62500000') to ('75000000');
create table person_base_data_minor_7  partition of person_base_data_minor for values from ('75000000') to ('87500000');
create table person_base_data_minor_8  partition of person_base_data_minor for values from ('87500000') to ('100000000');
create table person_base_data_minor_9  partition of person_base_data_minor for values from ('100000000') to ('112500000');
create table person_base_data_minor_10 partition of person_base_data_minor for values from ('112500000') to ('125000000');
create table person_base_data_minor_11 partition of person_base_data_minor for values from ('125000000') to ('137500000');
create table person_base_data_minor_12 partition of person_base_data_minor for values from ('137500000') to ('150000000');
create table person_base_data_minor_13 partition of person_base_data_minor for values from ('150000000') to ('200000000');
create table person_base_data_minor_14 partition of person_base_data_minor for values from ('200000000') to ('250000000');
create table person_base_data_minor_15 partition of person_base_data_minor for values from ('250000000') to ('300000000');
create table person_base_data_minor_16 partition of person_base_data_minor for values from ('300000000') to ('350000000');
create table person_base_data_minor_17 partition of person_base_data_minor for values from ('350000000') to ('400000000');
create table person_base_data_minor_18 partition of person_base_data_minor for values from ('400000000') to ('450000000');
create table person_base_data_minor_19 partition of person_base_data_minor for values from ('450000000') to ('500000000');
create table person_base_data_minor_20 partition of person_base_data_minor for values from ('500000000') to ('550000000');
create table person_base_data_minor_21 partition of person_base_data_minor for values from ('550000000') to ('600000000');
create table person_base_data_minor_22 partition of person_base_data_minor for values from ('600000000') to ('650000000');
create table person_base_data_minor_23 partition of person_base_data_minor for values from ('650000000') to ('700000000');
create table person_base_data_minor_24 partition of person_base_data_minor for values from ('700000000') to ('750000000');
create table person_base_data_minor_25 partition of person_base_data_minor for values from ('750000000') to ('800000000');
create table person_base_data_minor_26 partition of person_base_data_minor for values from ('800000000') to ('850000000');
create table person_base_data_minor_27 partition of person_base_data_minor for values from ('850000000') to ('900000000');
create table person_base_data_minor_28 partition of person_base_data_minor for values from ('900000000') to ('950000000');
create table person_base_data_minor_29 partition of person_base_data_minor for values from ('950000000') to ('1000000000');
create table person_base_data_minor_30 partition of person_base_data_minor for values from ('1000000000') to ('1050000000');
create table person_base_data_minor_31 partition of person_base_data_minor for values from ('1050000000') to ('1100000000');
create table person_base_data_minor_32 partition of person_base_data_minor for values from ('1100000000') to ('1150000000');
create table person_base_data_minor_33 partition of person_base_data_minor for values from ('1150000000') to ('1200000000');
create table person_base_data_minor_34 partition of person_base_data_minor for values from ('1200000000') to ('1250000000');
create table person_base_data_minor_35 partition of person_base_data_minor for values from ('1250000000') to ('1300000000');
create table person_base_data_minor_36 partition of person_base_data_minor for values from ('1300000000') to ('1350000000');
create table person_base_data_minor_37 partition of person_base_data_minor for values from ('1350000000') to ('1400000000');
create table person_base_data_minor_38 partition of person_base_data_minor for values from ('1400000000') to ('1450000000');
create table person_base_data_minor_39 partition of person_base_data_minor for values from ('1450000000') to ('1500000000');
create table person_base_data_minor_40 partition of person_base_data_minor for values from ('1500000000') to ('1550000000');
create table person_base_data_minor_41 partition of person_base_data_minor for values from ('1550000000') to ('1600000000');
create table person_base_data_minor_42 partition of person_base_data_minor for values from ('1600000000') to ('1650000000');
create table person_base_data_minor_43 partition of person_base_data_minor for values from ('1650000000') to ('1700000000');
create table person_base_data_minor_44 partition of person_base_data_minor for values from ('1700000000') to ('1750000000');
create table person_base_data_minor_45 partition of person_base_data_minor for values from ('1750000000') to ('1800000000');
create table person_base_data_minor_46 partition of person_base_data_minor for values from ('1800000000') to ('1850000000');
create table person_base_data_minor_47 partition of person_base_data_minor for values from ('1850000000') to ('1900000000');
create table person_base_data_minor_48 partition of person_base_data_minor for values from ('1900000000') to ('1950000000');
create table person_base_data_minor_49 partition of person_base_data_minor for values from ('1950000000') to ('2000000000');
create table person_base_data_minor_50 partition of person_base_data_minor for values from ('2000000000') to ('2050000000');
create table person_base_data_minor_51 partition of person_base_data_minor for values from ('2050000000') to ('2100000000');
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


-- Statistics objects:
--     "sds.person_base_data_history_line" (ndistinct, dependencies) ON person_fl_id, history_line FROM sds.person_base_data

create table person_base_data_4  partition of person_base_data for values from  ('150000000') to  ('200000000');
create table person_base_data_5  partition of person_base_data for values from  ('200000000') to  ('250000000');
create table person_base_data_6  partition of person_base_data for values from  ('250000000') to  ('300000000');
create table person_base_data_7  partition of person_base_data for values from  ('300000000') to  ('350000000');
create table person_base_data_8  partition of person_base_data for values from  ('350000000') to  ('400000000');
create table person_base_data_9  partition of person_base_data for values from  ('400000000') to  ('450000000');
create table person_base_data_10 partition of person_base_data for values from  ('450000000') to  ('500000000');
create table person_base_data_11 partition of person_base_data for values from  ('500000000') to  ('550000000');
create table person_base_data_12 partition of person_base_data for values from  ('550000000') to  ('600000000');
create table person_base_data_13 partition of person_base_data for values from  ('600000000') to  ('650000000');
create table person_base_data_14 partition of person_base_data for values from  ('650000000') to  ('700000000');
create table person_base_data_15 partition of person_base_data for values from  ('700000000') to  ('750000000');
create table person_base_data_16 partition of person_base_data for values from  ('750000000') to  ('800000000');
create table person_base_data_17 partition of person_base_data for values from  ('800000000') to  ('850000000');
create table person_base_data_18 partition of person_base_data for values from  ('850000000') to  ('900000000');
create table person_base_data_19 partition of person_base_data for values from  ('900000000') to  ('950000000');
create table person_base_data_1a partition of person_base_data for values from          ('0') to   ('12500000');
create table person_base_data_1b partition of person_base_data for values from   ('12500000') to   ('25000000');
create table person_base_data_1c partition of person_base_data for values from   ('25000000') to   ('37500000');
create table person_base_data_1d partition of person_base_data for values from   ('37500000') to   ('50000000');
create table person_base_data_20 partition of person_base_data for values from  ('950000000') to ('1000000000');
create table person_base_data_21 partition of person_base_data for values from ('1000000000') to ('1050000000');
create table person_base_data_22 partition of person_base_data for values from ('1050000000') to ('1100000000');
create table person_base_data_23 partition of person_base_data for values from ('1100000000') to ('1150000000');
create table person_base_data_24 partition of person_base_data for values from ('1150000000') to ('1200000000');
create table person_base_data_25 partition of person_base_data for values from ('1200000000') to ('1250000000');
create table person_base_data_26 partition of person_base_data for values from ('1250000000') to ('1300000000');
create table person_base_data_27 partition of person_base_data for values from ('1300000000') to ('1350000000');
create table person_base_data_28 partition of person_base_data for values from ('1350000000') to ('1400000000');
create table person_base_data_29 partition of person_base_data for values from ('1400000000') to ('1450000000');
create table person_base_data_2a partition of person_base_data for values from   ('50000000') to   ('62500000');
create table person_base_data_2b partition of person_base_data for values from   ('62500000') to   ('75000000');
create table person_base_data_2c partition of person_base_data for values from   ('75000000') to   ('87500000');
create table person_base_data_2d partition of person_base_data for values from   ('87500000') to  ('100000000');
create table person_base_data_30 partition of person_base_data for values from ('1450000000') to ('1500000000');
create table person_base_data_31 partition of person_base_data for values from ('1500000000') to ('1550000000');
create table person_base_data_32 partition of person_base_data for values from ('1550000000') to ('1600000000');
create table person_base_data_33 partition of person_base_data for values from ('1600000000') to ('1650000000');
create table person_base_data_34 partition of person_base_data for values from ('1650000000') to ('1700000000');
create table person_base_data_35 partition of person_base_data for values from ('1700000000') to ('1750000000');
create table person_base_data_36 partition of person_base_data for values from ('1750000000') to ('1800000000');
create table person_base_data_37 partition of person_base_data for values from ('1800000000') to ('1850000000');
create table person_base_data_38 partition of person_base_data for values from ('1850000000') to ('1900000000');
create table person_base_data_39 partition of person_base_data for values from ('1900000000') to ('1950000000');
create table person_base_data_3a partition of person_base_data for values from  ('100000000') to  ('112500000');
create table person_base_data_3b partition of person_base_data for values from  ('112500000') to  ('125000000');
create table person_base_data_3c partition of person_base_data for values from  ('125000000') to  ('137500000');
create table person_base_data_3d partition of person_base_data for values from  ('137500000') to  ('150000000');
create table person_base_data_40 partition of person_base_data for values from ('1950000000') to ('2000000000');
create table person_base_data_41 partition of person_base_data for values from ('2000000000') to ('2050000000');
create table person_base_data_42 partition of person_base_data for values from ('2050000000') to ('2100000000');
create table person_base_data_43 partition of person_base_data for values from ('2100000000') to ('2150000000');
create table person_base_data_44 partition of person_base_data for values from ('2150000000') to ('2200000000');
create table person_base_data_45 partition of person_base_data for values from ('2200000000') to ('2250000000');
create table person_base_data_46 partition of person_base_data for values from ('2250000000') to ('2300000000');
create table person_base_data_47 partition of person_base_data for values from ('2300000000') to ('2350000000');
create table person_base_data_48 partition of person_base_data for values from ('2350000000') to ('2400000000');
create table person_base_data_49 partition of person_base_data for values from ('2400000000') to ('2450000000');
create table person_base_data_50 partition of person_base_data for values from ('2450000000') to ('2500000000');
create table person_base_data_51 partition of person_base_data for values from ('2500000000') to ('2550000000');
create table person_base_data_52 partition of person_base_data for values from ('2550000000') to ('2600000000');
create table person_base_data_53 partition of person_base_data for values from ('2600000000') to ('2650000000');
create table person_base_data_54 partition of person_base_data for values from ('2650000000') to ('2700000000');
create table person_base_data_55 partition of person_base_data for values from ('2700000000') to ('2750000000');
create table person_base_data_56 partition of person_base_data for values from ('2750000000') to ('2800000000');
create table person_base_data_57 partition of person_base_data for values from ('2800000000') to ('2850000000');
create table person_base_data_58 partition of person_base_data for values from ('2850000000') to ('2900000000');
create table person_base_data_59 partition of person_base_data for values from ('2900000000') to ('2950000000');
create table person_base_data_60 partition of person_base_data for values from ('2950000000') to ('3000000000');
create table person_base_data_61 partition of person_base_data for values from ('3000000000') to ('3050000000');
create table person_base_data_62 partition of person_base_data for values from ('3050000000') to ('3100000000');
create table person_base_data_63 partition of person_base_data for values from ('3100000000') to ('3150000000');
create table person_base_data_64 partition of person_base_data for values from ('3150000000') to ('3200000000');
create table person_base_data_65 partition of person_base_data for values from ('3200000000') to ('3250000000');
create table person_base_data_66 partition of person_base_data for values from ('3250000000') to ('3300000000');
create table person_base_data_67 partition of person_base_data for values from ('3300000000') to ('3350000000');
create table person_base_data_68 partition of person_base_data for values from ('3350000000') to ('3400000000');
create table person_base_data_69 partition of person_base_data for values from ('3400000000') to ('3450000000');
create table person_base_data_70 partition of person_base_data for values from ('3450000000') to ('3500000000');
create table person_base_data_71 partition of person_base_data for values from ('3500000000') to ('3550000000');
create table person_base_data_72 partition of person_base_data for values from ('3550000000') to ('3600000000');
create table person_base_data_73 partition of person_base_data for values from ('3600000000') to ('3650000000');
create table person_base_data_74 partition of person_base_data for values from ('3650000000') to ('3700000000');
create table person_base_data_75 partition of person_base_data for values from ('3700000000') to ('3750000000');
create table person_base_data_76 partition of person_base_data for values from ('3750000000') to ('3800000000');
create table person_base_data_77 partition of person_base_data for values from ('3800000000') to ('3850000000');
create table person_base_data_78 partition of person_base_data for values from ('3850000000') to ('3900000000');
create table person_base_data_79 partition of person_base_data for values from ('3900000000') to ('3950000000');
create table person_base_data_80 partition of person_base_data for values from ('3950000000') to ('4000000000');
create table person_base_data_81 partition of person_base_data for values from ('4000000000') to ('4050000000');


```


```sql
-- Table #4 - d_person_data_type
-- ---------------------------------------------------------------------------------------------------------------------
create sequence d_person_data_type_id_seq
    as int
    start with 1
    increment by 1
    minvalue 1
    maxvalue 2147483647  -- максимум для int (2^31 - 1)
    cache 1
    no cycle;

drop table if exists d_person_data_type cascade;
create table d_person_data_type
(
  id               integer                     not null default nextval('d_person_data_type_id_seq'::regclass),
  code             character varying           not null,
  name             character varying           not null,
  tech_date_from   timestamp without time zone not null default '1900-01-01 00:00:00'::timestamp without time zone,
  tech_date_to     timestamp without time zone not null default '2999-12-31 23:59:59'::timestamp without time zone,
  tech_date_create timestamp without time zone not null default now(),
  tech_date_update timestamp without time zone,
  rank             numeric,
  type_code        text                        not null,
  short_name       text,
  mnemonic         text,
  provider_code    text,
  direction        character varying not null,
  kind             character varying not null,
  state            character varying not null,
  constraint pk_d_data_type primary key (id)
);

create index idx_d_person_data_type_type_code on d_person_data_type using btree (type_code);
```



