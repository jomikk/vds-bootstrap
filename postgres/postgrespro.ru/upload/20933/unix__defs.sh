#!/bin/bash

#PREFIX="/home/kovdb/builds/postgrespro"
#PREFIX="/home/kovdb/builds/ziva777/postgres"
#PREFIX="/home/kovdb/18574/18574-ent-master"
#PREFIX="/home/kovdb/18976/18976-ent-17"
#PREFIX="/home/kovdb/18887/18887-std-18"
#PREFIX="/home/kovdb/19108/19108-ent-18"
#PREFIX="/home/kovdb/19124/19124-ent-18"
#PREFIX="/home/kovdb/19291/PGPROEE9_6"
#PREFIX="/home/kovdb/18666/18666-ent-18"
#PREFIX="/home/kovdb/18606/18606-std-17"
#PREFIX="/home/kovdb/19468/19468-ent-17"
#PREFIX="/home/kovdb/19468/19468-ent-master"
#PREFIX="/home/kovdb/19651/19651-ent-18"
#PREFIX="/home/kovdb/19534/19534-ent-18"
#PREFIX="/home/kovdb/20055/20055-ent-master"
#PREFIX="/home/kovdb/20270/20270-ent-master"
#PREFIX="/home/kovdb/20484/ent-16"
#PREFIX="/home/kovdb/20484/20484-std-15.20"
#PREFIX="/home/kovdb/20270/20270-ent-18.6"
#PREFIX="/home/kovdb/20459/20459-ent-19.1"
#PREFIX="/home/kovdb/20484_1/postgrespro"
#PREFIX="/home/kovdb/20296/20296-ent-19.1"
#PREFIX="/home/kovdb/20740/20740-ent-17"
#PREFIX="/home/kovdb/20740/ent-17"
#PREFIX="/home/kovdb/20065/20065-ent-19.1"
#PREFIX="/home/kovdb/20887/20887-ent-18"
PREFIX="/home/kovdb/21128/21128-ent-18.7"

#DATADIR="/home/kovdb/builds/postgrespro16/contrib/pgpro_autopart/tmp_check/t_001_parallel_inserts_node_data/pgdata"
DATADIR=$PREFIX/test1
REPDATADIR=$PREFIX/test_rep
BINDIR=$PREFIX/install/bin
LOGFILE=$DATADIR/logfile.log
RGDATADIR=$PREFIX/src/test/regress/tmp_check/data
#DBNAME=test
DBNAME=kovdb
#DBNAME=postgres
UNAME=kovdb
#UNAME=postgres
#UNAME=test
export PGUSER=$UNAME

PATH=$BINDIR:/usr/bin:$PATH

DATADIR1=$DATADIR
DATADIR2=$PREFIX/test2
DATADIR3=$PREFIX/test3

PORT1=5432
PORT2=5433
PORT3=5434

MTM_COUNT=2
