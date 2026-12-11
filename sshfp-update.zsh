#! /bin/zsh -f
#

emulate -L zsh -o extendedglob -o ${TRACE:-noxtrace}

source /usr/share/zsh/site-functions/systemd-common-zsh

readonly prg=${0:t}

function zshexit () { local ret=$?; [[ -n $temp ]] && rm -f $temp; return $ret }
function sha1 () { sha1sum $1 | cut -d" " -f1 }

domain=${DOMAIN:-$(hostname -d)}
[[ -n $domain ]] || die "no domain specified"

typeset -a nserver=( ${(s. .)NAMESERVER:-""} )
if [[ $#nserver -eq 0 ]]; then
    for ns in ${(@f)$(dig +short $domain ns)}; do
        nserver+=( ${(@f)$(dig +short $ns a)} )
    done
fi

[[ $#nserver -ne 0 ]] || die "no name server specified"

ns=${nserver[1]}

dest="${ZONE_FILE:-/var/named/zones/${domain%%.}.sshfp}"

sd-info "domain $domain nameserver $ns dest $dest"

temp=$(mktemp -q /tmp/$prg.XXXXXXXX) || die "failed to create temp file"

dig @$ns $domain axfr | \
    awk '$3=="IN"&&$4=="A"{print$1}' | sort -u | \
    ssh-keyscan -T10 -q -D -4 -f - 2>/dev/null | \
    sed -e "s/\\.${domain//./\\.}\\.//" | sort | \
    env COLUMNS=0 column -t --table-column width=23,strictwidth \
        --output-separator " " --table-noheadings >| $temp
[[ $? == 0 && -s $temp ]] || die "failed to fetch $domain zone from $ns"

records=$(wc -l < $temp)
hosts=$(cut -d" " -f1 $temp | sort -u | wc -l)

sd-info "fetched $records sshfp records for $hosts in ${domain%%.}"

if [[ $(sha1 $temp) == $(sha1 $dest) ]]; then
    sd-info "no changes"
    exit 0
fi

install -D -Z -m640 -onamed -gnamed --backup=simple $temp $dest

if rndc -q reload && systemctl -q is-active named.service; then
    sd-info "done"
    exit 0
fi

sd-err "failed to reload named.service, restoring previous zone file"

if [[ -f $dest\~ ]]; then
    mv -f $dest\~ $dest
else
    cat /dev/null >| $dest
fi

systemctl restart named.service

[[ $(systemctl show -P ActiveState named.service) == "active" ]] || die "the sshfp zone is broken"

exit

# vim: syn=zsh ts=4 sw=4 smarttab expandtab
### That's all, folks!
