#! /bin/make -f
#

NAME    = sshfp-update
SPEC    = $(NAME).spec

RPMBUILD  = rpmbuild --rmsource --clean --quiet

VERSION   = $(shell rpmspec -q --qf "%{version}" $(SPEC))
BASE      = $(shell rpmspec -q --qf="%{NVR}" $(SPEC))
NAME.srpm = $(BASE).src.rpm
NAME.rpm  = $(BASE).noarch.rpm
NAME.tar  = $(shell rpmspec -q -P $(SPEC) | awk '/^Source0?:/{print$$2}')

RPMDIR.noarch = $(HOME)/rpmbuild/RPMS/noarch
RPMDIR.src = $(HOME)/rpmbuild/SOURCES
RPMDIR.srpms = $(HOME)/rpmbuild/SRPMS

all:
	@echo usage: make rpm sign

rpm: $(RPMDIR.noarch)/$(NAME.rpm)

sign: $(RPMDIR.noarch)/$(NAME.rpm)
	rpmsign --addsign $^
	@echo "RPMs signed: $(RPMDIR.noarch)/$(NAME.rpm)"

$(RPMDIR.noarch)/$(NAME.rpm): $(RPMDIR.srpms)/$(NAME.srpm)
	$(RPMBUILD) --rebuild $<
	@echo "RPM built: $@"

$(RPMDIR.srpms)/$(NAME.srpm): $(SPEC) $(RPMDIR.src)/$(NAME.tar)
	$(RPMBUILD) -bs $<
	@echo "SRPM built: $@"

$(RPMDIR.src)/$(NAME.tar): .git
	git archive --format=tar.gz --prefix=$(NAME.tar:.tar.gz=)/ \
		-o $@ master
	@echo "Source tarball built: $@"

# vim: syn=make ts=8 sw=8 smarttab noexpandtab
### That's all, folks!
