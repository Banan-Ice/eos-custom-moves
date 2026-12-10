;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef CannotStandOnTileNoMonsterCheck
        .definelabel CannotStandOnTileNoMonsterCheck, 0x2300384
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetTileTerrainInfo.asm"
    ; .include "lib/CanForceMoveToTile.asm"

CanForceMoveToTile:
    ;-----------------------------------------------------------------
    ; Checks terrain compatibility, optionally checking monster occupancy.
    ; Forced movement can enter secondary terrain and chasms by exception,
    ; but not impassable walls.
    ;
    ; r0: Entity pointer
    ; r1: Destination position pointer (X/Y int16)
    ; r2: Check monster occupancy (0 = ignore, nonzero = check)
    ;
    ; return r0:
    ;   0 = blocked terrain / invalid destination
    ;   1 = another monster occupies the tile (only if r2 != 0)
    ;   2 = terrain allowed by normal standing rules
    ;   3 = secondary/chasm terrain allowed by exception
    ;-----------------------------------------------------------------

        push {r4-r7,lr}
        sub sp,sp,#12      

        mov r7,r2                    ; Occupancy check flag

        cmp r0,#0
        beq @@blocked
        cmp r1,#0
        beq @@blocked

        mov r4,r0                    ; Entity pointer
        ldrh r2,[r1]                 ; Copy destination X
        strh r2,[sp]
        ldrh r2,[r1,#2]              ; Copy destination Y
        strh r2,[sp,#2]

        ; Check native standing rules without monster occupancy.
        mov r0,r4
        mov r1,sp
        bl CannotStandOnTileNoMonsterCheck
        mov r6,#2
        cmp r0,#0
        movne r6,#3                 ; Needs secondary/chasm exception

        ; Read destination tile, terrain type and raw terrain flags.
        mov r0,sp                   ; Position pointer
        bl GetTileTerrainInfo       ; r0 = tile, r1 = type, r2 = flags
        
        cmp r0,#0
        beq @@blocked
        mov r5,r0                    ; Save tile pointer

        ; Reject normally forbidden destinations unless secondary/chasm.
        cmp r6,#3
        bne @@check_occupant

        tst r2,#0x10                 ; f_impassable_wall
        bne @@blocked
        cmp r1,#2                    ; 2 = secondary, 3 = chasm
        blo @@blocked               ; 0 = wall, 1 = normal

    @@check_occupant:
        cmp r7,#0
        beq @@allowed              ; Swap: ignore occupancy

        ldr r0,[r5,#0xC]            ; tile.monster
        cmp r0,#0
        beq @@allowed
        cmp r0,r4                   ; Ignore moving entity itself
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
        add sp,sp,#12
        pop {r4-r7,pc}

.pool