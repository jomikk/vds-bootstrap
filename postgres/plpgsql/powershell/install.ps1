
$PGVERSION=17.2
$PGBINARIES='postgresql-17.2.0-x86_64-pc-windows-msvc'

$PWD=Get-Location

Set-Location $Env:UserProfile

New-Item -Path $Env:UserProfile -Name 'pg.develop\pgsql' -ItemType 'Directory'
New-Item -Path $Env:UserProfile -Name "pg.develop\data\$PGVERSION" -ItemType 'Directory'

Expand-Archive -LiteralPath $Env:UserProfile"\Downloads\$PGBINARIES.zip" -DestinationPath $Env:UserProfile"\pg.develop\pgsql"

Rename-Item -LiteralPath $Env:UserProfile"\pg.develop\pgsql\$PGBINARIES" -NewName $PGVERSION

Set-Location $Env:UserProfile"\pg.develop\pgsql\$PGVERSION\bin"

Set-Content -Path .\def_pass.txt -Value '123456xyZ' -Encoding 'ascii'

.\initdb --pgdata=$Env:UserProfile"\pg.develop\data\$PGVERSION" --locale=ru_RU.utf8 --username='pgdevelop' --auth=md5 --pwfile=def_pass.txt

Set-Location $PWD
