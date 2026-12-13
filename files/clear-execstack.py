#!/usr/bin/env python3
"""glibc 2.41 refuses a library that asks for an executable stack, as ARM's
libmali does without needing it. Clears PF_X in its PT_GNU_STACK header, on the
box: the package carries the file as ARM released it."""
import struct, sys
p = sys.argv[1]
b = bytearray(open(p, "rb").read())
is64 = b[4] == 2
if is64:
    phoff, = struct.unpack_from("<Q", b, 0x20); phent, phnum = struct.unpack_from("<HH", b, 0x36)
else:
    phoff, = struct.unpack_from("<I", b, 0x1c); phent, phnum = struct.unpack_from("<HH", b, 0x2a)
for i in range(phnum):
    o = phoff + i * phent
    if struct.unpack_from("<I", b, o)[0] == 0x6474e551:
        fo = o + (4 if is64 else 24)
        f, = struct.unpack_from("<I", b, fo)
        struct.pack_into("<I", b, fo, f & ~1)
open(p, "wb").write(b)
