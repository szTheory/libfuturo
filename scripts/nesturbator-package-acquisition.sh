# SPDX-License-Identifier: MIT

lf_acquire_nesturbator_asset() {
  local mode=$1 source=$2 destination=$3 bytes=$4 kind=$5
  local reader='import os, stat, sys

mode, source, destination, size_text, kind = sys.argv[1:]
size = int(size_text)
wrong_size = f"the Nesturbator {kind} byte length differs from the approved pin"
if mode == "download":
    data = sys.stdin.buffer.read(size + 1)
else:
    invalid = f"the Nesturbator {kind} is missing, not a regular file, or symlinked"
    try:
        fd = os.open(source, os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW)
    except OSError:
        sys.exit(invalid)
    info = os.fstat(fd)
    if not stat.S_ISREG(info.st_mode):
        os.close(fd)
        sys.exit(invalid)
    with os.fdopen(fd, "rb") as stream:
        if info.st_size != size:
            sys.exit(wrong_size)
        data = stream.read(size + 1)
if len(data) != size:
    sys.exit(wrong_size)
with open(destination, "xb") as output:
    output.write(data)
'
  if [[ "$mode" == download ]]; then
    # The reader also bounds responses without a declared length, including
    # on curl versions that only apply --max-filesize to known lengths.
    (set -o pipefail
     curl --proto '=https' --tlsv1.2 --connect-timeout 15 --max-time 120 \
       --fail --location --silent --show-error --retry 0 --max-filesize "$bytes" \
       -- "$source" | python3 -I -c "$reader" "$mode" - "$destination" "$bytes" "$kind")
  else
    python3 -I -c "$reader" "$mode" "$source" "$destination" "$bytes" "$kind"
  fi
}
