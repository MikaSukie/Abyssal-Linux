SHELL=/bin/bash

V=0.40.1
BUILDTOOLVER ?= $(V)


TOOLS = artools
SYSCONFDIR = /etc
PREFIX = /usr/local
LIBDIR = $(PREFIX)/share/$(TOOLS)/lib
DATADIR = $(PREFIX)/share/$(TOOLS)
BUILDDIR = build

rwildcard=$(foreach d,$(wildcard $(1:=/*)),$(call rwildcard,$d,$2) $(filter $(subst *,%,$2),$d))

BINPROGS_SRC_BASE = $(wildcard src/base/*.in)
BINPROGS_BASE = $(addprefix $(BUILDDIR)/,$(patsubst src/base/%,bin/%,$(patsubst %.in,%,$(BINPROGS_SRC_BASE))))
BINPROGS_SRC_ISO = $(wildcard src/iso/*.in)
BINPROGS_ISO = $(addprefix $(BUILDDIR)/,$(patsubst src/iso/%,bin/%,$(patsubst %.in,%,$(BINPROGS_SRC_ISO))))

LIBRARY_SRC_BASE = $(call rwildcard,src/lib/base,*.sh)
LIBRARY_BASE = $(addprefix $(BUILDDIR)/,$(patsubst src/%,%,$(patsubst %.in,%,$(LIBRARY_SRC_BASE))))
LIBRARY_SRC_ISO = $(call rwildcard,src/lib/iso,*.sh)
LIBRARY_ISO = $(addprefix $(BUILDDIR)/,$(patsubst src/%,%,$(patsubst %.in,%,$(LIBRARY_SRC_ISO))))

PACMAN_CONFIGS=$(wildcard config/pacman/*)

TOOLS_CONFIGS_ISO=$(wildcard config/conf/*iso*)


all: binprogs_base binprogs_iso library_base library_iso conf_base conf_iso
binprogs_base: $(BINPROGS_BASE)
binprogs_iso: $(BINPROGS_ISO)
library_base: $(LIBRARY_BASE)
library_iso: $(LIBRARY_ISO)

edit = sed -e "s|@datadir[@]|$(DATADIR)|g" \
	-e "s|@libdir[@]|$(LIBDIR)|g" \
	-e "s|@sysconfdir[@]|$(SYSCONFDIR)|g" \
	-e "s|@buildtool[@]|$(TOOLS)|g" \
	-e "s|@buildtoolver[@]|$(BUILDTOOLVER)|g"

GEN_MSG = @echo "GEN $(patsubst $(BUILDDIR)/%,%,$@)"

RM = rm -f

define buildInScript
$(1)/%: $(2)%$(3)
	$$(GEN_MSG)
	@mkdir -p $$(dir $$@)
	@$(RM) "$$@"
	@cat $$< | $(edit) >$$@
	@chmod $(4) "$$@"
	@bash -O extglob -n "$$@"
endef

$(eval $(call buildInScript,build/bin,src/base/,.in,755))
$(eval $(call buildInScript,build/bin,src/iso/,.in,755))
$(eval $(call buildInScript,build/lib,src/lib/,,644))


conf_base:
	@install -d $(BUILDDIR)/pacman.conf.d $(BUILDDIR)/artools
	@cp -a $(PACMAN_CONFIGS) $(BUILDDIR)/pacman.conf.d

conf_iso:
	@install -d $(BUILDDIR)/artools
	@cp -a $(TOOLS_CONFIGS_ISO) $(BUILDDIR)/artools

clean:
	rm -rf $(BUILDDIR)

install_base: binprogs_base
	install -dm0755 $(DESTDIR)$(SYSCONFDIR)/$(TOOLS)
	install -dm0755 $(DESTDIR)$(PREFIX)/bin
	install -dm0755 $(DESTDIR)$(DATADIR)/pacman.conf.d
	install -m0755 $(BINPROGS_BASE) $(DESTDIR)$(PREFIX)/bin
	install -dm0755 $(DESTDIR)$(LIBDIR)
	cp -ra $(BUILDDIR)/lib/base $(DESTDIR)$(LIBDIR)

	for conf in $(notdir $(PACMAN_CONFIGS)); do install -Dm0644 $(BUILDDIR)/pacman.conf.d/$$conf $(DESTDIR)$(DATADIR)/pacman.conf.d/$${conf##*/}; done

install_iso: binprogs_iso
	install -dm0755 $(DESTDIR)$(SYSCONFDIR)/$(TOOLS)
	install -dm0755 $(DESTDIR)$(PREFIX)/bin
	install -m0755 $(BINPROGS_ISO) $(DESTDIR)$(PREFIX)/bin
	install -dm0755 $(DESTDIR)$(LIBDIR)
	cp -ra $(BUILDDIR)/lib/iso $(DESTDIR)$(LIBDIR)

	for conf in $(notdir $(TOOLS_CONFIGS_ISO)); do install -Dm0644 $(BUILDDIR)/$(TOOLS)/$$conf $(DESTDIR)$(SYSCONFDIR)/$(TOOLS)/$${conf##*/}; done

install: all install_base install_iso

uninstall:
	for f in $(notdir $(BINPROGS)); do rm -f $(DESTDIR)$(PREFIX)/bin/$$f; done
	for f in $(notdir $(LIBRARY)); do rm -f $(DESTDIR)$(DATADIR)/lib/$$f; done
	rm -rf $(DESTDIR)$(DATADIR)/lib
	for conf in $(notdir $(TOOLS_CONFIGS)); do rm -f $(DESTDIR)$(SYSCONFDIR)/$(TOOLS)/$${conf##*/}; done
	for conf in $(notdir $(PACMAN_CONFIGS)); do rm -f $(DESTDIR)$(DATADIR)/pacman.conf.d/$${conf##*/}; done
	rmdir --ignore-fail-on-non-empty \
		$(DESTDIR)$(DATADIR)/pacman.conf.d \
		$(DESTDIR)$(DATADIR) \
		$(DESTDIR)$(SYSCONFDIR)/$(TOOLS)

dist:
	git archive --format=tar --prefix=$(TOOLS)-$(V)/ v$(V) | gzip > $(TOOLS)-$(V).tar.gz
	gpg --detach-sign --use-agent $(TOOLS)-$(V).tar.gz

check: $(BINPROGS_SRC_BASE) $(BINPROGS_SRC_ISO)
	shellcheck -x $^

.PHONY: all binprogs_base binprogs_iso library_base library_iso conf_base conf_iso clean install install_base install_iso uninstall dist check
.DELETE_ON_ERROR:
