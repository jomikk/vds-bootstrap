
# Copy of project from 

https://git.postgrespro.ru/qa/utils

# QA utils

Miscellaneous auxiliary utilities for postgres testing

## use combinator with ASAN
### build with asan 
```
export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1
CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" LDFLAGS='-fsanitize=address -fsanitize=undefined -static-libasan' ./configure --enable-tap-tests --enable-debug --enable-cassert >/dev/null && make -j4 -s && make -j4 -s -C contrib && make check
```
### run combinator
```
chmod a+x ~/scripts/combinator.py
echo "fsync = off
client_min_messages = log
log_min_messages = notice
log_min_error_statement = log
log_connections = on
log_disconnections = on
log_line_prefix = '%m|%u|%d|%c|'
log_statement = 'all'
log_autovacuum_min_duration = 0" > /tmp/extra.conf
for i in $(seq 100); do
    echo "iteration $i"; date;
    rm /tmp/combinator/*;
    NO_TEMP_INSTALL=1 TEMP_CONFIG=/tmp/extra.conf EXTRA_REGRESS_OPTS="--launcher=~/scripts/combinator.py" make check > check.log 2>&1;
    sleep 3;
    if coredumpctl || grep '\(: runtime error:\|AddressSanitizer\)' -r src/test/regress/log/; then
        echo "FAIL"; break;
    fi;
done; echo -e "\007"
```
* NO_TEMP_INSTALL - use existing tmp_install
* use TEMP_CONFIG for later use postmaster.log with pg-replay
