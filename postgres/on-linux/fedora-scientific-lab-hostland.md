
## Getting starter.

Configure of VDS: storage SSD NVMe 60GB, memory 8GB, CPU 4 vCore, bandwidth 250 Mb/s.

Go to [panel](https://panel.hostland.ru/), sign in (or registration) and install OS the Fedora from ISO download by link from next paragraph.

Me preferences:

> Name VDS on panel is **fedora-scientific-lab**.


## Download of ISO.

[Fedora Scientific Lab](https://fedoraproject.org/ru/labs/scientific) 
is site of project open source scientific and numerical tools by linux.

[Live ISO](https://download.fedoraproject.org/pub/alt/releases/41/Labs/x86_64/iso/Fedora-Scientific_KDE-Live-x86_64-41-1.4.iso) 
is a link to the latest dist in ISO.

[Torrent](https://torrent.fedoraproject.org) downloading ISO fedora by p2p. 


## Install of OS.

Add to the panel the Live ISO downloaded by the link. Run a VDS with the Live ISO and install a OS to virtual machine (VDS).

Me preferences by installing:

> Add users: **root** and \<**usrvds**\>  and their secret passwords
> (as example of \<**usrvds**\> used self nickname on github  jomikk or short nickname is jmk)
 
> On localhost vds by hyper-v it is (users, passwords;): root, fedora; \<usrvds\>, \<usrvds\>;


## Setting of OS.

Get and configure network properties for remote access to the VM using the **panel VNC** of hosting VDS.

## Setting of sshd on VDS.

By using **panel VNC** of hosting VDS with login the user \<**usrvds**\>, do it:
```
$ sudo dnf install -y openssh-server
```
```
$ mkdir ~/.ssh
```
Acronym \<vds\> it is hostname or ip address our VDS.

### Checking

Check status sshd on \<vds\> and do started service:
```
$ sudo systemctl status sshd
$ sudo systemctl start sshd
```

Check rights access to keys on <vds>:
```
$ ls -l /etc/ssh/*key
-r-------- 1 root root 227 Jun 4 11:30 ssh_host_ecdsa_key
-r-------- 1 root root 399 Jun 4 11:30 ssh_host_ed25519_key
-r-------- 1 root root 1679 Jun 4 11:30 ssh_host_rsa_key
$
$ ls -l /etc/ssh/*.pub
-rw-r--r-- 1 root root 174 Jun 4 11:30 ssh_host_ecdsa_key.pub
-rw-r--r-- 1 root root 94 Jun 4 11:30 ssh_host_ed25519_key.pub
-rw-r--r-- 1 root root 394 Jun 4 11:30 ssh_host_rsa_key.pub
```


Check fingerprint public key of VDS:
```
$ ssh-keygen -lf /etc/ssh/ssh_host_rsa_key
4096 SHA256:32Pja4+F2+MTdla9cs4ucecThswRQp6a4 ...<as example>... xZ+5sC+Bf0 (RSA)
```

### Editing

Edit  the options of sshd into  */etc/ssh/sshd_config* as:
```
$ su -
Password:
# cd /etc/ssh && nano sshd_config
```
Me preferences by options:

> ```
> LoginGraceTime 2m
> PermitRootLogin no
> MaxAuthTries 2
> MaxSession 2
> 
> ClientAliveInterval 60
> ClientAliveCountMax 20
> ```

Next options is set after setting via public key authentication:

```
PasswordAuthentication no
```

After making the changes, run the following command:
```
$ sudo sshd -t
```
If there are no syntax errors in the file, 
the command will simply exit without displaying any messages.

Once you've changed the contents of */etc/ssh/sshd_config*, 
reload sshd to load your changes:
```
$ sudo systemctl reload sshd.server
$ sudo systemctl restart sshd
```

Use the following command to enable the service to start on boot:

```
$ sudo systemctl enable sshd.service
```

**Note:** See more details - Carla Schroder, Linux Cookbook (O’Reilly),2022, ru, chapter 4, page 126


## Setting of ssh client (host) for Windows.

### Software 

[Folder](..\os\windows\windows-folder-of-apps-by-installation-context.md) of apps 
is ***%LocalAppData%\Programs***


#### 1. w64devkit

The w64devkit is a portable C and C++ development kit for x64 (and x86) Windows.
This is the so-called [pre-built Toolchains](https://www.mingw-w64.org/downloads/) by project of [mingw-w64](https://www.mingw-w64.org/).

[GitHub](https://github.com/skeeto/w64devkit/releases) releases of installation.

Install to ***%LocalAppData%\Programs\w64devkit*** and create into there a folder ***home***.

Sets the HOME environment variable for the shell into *w64devkit.ini*:

```
title = bash[w62devkit@v.%W64DEVKIT%]
home = %W64DEVKIT_HOME%/home
```
Place file a .profile in this directory to do further environment configuration using the shell itself:

```
USR='Username VDS'
VDS='Hostname or ip address VDS'

DEVOPS_GIT_BASH='Full path to script the bash - devops'

alias c='clear'

alias ll="ls -la"

alias vds="ssh -i ~/.ssh/id-postgres-vds ${USR}@${VDS}"

alias deploy1="scp -i ~/.ssh/id-postgres-vds ${DEVOPS_GIT_BASH}/devops ${USR}@${VDS}:~"
alias deploy2="cd ~ && cp ${DEVOPS_GIT_BASH}/devops -t ~ -f && echo 'Overwrite successfully:' && ll | grep -e devops"

cal; date;
```

#### 2. PowerShell

[GitHub](https://github.com/PowerShell/PowerShell/releases/latest) releases of installation.

Install to **%LocalAppData%\Programs\PowerShell**.


#### 3. VSCode

[GitHub](https://github.com/microsoft/vscode/releases/latest) releases of source code.

[Download](https://code.visualstudio.com/download) releases of installation.

Install to **%LocalAppData%\Programs\VSCode**.

VSCode settings are located in the file **%UserProfile%\AppData\Roaming\Code\User\settings.json**:

```json

   "terminal.integrated.scrollback": 5000,

   "terminal.integrated.defaultLocation" : "editor",

   "terminal.integrated.automationProfile.windows": {
        "path": "${env:LocalAppData}\\Programs\\powershell\\7\\pwsh.exe",
        "icon": "terminal-powershell"
   },

    "terminal.integrated.profiles.windows": {
        "Bash.w64devkit": {
            "path": "${env:LocalAppData}\\Programs\\w64devkit\\w64devkit.exe",
            "icon": "terminal-powershell"
      }
   },

   "terminal.integrated.defaultProfile.windows": "Bash.w64devkit",

```
On "terminal-cmd" error by launch ssh.

Terminals can now be created in or moved to the editor area, 
enabling a multi-dimensional grid layout that persists 
and remains visible regardless of panel state.

To use terminals in the editor area, there are several options:

> Create via the **Create Terminal in Editor Area** command.

> Run **Move Terminal into Editor Area** with a terminal focused.
> 
> Select **Move into Editor Area** on the terminal tab context menu.


### SSH  

All actions only on client (host).

Delete old key and connected as:
```
$ ssh-keygen -R <vds>

[-- output --]
# Host <vds> found: line 1
# Host <vds> found: line 2
C:\Users\User/.ssh/known_hosts updated.
Original contents retained as C:\Users\User/.ssh/known_hosts.old
```

If option of */etc/ssh/sshd_config* - PasswordAuthentication set to "yes", then it will work:
```
$ ssh <usrvds>@<vds>

[-- output --]
The authenticity of host '<vds> (<vds>)' can't be established.
ED012345 key fingerprint is SHA256:<keygen>.
This key is not known by any other names.
Are you sure you want to continue connecting (yes/no/[fingerprint])? yes
Warning: Permanently added '<vds>' (ED012345) to the list of known hosts.
<usrvds>@<vds>'s password:

<usrvds>@mail:~$
```

Creating a new RSA key pair with short passphrase, from:
```
$ cd ~/.ssh
```
Create key:
```
$ ssh-keygen -C "postgres vds" -f id-postgres-vds -t rsa -b 4096
```

If will need delete key:
```
$ rm id-postgres-vds*
```

Copy open key to VDS:
```
$ ssh-copy-id -i id-postgres-vds <usrvds>@<vds>
```

or if *sh: ssh-copy-id: not found*
```
$ cat id-postgres-vds.pub | ssh <usrvds>@<vds> "cat >> .ssh/authorized_keys"

$ cat id-pad-postgres-vds.pub | ssh -i ~/.ssh/id-postgres-vds <usrvds>@<vds> "cat >> .ssh/authorized_keys2"
```

***
The Enter to VDS is:
```
$ ssh -i ~/.ssh/id-postgres-vds <usrvds>@<vds>
```
It is alias:
```
$ alias vds="ssh -i ~/.ssh/id-postgres-vds <usrvds>@<vds>"
```

The Upload files to VDS:

```
$ scp -i ~/.ssh/id-postgres-vds <pattern of files to copy on VDS> <usrvds>@<vds>:~/Downloads 
``` 

For example (~ is home directory set into w64devkit):

```
$ scp -i ~/.ssh/id-postgres-vds ~/Downloads/postgresql.log <usrvds>@<vds>:~/Downloads 
```

Set empty prompt:  

```
$ export PS1="$ "
```

## Update of OS.

```
$ sudo dnf upgrade --refresh -y
```

## Development.

For development will use DevOps practices. 
Management by script of busybox style.

[Content](\bash\devops) bash script DevOps.

Deploy from **w64devkit**:
```
$ deploy<version of deploy 1 or 2>
```
```
chmod +rx devops
```

**Note:** It's important: Style end string if style win then error on bash? need style  end string by linux.

### Folder structure.

```
$ devops folder
```
mpg folder, mdp folder, devops folder

Definition name of folder as 17.4b where 'b' - is build version on this pc.

```
$ tree -L 4

[-- output --]
.
├── Desktop
├── Development
│   ├── JetBrains
│   │   ├── CLion
│   │   └── DataGrip
│   ├── Postgres
│   │   ├── 17.4 
│   │   │   ├── Data
│   │   │   ├── Server
│   │   ├── 17.4b  
│   │   │   ├── Data
│   │   │   ├── Server
│   │   └── Upload
│   └── Repo
├── Documents
├── Downloads
│   ├── postgresql-17.2.0-x86_64-unknown-linux-gnu.tar.gz
│   ├── postgresql-17.3.0-x86_64-unknown-linux-gnu.tar.gz
│   └── postgresql-17.4.0-x86_64-unknown-linux-gnu.tar.gz
├── Music
├── Pictures
├── Public
├── Templates
└── Videos
```

### Postgres.

```
$ ./devops
PostgreSQL Management Script

Usage: devops [PG_VERSION] [COMMAND]

Arguments:
  PG_VERSION   Optional: PostgreSQL version in X.Y format (default: 17.4)

Commands:
  v          Version devops script
  folder     Create base folder structure
  
  PostgreSQL ----------------------------------------------
  +          Start PostgreSQL server
  -          Stop PostgreSQL server
  s          Check PostgreSQL status
  r          Restart PostgreSQL server
  init       Initialize new PostgreSQL cluster
  install    Install PostgreSQL binaries
  delete     Delete PostgreSQL binaries
```

**Note:** After install for removed connection do next:

```
$ cd ~/Development/Postgres/<PG_VERSION>/Data
```
```
$ vi postgresql.conf

# Edit to 
listen_addresses = '*'
```

```
$ vi pg_hba.conf

# Edit to
host    all             all              0.0.0.0/0                       md5
```
#### Authenticate to Postgres.

You may wish to read a summary of the ways to authenticate to PostgreSQL.
To answer your question, there are several ways provide a password for password-based authentication:

1. Via the password prompt. Example:
```
$ psql -h uta.biocommons.org -U foo
Password for user foo: 
```
2. In a pgpass file. See libpq-pgpass. Format: ```<host>:<port>:<database>:<user>:<password>```

3. With the PGPASSWORD environment variable. See libpq-envars. Example:
```
export PGPASSWORD=yourpass
psql ...
```
4. In the connection string The password and other options may be specified in the connection string/URI. 
See app-psql. Example: ```psql postgresql://username:password@dbmaster:5433/mydb?sslmode=require```


#### Binaries

[GitHub](https://github.com/theseus-rs/postgresql-binaries/releases) latest releases of installation.


https://github.com/theseus-rs/postgresql-binaries/releases/download/17.2.0/postgresql-17.2.0-x86_64-unknown-linux-gnu.tar.gz


https://linux.die.net/abs-guide/why-shell.html


--> Locale by linux is [language[_territory][.codeset][@modifier]], example - ru_RU.UTF-8 or en_US.UTF-8
--> !!! is not work true --pgdata=~/Development/pg/data/17.2 this folder into ~/Development/pg/srv/17.2/bin !!!


Upload postgres binary package (so-called portable version) by link:

https://www.enterprisedb.com/download-postgresql-binaries

and download different versions of posgres

https://github.com/theseus-rs/postgresql-binaries/releases/tag/16.4.0
https://github.com/theseus-rs/postgresql-binaries/releases/tag/17.0.0

Other release by link: https://github.com/theseus-rs/postgresql-binaries/releases


```
$ dnf install git-all neovim

$ cd ~/Downloads

$ neovim upload.sh

version="17.2.0"

file="postgresql-${version}-x86_64-unknown-linux-gnu.tar.gz"
url="https://github.com/theseus-rs/postgresql-binaries/releases"
upload="${url}/download/${version}/${file}"
tag="${url}/tag/${version}"

curl -Ls -o $file -w $upload $tag

$ chmod +rx upload.sh

$ ./upload.sh
```

### Resource of resetting JetBrains trial period.

```
$ su -
Password:
#
# updatedb
#
# locate -c "*"
546845
#
# locate "*" > locate-db-before-set-trial.txt
#
# wc -l locate-db-before-set-trial.txt
546845 locate-db-before-set-trial.txt
#
# exit
logout
```

```
$ cd ~/Development/JetBrains/Datagrip/<DG_VERSION>/bin
$ ./datagrip.sh
<Launch DG and set trial period of 30 deys...>
```

```
$ su -
Password:
#
# updatedb
#
# locate -c "*"
547306
#
# locate "*" >locate-db-after-set-trial.txt
#
# wc -l locate-db-after-set-trial.txt
547306 locate-db-after-set-trial.txt
#
# cp -f /root/locate-db-*-set-trial.txt /home/<usrvds>/Development/Postgres/Upload
```

Next, need data from files upload to postgres and compare it - actually
make a topological difference of the sets of files before and after set trial.

[Content](..\plpgsql\get-trial-files.sql) sql script.

As a result, need do it:

```
reset_trial() {
  rm -rf ~/.cache/JNA && \
  rm -rf ~/.cache/JetBrains && \
  rm -rf ~/.cache/mozilla/firefox/* && \
  rm -rf ~/.config/JetBrains && \
  rm -rf ~/.local/share/JetBrains &&\
  rm -rf ~/.java &&\
  rm -rf ~/.mozilla/firefox/*
}
```

### Compiling postgres.

[YouTube](https://www.youtube.com/watch?v=T5PnCNs97Po&t=153s) - Postgres database server project sample

#### Checking the necessary toolchain.

```
$ make --version
GNU Make 4.4.1

$ tar --version
tar (GNU tar) 1.35

$ gzip --version
gzip 1.13

$ flex --version
flex 2.6.4

$ bison --version
bison (GNU Bison) 3.8.2

$ perl --version
This is perl 5, version 38, subversion 2 (v5.38.2) built for x86_64-linux-thread-multi
```

#### Installing the necessary toolchain.

```
$ sudo dnf install perl-FindBin
```
Without it perl module error make process.

```
$ make
<stdout process>
../../../src/backend/catalog/genbki.pl error line 20
<stdout process>
```

#### Clone source code from GitHub repository.

```
$ cd ~/Development/Repo/github.com

$ git clone https://github.com/postgres/postgres.git
<stdout process>
```

#### Configure the repository of postgres.

```
$ cd ~/Development/Repo/github.com/postgres

$ git checkout -B "REL_17_STABLE" "origin/REL_17_STABLE"

$ git branch --list
* REL_17_STABLE
  master

$ mkdir build && cd build

$ ./../configure --prefix=/home/<usrvds>/Development/Postgres/<DG_VERSION>/Server --enable-debug
```

You can also add options: ```--without-readline --without-zlib --without-icu``` 

Next, building can be done in two ways: bash and CLion.

#### Build by bash.

```
$ make
<stdout process>

$ make install
```

After executed command ```make install``` binary files server to be location 
into directory which definition by option --prefix.


#### Build by CLion.

1. File > Open and selected folder [build] into postgres
2. Then open window and need do action - Clean project (created background task - updating includes)
3. Tools > Makefile > Change Project root and selected folder [postgres] up one level. Yes done - navigate to code
4. Build > Build Project and wait compile project
5. Build > Build Install and wait install to folder set by configuration step, which definition by option --prefix.

#### Launch and debug.

```
$ devops init
```

```
$ devops +
```

Do connect to init server and executing query:
```sql
select pg_backend_pid();
```

By backend pid do attachment to this process with IDE or other toolchain.

## Example of mathematical formula.

$$
\displaystyle
\left( \sum_{k=1}^n a_k b_k \right)^2
\leq
\left( \sum_{k=1}^n a_k^2 \right)
\left( \sum_{k=1}^n b_k^2 \right)
$$

## Example of colourized bash.

```bast
#!/bin/sh

# Colors for terminal output
RED='\033[0;31m'
GREEN='\033[0;92m'
YELLOW='\033[0;33m'
BLUE='\033[0;94m'
PURPLE='\033[0;95m'
CYAN='\033[1;96m'
WHITE='\033[0;97m'
NC='\033[0m' # No Color

apply() {
    case $applied in
        +)
            echo -e -n "${PURPLE}run ... ${NC}"
            #read
            ./norm.sh
            echo -e -n "${GREEN}done\n${NC}"
            ;;
         ''|*)
            echo -e -n "${RED}break\n${NC}"
            ;;
    esac
}

d() { pwd;}

cd "$(d)/"$1

echo -e "${YELLOW}Path of scan:${WHITE} $(d)/"$1"${NC}"

echo -e "${YELLOW}Content:${NC}"

ls -l

echo -e "${YELLOW}SQL Statment:${NC}"


echo -e -n "${YELLOW}Can this be applied? (Enter ${WHITE}+${YELLOW} if <<yes>>, ohter press enter to exit): ${NC}"
read applied
apply
echo -e "${WHITE}| ----- ----- ----- ----- ----- ----- ----- |${NC}"
```

### Linux command

Locale by linux is [language[_territory][.codeset][@modifier]], example - ru_RU.UTF-8 or en_US.UTF-8

The printenv command displays the current environment variables.

You can use printenv to list all your current Linux environment 
variables by running the command without any options or parameters.

Чтобы скачать сайт целиком с помощью wget нужно выполнить команду:
wget -r -k -l 7 -p -E -nc http://site.com/

-r — указывает на то, что нужно рекурсивно переходить по ссылкам на сайте, чтобы скачивать страницы.
-k — используется для того, чтобы wget преобразовал все ссылки в скаченных файлах таким образом, чтобы по ним можно было переходить на локальном компьютере (в автономном режиме).
-p — указывает на то, что нужно загрузить все файлы, которые требуются для отображения страниц (изображения, css и т.д.).
-l — определяет максимальную глубину вложенности страниц, которые wget должен скачать (по умолчанию значение равно 5, в примере мы установили 7). В большинстве случаев сайты имеют страницы с большой степенью вложенности и wget может просто «закопаться», скачивая новые страницы. Чтобы этого не произошло можно использовать параметр -l.
-E — добавлять к загруженным файлам расширение .html.
-nc — при использовании данного параметра существующие файлы не будут перезаписаны. Это удобно, когда нужно продолжить загрузку сайта, прерванную в предыдущий раз.

### Postgres pl/pgsql.
```sql
drop table cast_text; 

create table cast_text(
      spaces_text text,
   no_spaces_text text generated always 
                       as (regexp_replace(spaces_text, '>\s*<', '><', 'g')) stored
);

insert 
  into cast_text(spaces_text) 
values (
        '<foo><bar><baz boo="1">hogehoge</baz>  </bar> </foo>'
       );

select * from cast_text;
```

SELECT pg_catalog.pg_get_functiondef(pg_proc.oid)
FROM pg_proc


pg_isready
pg_isready — check connected with postgres.

--pgdata - need absolute path.

Take a look at [System.Text.Encoding]::Default, I believe it is used as "default".
E.g. in my case:

/> [System.Text.Encoding]::Default.EncodingName

In Windows 10, you can use the International Settings PowerShell cmdlets to change the language on a running Windows installation.


Open a Windows PowerShell prompt.
Display the locale information:
/> Get-WinSystemLocale
Set the locale for the region and language, for example, to Japanese:
/> Set-WinSystemLocale ja-JP
