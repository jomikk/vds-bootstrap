#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
This script is intended to add some fuzz to the regression SQL tests.
Usage: EXTRA_REGRESS_OPTS="--launcher=.../combinator.py" make check(-world)
"""
import sys
import os
import subprocess
import random
import signal
import time
import re
from datetime import datetime
from multiprocessing import Process

# Переменная окружения для истории и лога скомбинированных запросов
HISTORY_DIR = os.getenv("COMBINATOR_HISTORY_DIR", "/tmp/combinator")

# Лог исполнения скомбинированных запросов
LOG = os.path.join(HISTORY_DIR, "combinator.log")
# Время ожидания до завершения процесса
MAX_DURATION = int(os.getenv("COMBINATOR_MAX_DURATION", "20"))

logf = None
process = None
processpid = 0


def log(msg):
    global processpid
    logf.write(datetime.utcnow().strftime('%H:%M:%S.%f') +
               ((" [%d]" % processpid) if processpid else "") +
               "\t" + msg + "\n")
    try:
        logf.flush()
    except RuntimeError:
        # Ignore the reentrant RuntimeError when
        # timeout_handler called inside flush() and calls flush() once again
        pass


def mrandom():
    rnd = random.random()
#    log("\trandom: %f" % rnd)
    return rnd


RESERVED_IDS = [
    'ABORT', 'ABS', 'ABSENT', 'ABSOLUTE', 'ACCESS', 'ACCORDING', 'ACTION',
    'ADA', 'ADD', 'ADMIN', 'AFTER', 'AGGREGATE', 'ALL', 'ALLOCATE', 'ALSO',
    'ALTER', 'ALWAYS', 'ANALYSE', 'ANALYZE', 'AND', 'ANY', 'ARE', 'ARRAY',
    'ARRAY_AGG', 'ARRAY_MAX_CARDINALITY', 'AS', 'ASC', 'ASENSITIVE',
    'ASSERTION', 'ASSIGNMENT', 'ASYMMETRIC', 'AT', 'ATOMIC', 'ATTACH',
    'ATTRIBUTE', 'ATTRIBUTES', 'AUTHORIZATION', 'AVG',

    'BACKWARD', 'BASE64', 'BEFORE', 'BEGIN', 'BEGIN_FRAME', 'BEGIN_PARTITION',
    'BERNOULLI', 'BETWEEN', 'BIGINT', 'BINARY', 'BIT', 'BIT_LENGTH', 'BLOB',
    'BLOCKED', 'BOM', 'BOOLEAN', 'BOTH', 'BREADTH', 'BY',

    'C', 'CACHE', 'CALL', 'CALLED', 'CARDINALITY', 'CASCADE', 'CASCADED',
    'CASE', 'CAST', 'CATALOG', 'CATALOG_NAME', 'CEIL', 'CEILING', 'CHAIN',
    'CHAR', 'CHARACTER', 'CHARACTERISTICS', 'CHARACTERS', 'CHARACTER_LENGTH',
    'CHARACTER_SET_CATALOG', 'CHARACTER_SET_NAME', 'CHARACTER_SET_SCHEMA',
    'CHAR_LENGTH', 'CHECK', 'CHECKPOINT', 'CLASS', 'CLASS_ORIGIN', 'CLOB',
    'CLOSE', 'CLUSTER', 'COALESCE', 'COBOL', 'COLLATE', 'COLLATION',
    'COLLATION_CATALOG', 'COLLATION_NAME', 'COLLATION_SCHEMA', 'COLLECT',
    'COLUMN', 'COLUMNS', 'COLUMN_NAME', 'COMMAND_FUNCTION',
    'COMMAND_FUNCTION_CODE', 'COMMENT', 'COMMENTS', 'COMMIT', 'COMMITTED',
    'CONCURRENTLY', 'CONDITION', 'CONDITION_NUMBER', 'CONFIGURATION',
    'CONFLICT', 'CONNECT', 'CONNECTION', 'CONNECTION_NAME', 'CONSTRAINT',
    'CONSTRAINTS', 'CONSTRAINT_CATALOG', 'CONSTRAINT_NAME',
    'CONSTRAINT_SCHEMA', 'CONSTRUCTOR', 'CONTAINS', 'CONTENT', 'CONTINUE',
    'CONTROL', 'CONVERSION', 'CONVERT', 'COPY', 'CORR', 'CORRESPONDING',
    'COST', 'COUNT', 'COVAR_POP', 'COVAR_SAMP', 'CREATE', 'CROSS', 'CSV',
    'CUBE', 'CUME_DIST', 'CURRENT', 'CURRENT_CATALOG', 'CURRENT_DATE',
    'CURRENT_DEFAULT_TRANSFORM_GROUP', 'CURRENT_PATH', 'CURRENT_ROLE',
    'CURRENT_ROW', 'CURRENT_SCHEMA', 'CURRENT_TIME', 'CURRENT_TIMESTAMP',
    'CURRENT_TRANSFORM_GROUP_FOR_TYPE', 'CURRENT_USER', 'CURSOR',
    'CURSOR_NAME', 'CYCLE',

    'DATA', 'DATABASE', 'DATALINK', 'DATE', 'DATETIME_INTERVAL_CODE',
    'DATETIME_INTERVAL_PRECISION', 'DAY', 'DB', 'DEALLOCATE', 'DEC',
    'DECIMAL', 'DECLARE', 'DEFAULT', 'DEFAULTS', 'DEFERRABLE', 'DEFERRED',
    'DEFINED', 'DEFINER', 'DEGREE', 'DELETE', 'DELIMITER', 'DELIMITERS',
    'DENSE_RANK', 'DEPENDS', 'DEPTH', 'DEREF', 'DERIVED', 'DESC', 'DESCRIBE',
    'DESCRIPTOR', 'DETACH', 'DETERMINISTIC', 'DIAGNOSTICS', 'DICTIONARY',
    'DISABLE', 'DISCARD', 'DISCONNECT', 'DISPATCH', 'DISTINCT', 'DLNEWCOPY',
    'DLPREVIOUSCOPY', 'DLURLCOMPLETE', 'DLURLCOMPLETEONLY',
    'DLURLCOMPLETEWRITE', 'DLURLPATH', 'DLURLPATHONLY', 'DLURLPATHWRITE',
    'DLURLSCHEME', 'DLURLSERVER', 'DLVALUE', 'DO', 'DOCUMENT', 'DOMAIN',
    'DOUBLE', 'DROP', 'DYNAMIC', 'DYNAMIC_FUNCTION', 'DYNAMIC_FUNCTION_CODE',

    'EACH', 'ELEMENT', 'ELSE', 'EMPTY', 'ENABLE', 'ENCODING', 'ENCRYPTED',
    'END', 'END-EXEC', 'END_FRAME', 'END_PARTITION', 'ENFORCED', 'ENUM',
    'EQUALS', 'ESCAPE', 'EVENT', 'EVERY', 'EXCEPT', 'EXCEPTION', 'EXCLUDE',
    'EXCLUDING', 'EXCLUSIVE', 'EXEC', 'EXECUTE', 'EXISTS', 'EXP', 'EXPLAIN',
    'EXPRESSION', 'EXTENSION', 'EXTERNAL', 'EXTRACT',

    'FALSE', 'FAMILY', 'FETCH', 'FILE', 'FILTER', 'FINAL', 'FIRST',
    'FIRST_VALUE', 'FLAG', 'FLOAT', 'FLOOR', 'FOLLOWING', 'FOR', 'FORCE',
    'FOREIGN', 'FORTRAN', 'FORWARD', 'FOUND', 'FRAME_ROW', 'FREE', 'FREEZE',
    'FROM', 'FS', 'FULL', 'FUNCTION', 'FUNCTIONS', 'FUSION',

    'G', 'GENERAL', 'GENERATED', 'GET', 'GLOBAL', 'GO', 'GOTO', 'GRANT',
    'GRANTED', 'GREATEST', 'GROUP', 'GROUPING', 'GROUPS', 'GENERATE_SERIES',

    'HANDLER', 'HAVING', 'HEADER', 'HEX', 'HIERARCHY', 'HOLD', 'HOUR',

    'ID', 'IDENTITY', 'IF', 'IGNORE', 'ILIKE', 'IMMEDIATE', 'IMMEDIATELY',
    'IMMUTABLE', 'IMPLEMENTATION', 'IMPLICIT', 'IMPORT', 'IN', 'INCLUDE',
    'INCLUDING', 'INCREMENT', 'INDENT', 'INDEX', 'INDEXES', 'INDICATOR',
    'INHERIT', 'INHERITS', 'INITIALLY', 'INLINE', 'INNER', 'INOUT', 'INPUT',
    'INSENSITIVE', 'INSERT', 'INSTANCE', 'INSTANTIABLE', 'INSTEAD', 'INT',
    'INTEGER', 'INTEGRITY', 'INTERSECT', 'INTERSECTION', 'INTERVAL', 'INTO',
    'INVOKER', 'IS', 'ISNULL', 'ISOLATION',

    'JOIN',

    'K', 'KEY', 'KEY_MEMBER', 'KEY_TYPE',

    'LABEL', 'LAG', 'LANGUAGE', 'LARGE', 'LAST', 'LAST_VALUE', 'LATERAL',
    'LEAD', 'LEADING', 'LEAKPROOF', 'LEAST', 'LEFT', 'LENGTH', 'LEVEL',
    'LIBRARY', 'LIKE', 'LIKE_REGEX', 'LIMIT', 'LINK', 'LISTEN', 'LN', 'LOAD',
    'LOCAL', 'LOCALTIME', 'LOCALTIMESTAMP', 'LOCATION', 'LOCATOR', 'LOCK',
    'LOCKED', 'LOGGED', 'LOWER',

    'M', 'MAP', 'MAPPING', 'MATCH', 'MATCHED', 'MATERIALIZED', 'MAX',
    'MAXVALUE', 'MAX_CARDINALITY', 'MEMBER', 'MERGE', 'MESSAGE_LENGTH',
    'MESSAGE_OCTET_LENGTH', 'MESSAGE_TEXT', 'METHOD', 'MIN', 'MINUTE',
    'MINVALUE', 'MOD', 'MODE', 'MODIFIES', 'MODULE', 'MONTH', 'MORE',
    'MOVE', 'MULTISET', 'MUMPS',

    'NAME', 'NAMES', 'NAMESPACE', 'NATIONAL', 'NATURAL', 'NCHAR', 'NCLOB',
    'NESTING', 'NEW', 'NEXT', 'NFC', 'NFD', 'NFKC', 'NFKD', 'NIL', 'NO',
    'NONE', 'NORMALIZE', 'NORMALIZED', 'NOT', 'NOTHING', 'NOTIFY', 'NOTNULL',
    'NOWAIT', 'NTH_VALUE', 'NTILE', 'NULL', 'NULLABLE', 'NULLIF', 'NULLS',
    'NUMBER', 'NUMERIC',

    'OBJECT', 'OCCURRENCES_REGEX', 'OCTETS', 'OCTET_LENGTH', 'OF', 'OFF',
    'OFFSET', 'OIDS', 'OLD', 'ON', 'ONLY', 'OPEN', 'OPERATOR', 'OPTION',
    'OPTIONS', 'OR', 'ORDER', 'ORDERING', 'ORDINALITY', 'OTHERS', 'OUT',
    'OUTER', 'OUTPUT', 'OVER', 'OVERLAPS', 'OVERLAY', 'OVERRIDING', 'OWNED',
    'OWNER',

    'P', 'PAD', 'PARALLEL', 'PARAMETER', 'PARAMETER_MODE', 'PARAMETER_NAME',
    'PARAMETER_ORDINAL_POSITION', 'PARAMETER_SPECIFIC_CATALOG',
    'PARAMETER_SPECIFIC_NAME', 'PARAMETER_SPECIFIC_SCHEMA', 'PARSER',
    'PARTIAL', 'PARTITION', 'PASCAL', 'PASSING', 'PASSTHROUGH', 'PASSWORD',
    'PATH', 'PERCENT', 'PERCENTILE_CONT', 'PERCENTILE_DISC', 'PERCENT_RANK',
    'PERIOD', 'PERMISSION', 'PLACING', 'PLANS', 'PLI', 'POLICY', 'PORTION',
    'POSITION', 'POSITION_REGEX', 'POWER', 'PRECEDES', 'PRECEDING',
    'PRECISION', 'PREPARE', 'PREPARED', 'PRESERVE', 'PRIMARY', 'PRIOR',
    'PRIVILEGES', 'PROCEDURAL', 'PROCEDURE', 'PROCEDURES', 'PROGRAM', 'PUBLIC',
    'PUBLICATION', 'QUOTE',

    'RANGE', 'RANK', 'READ', 'READS', 'REAL', 'REASSIGN', 'RECHECK',
    'RECOVERY', 'RECURSIVE', 'REF', 'REFERENCES', 'REFERENCING', 'REFRESH',
    'REGR_AVGX', 'REGR_AVGY', 'REGR_COUNT', 'REGR_INTERCEPT', 'REGR_R2',
    'REGR_SLOPE', 'REGR_SXX', 'REGR_SXY', 'REGR_SYY', 'REINDEX', 'RELATIVE',
    'RELEASE', 'RENAME', 'REPEATABLE', 'REPLACE', 'REPLICA', 'REQUIRING',
    'RESET', 'RESPECT', 'RESTART', 'RESTORE', 'RESTRICT', 'RESULT', 'RETURN',
    'RETURNED_CARDINALITY', 'RETURNED_LENGTH', 'RETURNED_OCTET_LENGTH',
    'RETURNED_SQLSTATE', 'RETURNING', 'RETURNS', 'REVOKE', 'RIGHT', 'ROLE',
    'ROLLBACK', 'ROLLUP', 'ROUTINE', 'ROUTINES', 'ROUTINE_CATALOG',
    'ROUTINE_NAME', 'ROUTINE_SCHEMA', 'ROW', 'ROWS', 'ROW_COUNT', 'ROW_NUMBER',
    'RULE',

    'SAVEPOINT', 'SCALE', 'SCHEMA', 'SCHEMAS', 'SCHEMA_NAME', 'SCOPE',
    'SCOPE_CATALOG', 'SCOPE_NAME', 'SCOPE_SCHEMA', 'SCROLL', 'SEARCH',
    'SECOND', 'SECTION', 'SECURITY', 'SELECT', 'SELECTIVE', 'SELF',
    'SENSITIVE', 'SEQUENCE', 'SEQUENCES', 'SERIALIZABLE', 'SERVER',
    'SERVER_NAME', 'SESSION', 'SESSION_USER', 'SET', 'SETOF', 'SETS', 'SHARE',
    'SHOW', 'SIMILAR', 'SIMPLE', 'SIZE', 'SKIP', 'SMALLINT', 'SNAPSHOT',
    'SOME', 'SOURCE', 'SPACE',
    'SPECIFIC', 'SPECIFICTYPE', 'SPECIFIC_NAME', 'SQL', 'SQLCODE', 'SQLERROR',
    'SQLEXCEPTION', 'SQLSTATE', 'SQLWARNING', 'SQRT', 'STABLE', 'STANDALONE',
    'START', 'STATE', 'STATEMENT', 'STATIC', 'STATISTICS', 'STDDEV_POP',
    'STDDEV_SAMP', 'STDIN', 'STDOUT', 'STORAGE', 'STRICT', 'STRIP',
    'STRUCTURE', 'STYLE', 'SUBCLASS_ORIGIN', 'SUBMULTISET', 'SUBSCRIPTION',
    'SUBSTRING', 'SUBSTRING_REGEX', 'SUCCEEDS', 'SUM', 'SYMMETRIC', 'SYSID',
    'SYSTEM', 'SYSTEM_TIME', 'SYSTEM_USER',

    'T', 'TABLE', 'TABLES', 'TABLESAMPLE', 'TABLESPACE', 'TABLE_NAME', 'TEMP',
    'TEMPLATE', 'TEMPORARY', 'TEXT', 'THEN', 'TIES', 'TIME', 'TIMESTAMP',
    'TIMEZONE_HOUR', 'TIMEZONE_MINUTE', 'TO', 'TOKEN', 'TOP_LEVEL_COUNT',
    'TRAILING', 'TRANSACTION', 'TRANSACTIONS_COMMITTED',
    'TRANSACTIONS_ROLLED_BACK', 'TRANSACTION_ACTIVE', 'TRANSFORM',
    'TRANSFORMS', 'TRANSLATE', 'TRANSLATE_REGEX', 'TRANSLATION', 'TREAT',
    'TRIGGER', 'TRIGGER_CATALOG', 'TRIGGER_NAME', 'TRIGGER_SCHEMA', 'TRIM',
    'TRIM_ARRAY', 'TRUE', 'TRUNCATE', 'TRUSTED', 'TYPE', 'TYPES',

    'UESCAPE', 'UNBOUNDED', 'UNCOMMITTED', 'UNDER', 'UNENCRYPTED', 'UNION',
    'UNIQUE', 'UNKNOWN', 'UNLINK', 'UNLISTEN', 'UNLOGGED', 'UNNAMED', 'UNNEST',
    'UNTIL', 'UNTYPED', 'UPDATE', 'UPPER', 'URI', 'USAGE', 'USER',
    'USER_DEFINED_TYPE_CATALOG', 'USER_DEFINED_TYPE_CODE',
    'USER_DEFINED_TYPE_NAME', 'USER_DEFINED_TYPE_SCHEMA', 'USING',

    'VACUUM', 'VALID', 'VALIDATE', 'VALIDATOR', 'VALUE', 'VALUES',
    'VALUE_OF', 'VARBINARY', 'VARCHAR', 'VARIADIC', 'VARYING', 'VAR_POP',
    'VAR_SAMP', 'VERBOSE', 'VERSION', 'VERSIONING', 'VIEW', 'VIEWS',
    'VOLATILE',

    'WHEN', 'WHENEVER', 'WHERE', 'WHITESPACE', 'WIDTH_BUCKET', 'WINDOW',
    'WITH', 'WITHIN', 'WITHOUT', 'WORK', 'WRAPPER', 'WRITE',

    'XML', 'XMLAGG', 'XMLATTRIBUTES', 'XMLBINARY', 'XMLCAST', 'XMLCOMMENT',
    'XMLCONCAT', 'XMLDECLARATION', 'XMLDOCUMENT', 'XMLELEMENT', 'XMLEXISTS',
    'XMLFOREST', 'XMLITERATE', 'XMLNAMESPACES', 'XMLPARSE', 'XMLPI',
    'XMLQUERY', 'XMLROOT', 'XMLSCHEMA', 'XMLSERIALIZE', 'XMLTABLE', 'XMLTEXT',
    'XMLVALIDATE',

    'YEAR', 'YES',

    'ZONE',

    'PG_CLASS', 'PG_CATALOG.PG_CLASS', 'PG_AM', 'PG_OPCLASS', 'PG_DATABASE',
    'PG_CATALOG', 'PG_NAMESPACE', 'PG_TYPE', 'PG_ENUM', 'PG_FOREIGN_TABLE'
    ]

PROHIBITED_QUERIES = r'(DELETE\s+FROM\s+(ONLY\s)?(pg_catalog\.pg_class|'\
    r'pg_index|pg_depend|pg_authid|pg_attribute|pg_trigger|pg_proc|'\
    r'pg_constraint|pg_foreign_table|pg_foreign_server)|'\
    r'DROP\s+VIEW\s+pg_stat_activity|'\
    r'ALTER\s+TABLE\s+pg_description)'
# correct pg_depend needed for pg_amcheck
# removing * from pg_trigger without removing the dependency leads to
#  "ERROR: could not find tuple for trigger" on DROP TABLE


def get_dangerous_lines(all_lines):
    dangerous = {}
    for i in range(len(all_lines)):
        if re.search(r'\blanguage (c|internal)\b', all_lines[i], re.I):
            dangerous[i] = True
            if i > 1:
                dangerous[i - 1] = True
            if i > 2:
                dangerous[i - 2] = True
            if i < len(all_lines) - 1:
                dangerous[i + 1] = True
            if i < len(all_lines) - 2:
                dangerous[i + 2] = True
        if re.search(r'\bcreate cast\b', all_lines[i], re.I):
            dangerous[i] = True
    return list(dangerous.keys())


def get_random_sparse_matrix(size, disabled, leave1=False):

    def random_cnt():
        if mrandom() < 0.8:
            return int(mrandom() * 10) + 1
        else:
            return (int(mrandom() * 10) + 1) * 100

    smatrix = {}
    scale = 1.0 / 8
    if leave1:
        for i in range(size):
            smatrix[i] = {}
            smatrix[i][i] = 1
            if i in disabled:
                continue
            if mrandom() < 0.1 * scale:
                k = int(mrandom() * size)
                if k in disabled:
                    continue
                smatrix[i][i] = 0
                smatrix[i][k] = 1
    else:
        for i in range(size):
            smatrix[i] = {}
            smatrix[i][i] = 1
            if i in disabled:
                continue
            for _ in range(size):
                rnd = mrandom()
                if rnd < 0.1 * scale:
                    smatrix[i][i] = 0 if rnd < 0.08 * scale else random_cnt()
                elif rnd < 0.2 * scale:
                    k = int(mrandom() * size)
                    if k in disabled:
                        continue
                    smatrix[i][k] = random_cnt()
                rnd = mrandom()
                if not rnd < 0.1:
                    break
    return smatrix


def apply_trans_array(elements, smatrix, elsep):
    result = []
    for i in range(len(elements)):
        if i not in smatrix:
            result.append(elements[i])
            continue
        newel = []
        srow = smatrix[i]
        for j in srow.keys():
            for _ in range(srow[j]):
                newel.append(elements[j])
        # TODO: randomize newel?
        result.append(elsep.join(newel))
    return result


def apply_trans_matches(matches, smatrix, querystr):
    log("start apply_trans_matches. len(querystr): %d" % len(querystr))
    num_subs = 0
    for i in range(len(matches) - 1, -1, -1):
        if i not in smatrix:
            continue
        srow = smatrix[i]
        m = matches[i]
        omstr = m.group(0)
        nmstr = ""
        for j in srow.keys():
            nmstr += matches[j].group(0) * srow[j]
        if omstr != nmstr:
            num_subs += 1
            querystr = querystr[:m.start()] + nmstr + querystr[m.end():]
    log("end apply_trans_matches. num_subs: %d" % num_subs)
    return querystr


def mprint(smatrix):
    return ''


def fuzz(querystr):
    # Blocks
    blocks = querystr.split("\n\n")
    smatrix = get_random_sparse_matrix(len(blocks), [])
    log("blocks: %d\n%s" % (len(blocks), mprint(smatrix)))
    result = apply_trans_array(blocks, smatrix, "\n")
    querystr = "\n\n".join(result)

    # Lines
    lines = querystr.split("\n")
    dangerous = get_dangerous_lines(lines)
    smatrix = get_random_sparse_matrix(len(lines), dangerous)
    log("lines: %d\n%s" % (len(lines), mprint(smatrix)))
    result = apply_trans_array(lines, smatrix, "\n")
    querystr = "\n".join(result)

    # Identifiers
    lines = querystr.split("\n")
    dangerous = get_dangerous_lines(lines)
    dangerous_lines = {d: lines[d] for d in dangerous}
    identifiers = {}
    idmatches = []
    for m in re.finditer(r"[a-zA-Z_][a-zA-Z0-9_]*", querystr):
        substr = m.group(0)

        if substr in identifiers:
            idmatches.append(m)
            continue

        if substr.upper() not in RESERVED_IDS:
            idmatches.append(m)
            identifiers[substr] = True
        if len(idmatches) > 99999:
            break
    smatrix = get_random_sparse_matrix(len(idmatches), [], True)
    log("identifiers: %d\n%s" % (len(idmatches), mprint(smatrix)))
    querystr = apply_trans_matches(idmatches, smatrix, querystr)
    if dangerous_lines:
        lines = querystr.split("\n")
        for d in dangerous_lines:
            lines[d] = dangerous_lines[d]
        querystr = "\n".join(lines)

    # Meta characters
    mcmatches = []
    for m in re.finditer(r"[()\\()+|{}\[\]*^$?:=\-]+", querystr):
        substr = m.group(0)
        mcmatches.append(m)
        if len(mcmatches) > 99999:
            break
    smatrix = get_random_sparse_matrix(len(mcmatches), [])
    log("meta characters: %d\n%s" % (len(mcmatches), mprint(smatrix)))
    querystr = apply_trans_matches(mcmatches, smatrix, querystr)

    # Numbers
    nummatches = []
    for m in re.finditer(r"\b\d+\b", querystr):
        nummatches.append(m)
        if len(nummatches) > 99999:
            break
    newnumbers = {}
    for i in range(int((len(nummatches) + 200 - 1) / 200)):
        midx = int(mrandom() * len(nummatches))
        tm = nummatches[midx]
        nm = int(tm.group(0))
        rnd = mrandom()
        if rnd < 0.2:
            nnm = nm - 1
        elif rnd < 0.4:
            nnm = nm + 1
        elif rnd < 0.6:
            nnm = nm * 2
        elif rnd < 0.8:
            nnm = nm / 2
        else:
            nnm = int(mrandom() * 2 * (nm + 1))
        if nnm != nm:
            newnumbers[midx] = nnm
        # log("replace number(#%d) %d with %d" % (midx, nm, nnm))
    log("numbers: %d, replaced: %d" % (len(nummatches), len(newnumbers)))
    for i in sorted(newnumbers.keys(), reverse=True):
        tm = nummatches[i]
        nnm = newnumbers[i]
        querystr = querystr[:tm.start()] + str(nnm) + querystr[tm.end():]

    querystr = re.sub(PROHIBITED_QUERIES, '', querystr, flags=re.I)

    return querystr


def timeout_handler(signum, frame):
    global process
    log("Time out occured.")
    if process:
        log("Terminating child process (%d)." % process.pid)
        process.terminate()
        time.sleep(5)
        try:
            process.kill()
        except Exception as ex:
            log("kill() raised Exception: %s" % str(ex))
        time.sleep(5)
        log("The process termination finished.")
    sys.exit(0)


def win_timer(ppid):
    deadline = time.time() + int(MAX_DURATION)
    while True:
        time.sleep(1)
        if time.time() >= deadline:
            subprocess.run(  # pylint: disable=subprocess-run-check
                ["taskkill", "/PID", str(ppid), "/F"])
            sys.exit(0)


def main():
    global process
    global processpid

    print("combinator : main : 4")

    sys.stdin.reconfigure(encoding='utf-8')
    allinput = ""
    for line in sys.stdin:
        allinput += line

    pghost = os.environ['PGHOST'] if 'PGHOST' in os.environ else ''
    pgport = os.environ['PGPORT'] if 'PGPORT' in os.environ else ''

    savedqueryfile = os.path.join(
        HISTORY_DIR,
        'query-' + datetime.utcnow().strftime('%Y-%m-%dT%H-%M-%S.%f') +
        '.sql')

    process = subprocess.Popen(
        sys.argv[1:], stdin=subprocess.PIPE,
        creationflags=(subprocess.CREATE_NEW_PROCESS_GROUP
                       if os.name == 'nt' else 0))
    processpid = process.pid
    log("Child process started.%s command: %s" %
        (((" PGHOST: %s;" % pghost) if pghost else '') +
         ((" PGPORT: %s;" % pgport) if pgport else ''),
         str(' '.join(sys.argv[1:]))))

    query = allinput
    if 'isolationtester' not in sys.argv[1] and \
       'CREATE TYPE widget (' not in allinput:
        for _ in range(1):
            query = fuzz(query)
            if mrandom() < 0.8:
                break
    log("Query file: %s" % savedqueryfile)
    with open(savedqueryfile, "wt", encoding="utf-8") as sqf:
        sqf.write(query)

    if os.name == 'nt':
        signal.signal(signal.SIGINT, timeout_handler)
        p = Process(target=win_timer, args=(processpid,))
        p.daemon = True
        p.start()
    else:
        signal.signal(signal.SIGALRM, timeout_handler)
        signal.setitimer(signal.ITIMER_REAL, MAX_DURATION, MAX_DURATION)

    process.communicate(query.encode('utf-8'))

    if process.returncode == 0:
        log("Child process finished successfully.")
    else:
        log("Child process returned error: %d." % process.returncode)

    return process.returncode


if __name__ == "__main__":
    if not os.path.exists(HISTORY_DIR):
        try:
            os.mkdir(HISTORY_DIR)
        except FileExistsError:
            pass
    logf = open(LOG, "at", encoding="utf-8")

    sys.exit(main())
