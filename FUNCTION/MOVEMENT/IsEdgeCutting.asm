;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif

IsEdgeCutting:
    ;-----------------------------------------------------------------
    ; Detects a forbidden one-tile diagonal wall corner using the native
    ; walkable_neighbor_flags[2] (tile + 0xA).
    ;
    ; r0: Moving entity pointer
    ; r1: Destination position pointer (signed int16 X/Y)
    ;
    ; return r0: 1 = diagonal not allowed
    ;            0 = diagonal allowed OR move is not a one-tile diagonal
    ;-----------------------------------------------------------------

        push {r4-r6,lr}

        mov r4,r0                  ; Entity
        mov r5,r1                  ; Destination position
        cmp r4,#0
        beq @@not_cutting
        cmp r5,#0
        beq @@not_cutting

        ; dx must be +1 or -1.
        ldrsh r2,[r5]              ; Destination X
        ldrsh r3,[r4,#4]           ; Origin X
        sub r2,r2,r3               ; dx
        cmp r2,#1
        beq @@check_dy
        cmn r2,#1
        bne @@not_cutting

    @@check_dy:
        ; dy must be +1 or -1.
        ldrsh r3,[r5,#2]           ; Destination Y
        ldrsh r0,[r4,#6]           ; Origin Y
        sub r3,r3,r0               ; dy
        cmp r3,#1
        beq @@get_mask
        cmn r3,#1
        bne @@not_cutting

    @@get_mask:
        ; Direction indices: SE=1, NE=3, NW=5, SW=7.
        cmp r2,#1                  ; East or West?
        bne @@west
        cmp r3,#1
        moveq r6,#0x02             ; Southeast, direction 1
        movne r6,#0x08             ; Northeast, direction 3
        b @@read_origin

    @@west:
        cmp r3,#1
        moveq r6,#0x80             ; Southwest, direction 7
        movne r6,#0x20             ; Northwest, direction 5

    @@read_origin:
        ; Read origin tile's precomputed permissions for mobility type 2
        ; (non-wall terrain, without cutting wall corners).
        ldrsh r0,[r4,#4]
        ldrsh r1,[r4,#6]
        bl GetTileSafe
        cmp r0,#0
        beq @@cutting              ; Invalid origin: reject diagonal
        ldrb r0,[r0,#0xA]          ; walkable_neighbor_flags[2]
        tst r0,r6
        beq @@cutting

    @@not_cutting:
        mov r0,#0
        pop {r4-r6,pc}

    @@cutting:
        mov r0,#1
        pop {r4-r6,pc}

.pool