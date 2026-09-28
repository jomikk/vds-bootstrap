#!/bin/bash

. ./unix__defs.sh

$BINDIR/psql -f 20933_init

# Parrallel tests
for ((count=1; count <= 100; count++))
do
echo "Step ${count}"
$BINDIR/psql -f 20933_2 &
$BINDIR/psql -f 20933_1 &
$BINDIR/psql -f 20933_2 &
$BINDIR/psql -f 20933_2
wait
done

echo "End of test"
