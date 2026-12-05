;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/GetCurrentSecondaryTerrainType.asm"

GetEntitySecondaryTerrainType:
    ;-----------------------------------------------------------------
    ; Classifies the entity's CURRENT tile.
    ;
    ; r0: Entity pointer
    ;
    ; return r0: -1 = normal terrain / invalid
    ;             0 = water
    ;             1 = lava
    ;             2 = chasm
    ;-----------------------------------------------------------------

        push {r4,lr}
        
        cmp r0,#0
        beq @@none
        mov r4,r0

        ldrsh r0,[r4,#4]
        ldrsh r1,[r4,#6]
        bl GetTileSafe
        cmp r0,#0
        beq @@none

        ldrh r0,[r0]
        and r0,r0,#3
        cmp r0,#3                  ; TERRAIN_CHASM tile
        beq @@chasm
        cmp r0,#2                  ; TERRAIN_SECONDARY tile
        bne @@none

        bl GetCurrentSecondaryTerrainType
        pop {r4,pc}

    @@chasm:
        mov r0,#2
        pop {r4,pc}

    @@none:
        mvn r0,#0
        pop {r4,pc}
