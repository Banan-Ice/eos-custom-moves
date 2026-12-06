;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetTileAtEntity
        .definelabel GetTileAtEntity, 0x22E1F68
    .endif

GetTileObjectAtEntity:
    ;-----------------------------------------------------------------
    ; Gets the item/trap entity currently occupying a monster's tile.
    ;
    ; r0: Monster entity pointer
    ;
    ; return r0: Tile object entity pointer, or 0 if none/invalid
    ;-----------------------------------------------------------------

        cmp r0,#0
        bxeq lr

        push {r4,lr}

        bl GetTileAtEntity
        cmp r0,#0
        ldrne r0,[r0,#0x10]       ; tile.object (item or trap)

        pop {r4,pc}

.pool