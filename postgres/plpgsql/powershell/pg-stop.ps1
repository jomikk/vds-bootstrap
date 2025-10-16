
$PGVERSION=17.2

$PWD=Get-Location

Set-Location $Env:UserProfile"\pg.develop\pgsql\$PGVERSION\bin"

.\pg_ctl stop --pgdata=$Env:UserProfile"\pg.develop\data\$PGVERSION"

Set-Location $PWD
