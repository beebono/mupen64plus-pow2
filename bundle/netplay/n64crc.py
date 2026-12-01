#!/usr/bin/env python3
# The boot checksum (CRC1 / CRC2 at 0x10) for a CIC-6102 cartridge: n64crc.py rom [out]  (prints, or writes a fixed copy)
import sys, struct
def crc6102(rom):
    M=0xffffffff
    t1=t2=t3=t4=t5=t6=0xF8CA4DDC
    for i in range(0x1000, 0x101000, 4):
        d=struct.unpack('>I', rom[i:i+4])[0]
        if (t6 + d) & M < t6: t4=(t4+1)&M
        t6=(t6+d)&M
        t3^=d
        s=d&0x1f
        r=((d<<s)|(d>>(32-s)))&M if s else d
        t5=(t5+r)&M
        if t2 > d: t2^=r
        else: t2^=t6^d
        t1=(t1+(t5^d))&M
    return (t6^t4^t3)&M, (t5^t2^t1)&M
if __name__=='__main__':
    rom=bytearray(open(sys.argv[1],'rb').read())
    c1,c2=crc6102(rom)
    print('%08x %08x header %s' % (c1,c2, rom[16:24].hex()))
    if len(sys.argv)>2:
        rom[16:24]=struct.pack('>II',c1,c2); open(sys.argv[2],'wb').write(rom)
