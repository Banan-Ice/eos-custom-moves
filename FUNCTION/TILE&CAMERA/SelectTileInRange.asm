;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef GetChebyshevDistance
    .definelabel GetChebyshevDistance, 0x022E9A3C
.endif
.ifndef DrawTileGrid
    .definelabel DrawTileGrid, 0x02337FF8
.endif
.ifndef DUNGEON_PTR
    .definelabel DUNGEON_PTR, 0x02354138
.endif
.ifndef CommitGridSubtiles
    .definelabel CommitGridSubtiles, 0x02052198
.endif
.ifndef GetTileSafe
    .definelabel GetTileSafe, 0x02336D34
.endif
.ifndef GetHeldButtons
    .definelabel GetHeldButtons, 0x020061EC
.endif
.ifndef IncrementEntityPixelPosXY
    .definelabel IncrementEntityPixelPosXY, 0x022E23D0
.endif
.ifndef AdvanceFrame
    .definelabel AdvanceFrame, 0x022EA990
.endif
.ifndef Memcpy32
    .definelabel Memcpy32, 0x0200330C
.endif
.ifndef UpdateEntityPixelPos
    .definelabel UpdateEntityPixelPos, 0x022E2380
.endif
.ifndef HideTileGrid
    .definelabel HideTileGrid, 0x0233836C
.endif

