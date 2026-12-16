#!/usr/bin/zsh -f
#

emulate -L zsh -o extendedglob -o ${TRACE:-noxtrace}

source /usr/share/zsh/site-functions/systemd-common-zsh

readonly prg=${0:t}

function zshexit () {
    local ret=$?
    [[ -n $temp && -f $temp ]] && rm -f $temp
    [[ $ret -eq 0 ]] && rm -f $sshfp_zone.backup $master_zone.backup
    return $ret
}
function restore-backup () {
    local bck=$1 file; shift
    for file in $@; do
        if [[ -f $file.$bck ]]; then
            mv -f $file.$bck $file
        else
            touch $file && chown named:named $file
        fi
    done
}
## Set parameters
domain=${${DOMAIN:-$(hostname -d)}%%.}
[[ -n $domain ]] || die "no domain specified"

lockdir="${XDG_RUNTIME_DIR:-/run}/${(L)prg}"
[[ -d $lockdir ]] || mkdir -p $lockdir
lockfile="$lockdir/${(L)domain}.lock"

integer lockfd
exec {lockfd}>>$lockfile
flock --exclusive --timeout 10 $lockfd || die "another service is runnig"

typeset -a nserver=( ${(s. .)NAMESERVER:-""} )
if [[ $#nserver -eq 0 ]]; then
    for ns in ${(@f)$(dig +short $domain ns)}; do
        nserver+=( ${(@f)$(dig +short $ns a)} )
    done
fi

[[ $#nserver -ne 0 ]] || die "no name server specified"
ns=${nserver[1]}

sshfp_zone="${SSHFP_ZONE_FILE:-/var/named/zones/${domain%%.}.sshfp}"
[[ -f $sshfp_zone ]] || die "sshfp file $sshfp_zone does not exist"
master_zone=${MASTER_ZONE_FILE:-${sshfp_zone:r}.zone}
[[ -f $master_zone ]] || die "zone file $master_zone does not exist"

basedir=${ZONES_BASEDIR:-${sshfp_zone:h:h}}
[[ -d $basedir ]] || die "zones base directory $basedir does not exist"

sd-info "domain $domain nameserver $ns sshfp_zone $sshfp_zone"

temp=$(mktemp -q /tmp/$prg.XXXXXXXX) || die "failed to create temp file"

export COLUMNS=0

dig @$ns $domain axfr | \
    awk '$3=="IN"&&$4=="A"{print$1}' | sort -u | \
    ssh-keyscan -T10 -q -D -4 -f - 2>/dev/null | \
    sed -e "s/\\.${domain//./\\.}\\.//" | sort | \
    column -t --table-column width=23,strictwidth \
        --output-separator " " --table-noheadings >| $temp

[[ $? -eq 0 && ${pipestatus[1]} -eq 0 && ${pipestatus[4]} -eq 0 && -s $temp ]] || \
    die "failed to fetch $domain zone from $ns"

records=$(wc -l < $temp)
hosts=$(cut -d" " -f1 $temp | sort -u | wc -l)

sd-info "fetched $records sshfp records for $hosts in ${domain%%.}"

if cmp -s $temp $sshfp_zone; then
    sd-info "no changes"
    exit 0
fi

systemd-cat -t $prg -p info diff -u $sshfp_zone $temp

install -D -Z -m640 -onamed -gnamed --backup --suffix=.backup $temp $sshfp_zone

if ! systemd-cat -t $prg -p info named-checkzone -w $basedir $domain $master_zone; then
    restore-backup backup $sshfp_zone
    die "the sshfp zone is broken, restored previous sshfp zone file"
fi

## Bump zone serial number
# The zerial nomber in format: YYYYMMDDSS
# YYYY - Year
# MM - Month
# DD - Day
# SS - serial
serial=$(awk '$3=="SOA"{getline;print$1;last}' $master_zone)
[[ -n $serial && $serial == [[:digit:]]## && $#serial == 10 ]] || \
    die "unparsable serial: ${serial:-none}"

curr=$(date +"%Y%m%d")
if [[ ${serial:0:8} == $curr ]]; then
    ss=$[${serial:8:2}+1]
    [[ $ss -ge 100 ]] && sd-warn "too big serial suffix: $ss"
    print -v curr -f "%s%02d" $curr $[ss%100]
else
    curr+="01"
fi
sed -i.backup -e "s/$serial/$curr/" $master_zone

if ! systemd-cat -t $prg -p info named-checkzone -w $basedir $domain $master_zone; then
    restore-backup backup $sshfp_zone $master_zone
    die "the zone is broken, restored previous file"
fi

if ! rndc -q reload $domain; then
    restore-backup backup $sshfp_zone $master_zone
    rndc -q reload $domain
    die "failed to reload named, restored previous zone file"
fi

sd-info "all done"

exit

# vim: syn=zsh ts=4 sw=4 smarttab expandtab
### That's all, folks!
