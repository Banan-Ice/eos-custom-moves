;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef UpdateEntityPixelPos
    .definelabel UpdateEntityPixelPos, 0x022E2380
.endif
.ifndef DUNGEON_PTR
    .definelabel DUNGEON_PTR, 0x02354138
.endif
.ifndef Memcpy32
    .definelabel Memcpy32, 0x0200330C
.endif
.ifndef DrawTileGrid
    .definelabel DrawTileGrid, 0x02337FF8
.endif
.ifndef HideTileGrid
    .definelabel HideTileGrid, 0x0233836C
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

SelectTile:
    ; -----------------------------------------------------------------------------
    ; Interactively selects a tile in the starting position's room using the D-Pad.
    ; The camera slides back to the user on confirmation or cancellation.
    ;
    ; Requires SlideCameraToMonster (lib/PointCameraToPos.asm) in caller.
    ;
    ; r0: User entity pointer
    ; r1: Optional starting tile position pointer (signed int16 X/Y) 
    ;     0 to use the user's position
    ;
    ; return r0: 1 = A confirmed, 
    ;            0 = B cancelled / invalid input
    ;        r1: Selected position (packed int16 X/Y)
    ;            0 if cancelled / invalid
    ;        r2: Monster entity occupying selected tile. 
    ;            0 if empty/cancelled
    ;            (temporary camera entity is excluded)
    ; -----------------------------------------------------------------------------

        cmp r0,#0
        beq @@invalid

        push {r4-r11,lr}
        sub sp,sp,#0xC4

        mov r4,r0                  ; User
        mov r5,r1                  ; Optional starting position pointer

        ldr r8,=DUNGEON_PTR
        ldr r8,[r8]
        cmp r8,#0
        beq @@fail_no_camera
        add r8,r8,#0x1A000        ; Dungeon camera data block

        ; Determine the room that may be selected.
        cmp r5,#0
        bne @@custom_start
        ldrb r9,[r4,#0x25]
        cmp r9,#0xFF
        beq @@fail_no_camera
        b @@copy_entity

    @@custom_start:
        ; Validate the optional starting tile before changing camera state.
        ldrsh r0,[r5]             ; Starting tile X
        ldrsh r1,[r5,#2]          ; Starting tile Y
        cmp r0,#2
        blt @@fail_no_camera
        cmp r0,#31
        bgt @@fail_no_camera
        cmp r1,#2
        blt @@fail_no_camera
        cmp r1,#55
        bgt @@fail_no_camera
        bl GetTileSafe
        cmp r0,#0
        beq @@fail_no_camera
        ldrb r9,[r0,#7]           ; Room ID of the starting tile
        cmp r9,#0xFF
        beq @@fail_no_camera
        ldrb r1,[r0,#1]           ; Same terrain restriction as cursor
        tst r1,#0x20
        bne @@fail_no_camera

    @@copy_entity:
        ; Copy the user's entity (used only to control the camera.)
        add r11,sp,#0x08
        mov r0,r11
        mov r1,r4
        mov r2,#0xB8
        bl Memcpy32

        ; Optional start: update only the TEMPORARY camera entity.
        cmp r5,#0
        beq @@camera_ready

        ldrh r0,[r5]             ; Starting X (int16)
        strh r0,[r11,#4]         ; Temporary entity logical X
        ldrh r0,[r5,#2]          ; Starting Y (int16)
        strh r0,[r11,#6]         ; Temporary entity logical Y
        strb r9,[r11,#0x25]      ; Starting tile room ID

        mov r0,r11               ; Only the temporary camera entity
        mov r1,#0                ; Convert its logical XY to pixel_pos
        bl UpdateEntityPixelPos

    @@camera_ready:
        ; Switch camera-follow pointer to the temporary entity.
        mov r0,#0
        strb r0,[r11,#0x20]
        str r11,[r8,#0x22C]

        ; Draw the targeting grid at the starting tile.
        bl HideTileGrid
        add r0,r11,#4            ; Copied entity's logical position
        mov r1,#0
        mov r2,#1
        mov r3,#1
        bl DrawTileGrid

        ; A/B must first be released.
        mov r10,#0

    @@input_loop:
        mov r0,#0
        bl AdvanceFrame

        mov r0,#0                  ; Controller 0
        mov r1,sp                  ; Button buffer
        bl GetHeldButtons
        ldrb r2,[sp]

        ; Disarm confirm/cancel until both A and B have been released.
        cmp r10,#0
        bne @@buttons_ready
        tst r2,#3                  ; A=0x01, B=0x02
        bne @@input_loop
        mov r10,#1

    @@buttons_ready:
        tst r2,#2                  ; B: cancel
        bne @@cancel
        tst r2,#1                  ; A: confirm
        bne @@confirm

        ; Candidate movement in tile units (-1/0/+1).
        ; Up has priority over Down; Left over Right.
        mov r6,#0                  ; delta X
        mov r7,#0                  ; delta Y

        tst r2,#0x40               ; Up
        mvnne r7,#0                ; -1
        bne @@choose_x
        tst r2,#0x80               ; Down
        movne r7,#1

    @@choose_x:
        tst r2,#0x20               ; Left
        mvnne r6,#0                ; -1
        bne @@candidate
        tst r2,#0x10               ; Right
        movne r6,#1

    @@candidate:
        orrs r0,r6,r7
        beq @@input_loop           ; No D-pad movement

        ; Calculate candidate tile coordinates.
        ldrsh r0,[r11,#4]
        add r0,r0,r6
        ldrsh r1,[r11,#6]
        add r1,r1,r7

        ; Preserve CameraMode's tile map limits.
        cmp r0,#2
        blt @@input_loop
        cmp r0,#31
        bgt @@input_loop
        cmp r1,#2
        blt @@input_loop
        cmp r1,#55
        bgt @@input_loop

        ; Restrict selection to the starting tile's room and the same terrain mask.
        bl GetTileSafe
        cmp r0,#0
        beq @@input_loop
        ldrb r1,[r0,#7]            ; Candidate room ID
        cmp r1,r9
        bne @@input_loop
        ldrb r1,[r0,#1]            ; Tile terrain flags
        tst r1,#0x20
        bne @@input_loop

        ; Advance the camera entity graphically by exactly one tile.
        bl HideTileGrid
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
        subs r10,r10,#1
        bne @@slide_frame

        ; Update the temporary entity's LOGICAL position after the slide.
        ldrsh r0,[r11,#4]
        add r0,r0,r6,asr #10
        strh r0,[r11,#4]
        ldrsh r0,[r11,#6]
        add r0,r0,r7,asr #10
        strh r0,[r11,#6]

        ; Redraw the grid at the new selected tile.
        add r0,r11,#4
        mov r1,#0
        mov r2,#1
        mov r3,#1
        bl DrawTileGrid
        mov r10,#1                 ; Buttons are already armed
        b @@input_loop

    @@confirm:
        ; Return the packed logical X/Y value directly in r1.
        ldr r7,[r11,#4]            ; Packed X (low 16 bits), Y (high 16 bits)

        ; Read the REAL dungeon tile's monster pointer, not the camera copy.
        ldrsh r0,[r11,#4]
        ldrsh r1,[r11,#6]
        bl GetTileSafe
        cmp r0,#0
        ldrne r6,[r0,#0xC]        ; NULL if no monster occupies this tile
        moveq r6,#0
        cmp r6,r11                ; Never return the temporary camera entity
        moveq r6,#0

        mov r5,#1   
        b @@restore_camera

    @@cancel:
        mov r5,#0                 ; Cancelled
        mov r6,#0                 ; No selected occupant
        mov r7,#0                 ; No selected coordinates

    @@restore_camera:
        bl HideTileGrid

        ; Slide the camera back to the original user in 16 frames.
        mov r0,r4                  ; Destination: original user
        mov r1,r4                  ; Source entity for temporary copy
        mov r2,r11                 ; Existing 0xB8-byte camera buffer
        mov r3,#16                 ; Slide duration (frames)
        bl SlideCameraToMonster

        mov r0,r5                  ; Confirmation status (0/1)
        mov r1,r7                  ; Packed selected X/Y, or 0
        mov r2,r6                  ; Selected monster entity or NULL
        add sp,sp,#0xC4
        pop {r4-r11,pc}

    @@fail_no_camera:
        mov r0,#0
        mov r1,#0                  ; No selected coordinates
        mov r2,#0                  ; No selected occupant
        add sp,sp,#0xC4
        pop {r4-r11,pc}

    @@invalid:
        mov r0,#0
        mov r1,#0
        mov r2,#0
        bx lr

.pool