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
; .include "lib/IsEdgeCutting.asm"
; .include "lib/CanForceMoveToTile.asm"

CanForceMoveToTile:
    ;-----------------------------------------------------------------
    ; Checks terrain compatibility, optionally checking occupancy.
    ; Forced movement can enter secondary/chasm terrain, but not walls.
    ; Optional diagonal corner cutting control for adjacent steps.
    ;
    ; r0: Entity pointer
    ; r1: Destination position pointer (X/Y signed int16)
    ; r2: Check monster occupancy (0=no, nonzero=yes)
    ; r3: Allow cutting corners (0=no, nonzero=yes)
    ;
    ; return r0:
    ;   0 = blocked terrain / forbidden diagonal / invalid destination
    ;   1 = occupied by another monster (only if r2 != 0)
    ;   2 = terrain allowed by normal standing rules
    ;   3 = secondary/chasm terrain allowed by forced-movement exception
    ;-----------------------------------------------------------------

        push {r4-r8,lr}              ; 24 bytes
        sub sp,sp,#8                 ; [sp] destination XY (4 bytes + padding)

        mov r4,r0                    ; Entity
        mov r7,r2                    ; Occupancy flag
        mov r8,r3                    ; Allow corner cutting

        cmp r4,#0
        beq @@blocked
        cmp r1,#0
        beq @@blocked

        ldrh r2,[r1]                 ; Copy destination X
        strh r2,[sp]
        ldrh r2,[r1,#2]              ; Copy destination Y
        strh r2,[sp,#2]

        ; Destination's normal standing check (ignoring monster occupancy).
        mov r0,r4
        mov r1,sp
        bl CannotStandOnTileNoMonsterCheck
        mov r6,#2
        cmp r0,#0
        movne r6,#3

        ; Inspect destination terrain and flags.
        mov r0,sp                    ; Position pointer
        bl GetTileTerrainInfo        ; r0 = tile, r1 = type, r2 = flags
        cmp r0,#0
        beq @@blocked
        mov r5,r0

        cmp r6,#3
        bne @@corner_check
        tst r2,#0x10                 ; Impassable wall
        bne @@blocked
        cmp r1,#2                    ; Only secondary/chasm exception
        blo @@blocked

    @@corner_check:
        cmp r8,#0
        bne @@check_occupant         ; Corner cutting permitted

        ; diagonal wall-edge detection
        mov r0,r4                    ; Moving entity
        mov r1,sp                    ; Destination XY
        bl IsEdgeCutting
        cmp r0,#0
        bne @@blocked                ; Forbidden wall corner

    @@check_occupant:
        cmp r7,#0
        beq @@allowed
        ldr r0,[r5,#0xC]             ; tile.monster
        cmp r0,#0
        beq @@allowed
        cmp r0,r4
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
        pop {r4-r8,pc}

.pool