
### Posgres Professional

В компании Postges Professional используется единообразная схема
пакетировочных файлов, позволяющая с минимальным дублированием кода
собирать RPM и DEB пакеты для многих разных дистрибутивов Linux.

[Стандартные сборочные файлы Posgres Professional](https://git.postgrespro.ru/pgpro-pkg/makefiles)


### Linux kernel

```bash
cd && cd Development/Repo/github.com/ && git clone git@github.com:torvalds/linux.git ./torvalds/linux
```
```terminaloutput
Thu Oct 30 02:54:14 PM MSK 2025

Cloning into '.torvalds/linux'...
remote: Enumerating objects: 11152741, done.
remote: Total 11152741 (delta 0), reused 0 (delta 0), pack-reused 11152741 (from 1)
Receiving objects: 100% (11152741/11152741), 5.44 GiB | 1.37 MiB/s, done.
Resolving deltas: 100% (9080917/9080917), done.
Updating files: 100% (91156/91156), done.

Thu Oct 30 04:05:26 PM MSK 2025
```

```bash
cd && cd Development/Repo/github.com/torvalds/linux && make help
```
```terminaloutput
Cleaning targets:
  clean           - Remove most generated files but keep the config and
                    enough build support to build external modules
  mrproper        - Remove all generated files + config + various backup files
  distclean       - mrproper + remove editor backup and patch files

Configuration targets:
  config          - Update current config utilising a line-oriented program
  nconfig         - Update current config utilising a ncurses menu based program
  menuconfig      - Update current config utilising a menu based program
  xconfig         - Update current config utilising a Qt based front-end
  gconfig         - Update current config utilising a GTK+ based front-end
  oldconfig       - Update current config utilising a provided .config as base
  localmodconfig  - Update current config disabling modules not loaded
                    except those preserved by LMC_KEEP environment variable
  localyesconfig  - Update current config converting local mods to core
                    except those preserved by LMC_KEEP environment variable
  defconfig       - New config with default from ARCH supplied defconfig
```