SelectTileInRange:
    ;-----------------------------------------------------------------
    ; Selects a tile inside a fixed-origin SQUARE range.
    ; The range is relative to the FIXED starting position
    ; Selection can cross room boundaries.
    ; Cursor movement is limited ONLY by square range and map bounds.
    ;
    ; r0: User entity pointer
    ; r1: Optional origin position pointer (0 = user's current tile)
    ; r2: Maximum range (>= 0; range 0 = center only)
    ;
    ; return r0: 1 = confirmed
    ;            0 = cancelled / invalid
    ;        r1: Packed selected XY (or 0)
    ;        r2: Occupying monster entity (or 0)
    ;-----------------------------------------------------------------

        cmp r0,#0
        beq @@invalid
        cmp r2,#0
        blt @@invalid

        push {r4-r11,lr}
        sub sp,sp,#0x1D4
        mov r4,r0                  ; User
        mov r5,r1                  ; Optional origin pointer
        mov r9,r2                  ; Maximum square range

        ; Check dungeon before the optional GetTileSafe origin validation.
        ldr r0,=DUNGEON_PTR
        ldr r0,[r0]
        cmp r0,#0
        beq @@failed

        cmp r5,#0
        bne @@custom_origin

        ldr r0,[r4,#4]             ; User's packed XY
        str r0,[sp,#0xC0]
        b @@copy_entity

    @@custom_origin:
        ; Snapshot caller's origin before any native calls.
        ldr r0,[r5]
        str r0,[sp,#0xC0]
        ldrsh r0,[sp,#0xC0]
        ldrsh r1,[sp,#0xC2]
        cmp r0,#2
        blt @@failed
        cmp r0,#31
        bgt @@failed
        cmp r1,#2
        blt @@failed
        cmp r1,#55
        bgt @@failed
        bl GetTileSafe
        cmp r0,#0
        beq @@failed
        ldrb r1,[r0,#1]
        tst r1,#0x20                ; Preserve the original selection restriction
        bne @@failed

    @@copy_entity:
        ; Create the camera cursor in SelectTileInRange's own stack frame.
        ; Its memory remains valid until SlideCameraToMonster returns.
        add r11,sp,#0x08            ; Temporary entity buffer (0xB8 bytes)
        mov r0,r11                  ; Destination
        mov r1,r4                   ; Source: real user
        mov r2,#0xB8
        bl Memcpy32

        ; If a custom origin was supplied, move the temporary copy there.
        ; Otherwise its tile/pixel positions already match the real user.
        cmp r5,#0
        beq @@camera_ready
        ldr r0,[sp,#0xC0]           ; Snapshotted origin XY
        str r0,[r11,#4]             ; Temporary entity's logical position
        mov r0,r11
        mov r1,#0
        bl UpdateEntityPixelPos

    @@camera_ready:
        mov r0,#0
        strb r0,[r11,#0x20]         ; Hide the temporary entity
        ldr r0,=DUNGEON_PTR
        ldr r0,[r0]
        add r0,r0,#0x1A000
        str r11,[r0,#0x22C]         ; Make the camera follow the cursor

        ; Update camera scroll before creating the highlight layer.
        mov r0,#0
        bl AdvanceFrame

        ; Compute terrain eligibility ONCE for the fixed square range.
        ; Each bit corresponds to a map tile: index = Y*32 + X.
        mov r0,r4                  ; Real user
        add r1,sp,#0xC0            ; Fixed origin
        mov r2,r9                  ; Maximum square range
        add r3,sp,#0xD4            ; 256-byte output bitmap
        bl CalculateRangeTiles

        ; Initialize the native grid ONCE. DrawRangeHighlights below
        ; will repaint the cursor red along with the visible cache.
        add r0,r11,#4
        mov r1,#0                  ; Direction unused in single-tile mode
        mov r2,#1                  ; Native single-tile BG initialization
        mov r3,#1                  ; Enable the grid overlay
        bl DrawTileGrid

        ; Paint visible tiles using precomputed eligibility (no terrain calls).
        add r0,r11,#4              ; Cursor position
        add r1,sp,#0xD4            ; Eligibility bitmap
        bl DrawRangeHighlights

        bl GetRangeViewportKey
        str r0,[sp,#0xCC]          ; Initial 8-pixel scroll key
        mov r10,#0                 ; Wait for A/B release

    @@input_loop:
        mov r0,#0
        bl AdvanceFrame
        mov r0,#0
        mov r1,sp
        bl GetHeldButtons
        ldrb r2,[sp]

        cmp r10,#0
        bne @@buttons_ready
        tst r2,#3
        bne @@input_loop
        mov r10,#1

    @@buttons_ready:
        tst r2,#2                  ; B: cancel
        bne @@cancel
        tst r2,#1                  ; A: confirm
        bne @@confirm

        mov r6,#0
        mov r7,#0
        tst r2,#0x40               ; Up
        mvnne r7,#0
        bne @@choose_x
        tst r2,#0x80               ; Down
        movne r7,#1
    @@choose_x:
        tst r2,#0x20               ; Left
        mvnne r6,#0
        bne @@candidate
        tst r2,#0x10               ; Right
        movne r6,#1

    @@candidate:
        orrs r0,r6,r7
        beq @@input_loop

        ldrsh r0,[r11,#4]
        add r0,r0,r6
        ldrsh r1,[r11,#6]
        add r1,r1,r7
        cmp r0,#2
        blt @@input_loop
        cmp r0,#31
        bgt @@input_loop
        cmp r1,#2
        blt @@input_loop
        cmp r1,#55
        bgt @@input_loop

        ; Square range via native Chebyshev distance (diagonals included).
        ; Store candidate XY in memory so we can pass position pointers.
        strh r0,[sp,#0xC8]
        strh r1,[sp,#0xCA]
        add r0,sp,#0xC0           ; Fixed origin position
        add r1,sp,#0xC8           ; Candidate position
        bl GetChebyshevDistance   ; r0 = max(abs(dx),abs(dy))
        cmp r0,r9
        bgt @@input_loop

        ; Animate by exactly one tile (6 frames), without hiding the overlay.
        mov r6,r6,lsl #10
        mov r7,r7,lsl #10
        mov r10,#6
    @@slide_frame:
        mov r0,r11
        mov r1,r6
        mov r2,r7
        bl IncrementEntityPixelPosXY
        mov r0,#0
        bl AdvanceFrame

        ; The scroll can change DURING a 6-frame move.
        ; Paint newly exposed 8px BG edge(s) as the camera scrolls.
        ; This replaces stale ring-buffer data without redrawing 108 tiles.
        bl GetRangeViewportKey
        ldr r1,[sp,#0xCC]          ; Previous camera subtile scroll
        cmp r0,r1
        beq @@slide_same_subtile
        str r0,[sp,#0xCC]
        mov r3,r0                  ; New packed camera scroll
        mov r2,r1                  ; Previous packed camera scroll
        add r0,r11,#4              ; Logical cursor (old tile during slide)
        add r1,sp,#0xD4            ; Eligibility bitmap
        bl DrawRangeHighlightsScrolled
    @@slide_same_subtile:
        subs r10,r10,#1
        bne @@slide_frame

        ; The scrolling strips have already refreshed new BG ring entries.
        ; Save the old logical position before advancing the cursor, so we
        ; can restore only its previous color at the final camera position.
        ldr r0,[r11,#4]             ; Packed old cursor XY
        str r0,[sp,#0xC4]

        ldrsh r0,[r11,#4]
        add r0,r0,r6,asr #10
        strh r0,[r11,#4]
        ldrsh r0,[r11,#6]
        add r0,r0,r7,asr #10
        strh r0,[r11,#6]

        ; Only TWO tiles need updating now: old=yellow/blank, new=red.
        ; The shared context is initialized once and committed once.
        add r0,sp,#0xC4           ; Old cursor position*
        add r1,r11,#4             ; New cursor position*
        add r2,sp,#0xD4           ; Eligibility bitmap*
        bl DrawRangeCursorChange

    @@next_input:
        mov r10,#1
        b @@input_loop

    @@confirm:
        ldr r7,[r11,#4]           ; Packed selected XY
        ldrsh r0,[r11,#4]
        ldrsh r1,[r11,#6]
        bl GetTileSafe
        cmp r0,#0
        ldrne r6,[r0,#0xC]
        moveq r6,#0
        mov r5,#1
        b @@restore_camera

    @@cancel:
        mov r5,#0
        mov r6,#0
        mov r7,#0

    @@restore_camera:
        ; Hide before the camera restores its original position.
        bl HideTileGrid
        mov r0,r4                  ; Real user to return to
        mov r1,r4                  ; Source entity for the camera slide
        mov r2,r11                 ; Caller-owned temporary entity
        mov r3,#16                 ; Original return duration (16 frames)
        bl SlideCameraToMonster
        mov r0,r5
        mov r1,r7
        mov r2,r6
        add sp,sp,#0x1D4
        pop {r4-r11,pc}

    @@failed:
        mov r0,#0
        mov r1,#0
        mov r2,#0
        add sp,sp,#0x1D4
        pop {r4-r11,pc}

    @@invalid:
        mov r0,#0
        mov r1,#0
        mov r2,#0
        bx lr
.pool