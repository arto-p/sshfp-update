Name:           sshfp-update
Version:        1.0
Release:        1%{?dist}
Summary:        Update SSHFP records in DNS
Group:          System Tools/Networking
License:        MIT
Url:            https://arto.homeunix.org/%{name}
Source:         %{name}-%{version}.tar.gz
Requires:       zsh, systemd >= 256, zsh-completions >= 0.36.1
Requires:       gawk, coreutils
BuildArch:      noarch

%global debug_package %{nil}

%description
Systemd unit that monitors network device and connectivity status,
automatically restarting the device upon detection of an issue.

%prep
%setup -q
%build
%install
%{__install} -D -Z -m644 %{name}.service $RPM_BUILD_ROOT%{_unitdir}/%{name}.service
%{__install} -D -Z -m644 %{name}.timer   $RPM_BUILD_ROOT%{_unitdir}/%{name}.timer
%{__install} -D -Z -m755 %{name}.zsh      $RPM_BUILD_ROOT%{_systemd_util_dir}/systemd-%{name}

%files
%doc README.md
%license LICENSE
%{_unitdir}/%{name}.service
%{_unitdir}/%{name}.timer
%{_systemd_util_dir}/systemd-%{name}

%changelog
* Thu Dec 10 2026 Artur Penttinen <artur.penttinen@gmail.com>  1.0-1
- Initial release RPM
