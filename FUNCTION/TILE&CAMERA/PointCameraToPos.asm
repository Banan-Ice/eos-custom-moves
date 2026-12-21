;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef DUNGEON_PTR
    .definelabel DUNGEON_PTR, 0x02354138
.endif
.ifndef Memcpy32
    .definelabel Memcpy32, 0x0200330C
.endif
.ifndef AdvanceFrame
    .definelabel AdvanceFrame, 0x022EA990
.endif

.ifndef PointCameraToMonster
    .definelabel PointCameraToMonster, 0x022E3804
.endif

PointCameraToPos:
    ; --------------------------------------------------------------------------
    ; Camera follows a temporary copy of a real entity at a requested tile.
    ;
    ; r0 = destination position {int16 x, int16 y} pointer
    ; r1 = source entity pointer
    ; r2 = caller-owned temporary entity buffer (0xB8 bytes)
    ; r3 = slide duration (0,1,2,4,8,16,32,64,128,256)
    ;
    ; Returns r0 = previous camera_target (may be NULL).
    ;
    ; The temporary entity MUST remain allocated until camera restoration.
    ; --------------------------------------------------------------------------
    
        push {r4-r8,lr}

        cmp r0,#0
        beq @@fail
        cmp r1,#0
        beq @@fail
        cmp r2,#0
        beq @@fail

        mov r4,r0                  ; Destination position
        mov r5,r1                  ; Source entity
        mov r6,r2                  ; Temporary entity
        mov r7,r3                  ; Slide frames

        ldr r8,=DUNGEON_PTR
        ldr r8,[r8]
        cmp r8,#0
        beq @@fail
        add r8,r8,#0x1A000
        add r8,r8,#0x200           ; r8 = dungeon + 0x1A200

        ; Copy the source entity, retaining valid monster metadata.
        mov r0,r6
        mov r1,r5
        mov r2,#0xB8
        bl Memcpy32

        ; Save the original camera target; initialize the temporary
        ; entity at the CURRENT camera center before starting the slide.
        ldr r5,[r8,#0x2C]
        ldr r0,[r8,#0x1C]
        str r0,[r6,#4]
        ldrsh r0,[r8,#0x24]
        add r0,r0,#128
        mov r0,r0,lsl #8
        str r0,[r6,#0x0C]
        ldrsh r0,[r8,#0x26]
        add r0,r0,#108
        mov r0,r0,lsl #8
        str r0,[r6,#0x10]

        mov r0,#0
        strb r0,[r6,#0x20]
        str r6,[r8,#0x2C]           ; Follow the temporary entity

        mov r0,r6                   ; Entity to animate
        mov r1,r4                   ; Final position
        mov r2,r7                   ; Slide frames
        mov r3,#0                   ; Camera-copy mode
        bl SlideEntityToPos

        mov r0,r5                   ; Previous camera target
        pop {r4-r8,pc}

    @@fail:
        mov r0,#0
        pop {r4-r8,pc}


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


SlideCameraToMonster:
    ; --------------------------------------------------------------------------
    ; Smoothly point the camera at a real monster, through a temporary copy of
    ; the source entity.
    ;
    ; r0 = destination entity pointer
    ; r1 = source entity pointer (for example r9: move user)
    ; r2 = pointer to a writable temporary entity buffer (0xB8 bytes)
    ; r3 = slide duration: 0 = instant;
    ;                      1,2,4,8,16,32,64,128,256 = frames
    ;
    ; returns r0 = previous camera_target (may be NULL)
    ;
    ; Unlike PointCameraToPos, the temporary buffer is no longer followed
    ; after this function returns. Caller may then release its memory.
    ; --------------------------------------------------------------------------

        push {r4-r5,lr}
        sub sp,sp,#4   

        mov r4,r0                   ; Real destination entity
        mov r5,#0
        cmp r4,#0
        beq @@done
        cmp r1,#0
        beq @@done
        cmp r2,#0
        beq @@done

        ; Reuse the existing interpolation with the real target's tile.
        add r0,r4,#4               ; &destination->pos
        bl PointCameraToPos        ; Camera temporarily follows the copy
        mov r5,r0                   ; Previous camera target

        ; End the slide by switching to the REAL destination entity.
        mov r0,r4
        mov r1,#1                   ; Update trap visibility and minimap
        bl PointCameraToMonster

    @@done:
        mov r0,r5
        add sp,sp,#4
        pop {r4-r5,pc}

.pool