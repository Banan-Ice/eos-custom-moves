;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef ChangeMonsterAnimation
    .definelabel ChangeMonsterAnimation, 0x23053D4
.endif
.ifndef MakeMonsterIdleInDirection
    .definelabel MakeMonsterIdleInDirection, 0x2305528
.endif
.ifndef IncrementEntityPixelPosXY
    .definelabel IncrementEntityPixelPosXY, 0x22E23D0
.endif
.ifndef AdvanceFrame
    .definelabel AdvanceFrame, 0x22EA990
.endif
.ifndef UpdateEntityPixelPos
    .definelabel UpdateEntityPixelPos, 0x22E2380
.endif
.ifndef DIRECTIONS_XY
    .definelabel DIRECTIONS_XY, 0x2352328
.endif

AnimatePushCollision:
    ;-----------------------------------------------------------------
    ; Animates a blocked push: 6 frames toward the obstacle,
    ; then 6 frames back to the exact starting pixel position.
    ; Does not move the entity logically or apply damage.
    ;
    ; r0: target entity pointer
    ; r1: push direction (0..7)
    ;
    ; return: none
    ;-----------------------------------------------------------------

        push {r4-r8,lr}
        sub sp,sp,#8

        mov r4,r0                  ; Target entity
        and r5,r1,#7               ; Push direction

        ; Preserve original pixel position (even if different from logical pos)
        ldr r0,[r4,#0xC]
        str r0,[sp]
        ldr r0,[r4,#0x10]
        str r0,[sp,#4]

        ; Calculate graphical movement vector (512 units/frame)
        ldr r0,=DIRECTIONS_XY
        add r0,r0,r5,lsl #2
        ldrsh r6,[r0]
        ldrsh r7,[r0,#2]
        mov r6,r6,lsl #9
        mov r7,r7,lsl #9

        ; Keep facing the pusher (opposite of the push direction)
        add r8,r5,#4
        and r8,r8,#7

        mov r0,r4
        mov r1,r8
        bl MakeMonsterIdleInDirection

        ; Hurt animation
        mov r0,r4
        mov r1,#6
        mov r2,r8
        bl ChangeMonsterAnimation

        ; First half: move halfway toward the blocked tile
        mov r5,#6
    @@forward_loop:
        mov r0,r4
        mov r1,r6
        mov r2,r7
        bl IncrementEntityPixelPosXY
        mov r0,#0
        bl AdvanceFrame
        subs r5,r5,#1
        bne @@forward_loop

        ; Second half: rebound back to the starting tile
        rsb r6,r6,#0
        rsb r7,r7,#0
        mov r5,#6
    @@return_loop:
        mov r0,r4
        mov r1,r6
        mov r2,r7
        bl IncrementEntityPixelPosXY
        mov r0,#0
        bl AdvanceFrame
        subs r5,r5,#1
        bne @@return_loop

        ; Restore exactly the original graphical position
        mov r0,r4
        mov r1,sp
        bl UpdateEntityPixelPos

        ; Return to idle while still facing the pusher
        mov r0,r4
        mov r1,r8
        bl MakeMonsterIdleInDirection

        add sp,sp,#8
        pop {r4-r8,pc}