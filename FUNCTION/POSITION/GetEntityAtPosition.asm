;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif

GetEntityAtPosition:
    ;-----------------------------------------------------------------
    ; Returns the monster entity occupying a given dungeon position.
    ;
    ; r0: Position pointer (signed 16-bit X/Y)
    ;
    ; return r0: Monster entity pointer, or 0 if absent/invalid
    ;-----------------------------------------------------------------

        cmp r0,#0
        bxeq lr

        push {r4,lr}

        mov r4,r0
        ldrsh r0,[r4]             ; X
        ldrsh r1,[r4,#2]          ; Y
        bl GetTileSafe

        cmp r0,#0
        ldrne r0,[r0,#0xC]       ; tile.monster

        pop {r4,pc}

.pool