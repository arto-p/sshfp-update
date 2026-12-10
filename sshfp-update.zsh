#! /bin/zsh -f
#

emulate -L zsh -o extendedglob -o ${TRACE:-noxtrace}

source /usr/share/zsh/site-functions/systemd-common-zsh

readonly prg=${0:t}

function zshexit () { local ret=$?; [[ -n $temp ]] && rm -f $temp; return $ret }
function sha1 () { sha1sum $1 | cut -d" " -f1 }

domain=${DOMAIN:-$(hostname -d)}
typeset -a nserver=( ${(s. .)NS:-""} )
if [[ $#nserver -eq 0 ]]; then
    d=$(dig +short $domain ns | head -n1)
    nserver=( ${(@f)$(dig +short $d a)} )
fi

[[ -n $domain && $#nserver -ne 0 ]] || die "no domain nor name server specified"

if [[ -z $domain || -z $nserver ]]; then
    die "no doman or nameserver"
fi

dest="${ZONE_FILE:-/var/named/zones/$domain.sshfp}"

temp=$(mktemp -q /tmp/$prg.XXXXXXXX) || die "failed to create temp file"

dig ${nserver:+@$nserver} $domain. axfr | \
    awk '$3=="IN"&&$4=="A"{print$1}' | \
    sort -u | \
    ssh-keyscan -q -D -4 -f - 2>/dev/null | \
    sed -e "s/\\.${domain//./\\.}\\.//" | \
    env COLUMNS=0 column -t --table-column width=23,strictwidth \
        --output-separator " " --table-noheadings >| $temp
[[ $? == 0 && -s $temp ]] || die "failed to fetch $domain zone${nserver:+ from $nserver}"

sd-info "fetched $(wc -l < $temp) sshfp records for $domain"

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
