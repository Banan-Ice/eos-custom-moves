;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/IsNormalTile.asm"

IsNormalTile:
    ;-----------------------------------------------------------------
    ; Checks whether a tile has TERRAIN_NORMAL terrain flags.
    ; Does NOT check passability or entity occupancy.
    ;
    ; r0: Position pointer (X/Y signed 16-bit values)
    ;
    ; return r0: 1 = normal terrain
    ;            0 = null position/tile, wall, secondary, or chasm
    ;-----------------------------------------------------------------

    cmp r0,#0
    beq @@not_normal

    push {lr}
    sub sp,sp,#4                  ; Keep 8-byte stack alignment

    mov r2,r0                     ; Position pointer
    ldrsh r0,[r2]                 ; X
    ldrsh r1,[r2,#2]              ; Y
    bl GetTileSafe
    cmp r0,#0
    beq @@not_normal_stacked

    ldrh r0,[r0]                  ; terrain_flags
    and r0,r0,#3                  ; terrain_type (lower 2 bits)
    cmp r0,#1                     ; TERRAIN_NORMAL
    moveq r0,#1
    movne r0,#0
    b @@end

@@not_normal_stacked:
    mov r0,#0
@@end:
    add sp,sp,#4
    pop {pc}

@@not_normal:
    mov r0,#0
    bx lr

.pool