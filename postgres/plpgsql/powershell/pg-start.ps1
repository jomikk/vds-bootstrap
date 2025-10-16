
$PGVERSION=17.2
$PGPORT=5017

$PWD=Get-Location

Set-Location $Env:UserProfile"\pg.develop\pgsql\$PGVERSION\bin"

.\pg_ctl start --pgdata=$Env:UserProfile"\pg.develop\data\$PGVERSION" --timeout=120 --options="-h localhost -p $PGPORT"

Set-Location $PWD