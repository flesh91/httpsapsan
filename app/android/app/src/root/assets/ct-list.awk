# Adds logs to the certificate transparency log list of Android 17 (log_list.ctfb, a FlatBuffer:
# LogList { version_major, version_minor, timestamp: long; logs: [Log] (sorted by log_id) },
# Log { log_id: string; public_key: [ubyte]; operator: string; type, state: byte; state_timestamp: long }).
#
# Usage: awk -f ct-list.awk <ct-logs.txt> <list as decimal bytes: od -An -v -tu1>
# ct-logs.txt: "<log id, base64> <public key, hex> <operator>" a line (core/src/ct.rs).
# Writes the new list as \ooo escapes for printf, a line per 1024 bytes; exits 1, writing nothing
# that ends in "end", when the list is not what it knows.
#
# The old bytes stay as they are, moved as one block: every offset inside them is relative. Before
# them go a new root, a new sorted vector over the old logs and the new ones, and the new ones.

function fail(why) { print "ct-list: " why > "/dev/stderr"; bad = 1; exit 1 }
function u16(p) { return b[p] + b[p + 1] * 256 }
function u32(p) { return b[p] + b[p + 1] * 256 + b[p + 2] * 65536 + b[p + 3] * 16777216 }
# Where field number f of the table at t is; 0 when it has none.
function field(t, f,   v, o) {
  v = u32(t); if (v >= 2147483648) v -= 4294967296
  v = t - v
  if (v < 0 || v + 4 + f * 2 + 2 > size || 4 + f * 2 >= u16(v)) return 0
  o = u16(v + 4 + f * 2)
  return o ? t + o : 0
}
function put8(x) { out[n++] = x }
function put16(x) { put8(x % 256); put8(int(x / 256) % 256) }
function put32(x) { put16(x % 65536); put16(int(x / 65536)) }
function pad(to) { while (n % to) put8(0) }
function code(c) { return index(ASCII, c) + 32 }
function text(s,   i) { put32(length(s)); for (i = 1; i <= length(s); i++) put8(code(substr(s, i, 1))); put8(0); pad(4) }
# Whether base64 text x comes before y, by bytes: the locale has no say.
function before(x, y,   i, p, q) {
  for (i = 1; i <= length(x) && i <= length(y); i++) {
    p = code(substr(x, i, 1)); q = code(substr(y, i, 1))
    if (p != q) return p < q
  }
  return length(x) < length(y)
}
function copy8(from,   i) { for (i = 0; i < 8; i++) put8(from ? b[from + i] : 0) }

BEGIN {
  ASCII = "!\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"
  HEX = "0123456789abcdef"; ours = 0; size = 0
}
FILENAME == ARGV[1] { if (NF == 3) { id[ours] = $1; key[ours] = $2; who[ours] = $3; ours++ } next }
{ for (i = 1; i <= NF; i++) b[size++] = $i + 0 }

END {
  if (bad) exit 1
  if (ours < 2) fail("no logs to add")
  if (size < 40 || b[4] != 67 || b[5] != 84 || b[6] != 70 || b[7] != 66) fail("not a CTFB file")
  root = u32(0)
  if (root + 4 > size) fail("root out of the file")
  logs = field(root, 3)
  if (!logs) fail("no logs in the list")
  logs += u32(logs); count = u32(logs)
  if (count < 1 || logs + 4 + count * 4 > size) fail("logs out of the file")

  # The old logs in their order, ours put where they sort.
  for (i = 0; i < count; i++) {
    at = logs + 4 + i * 4; table[i] = at + u32(at)
    s = field(table[i], 0); if (!s) fail("a log without an id")
    s += u32(s); len = u32(s); if (s + 4 + len > size || len > 100) fail("an id out of the file")
    name = ""; for (j = 0; j < len; j++) { if (b[s + 4 + j] < 33 || b[s + 4 + j] > 126) fail("an odd id"); name = name substr(ASCII, b[s + 4 + j] - 32, 1) }
    if (i && !before(last, name)) fail("the list is not sorted")
    last = name; names[i] = name; order[i] = i
  }
  total = count
  for (k = 0; k < ours; k++) {
    for (i = total; i > 0; i--) {
      o = order[i - 1]; name = o < 0 ? id[-o - 1] : names[o]
      if (before(name, id[k])) break
      order[i] = o
    }
    order[i] = -k - 1; total++
  }

  # Sizes of the new part, to know every place before writing.
  vector = 72
  tables = vector + 4 + total * 4; tables += (8 - tables % 8) % 8
  p = tables + ours * 32
  for (k = 0; k < ours; k++) {
    idAt[k] = p; p += 4 + length(id[k]) + 1; p += (4 - p % 4) % 4
    keyAt[k] = p; p += 4 + length(key[k]) / 2; p += (4 - p % 4) % 4
    whoAt[k] = p; p += 4 + length(who[k]) + 1; p += (4 - p % 4) % 4
  }
  p += (8 - p % 8) % 8
  moved = p - 8 # how far the old bytes from 8 on go

  n = 0
  put32(24); for (i = 4; i < 8; i++) put8(b[i])
  put16(12); put16(32); put16(8); put16(16); put16(24); put16(4); pad(8) # 8: fields of the root
  put32(16); put32(vector - 28) # 24: the root
  copy8(field(root, 0)); copy8(field(root, 1)); copy8(field(root, 2))
  put16(16); put16(32); put16(4); put16(8); put16(12); put16(16); put16(17); put16(24) # 56: fields of a log
  put32(total)
  for (i = 0; i < total; i++) put32((order[i] < 0 ? tables + (-order[i] - 1) * 32 : table[order[i]] + moved) - n)
  pad(8)
  for (k = 0; k < ours; k++) {
    put32(n - 56); put32(idAt[k] - n); put32(keyAt[k] - n); put32(whoAt[k] - n)
    put8(1); put8(3); pad(8) # RFC 6962, usable
    put32(1); put32(0) # since 1970
  }
  for (k = 0; k < ours; k++) {
    text(id[k])
    put32(length(key[k]) / 2)
    for (i = 1; i <= length(key[k]); i += 2) put8((index(HEX, substr(key[k], i, 1)) - 1) * 16 + index(HEX, substr(key[k], i + 1, 1)) - 1)
    pad(4)
    text(who[k])
  }
  pad(8)
  if (n != p) fail("a mistake in the sizes")
  for (i = 8; i < size; i++) put8(b[i])
  for (i = 0; i < n; i++) printf "\\%03o%s", out[i], (i % 1024 == 1023 || i == n - 1) ? "\n" : ""
  print "end"
}
