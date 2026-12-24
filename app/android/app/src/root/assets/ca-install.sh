#!/system/bin/sh
# Usage: ca-install.sh <dir with ca-common.sh and ct-list.awk> <path to HASH.0> [<path to ct-logs.txt>]
. "$1/ca-common.sh"
CERT="$2"
CT_LOGS="$3"
NAME=$(basename "$CERT")

unbind_all
SRC=$SYSTEM
[ -d $APEX ] && SRC=$APEX
# Copy the store as apps see it (zygote's view), which can differ from init's: other modules,
# such as other interception tools, may have added their own CA there.
VIEW=$(pidof zygote64 2>/dev/null || pidof zygote 2>/dev/null)
VIEW=${VIEW%% *}
[ -n "$VIEW" ] || VIEW=1
CONTEXT=$(ls -Zd $SRC | awk '{print $1}')

KEEP=/data/local/tmp/httpsapsan-ca-$(date +%s)
mkdir -p $KEEP
nsenter --mount=/proc/$VIEW/ns/mnt -- sh -c "cp $SRC/* $KEEP/" || exit 2
cp "$CERT" $KEEP/$NAME || exit 2
chown -R 0:0 $KEEP
chmod 755 $KEEP && chmod 644 $KEEP/*
chcon -R "${CONTEXT:-u:object_r:system_file:s0}" $KEEP
COUNT=$(ls $KEEP | wc -l)
# A store with a handful of files means the copy failed: never mount that over the real one.
[ "$COUNT" -gt 50 ] || { rm -rf $KEEP; echo "only $COUNT certificates staged"; exit 3; }

bind_all $KEEP namespaces $SYSTEM $APEX

# Check what new apps will see; undo everything if it is not a full store.
for z in $(pidof zygote zygote64); do
  SEEN=$(count_in $z $SRC)
  if [ "$SEEN" -lt 50 ]; then
    unbind_all
    echo "zygote sees only $SEEN certificates, rolled back"
    exit 4
  fi
done

# Apps built for Android 17 also ask for marks of two known logs on every certificate: show them
# the phone's log list with ours added. Read from init's view, which is never covered. When
# anything goes wrong the real list stays, and only those apps go on refusing the CA.
bind_logs() {
  [ -f "$CT_LOGS" ] || return 0
  LIST=$CT/current/log_list.ctfb
  nsenter --mount=/proc/1/ns/mnt -- ls $LIST >/dev/null 2>&1 || return 0
  KEEP_CT=/data/local/tmp/httpsapsan-ct-$(date +%s)
  NEW=$KEEP_CT/current/log_list.ctfb
  mkdir -p $KEEP_CT/current || return 1
  nsenter --mount=/proc/1/ns/mnt -- od -An -v -tu1 $LIST | awk -f "$1/ct-list.awk" "$CT_LOGS" - > $KEEP_CT/list
  [ "$(tail -n 1 $KEEP_CT/list)" = end ] || return 1
  while read -r line; do [ "$line" = end ] || printf "$line"; done < $KEEP_CT/list > $NEW
  rm $KEEP_CT/list
  OLD=$(nsenter --mount=/proc/1/ns/mnt -- cat $LIST | wc -c)
  [ "$(cat $NEW | wc -c)" -gt "$OLD" ] || return 1
  chown -R system:system $KEEP_CT
  chmod 755 $KEEP_CT $KEEP_CT/current && chmod 644 $NEW
  chcon -R u:object_r:keychain_data_file:s0 $KEEP_CT || return 1
  bind_all $KEEP_CT app_namespaces $CT
}
if ! bind_logs "$1"; then
  # Not kept, but not deleted here either: some app may show it already.
  KEEP_CT=
  echo "transparency logs not added"
fi
remove_stale_copies

# Chrome on Android trusts, of the locally added CAs, only the user store. Put the CA there too.
USERDIR=/data/misc/user/0/cacerts-added
mkdir -p $USERDIR
cp "$CERT" $USERDIR/$NAME
chown system:system $USERDIR $USERDIR/$NAME
chmod 755 $USERDIR && chmod 644 $USERDIR/$NAME
chcon -R u:object_r:misc_user_data_file:s0 $USERDIR
am broadcast -a android.security.action.TRUST_STORE_CHANGED >/dev/null 2>&1
am broadcast -a android.security.action.KEYCHAIN_CHANGED >/dev/null 2>&1
echo "$NAME: $COUNT certificates"
