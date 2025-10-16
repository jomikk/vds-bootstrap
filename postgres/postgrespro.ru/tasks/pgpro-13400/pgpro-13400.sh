echo '' > pg.log

echo '[Start] init object db ...'

./psql -U test -d postgres -p 51175 -f pgpro-13400.init.sql -q -o /dev/null &

wait # Скрипт остановится здесь, пока pgpro-13400.init.sql не завершатся

echo '[Ok] init object db'

echo '[Start] test ...'

for i in {1..200}; do
    ./psql -U test -d postgres -p 51175 -f pgpro-13400.sql -q -o /dev/null &

    echo "pid[$!] ... $(date)"

    ./psql -U test -d postgres -p 51175 -f pgpro-13400.d2.sql -q -o /dev/null &

    echo "pid[$!] ... $(date)"
done

wait

echo '[Ok] test'
