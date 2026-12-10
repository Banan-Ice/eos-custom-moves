;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetFrontTile.asm"
    ; .include "lib/GetFrontEntity.asm"

GetFrontEntity:
    ;-----------------------------------------------------------------
    ; Gets the monster entity directly in front of an entity.
    ;
    ; r0: Entity pointer
    ;
    ; return r0: Monster entity pointer
    ;   0 = No monster / invalid entity or tile
    ;-----------------------------------------------------------------

        cmp r0,#0
        bxeq lr

        push {r4,lr}

        bl GetFrontTile
        bl GetTileSafe

        cmp r0,#0
        ldrne r0,[r0,#0xC]     ; tile.monster

        pop {r4,pc}

.pool
