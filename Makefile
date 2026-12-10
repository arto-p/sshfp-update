#! /bin/make -f
#

NAME    = sshfp-update
SPEC    = $(NAME).spec

ID_LIKE = $(shell awk -F= '$$1=="ID_LIKE"{print$$2}' /etc/os-release)
ifeq ($(ID_LIKE), )
ID      = $(shell awk -F= '$$1=="ID"{print$$2}' /etc/os-release)
else
ID      = $(ID_LIKE)
endif

ifneq ($(ID), debian)
VERSION = $(shell rpmspec -q --qf "%{version}" $(SPEC))

RPMBUILD = rpmbuild -ba --rmsource --clean --quiet

BASE    = $(shell rpmspec -q --builtrpms $(SPEC))
NAME.srpm = $(BASE:.noarch=.src.rpm)
NAME.rpm = $(BASE:.noarch=.noarch.rpm)
NAME.tar = $(shell rpmspec -q -P $(SPEC) | awk '/^Source0?:/{print$$2}')

RPMDIR.noarch = $(HOME)/rpmbuild/RPMS/noarch
RPMDIR.src = $(HOME)/rpmbuild/SOURCES
RPMDIR.srpms = $(HOME)/rpmbuild/SRPMS
endif

all:
	@echo usage: make install

install: $(DEST_UNIT) $(DEST_SCRIPT)

$(DEST_UNIT): $(NAME)@.service
	$(INSTALL) -m644 $< $@

$(DEST_SCRIPT): $(NAME).zsh
	$(INSTALL) -m755 $< $@

ifneq ($(ID), debian)
rpm: $(RPMDIR.noarch)/$(NAME.rpm) $(RPMDIR.srpms)/$(NAME.srpm)

sign: $(RPMDIR.noarch)/$(NAME.rpm) $(RPMDIR.srpms)/$(NAME.srpm)
	rpmsign --addsign $^
	@echo -e "RPMs signed:\\n\\t$(RPMDIR.noarch)/$(NAME.rpm)\\n\\t$(RPMDIR.srpms)/$(NAME.srpm)"

$(RPMDIR.noarch)/$(NAME.rpm): $(SPEC) $(RPMDIR.src)/$(NAME.tar)
	$(RPMBUILD) $<
	@echo "RPM built: $@"

$(RPMDIR.src)/$(NAME.tar): .git
	git archive --format=tar.gz --prefix=$(NAME.tar:.tar.gz=)/ \
		-o $@ master

endif

# vim: syn=make ts=8 sw=8 smarttab noexpandtab
### That's all, folks!
