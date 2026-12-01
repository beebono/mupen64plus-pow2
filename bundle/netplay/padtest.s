# Netplay test ROM (make-test-rom.sh): set up the VI (320x240, 16 bpp), then poll controllers 1 and 2 through the PIF
# forever and paint the framebuffer with what was read. poll controllers 1 and 2 through the PIF forever; the delay between polls and CP0 Compare depend
# on the buttons, so inputs that differ between players change emulated timing (and the CP0 the desync check compares).
        .set noreorder
        .set noat
        .text
        .globl _start
_start:
        lui   $t8, 0xA440              # VI: NTSC 320x240 16 bpp, framebuffer at phys 0x00200000
        li    $t1, 0x00003202
        sw    $t1, 0x00($t8)
        li    $t1, 0x00200000
        sw    $t1, 0x04($t8)
        li    $t1, 320
        sw    $t1, 0x08($t8)
        li    $t1, 2
        sw    $t1, 0x0C($t8)
        sw    $zero, 0x10($t8)
        li    $t1, 0x03E52239
        sw    $t1, 0x14($t8)
        li    $t1, 0x0000020D
        sw    $t1, 0x18($t8)
        li    $t1, 0x00000C15
        sw    $t1, 0x1C($t8)
        li    $t1, 0x0C150C15
        sw    $t1, 0x20($t8)
        li    $t1, 0x006C02EC
        sw    $t1, 0x24($t8)
        li    $t1, 0x002501FF
        sw    $t1, 0x28($t8)
        li    $t1, 0x000E0204
        sw    $t1, 0x2C($t8)
        li    $t1, 0x00000200
        sw    $t1, 0x30($t8)
        li    $t1, 0x00000400
        sw    $t1, 0x34($t8)
        lui   $t0, 0xA010              # command block, uncached (phys 0x00100000)
        lui   $t2, 0xA480              # SI
loop:
        li    $t1, 0xFF010401          # channel 0: read buttons (1 byte tx, 4 rx, cmd 1)
        sw    $t1, 0($t0)
        li    $t1, 0xFFFFFFFF
        sw    $t1, 4($t0)
        li    $t1, 0xFF010401          # channel 1
        sw    $t1, 8($t0)
        li    $t1, 0xFFFFFFFF
        sw    $t1, 12($t0)
        li    $t1, 0xFE000000          # end of commands
        sw    $t1, 16($t0)
        addiu $t9, $t0, 20
z:      sw    $zero, 0($t9)
        addiu $t9, $t9, 4
        addiu $at, $t0, 60
        bne   $t9, $at, z
        nop
        li    $t1, 1                   # PIF control byte: run the commands
        sw    $t1, 60($t0)
        li    $t3, 0x00100000
        sw    $t3, 0x00($t2)           # SI_DRAM_ADDR
        li    $t3, 0x1FC007C0
        sw    $t3, 0x10($t2)           # SI_PIF_ADDR_WR64B
w1:     lw    $t4, 0x18($t2)
        andi  $t4, $t4, 3
        bnez  $t4, w1
        nop
        li    $t3, 0x00100000
        sw    $t3, 0x00($t2)
        li    $t3, 0x1FC007C0
        sw    $t3, 0x04($t2)           # SI_PIF_ADDR_RD64B
w2:     lw    $t4, 0x18($t2)
        andi  $t4, $t4, 3
        bnez  $t4, w2
        nop
        lw    $s0, 4($t0)              # controller 1: buttons in the high half
        lw    $s1, 12($t0)             # controller 2
        xor   $s2, $s0, $s1
        addu  $s4, $s4, $s2            # running sum of what was read
        srl   $s3, $s2, 24
        andi  $s3, $s3, 0xff
        sll   $s5, $s3, 10             # (buttons & 0xff) * 1024
        li    $t6, 200000
        addu  $s5, $s5, $t6
d:      addiu $s5, $s5, -1
        bnez  $s5, d
        nop
        lui   $t9, 0xA020              # paint the framebuffer with what was read so far
        li    $at, 320*240*2
        addu  $at, $t9, $at
        or    $t1, $s4, $zero
f:      sw    $t1, 0($t9)
        addiu $t9, $t9, 4
        bne   $t9, $at, f
        nop
        mfc0  $t7, $9                  # Count
        addu  $t7, $t7, $s4
        mtc0  $t7, $11                 # Compare: follows what was read
        j     loop
        nop
