;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef DUNGEON_PTR
    .definelabel DUNGEON_PTR, 0x02354138
.endif
.ifndef SECONDARY_TERRAIN_TYPES
    .definelabel SECONDARY_TERRAIN_TYPES, 0x020A206C
.endif
.ifndef GetTileSafe
    .definelabel GetTileSafe, 0x02336D34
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
    ;  -1 = invalid/background tileset
    ;-----------------------------------------------------------------
        ldr r0,=DUNGEON_PTR
        ldr r0,[r0]
        cmp r0,#0
        beq @@invalid

        ; Dungeon generation tileset ID at dungeon + 0x40D4.
        add r0,r0,#0x4000
        ldrsh r0,[r0,#0xD4]

        ; Only ordinary dungeon tilesets are supported (0..0xAA).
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
    ;        r1: raw tile terrain type:
    ;             0 = Wall
    ;             1 = normal
    ;             2 = secondary
    ;             3 = Chasm
    ;             -1 = -1 invalid entity/tile
    ;-----------------------------------------------------------------

        push {r4,lr}

        cmp r0,#0
        beq @@invalid
        mov r4,r0

        ldrsh r0,[r4,#4]
        ldrsh r1,[r4,#6]
        bl GetTileSafe
        cmp r0,#0
        beq @@invalid

        ldrh r4,[r0]
        and r4,r4,#3             ; Raw tile terrain type (0..3)

        cmp r4,#3                 ; Actual TERRAIN_CHASM tile
        beq @@chasm
        cmp r4,#2                 ; TERRAIN_SECONDARY tile
        bne @@normal

        ; Classify the secondary terrain of this dungeon tileset.
        bl GetCurrentSecondaryTerrainType
        mov r1,r4                 ; Raw tile type = 2
        pop {r4,pc}

    @@chasm:
        mov r0,#2                 ; Chasm (entity-facing enum)
        mov r1,r4                 ; Raw tile type = 3
        pop {r4,pc}

    @@normal:
        mvn r0,#0                 ; Not secondary terrain
        mov r1,r4                 ; Raw tile type = 0 or 1
        pop {r4,pc}

    @@invalid:
        mvn r0,#0
        mvn r1,#0                 ; Invalid raw tile type
        pop {r4,pc}

.pool