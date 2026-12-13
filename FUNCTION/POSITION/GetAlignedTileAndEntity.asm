;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

.ifndef DIRECTIONS_XY
    .definelabel DIRECTIONS_XY, 0x2352328
.endif
.ifndef GetTileSafe
    .definelabel GetTileSafe, 0x2336D34
.endif

GetAlignedTileAndEntity:
    ;-----------------------------------------------------------------
    ; Finds the tile N steps in a direction relative to the entity's facing,
    ; plus its tile pointer and occupant (if any). Negative N looks backward
    ; along the selected direction. Does not check intermediate obstacles.
    ;
    ; r0: Entity pointer
    ; r1: Signed distance N in tiles (+forward, -backward, 0=current tile)
    ; r2: Signed relative direction offset (0=facing, +1=next direction, etc.)
    ;
    ; return:
    ;   r0: Destination X
    ;   r1: Destination Y
    ;   r2: Tile pointer at destination, or 0 if invalid
    ;   r3: Monster entity pointer on the tile, or 0 if none
    ;-----------------------------------------------------------------

        push {r4-r7,lr}
        sub sp,sp,#4                   ; Maintain 8-byte stack alignment

        mov r4,r0                      ; Origin entity
        mov r5,r1                      ; Signed distance N
        mov r7,r2                      ; Relative facing offset (signed)

        cmp r4,#0
        beq @@invalid
        ldr r0,[r4,#0xB4]              ; Monster data
        cmp r0,#0
        beq @@invalid

        ldrb r6,[r0,#0x4C]             ; Facing direction
        add r6,r6,r7                   ; Apply relative offset (may be negative)
        and r6,r6,#7                   ; Wrap direction to 0..7

        ; Read the direction vector (signed X/Y steps).
        ldr r0,=DIRECTIONS_XY
        add r0,r0,r6,lsl #2
        ldrsh r6,[r0]                  ; Direction X (-1, 0, or 1)
        ldrsh r7,[r0,#2]               ; Direction Y (-1, 0, or 1)

        ; Destination = origin position + N * direction vector.
        ldrsh r0,[r4,#4]               ; Origin X
        mla r0,r6,r5,r0                ; Destination X
        ldrsh r1,[r4,#6]               ; Origin Y
        mla r1,r7,r5,r1                ; Destination Y

        mov r4,r0                      ; Preserve X across GetTileSafe
        mov r5,r1                      ; Preserve Y across GetTileSafe

        ; Read destination tile and its monster pointer, if any.
        bl GetTileSafe                 ; r0 = tile pointer or NULL
        mov r2,r0                      ; Return tile pointer
        cmp r2,#0
        ldrne r3,[r2,#0xC]             ; tile.monster
        moveq r3,#0

        mov r0,r4                      ; Return destination X
        mov r1,r5                      ; Return destination Y
        b @@end

    @@invalid:
        mov r0,#0
        mov r1,#0
        mov r2,#0
        mov r3,#0

    @@end:
        add sp,sp,#4
        pop {r4-r7,pc}

.pool