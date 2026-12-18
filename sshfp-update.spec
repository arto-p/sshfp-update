Name:           sshfp-update
Version:        1.12
Release:        3%{?dist}
Summary:        Update SSHFP records in DNS
Group:          System Tools/Networking
License:        MIT
Url:            https://arto.homeunix.org/%{name}
Source:         %{name}-%{version}.tar.gz
Requires:       zsh, systemd >= 256, zsh-arto-private
Requires:       bind9-next-utils, coreutils, openssh-clients
Requires:       util-linux, sed, bind9-next, util-linux-core
BuildRequires:  systemd-rpm-macros
BuildArch:      noarch

%global debug_package %{nil}

%description
Systemd services and timers for periodically updating DNS SSHFP records. The
host list is discovered through DNS AXFR zone transfers, and SSHFP records are
generated and published using the ssh-keyscan command.

%prep
%setup -q
%build
%install
%{__install} -D -Z -m644 %{name}.service $RPM_BUILD_ROOT%{_unitdir}/%{name}.service
%{__install} -D -Z -m644 %{name}.timer   $RPM_BUILD_ROOT%{_unitdir}/%{name}.timer
%{__install} -D -Z -m755 %{name}.zsh     $RPM_BUILD_ROOT%{_systemd_util_dir}/systemd-%{name}
%{__install} -D -Z -m644 %{name}.tmpfiles $RPM_BUILD_ROOT%{_tmpfilesdir}/%{name}.conf

%post
%systemd_post %{name}.timer
systemd-tmpfiles --create %{_tmpfilesdir}/%{name}.conf

%preun
%systemd_preun %{name}.timer

%postun
%systemd_postun %{name}.timer

%files
%doc README.md
%license LICENSE
%{_unitdir}/%{name}.service
%{_unitdir}/%{name}.timer
%{_systemd_util_dir}/systemd-%{name}
%{_tmpfilesdir}/%{name}.conf

%changelog
* Fri Dec 18 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.12-2
- Replaced the zsh-completions with the zsh-arto-private.

* Wed Dec 16 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.12-2
- Fixed the error with suffix in install(1) command.

* Sun Dec 13 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.11-2
- Lock the whole script.

* Sun Dec 13 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.10-2
- Remove the named.service operations.

* Sun Dec 13 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.9-2
- Added systemd macroses for post-operations.

* Sat Dec 12 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.9-1
- Use flock for file operations.

* Fri Dec 11 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.8-1
- Added timeout value for ssh-keyscan.
- Use cmd command instead of sha1sum.
- Bum zone serial number after modify it.
- Validate the zone syntax with named-checkzone.
- Hardened service.

* Thu Dec 10 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.7-1
- Sort result of AXFR query to ensure that the order of the hosts is always the
  same.

* Thu Dec 10 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.6-1
- Created the documentation.
- The NS variable changed to the NAMESERVER.

* Thu Dec 10 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.5-1
- Fixed small typos in the script.
- Determine all nameservers for domain and use the first one that responds to
  AXFR query.

* Thu Dec 10 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.4-1
- Removed unnecessay check code.
- Use only one ns from the list.

* Thu Dec 10 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.3-1
- Added autodetection of the doman and the address of nameserver.

* Thu Dec 10 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.2-1
- Fix errors with systemd zsh log functions.

* Thu Dec 10 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.1-1
- The first rpm build.

* Thu Dec 10 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.0-1
- Initial release RPM
