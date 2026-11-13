import argparse
import subprocess
import re
from helpers.pginstall import PRELOAD_LIBRARIES
from helpers.utils import TMP_DIR
from tests.test_upgrade import PgInstall, after_upgrade, dump_and_diff_dbs, \
    dumpall, generate_db, init_cluster, start, stop, upgrade
import os

# exclude extensions for local test
exclude = ['sr_plan', 'shared_ispell']
for (k, v) in PRELOAD_LIBRARIES.items():
    for exc in exclude:
        if exc in PRELOAD_LIBRARIES[k]:
            PRELOAD_LIBRARIES[k].remove(exc)


def get_pg_config(pg, key):
    cmd = '"%s" %s' % \
        (os.path.join(pg.get_pg_prefix(), "bin", 'pg_config'), key)
    out = None
    try:
        out = subprocess.check_output(cmd, shell=True).\
            decode('UTF-8').strip()
    except subprocess.CalledProcessError:
        pass
    return out


def set_pg_values(pg):
    full_version = get_pg_config(pg, '--pgpro-version')
    print(f"{full_version=}")
    pg.version = re.match(r"[^0-9]+([0-9]+).*",
                          get_pg_config(pg, '--version')).group(1)
    if full_version is None:
        pg.product = 'postgresql'
        pg.edition = ''
        pg.product_minor_version = pg.version
    else:
        pg.product = 'postgrespro'
        ed = get_pg_config(pg, '--pgpro-edition')
        if ed == 'enterprise':
            pg.edition = 'ent'
        elif ed in ('standart', 'standard'):
            pg.edition = 'std'
        elif ed == '1С':
            pg.edition = '1с'
        else:
            raise Exception("Unsupport edition %s" % ed)
        pg.product_minor_version = full_version


parser = argparse.ArgumentParser(
    description='run test_upgrade.py for local')

parser.add_argument('--pg-old', dest="path_old", required=True,
                    help='path to old postgres, without bin')

parser.add_argument('--pg-new', dest="path_new", required=True,
                    help='path to old postgres, without bin')
args = parser.parse_args()
# new
# do not edit, parameters are taken from pg_config
pg = PgInstall(windows=False, prefix=args.path_new,
               product='postgrespro', edition='ent', version='12',
               datadir=os.path.join(os.getcwd(), 'data_new'),
               milestone='alpha')
set_pg_values(pg)


# old
# do not edit, parameters are taken from pg_config
pgold = PgInstall(windows=False, prefix=args.path_old,
                  product='postgrespro', edition='ent', version='12',
                  datadir=os.path.join(os.getcwd(), 'data_old'),
                  milestone='alpha')
set_pg_values(pgold)
locales = {}

old_key = '%s-%s-%s' % (pgold.product, pgold.edition, pgold.version)

locales[old_key] = (None, None)

locales[old_key] = init_cluster(pgold, True, locales[old_key],
                                False, True)

generate_db(
    pgold, pg
)
dumpall(pg,
        os.path.join(TMP_DIR, "%s.sql" % old_key))
stop(pgold)

init_cluster(pg, True, locales[old_key], False, True)
stop(pg)
upgrade(pg, pgold)
start(pg)
after_upgrade(pg, pgold)
dump_and_diff_dbs(old_key, pg, 'upgrade', milestone=pgold.milestone)
stop(pg)
