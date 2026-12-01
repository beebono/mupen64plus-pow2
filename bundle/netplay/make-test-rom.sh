#!/bin/sh
# Builds PADTEST.z64, the netplay test ROM, from padtest.s and the header + boot code of a CIC-6102 ROM you supply
# (any; krom's public-domain test ROMs work, e.g. CPUTest/CPU/ADD/CPUADD.N64 from github.com/PeterLemon/N64).
#   make-test-rom.sh donor.z64 [out.z64]       needs mips-linux-gnu-as/ld/objcopy (Debian/Ubuntu: binutils-mips-linux-gnu)
set -e
donor=${1:?usage: make-test-rom.sh donor.z64 [out.z64]}; out=${2:-PADTEST.z64}
H=$(cd "$(dirname "$0")" && pwd); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mips-linux-gnu-as -EB -march=vr4300 -mabi=32 -o "$T/pad.o" "$H/padtest.s"
mips-linux-gnu-ld -EB -Ttext=0x80001000 -e _start -o "$T/pad.elf" "$T/pad.o" 2>/dev/null
mips-linux-gnu-objcopy -O binary -j .text "$T/pad.elf" "$T/pad.bin"     # .text only: the ABI sections sit at address 0
python3 - "$donor" "$T/pad.bin" "$T/raw.z64" <<'PY'
import sys
rom = bytearray(open(sys.argv[1], 'rb').read(0x1000))
assert rom[:4] == b'\x80\x37\x12\x40', 'the donor must be a big-endian .z64'
code = open(sys.argv[2], 'rb').read(); assert len(code) < 0x1000
body = bytearray(0x100000); body[:len(code)] = code
rom[0x08:0x0c] = b'\x80\x00\x10\x00'          # entry point
rom[0x20:0x34] = b'NETPLAY PAD TEST    '
open(sys.argv[3], 'wb').write(rom + body)
PY
python3 "$H/n64crc.py" "$T/raw.z64" "$out" >/dev/null
echo "$out written"
