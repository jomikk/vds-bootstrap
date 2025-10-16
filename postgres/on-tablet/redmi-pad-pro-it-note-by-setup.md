#### 1. Termux
Termux - a terminal emulator application for Android OS extendible by variety of packages.
Termux from Google Play is more safe and therefore more customized or restricted in rights.

Description:
> [Site](https://groups.io/g/termux-dev)
> [Repo](https://github.com/termux/termux-app)
> [Releases](https://github.com/termux/termux-app/releases)

Need get latest universal version of termux, example:
https://github.com/termux/termux-app/releases/download/v0.118.1/termux-app_v0.118.1+github-debug_universal.apk

#### 2. Termux install
Install **termux-app_v0.118.1+github-debug_universal.apk** and run app.

#### 3. Termux update packages
Launch termux command to change repository to your region, for example to European
```
termux-change-repo
```
then launch update and upgrade packages of termux 
```
pkg update && pkg upgrade -y
```

#### 4. Termux add packages
Description packages:
> [clang](https://github.com/llvm/llvm-project/tree/main/clang) - is a project provides a language front-end and tooling infrastructure for languages in the C language family for the LLVM project.
> 
> [git](https://git-scm.com/) - is a free and open source distributed version control system.
> 
> [neovim](https://github.com/neovim/neovim) - 
> 
> [curl](https://github.com/curl/curl) - is a command-line tool for transferring data specified with URL syntax.
> 
> [ncurses-utils](https://manpages.opensuse.org/Tumbleweed/ncurses-utils/index.html) - [ru](https://habr.com/ru/articles/778040/), [en](https://invisible-island.net/ncurses/announce.html)
> [zip](https://www.7-zip.org/) - 

```
pkg install clang -y
```

```
pkg install git neovim -y
```

```
pkg install curl ncurses-utils zip -y
```
try sometime one command:
```
pkg install clang git neovim curl ncurses-utils zip -y
```

#### 5. Access to internal and external storage 
```
termux-setup-storage
```
as a result, the folder ~/storage will append to home directory.

Check, what folder storage/shared/ is mount to internal storage device.
```
ls -la storage/shared/
```
An external device, such as an SD card, accessed by parent folder for a folder Android on external device.
For example: 
```
/storage/9C33-6BBD
```
Create alias:
```
cd ~/storege && ln -s /storage/9C33-6BBD sdcard
```
Data of external device access by alias
```
ls -la ~/storage/sdcard/
```

#### 6. Postgres

```
pkg install postgresql
```

```
mkdir pgdata
```

```
initdb -D ~/pgdata 
```

```
pg_ctl status -D ~/pgdata
```

```
pg_ctl start -D ~/pgdata
```

```
psql --port=5432 --username=u0_a305 --dbname=postgres
```

```
pg_ctl stop -D ~/pgdata
```

SQL Client on android:
https://apkpure.com/sql-client/de.mxapplications.sqlclient/download/1.1.0

#### ubuntu by andronix

1. Install ubuntu 22

By https://birdsintech.blogspot.com/2023/09/how-to-fix-signal-9-error-in-termux.html
~ $ pkg install android-tools
On debaging by USB
On debaging by wireless 


~ $
~ $
~ $ adb pair 192.168.1.121:39113                           Enter pairing code: 285138
Successfully paired to 192.168.1.121:39113 [guid=adb-41b0fe81-Kv4QMD]
~ $ adb connect 192.168.1.121:46279                        connected to 192.168.1.121:46279
~ $ adb shell "/system/bin/device_config set_sync_disabled_for_tests persistent"
~ $
~ $
~ $ adb shell "/system/bin/device_config put activity_manager max_phantom_processes 2147483647"
~ $
~ $ adb shell settings put global settings_enable_monitor_phantom_procs false
~ $

Before instal it is ubuntu xfse missing termux icons:
apt install greybird-gtk-theme gtk2-engines-murrine gtk2-engines-pixbuf xubuntu-icon-theme

1. Download dbeaver packag for aarch architecture aud untar and run dbeaver.

apt install unzip
https://github.com/JetBrains/JetBrainsMono
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/JetBrains/JetBrainsMono/master/install_manual.sh)"


2. Pg

apt install -y postgresql-common
/usr/share/postgresql-common/pgdg/apt.postgresql.org.sh

apt install postgresql-17

Postgres install into /usr/lib/postgresql/17/bin

Create user of ubuntu

useradd -s pttest -p 123456 pgtest

mkdir /home/pgtest

mkdir /home/pgtest/pgdata
root@localhost:~# mkdir /home/pgtest
root@localhost:~# su pgtest
$
$ pwd
/root
$
$ bash
pgtest@localhost:~$ ln -s /usr/lib/postgresql/17/bin pg 
pgtest@localhost:~$ cd pg 
pgtest@localhost:~/pg$ export LANGUAGE=en_US.UTF-8
pgtest@localhost:~/pg$ export LANG=en_US.UTF-8
pgtest@localhost:~/pg$ export LC_ALL=en_US.UTF-8
pgtest@localhost:~/pg$ locale-gen en_US.UTF-8
pgtest@localhost:~/pg$
pgtest@localhost:~/pg$ ./initdb -D /home/pgtest/pgdata
...
2025-03-02 22:50:45.022 MSK [911] DETAIL:  Failed system call was shmget(key=131743, size=56, 03600).
...
root@localhost:~# nano /etc/99-sysctl.conf
root@localhost:~# sysctl -p



#### x11

Termux:X11 requires Android 8 or later. It consists of an Android app and a companion termux package, and you must install both.

The Android app is available via the nightly release tag of this repository. Download and install the app-$ARCHITECTURE-debug.apk matching your device's CPU architecture. (You can choose app-universal-debug.apk if you are not sure which architecture to pick, and it'll use a few extra MB of storage.)

The companion termux package is available from the termux graphical repository. You can ensure it's enabled and install this package with pkg i x11-repo && pkg i termux-x11-nightly. If you need to, you can also download a .deb or *.tar.xz from the same nightly release tag as above.

```
pkg i x11-repo && pkg i termux-x11-nightly
```


Finally, most people will want to use a desktop environment with Termux:X11. If you don't know what that means or don't know which one to pick, run pkg i xfce (also from x11-repo) to install a good one to start with. The rest of these instructions will assume that your goal is to run an XFCE desktop, or that you can modify the instructions as you follow them for your actual goal.
```
pkg i xfce
```

Running Graphical Applications
You can start your desired graphical application by doing:
```
termux-x11 :1 -xstartup "dbus-launch --exit-with-session xfce4-session"
```

or

~ $ termux-x11 :1 &
~ $ env DISPLAY=:1 dbus-launch --exit-with-session xfce4-session
You may replace xfce4-session if you use other than Xfce

dbus-launch does not work for some users so you can start session with

~ $ termux-x11 :1 -xstartup "xfce4-session"
Also you can do

export TERMUX_X11_XSTARTUP="xfce4-session"
termux-x11 :1
In this case you can same TERMUX_X11_XSTARTUP somewhere in .bashrc or other script and not type it every time you invoke termux-x11.

If you're done using Termux:X11 just simply exit it through it's notification drawer by expanding the Termux:X11 notification then "Exit" But you should pay attention that termux-x11 command is still running and can not be killed this way.

For some reason some devices output only black screen with cursor instead of normal output so you should pass -legacy-drawing option.

~ $ termux-x11 :1 -legacy-drawing -xstartup "xfce4-session"
For some reason some devices show screen with swapped colours, in this case you should pass -force-bgra option.

~ $ termux-x11 :1 -force-bgra -xstartup "xfce4-session"


pkg search firefox
pkg i firefox
pkg i openjdk-21
pkg search java
pkg i dex2jar dx ecj -y
pkg search bsdtar
pkg i bsdtar
   

bsdtar -xpf dbeaver-ce-24.3.5-linux.gtk.aarch64-nojdk.tar.gz -C ~/dbeaver
export PATH=~/dbeaver:$PATH
export JAVA_HOME=~/

#### NvChad
NvChad - Blazing fast Neovim config providing solid defaults and a beautiful UI. Enhance your Neovim workflow.

Description:
> [Site](https://nvchad.com)
> [Repo](https://github.com/NvChad)
> [Quickstart](https://nvchad.com/docs/quickstart/install)
> Pre-requisites:
> >[Neovim 0.10](https://github.com/neovim/neovim/releases/tag/v0.10.0)
> >[Nerd Font](https://www.nerdfonts.com/) as your terminal font.
> >Make sure the nerd font you set doesn't end with Mono to prevent small icons.
> >Example : JetbrainsMono Nerd Font and not JetbrainsMono Nerd Font Mono

```
git clone https://github.com/NvChad/starter ~/.config/nvim && nvim
```

Set themes .config/nvim/lua/chadrc.lua as param by name *.lua from https://github.com/NvChad/base46/tree/v3.0/lua/base46/themes



#### Font
Nerd Font - Iconic font aggregator, collection, and patcher. 3600+ icons, 50+ patched fonts: Hack, Source Code Pro, more. Nerd Fonts is a project that patches developer targeted fonts with a high number of glyphs (icons). Specifically to add a high number of extra glyphs from popular 'iconic fonts' such as Font Awesome, Devicons, Octicons, and others.

Description:
> [Nerd Font](https://www.nerdfonts.com/)
> [Repo](https://github.com/ryanoasis/nerd-fonts)

The commands below help to download the font file(s) (i.e. .ttf or .otf) or archives of font files.

Release Archive Download
Best option if you want an archive or complete font family of variations (Bold, Italic, etc.).
Fonts are available for download as packages in the latest release A nice overview is on the Nerd Font site (but misses the more compact xv archives).
If you want download the latest release of a given font inside a script you can use (replace "JetBrainsMono" with your font):

```
curl -OL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
```

Option 6: Ad Hoc Curl Download
Option if you want to use the curl command or for use in scripts.

Note: Will not work to get newer fonts as they are not inside the repo anymore.

Linux
mkdir -p ~/.local/share/fonts
cd ~/.local/share/fonts && curl -fLO https://github.com/ryanoasis/nerd-fonts/raw/HEAD/patched-fonts/DroidSansMono/DroidSansMNerdFont-Regular.otf
Note: deprecated alternative paths: ~/.fonts

```
curl -fLO https://github.com/ryanoasis/nerd-fonts/raw/HEAD/patched-fonts/DroidSansMono/DroidSansMNerdFont-Regular.otf
```



These must be installed on operation system.

```
curl -fsSL https://raw.githubusercontent.com/arnavgr/termux-nf/main/install.sh | bash
```



Description:
> [Repo](https://github.com/arnavgr/termux-nf)


checking access of fonts
```
getnf
```
or for linux
```
curl -fsSL https://raw.githubusercontent.com/getnf/getnf/main/install.sh | bash
```
if your output
```
~ $ getnf
List of Installed Fonts:
1.*
```
need loaded font for install into termux by util - getnf
```
curl -fLO https://github.com/ryanoasis/nerd-fonts/raw/HEAD/patched-fonts/DroidSansMono/DroidSansMNerdFont-Regular.otf
```
then output **getnf**
```
~ $ getnf
List of Installed Fonts:
1. DroidSansMNerdFont-Regular.otf
```
and choose 1
add more
```
curl -OL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
```

#### base.lua

Before install NvChad created file - base.lua
```
cd ~/.config/nvim && touch base.lua (example: https://gist.github.com/Andrey0189/757f4e0af2e285cc15e58a58f647dbf6)
```
Add content into ~/.config/nvim
```lua
-- init.lua
require("base")
```
And content into ~/.config/nvim/lua/jomikk/
```lua
-- base.lua

-- Кодировка UTF-8
vim.opt.encoding=utf8

-- Игнорировать регистр при поиске
vim.opt.ignorecase=true

-- Не игнорировать регистр, если в паттерне есть большие буквы
vim.opt.smartcase=true

-- Подсвечивать найденный паттерн
vim.opt.hlsearch=true

-- Интерактивный поиск
vim.opt.incsearch=true

-- Размер табов - 2
vim.opt.tabstop=2
vim.opt.softtabstop=2
vim.opt.shiftwidth=2

-- Превратить табы в пробелы
vim.opt.expandtab=true

-- Таб перед строкой будет вставлять количество пробелов определённое в shiftwidth
vim.opt.smarttab=true

-- Копировать отступ на новой строке
vim.opt.autoindent=true
vim.opt.smartindent=true

-- Показывать номера строк
vim.opt.number=true

-- Относительные номера строк
vim.opt.relativenumber=true

-- Автокомплиты в командной строке
vim.opt.wildmode=longest,list

```


#### Vim-Plug
A minimalist Vim plugin manager.

Description:
> [Repo](https://github.com/junegunn/vim-plug)






Pluguins for work with sql
```
https://github.com/tpope/vim-dadbod
```

```
https://github.com/kristijanhusak/vim-dadbod-ui
```

```
:DBUIAddConnection
postgres://u0_a305@localhost:5432/postgres
```

```
https://github.com/Xemptuous/sqlua.nvim
```

```
:SQLua <dbname(s)> - launches the SQLua UI with the listed DB's
:SQLuaExecute - (executed by keybind in buffer) executes the buffer (in normal mode) or selection (in a visual mode)
:SQLuaAddConnection - prompts the user to add a connection to the connections file

The url should follow standard jdbc url format: rdbms://[user][:password]@[host][:port][/db][?args*] 
The url will be parsed to be used with the appropriate CLI command through args as necessary.

postgres://u0_a305@localhost:5432/postgres
```




#### Neovim

Mode command:
```lua
:lua print('hello lua from nvim')
```
Output to nvim line command:
```txt
hello lua from nvim
```


#### Links

https://github.com/termux/termux-app/wiki/Termux-Libraries
https://habr.com/ru/companies/nexign/articles/786512/
https://github.com/JetBrains/JetBrainsMono


select version();


select * 
  from pg_class;


history
    1  termux-change-repo
    2  pkg update && pkg upgrade -y
    pkg install clang
    3  pkg install git neovim -y
    4  git clone https://github.com/NvChad/starter ~/.config/nvim && nvim
    5  pkg install curl ncurses-utils zip
    6  curl -fsSL https://raw.githubusercontent.com/arnavgr/termux-nf/main/install.sh | bash
cd ~/.local/share/fonts && curl -fLO https://github.com/ryanoasis/nerd-fonts/raw/HEAD/patched-fonts/DroidSansMono/DroidSansMNerdFont-Regular.otf
    7  getnf
    8  clear
    9  getnf
   10  nvim
   11  setnf
   12  setnf -l
   13  getnf -l
   14  curl -fsSL https://raw.githubusercontent.com/getnf/getnf/main/install.sh | bash -s -- --tag=v0.2.0
   15  getnf -l
   16  curl -fsSL https://raw.githubusercontent.com/getnf/getnf/main/install.sh | bash
   17  getnf -l
   18  history