

REPO=~/Development/Repo
HUB=github.com
PROJECT=postgres/postgres

# Автоматическое определение текущего Makefile
# THIS_MAKEFILE := $(lastword $(MAKEFILE_LIST))
# MAKEFILE_DIR := $(dir $(abspath $(THIS_MAKEFILE)))

.PHONY: repo clone tag grep


tag:
	git -C $(REPO)/$(HUB)/$(PROJECT) --no-pager tag -n

grep-%:
	echo "$(lastword $(MAKEFILE_LIST))"
	@$(MAKE) -f jomikk.mk -s tag | grep '$*'

clone: repo
	git clone git@$(HUB):$(PROJECT).git $(REPO)/$(HUB)/$(PROJECT)

#	jomikk@fedora:makefiles$ make -f jomikk.mk -s
#	REPO: ~/Development/Repo
#	fatal: destination path '/home/jomikk/Development/Repo/github.com/postgres/postgres' already exists and is not an empty directory.
#	make: *** [jomikk.mk:10: clone] Error 128
#	jomikk@fedora:makefiles$ REPO=~/ make -f jomikk.mk -s -e
#	REPO: /home/jomikk/
#	Cloning into '/home/jomikk//github.com/postgres/postgres'...
#	remote: Enumerating objects: 1083884, done.
#	remote: Counting objects: 100% (277/277), done.
#	remote: Compressing objects: 100% (113/113), done.
#	remote: Total 1083884 (delta 211), reused 164 (delta 164), pack-reused 1083607 (from 3)
#	Receiving objects: 100% (1083884/1083884), 667.08 MiB | 8.69 MiB/s, done.
#	Resolving deltas: 100% (900834/900834), done.
#	jomikk@fedora:makefiles$ REPO=~ make -f jomikk.mk -s -e
#	REPO: /home/jomikk
#	fatal: destination path '/home/jomikk/github.com/postgres/postgres' already exists and is not an empty directory.
#	make: *** [jomikk.mk:10: clone] Error 128
#	jomikk@fedora:makefiles$
#	jomikk@fedora:makefiles$ REPO=. make -f jomikk.mk -s -e
# Удобно в мэйкфайле поставить директорию и подавать текущую директорию как короткую команду REPO=. с ключом -e

repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)
#	cd $(REPO)
# help:
# Так отработает, если это правило будет стоять первым
# $ REPO=~/ make -f jomikk.mk -s
# REPO: ~/Development/Repo/
# $ REPO=~/ make -f jomikk.mk -s -e
# REPO: /home/jomikk/
# $ REPO=~/not-exist make -f jomikk.mk -s -e
# REPO: /home/jomikk/not-exist
# make: *** [jomikk.mk:9: repo] Error 1




