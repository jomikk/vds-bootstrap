#!/bin/sh
#
# Copyright (c) 2017-2022, Postgres Professional
#
if [ -z "$2" -o "$1" = "-h" -o "$1" = "--help" ]; then
	echo "Usage: $0 postgres options" >&2
	exit 1
fi
# If SRC is not defined i te environment, try to find out it
# from the script location
if  [ -z "$SRC" ]; then
case "$0" in
*/*)
	mypath="$(realpath "$0")"
	;;

*)
    mypath="$(command -v "$0")"
	;;
esac
mydir="$(dirname "$mypath")"
case "$mydir" in
*/.ci)
	SRC="$(dirname "$mydir")"
	;;
*)
	echo "couldn't find out top of Postres source tree" 2>&1
	;;
esac	
fi

if [ -z "$BIN" ]; then
	PG_CTL="$(command -v pg_ctl)"
	if [ -z "$PG_CTL" ]; then
		echo "Couldn't find pg_ctl in PATH" >&2
		echo "Either add desired postgres installation bin directory " >&2
		echo "To the PATH or set BIN einvironment variable" >&2
		exit 1
	fi
	BIN="$(realpath "$(dirname "$PG_CTL")")"
else
	if [ ! -x "$BIN/postgres" ]; then
		echo "Couldn't find postgres in $BIN" >&2
		exit 1
	fi
fi

if  [  ! -r "$SRC/src/tools/valgrind.supp" ]; then
	 echo "Expected script to be located in the .ci subdir of the" >&2
	 echo "top of postgres source directory" >&2
	 echo "If you need to start from other place, set SRC env var" >&2
	 echo "pointing to top of postgres source tree" >&2
	 exit 1
fi

echo "args : $@"
# valgrind options (version 3.18.1, sorted alphabetically):
# --error-limit=no|yes      stop showing new errors if too many? [yes]
# --error-markers=<begin>,<end> add lines with begin/end markers before/after
#                           each error output in plain text mode [none]
# --gen-suppressions=no|yes|all print suppressions for errors? [no]
# --leak-check=no|summary|full search for memory leaks at exit?  [summary]
# --num-callers=<number>    show <number> callers in stack traces [12]
# -q --quiet                run silently; only print error msgs
# --read-var-info=yes|no    read debug info on stack and global variables
#                           and use it to print better error messages in
#                           tools that make use of it (Memcheck, Helgrind,
#                           DRD) [no]
# --suppressions=<filename> suppress errors described in <filename>
# --trace-children=no|yes   Valgrind-ise child processes (follow execve)? [no]
# --track-origins=no|yes           show origins of undefined values? [no]
exec valgrind \
--error-limit=no \
--error-markers=VALGRINDERROR-BEGIN,VALGRINDERROR-END \
--gen-suppressions=all \
--leak-check=no \
--num-callers=50 \
--quiet \
--read-var-info=yes \
--suppressions="$SRC/src/tools/valgrind.supp" \
--trace-children=yes \
--track-origins=yes \
$BIN/postgres "$@"
