#! /bin/zsh -f
#

emulate -L zsh -o extendedglob -o ${TRACE:-noxtrace}

source /usr/share/zsh/site-functions/systemd-common-zsh

readonly prg=${0:t}

function zshexit () {
    local ret=$?
    [[ -n $temp && -f $temp ]] && rm -f $temp
    return $ret
}
function restore-backup () {
    local bck=$1 file; shift
    for file in $@; do
        if [[ -f $file.$bck ]]; then
            flock --exclusive --timeout 10 $file mv -f $file.$bck $file
        else
            touch $file && chown named:named $file
        fi
    done
}

## Set parameters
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

basedir=${ZONES_BASEDIR:-${dest:h:h}}
[[ -d $basedir ]] || die "zones base directory $basedir does not exist"
zonefile=${ZONE_FILE:-${dest:r}.zone}
[[ -f $zonefile ]] || die "zone file $zonefile does not exist"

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

if cmp -s $temp $dest; then
    sd-info "no changes"
    exit 0
fi

flock --shared --timeout 10 $dest diff -u $dest $temp | systemd-cat -t $prg -p info

flock --exclusive --timeout 10 install -D -Z -m640 -onamed -gnamed --suffix=backup $temp $dest

flock --shared --timeout 10 $zonefile \
    systemd-cat -t $prg -p info named-checkzone -w $basedir $domain $zonefile || {
    restore-backup backup $dest
    die "the sshfp zone is broken, restored previous sshfp zone file"
}

## Bump zone serial number
# The zerial nomber in format: YYYYMMDDSS
# YYYY - Year
# MM - Month
# DD - Day
# SS - serial
serial=$(flock --shared --timeout 10 $zonefile awk '$3=="SOA"{getline;print$1}' $zonefile)
curr=$(date +"%Y%m%d")
if [[ ${serial:0:8} == $curr ]]; then
    print -v curr -f "%s%02d" $curr $[${serial:8:2}+1]
else
    curr+="01"
fi
flock --exclusive --timeout 10 $zonefile sed -i.backup -e "s/$serial/$curr/" $zonefile

flock --shared --timeout 10 $zonefile \
    systemd-cat -t $prg -p info named-checkzone -w $basedir $domain $zonefile || {
    restore-backup backup $dest $zonefile
    die "the zone is broken, restored previous file"
}

if ! rndc -q reload; then
    restore-backup backup $dest $zonefile
    rndc -q reload
    die "failed to reload named, restored previous zone file"
fi

if ! systemctl -q is-active named.service; then
    restore-backup backup $dest $zonefile
    systemctl restart named.service
    die "named is not running, restored previous zone file"
fi

[[ $(systemctl show -P ActiveState named.service) == "active" ]] || die "the sshfp zone is broken"

rm -f $dest.backup $zonefile.backup

sd-info "all done"

exit

# vim: syn=zsh ts=4 sw=4 smarttab expandtab
### That's all, folks!
