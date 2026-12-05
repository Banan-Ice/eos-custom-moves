;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/IsSecondaryTile.asm"

IsSecondaryTile:
    ;-----------------------------------------------------------------
    ; Checks whether a tile has secondary terrain flags.
    ; Does NOT check passability or entity occupancy.
    ;
    ; r0: Position pointer (X/Y signed 16-bit values)
    ; r1: Include chasms (0 = water/lava only, nonzero = also chasm)
    ;
    ; return r0: 1 = secondary terrain (or chasm if enabled)
    ;            0 = anything else / invalid position or tile
    ;-----------------------------------------------------------------

    cmp r0,#0
    beq @@not_secondary

    push {r4,lr}                  ; 8 bytes: preserve alignment
    mov r4,r1                     ; Save include-chasm flag

    ldrsh r1,[r0,#2]              ; Y
    ldrsh r0,[r0]                 ; X
    bl GetTileSafe
    cmp r0,#0
    beq @@not_secondary_stacked

    ldrh r0,[r0]                  ; terrain_flags
    and r0,r0,#3                  ; terrain_type (lower 2 bits)
    cmp r0,#2                     ; TERRAIN_SECONDARY
    beq @@secondary
    cmp r0,#3                     ; TERRAIN_CHASM
    bne @@not_secondary_stacked
    cmp r4,#0                     ; Is chasm allowed?
    beq @@not_secondary_stacked

@@secondary:
    mov r0,#1
    pop {r4,pc}

@@not_secondary_stacked:
    mov r0,#0
    pop {r4,pc}

@@not_secondary:
    mov r0,#0
    bx lr

.pool