;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef DUNGEON_PTR
        .definelabel DUNGEON_PTR, 0x2354138
    .endif
    .ifndef SECONDARY_TERRAIN_TYPES
        .definelabel SECONDARY_TERRAIN_TYPES, 0x20A206C
    .endif

GetCurrentSecondaryTerrainType:
    ;-----------------------------------------------------------------
    ; Reads the secondary terrain type associated with the current
    ; dungeon tileset. Does not apply floor-specific overrides.
    ;
    ; No arguments.
    ;
    ; return r0:
    ;   0 = water
    ;   1 = lava
    ;   2 = chasm
    ;  -1 = missing dungeon / invalid or background tileset
    ;-----------------------------------------------------------------

        ldr r0,=DUNGEON_PTR
        ldr r0,[r0]
        cmp r0,#0
        beq @@invalid

        ; Read dungeon.gen_and_tile_info.gen_info.tileset_id
        add r0,r0,#0x4000
        ldrsh r0,[r0,#0xD4]

        ; Table has 200 entries; IDs > 0xAA are background tilesets
        cmp r0,#0
        blt @@invalid
        cmp r0,#0xAA
        bgt @@invalid

        ldr r1,=SECONDARY_TERRAIN_TYPES
        ldrb r0,[r1,r0]
        bx lr

    @@invalid:
        mvn r0,#0
        bx lr