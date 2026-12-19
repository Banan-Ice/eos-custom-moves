; ------------------------------------------------------------------------------
; POINT CAMERA TO POSITION VIA TEMPORARY ENTITY (EU)
; ------------------------------------------------------------------------------
.ifndef DUNGEON_PTR
    .definelabel DUNGEON_PTR, 0x02354138
.endif
.ifndef Memcpy32
    .definelabel Memcpy32, 0x0200330C
.endif
.ifndef UpdateEntityPixelPos
    .definelabel UpdateEntityPixelPos, 0x022E2380
.endif
.ifndef AdvanceFrame
    .definelabel AdvanceFrame, 0x022EA990
.endif

PointCameraToPos:
    ; --------------------------------------------------------------------------
    ; Follow a temporary entity at the requested position.
    ;
    ;   r0 = pointer to desired position {int16 x, int16 y}
    ;   r1 = source entity pointer
    ;   r2 = pointer to writable temporary entity buffer (0xB8 bytes)
    ;   r3 = slide duration: 0 = instant 
    ;                        1,2,4,8,16,32,64,128,256 = frames
    ;
    ; Returns r0 = previous camera_target (may be NULL).
    ;
    ; Non-power-of-two or >256 durations fall back to instant mode.
    ; IMPORTANT: Caller owns r2 buffer. Keep it alive until camera is restored.
    ; --------------------------------------------------------------------------

        push {r4-r11,lr}
        sub sp,sp,#0x24 

        cmp r0,#0
        beq @@fail
        cmp r1,#0
        beq @@fail
        cmp r2,#0
        beq @@fail

        mov r4,r0                  ; Destination position pointer
        mov r5,r1                  ; Original entity
        mov r6,r2                  ; Temporary entity (caller-owned)
        mov r11,r3                 ; Slide duration (frames)

        ldr r7,=DUNGEON_PTR
        ldr r7,[r7]
        cmp r7,#0
        beq @@fail
        add r7,r7,#0x1A000
        add r7,r7,#0x200           ; r7 = dungeon + 0x1A200
        ldr r8,[r7,#0x2C]          ; Previous camera target

        ; Save the current camera center BEFORE changing camera_target.
        ; camera_pixel_pos stores the top-left scroll in pixels. The native
        ; camera centers an entity with a horizontal offset of 128 and a
        ; vertical offset of 108; pixel_pos uses 8 fractional bits.
        ldr r0,[r7,#0x1C]
        str r0,[sp,#0x00]         ; Start logical position (packed X/Y)
        ldrsh r0,[r7,#0x24]
        add r0,r0,#128
        mov r0,r0,lsl #8
        str r0,[sp,#0x04]         ; Start pixel_pos.x in fixed-point 24.8
        ldrsh r0,[r7,#0x26]
        add r0,r0,#108
        mov r0,r0,lsl #8
        str r0,[sp,#0x08]         ; Start pixel_pos.y in fixed-point 24.8

        ; Create the camera-only entity with native final pixel coordinates.
        mov r0,r6
        mov r1,r5
        mov r2,#0xB8
        bl Memcpy32

        ldr r0,[r4]
        str r0,[sp,#0x0C]         ; Target logical position
        str r0,[r6,#4]
        mov r0,#0
        strb r0,[r6,#0x20]
        mov r0,r6
        mov r1,#0
        bl UpdateEntityPixelPos

        ; Compute pixel and tile deltas once, so every intermediate frame is
        ; derived from the exact start/end and the last frame is exact.
        ldr r0,[r6,#0x0C]
        ldr r1,[sp,#0x04]
        sub r0,r0,r1
        str r0,[sp,#0x10]         ; Delta pixel X (fixed-point)
        ldr r0,[r6,#0x10]
        ldr r1,[sp,#0x08]
        sub r0,r0,r1
        str r0,[sp,#0x14]         ; Delta pixel Y (fixed-point)

        ldrsh r0,[r4]
        ldrsh r1,[sp,#0x00]
        sub r0,r0,r1
        str r0,[sp,#0x18]         ; Delta logical X
        ldrsh r0,[r4,#2]
        ldrsh r1,[sp,#0x02]
        sub r0,r0,r1
        str r0,[sp,#0x1C]         ; Delta logical Y

        ; Native UpdateCamera continues to follow a VALID entity throughout
        ; the animation and while the choice menu is displayed.
        str r6,[r7,#0x2C]

        ; Duration: 0 = instant. Animated durations must be powers of two
        ; between 1 and 256 inclusive. Invalid values use instant mode.
        ; 24.8 fixed-point pixel deltas are multiples of 256, so all
        ; interpolated pixel positions remain exact for these durations.
        cmp r11,#0
        ble @@success
        cmp r11,#256
        bgt @@success
        sub r0,r11,#1
        tst r11,r0                ; Valid power of two iff N & (N-1) == 0
        bne @@success

        ldr r0,[sp,#0x10]
        ldr r1,[sp,#0x14]
        orrs r0,r0,r1
        beq @@success             ; Already at destination: no animation

        clz r5,r11
        rsb r5,r5,#31

        mov r10,#1                ; Frame index
    @@slide_frame:
        ; Logical X (integer dungeon tile).
        ldr r0,[sp,#0x18]
        mul r1,r0,r10
        cmp r1,#0
        rsblt r1,r1,#0
        mov r1,r1,asr r5
        rsblt r1,r1,#0
        ldrsh r0,[sp,#0x00]
        add r1,r1,r0
        strh r1,[r6,#4]

        ; Logical Y.
        ldr r0,[sp,#0x1C]
        mul r1,r0,r10
        cmp r1,#0
        rsblt r1,r1,#0
        mov r1,r1,asr r5
        rsblt r1,r1,#0
        ldrsh r0,[sp,#0x02]
        add r1,r1,r0
        strh r1,[r6,#6]

        ; Pixel X (24.8 fixed point)
        ldr r0,[sp,#0x10]
        mul r1,r0,r10
        mov r1,r1,asr r5
        ldr r0,[sp,#0x04]
        add r1,r1,r0
        str r1,[r6,#0x0C]

        ; Pixel Y (24.8 fixed point).
        ldr r0,[sp,#0x14]
        mul r1,r0,r10
        mov r1,r1,asr r5
        ldr r0,[sp,#0x08]
        add r1,r1,r0
        str r1,[r6,#0x10]

        mov r0,#0
        bl AdvanceFrame           ; Camera follows interpolated entity

        add r10,r10,#1
        cmp r10,r11
        ble @@slide_frame

        ; Final position is exact, regardless of intermediate rounding.
        ldr r0,[sp,#0x0C]
        str r0,[r6,#4]
        ldr r0,[sp,#0x04]
        ldr r1,[sp,#0x10]
        add r0,r0,r1
        str r0,[r6,#0x0C]
        ldr r0,[sp,#0x08]
        ldr r1,[sp,#0x14]
        add r0,r0,r1
        str r0,[r6,#0x10]

    @@success:
        mov r0,r8                 ; Previous camera target
        b @@done

    @@fail:
        mov r0,#0

    @@done:
        add sp,sp,#0x24
        pop {r4-r11,pc}


RestoreCameraTarget:
    ; ------------------------------------------------------------------------------
    ; Restore the original camera target (optional duration-based slide).
    ;
    ; r0 = previous camera_target returned by PointCameraToPos
    ; r1 = slide duration: 0 = instant; 
    ;                      1,2,4,8,16,32,64,128,256 = frames
    ;
    ; The caller-owned temporary entity must remain alive until this function ends.
    ; ------------------------------------------------------------------------------

        push {r4-r6,lr}
        mov r4,r0                  ; Original camera target
        mov r5,r1                  ; Slide duration

        ldr r6,=DUNGEON_PTR
        ldr r6,[r6]
        cmp r6,#0
        beq @@done
        add r6,r6,#0x1A000
        add r6,r6,#0x200           ; Camera data

        ; If there is no real entity or no temporary camera target, restore
        ; immediately. The same applies if the camera already follows r4.
        cmp r5,#0
        beq @@restore
        cmp r4,#0
        beq @@restore
        ldr r2,[r6,#0x2C]          ; Currently followed temporary entity
        cmp r2,#0
        beq @@restore
        cmp r2,r4
        beq @@restore

        ; Animate the CURRENT temporary entity back to the original monster.
        ; PointCameraToPos reads the current camera center BEFORE overwriting
        ; the temporary entity, so we reuse the same interpolation.
        add r0,r4,#4               ; Real entity's logical position {x,y}
        mov r1,r4                  ; Source: original real entity
        ; r2 already points to the caller-owned temporary entity buffer
        mov r3,r5                  ; Forward slide duration
        bl PointCameraToPos

    @@restore:
        str r4,[r6,#0x2C]         ; Resume native camera follow
    @@done:
        pop {r4-r6,pc}

.pool