#!/bin/bash
set -ex
killall postgres || true
sleep 1
# export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0
if [ ! -d .venv ]; then
    python3 -m venv .venv
    source .venv/bin/activate
    python3 -m pip install --upgrade pip
    pip3 install -r tests/requirements.txt
else
    source .venv/bin/activate
fi
export PGUSER=postgres
# for example
python3 local_pg_upgrade.py  --pg-old /home/test/std-13/ --pg-new /home/test/ent-18 || true

sleep 3;
# coredumpclt && { echo "core found"; exit 0; }
coredumpctl --no-pager --since="20 minutes ago" && { echo "core found"; exit 0; }

exit 1;


