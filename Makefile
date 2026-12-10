#! /bin/make -f
#

NAME    = sshfp-update
SPEC    = $(NAME).spec

VERSION = $(shell rpmspec -q --qf "%{version}" $(SPEC))

RPMBUILD = rpmbuild --rmsource --clean --quiet

BASE    = $(shell rpmspec -q --builtrpms $(SPEC))
NAME.srpm = $(BASE:.noarch=.src.rpm)
NAME.rpm = $(BASE:.noarch=.noarch.rpm)
NAME.tar = $(shell rpmspec -q -P $(SPEC) | awk '/^Source0?:/{print$$2}')

RPMDIR.noarch = $(HOME)/rpmbuild/RPMS/noarch
RPMDIR.src = $(HOME)/rpmbuild/SOURCES
RPMDIR.srpms = $(HOME)/rpmbuild/SRPMS

all:
	@echo usage: make rpm sign

rpm: $(RPMDIR.noarch)/$(NAME.rpm)

sign: $(RPMDIR.noarch)/$(NAME.rpm) $(RPMDIR.srpms)/$(NAME.srpm)
	rpmsign --addsign $^
	@echo -e "RPMs signed:\\n\\t$(RPMDIR.noarch)/$(NAME.rpm)\\n\\t$(RPMDIR.srpms)/$(NAME.srpm)"

$(RPMDIR.noarch)/$(NAME.rpm): $(RPMDIR.srpms)/$(NAME.srpm)
	$(RPMBUILD) --rebuild $<

$(RPMDIR.noarch)/$(NAME.srpm): $(SPEC) $(RPMDIR.src)/$(NAME.tar)
	$(RPMBUILD) -bs $<
	@echo "SRPM built: $@"

$(RPMDIR.src)/$(NAME.tar): .git
	git archive --format=tar.gz --prefix=$(NAME.tar:.tar.gz=)/ \
		-o $@ master

# vim: syn=make ts=8 sw=8 smarttab noexpandtab
### That's all, folks!
