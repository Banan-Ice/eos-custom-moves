;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef CannotStandOnTileNoMonsterCheck
        .definelabel CannotStandOnTileNoMonsterCheck, 0x2300384
    .endif
    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/CanForceMoveToTile.asm"

CanForceMoveToTile:
    ;-----------------------------------------------------------------
    ; Checks terrain first, then monster occupancy. Forced movement
    ; can ignore normal mobility restrictions on secondary terrain
    ; and chasms, but never on impassable walls.
    ;
    ; r0: Entity pointer
    ; r1: Destination position pointer (X/Y int16)
    ;
    ; return r0:
    ;   0 = blocked terrain / invalid destination
    ;   1 = another monster occupies the tile
    ;   2 = free tile, allowed by normal standing rules
    ;   3 = free secondary/chasm tile, allowed by exception
    ;-----------------------------------------------------------------

        push {r4-r6,lr}
        sub sp,sp,#8

        cmp r0,#0
        beq @@blocked
        cmp r1,#0
        beq @@blocked

        mov r4,r0                 ; Entity pointer
        ldrh r2,[r1]              ; Copy destination X
        strh r2,[sp]
        ldrh r2,[r1,#2]           ; Copy destination Y
        strh r2,[sp,#2]

        ; Check normal standing rules without monster occupancy
        mov r0,r4
        mov r1,sp
        bl CannotStandOnTileNoMonsterCheck
        mov r6,#2                 ; Native standing rules allow this tile
        cmp r0,#0
        movne r6,#3               ; Needs a secondary/chasm exception

        ; Read tile pointer, including its terrain flags and occupant
        ldrsh r0,[sp]
        ldrsh r1,[sp,#2]
        bl GetTileSafe
        cmp r0,#0
        beq @@blocked
        mov r5,r0

        ; If native check rejected the tile, only secondary/chasm
        ; terrain is eligible for an exception.
        cmp r6,#3
        bne @@check_occupant

        ldrh r1,[r5]              ; tile.terrain_flags
        tst r1,#0x10              ; f_impassable_wall
        bne @@blocked
        and r1,r1,#3              ; terrain_type (bits 0-1)
        cmp r1,#2                 ; 2 = secondary, 3 = chasm
        blo @@blocked             ; 0 = wall, 1 = normal

    @@check_occupant:
        ldr r0,[r5,#0xC]          ; tile.monster
        cmp r0,#0
        beq @@allowed
        cmp r0,r4                 ; Ignore the moving entity itself
        bne @@occupied

    @@allowed:
        mov r0,r6
        b @@end

    @@occupied:
        mov r0,#1
        b @@end

    @@blocked:
        mov r0,#0

    @@end:
        add sp,sp,#8
        pop {r4-r6,pc}

.pool