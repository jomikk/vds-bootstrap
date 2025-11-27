

# err: make -s reset configure go-check REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
# ok: make -s reset configure go-check REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'

# err
# make -f test.mk test1
# make -f test.mk test1 --debug=mk | tee output_test1_err.txt

test1:
	make -f Makefile -j$(nproc) -C ~/github.com/postgres/postgres/contrib/postgres_fdw check

# cp -f ./Makefile.global.patch ~/github.com/postgres/postgres/src/
# git -C ~/github.com/postgres/postgres apply --check src/Makefile.global.patch
# git -C ~/github.com/postgres/postgres apply src/Makefile.global.patch

# ok
# make -f test.mk test1

# Revision 3b8f6e75f3c8c6d192621f21624cc8cee04ec3cb
# Fix partial-build problems introduced by having more generated headers.
# Commit 372728b0d created some problems for usages like building a subdirectory without having first done "make all" at the top level,
# or for proceeding directly to "make install" without "make all".
# The only reasonably clean way to fix this seems to be to force the submake-generated-headers rule to fire in *any* "make all" or "make install"
# command anywhere in the tree. To avoid lots of redundant work, as well as parallel make jobs possibly clobbering each others' output,
# we still need to be sure that the rule fires only once in a recursive build. For that,
# adopt the same MAKELEVEL hack previously used for "temp-install". But try to document it a bit better.
#  The submake-errcodes mechanism previously used in src/port/ and src/common/ is subsumed by this, so we can get rid of those special cases.
#  It was inadequate for src/common/ anyway after the aforesaid commit, and it always risked parallel attempts to build errcodes.h.
#  Discussion: https://postgr.es/m/E1f5FAB-0006LU-MB@gemulon.postgresql.org

# 28276(4) kanarreyka schetchik

# OR ...
# add to ../../src/Makefile.global into gaol - ubmake-generated-headers:

submake-generated-headers-add:
	@echo $@" : List mk: $(words $(MAKEFILE_LIST)), level: $(MAKELEVEL)"
	@echo "Loading order:"
	@$(foreach n,$(shell seq 1 $(words $(MAKEFILE_LIST))), echo "$(n). $(word $(n),$(MAKEFILE_LIST))";)
ifndef NO_GENERATED_HEADERS
ifeq ($(MAKELEVEL),0)
	$(MAKE) -C $(top_builddir)/src/backend generated-headers
endif
ifeq ($(MAKELEVEL),1)
	$(MAKE) -C $(top_builddir)/src/backend generated-headers
endif
endif

temp-install-add: | submake-generated-headers-add
	@echo $@" : List mk: $(words $(MAKEFILE_LIST)), level: $(MAKELEVEL)"
	@echo "Loading order:"
	@$(foreach n,$(shell seq 1 $(words $(MAKEFILE_LIST))), echo "$(n). $(word $(n),$(MAKEFILE_LIST))";)
ifndef NO_TEMP_INSTALL
ifneq ($(abs_top_builddir),)
ifeq ($(MAKELEVEL),0)
	rm -rf '$(abs_top_builddir)'/tmp_install
	$(MKDIR_P) '$(abs_top_builddir)'/tmp_install/log
	$(MAKE) -C '$(top_builddir)' DESTDIR='$(abs_top_builddir)'/tmp_install install >'$(abs_top_builddir)'/tmp_install/log/install.log 2>&1
	$(MAKE) -j1 $(if $(CHECKPREP_TOP),-C $(CHECKPREP_TOP),) checkprep >>'$(abs_top_builddir)'/tmp_install/log/install.log 2>&1

	$(with_temp_install) initdb --auth trust --no-sync --no-instructions --lc-messages=C --no-clean '$(abs_top_builddir)'/tmp_install/initdb-template >>'$(abs_top_builddir)'/tmp_install/log/initdb-template.log 2>&1
endif
ifeq ($(MAKELEVEL),1)
	rm -rf '$(abs_top_builddir)'/tmp_install
	$(MKDIR_P) '$(abs_top_builddir)'/tmp_install/log
	$(MAKE) -C '$(top_builddir)' DESTDIR='$(abs_top_builddir)'/tmp_install install >'$(abs_top_builddir)'/tmp_install/log/install.log 2>&1
	$(MAKE) -j1 $(if $(CHECKPREP_TOP),-C $(CHECKPREP_TOP),) checkprep >>'$(abs_top_builddir)'/tmp_install/log/install.log 2>&1

	$(with_temp_install) initdb --auth trust --no-sync --no-instructions --lc-messages=C --no-clean '$(abs_top_builddir)'/tmp_install/initdb-template >>'$(abs_top_builddir)'/tmp_install/log/initdb-template.log 2>&1
endif
endif
endif

# make -f test.mk test1 --debug=mk | tee output_test1_ok.txt
# done - ok


