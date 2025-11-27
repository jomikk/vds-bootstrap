#!/bin/bash

cd /home/jomikk/github.com/postgres/postgres
pwd
make -s -C  contrib/postgres_fdw check || :