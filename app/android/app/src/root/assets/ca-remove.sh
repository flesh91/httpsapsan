#!/system/bin/sh
# Usage: ca-remove.sh <dir with ca-common.sh> <HASH.0>
# Takes the HttpSapsan CA out of the system store (all namespaces) and the user store.
. "$1/ca-common.sh"
unbind_all
KEEP=
KEEP_CT=
remove_stale_copies
[ -n "$2" ] && rm -f "/data/misc/user/0/cacerts-added/$2"
am broadcast -a android.security.action.TRUST_STORE_CHANGED >/dev/null 2>&1
am broadcast -a android.security.action.KEYCHAIN_CHANGED >/dev/null 2>&1
echo removed
