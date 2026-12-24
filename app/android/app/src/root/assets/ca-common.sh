# Shared by ca-install.sh and ca-remove.sh. HttpSapsan binds a merged copy of the CA store over the
# system and APEX locations. Each copy lives in its own /data/local/tmp/httpsapsan-ca-<time> folder
# that is never deleted while anything still points at it. Copies under the first name of the app,
# netsieve-ca-*, are cleaned up the same way.
SYSTEM=/system/etc/security/cacerts
APEX=/apex/com.android.conscrypt/cacerts
# The certificate transparency logs Android 17 knows (see core/src/ct.rs): a copy with the logs of
# this phone, in a /data/local/tmp/httpsapsan-ct-<time> folder, is bound over it for the apps only.
CT=/data/misc/keychain/ct/v3

# Every mount namespace that matters: init, zygotes, and the apps forked from them.
namespaces() {
  echo 1
  ZYGOTES=$(pidof zygote zygote64 2>/dev/null)
  for z in $ZYGOTES; do echo $z; done
  ps -A -o PID=,PPID= | while read pid ppid; do
    for z in $ZYGOTES; do [ "$ppid" = "$z" ] && echo $pid; done
  done
}

# The apps and the zygotes they come from, without the system server: it has a namespace of its own
# and goes on updating the real log list there.
app_namespaces() {
  SERVER=$(pidof system_server 2>/dev/null)
  for n in $(namespaces); do [ "$n" = 1 ] || [ "$n" = "$SERVER" ] || echo $n; done
}

# "<process> <SYSTEM> <APEX> <CT>": in the namespace of each of the processes, how many of our copies
# lie on top of these three. One reading for all of them: entering every namespace to look takes
# twenty seconds. grep -F, as with a pattern Android's grep is ten times slower.
layers() {
  FILES=
  for n in $1; do FILES="$FILES /proc/$n/mountinfo"; done
  grep -HF -e " $SYSTEM " -e " $APEX " -e " $CT " $FILES /dev/null 2>/dev/null |
    awk -v processes="$(echo $1)" -v places="$SYSTEM $APEX $CT" '
      { split($1, name, "/"); if ($4 ~ /httpsapsan-c[at]-|netsieve-ca/) top[name[3], $5]++; else top[name[3], $5] = 0 }
      END {
        split(places, place, " "); count = split(processes, process, " ")
        for (i = 1; i <= count; i++) { p = process[i]; print p, top[p, place[1]] + 0, top[p, place[2]] + 0, top[p, place[3]] + 0 }
      }'
}

# Unmount our copies that are on top of the CA store and the log list in every namespace. Init goes
# first and alone, then the zygotes: what they drop goes from the apps by itself.
unbind_all() {
  unbind_in 1
  unbind_in "$(pidof zygote zygote64 2>/dev/null)"
  ALL=$(namespaces)
  for round in 1 2 3 4; do unbind_in "$ALL" || break; done
}

# Fails when there was nothing to unmount.
unbind_in() {
  layers "$1" | {
    jobs=0
    while read -r pid system apex ct; do
      [ "$system $apex $ct" = "0 0 0" ] && continue
      nsenter --mount=/proc/$pid/ns/mnt -- sh -c "
        drop() { n=0; while [ \$n -lt \$2 ]; do umount -l \$1 || break; n=\$((n+1)); done; }
        drop $SYSTEM $system; drop $APEX $apex; drop $CT $ct" 2>/dev/null </dev/null &
      jobs=$((jobs+1)); [ $((jobs % 8)) = 0 ] && wait
    done
    wait
    [ $jobs -gt 0 ]
  }
}

# bind_all <copy> <namespaces or app_namespaces> <place>...: puts the copy over the places in every
# namespace that does not show one yet: what init and the zygotes get, many apps have at once. The
# apps are listed after that: one started a moment before its zygote was done would be missed.
bind_all() {
  COPY=$1; LIST_OF=$2; shift 2; PLACES=" $* "
  for step in init zygotes apps; do
    WHERE=" $(echo $($LIST_OF)) "
    case $step in
      init) group=1 ;;
      zygotes) group=$(pidof zygote zygote64 2>/dev/null) ;;
      apps) group=$WHERE ;;
    esac
    WANTED=
    for pid in $group; do case "$WHERE" in *" $pid "*) WANTED="$WANTED $pid" ;; esac; done
    [ -n "$WANTED" ] || continue
    layers "$WANTED" | {
      jobs=0
      while read -r pid system apex ct; do
        NEED=
        for state in $SYSTEM:$system $APEX:$apex $CT:$ct; do
          case "$PLACES" in *" ${state%:*} "*) [ "${state##*:}" = 0 ] && NEED="$NEED ${state%:*}" ;; esac
        done
        [ -n "$NEED" ] || continue
        nsenter --mount=/proc/$pid/ns/mnt -- sh -c "for t in $NEED; do [ -d \$t ] && mount --bind $COPY \$t; done" 2>/dev/null </dev/null &
        jobs=$((jobs+1)); [ $((jobs % 8)) = 0 ] && wait
      done
      wait
    }
  done
}

count_in() {
  nsenter --mount=/proc/$1/ns/mnt -- sh -c "ls $2 2>/dev/null | wc -l"
}

# Our folders that some namespace has mounted.
mounted_copies() {
  ONE_EACH=$(ls -l /proc/[0-9]*/ns/mnt 2>/dev/null | awk '!seen[$NF]++ { split($(NF - 2), name, "/"); print "/proc/" name[3] "/mountinfo" }')
  grep -hF -e " /local/tmp/httpsapsan-" -e " /local/tmp/netsieve-" $ONE_EACH /dev/null 2>/dev/null | awk '!seen[$4]++ { print $4 }' | tr '\n' ' '
}

# Folders no namespace refers to any more can go.
remove_stale_copies() {
  USED=
  for d in /data/local/tmp/httpsapsan-ca-* /data/local/tmp/httpsapsan-ct-* /data/local/tmp/netsieve-ca-* /data/local/tmp/netsieve-cacerts; do
    [ -d "$d" ] || continue
    [ "$d" = "$KEEP" ] || [ "$d" = "$KEEP_CT" ] && continue
    # Still mounted somewhere (an older module from before the rename can be binding its own
    # copy at the same boot): deleting it would empty the CA store under that mount. One process
    # of every namespace on the phone is asked, once for all folders.
    [ -n "$USED" ] || USED=" $(mounted_copies) " || return 0
    case "$USED" in *"${d#/data} "*) continue ;; esac
    rm -rf "$d"
  done
}
