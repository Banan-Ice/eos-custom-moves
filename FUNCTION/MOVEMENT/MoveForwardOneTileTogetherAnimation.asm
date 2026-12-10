;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef DIRECTIONS_XY
        .definelabel DIRECTIONS_XY, 0x2352328
    .endif
    .ifndef ChangeMonsterAnimation
        .definelabel ChangeMonsterAnimation, 0x23053D4
    .endif
    .ifndef IncrementEntityPixelPosXY
        .definelabel IncrementEntityPixelPosXY, 0x22E23D0
    .endif
    .ifndef AdvanceFrame
        .definelabel AdvanceFrame, 0x22EA990
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/AnimateWalkOneTileTogether.asm"

MoveForwardOneTileTogetherAnimation:
    ;-----------------------------------------------------------------
    ; Animates two entities walking one tile forward simultaneously.
    ; Both entities follow their own CURRENT facing directions.
    ; Does not modify logical tile coordinates or sync pixel positions.
    ; Assumes both entities and monster info pointers are valid.
    ;
    ; r0: First entity pointer
    ; r1: Second entity pointer
    ; return: none
    ;-----------------------------------------------------------------

        push {r4-r11,lr}
        sub sp,sp,#4       

        mov r4,r0                    ; First entity
        mov r5,r1                    ; Second entity

        ; First entity: direction and per-frame graphical displacement.
        ldr r0,[r4,#0xB4]
        ldrb r11,[r0,#0x4C]
        and r11,r11,#7

        ldr r0,=DIRECTIONS_XY
        add r0,r0,r11,lsl #2
        ldrsh r6,[r0]
        ldrsh r7,[r0,#2]
        mov r6,r6,lsl #9
        mov r7,r7,lsl #9

        ; Second entity: direction and per-frame graphical displacement.
        ldr r0,[r5,#0xB4]
        ldrb r1,[r0,#0x4C]
        and r1,r1,#7
        str r1,[sp]                  ; Second facing direction

        ldr r0,=DIRECTIONS_XY
        add r0,r0,r1,lsl #2
        ldrsh r8,[r0]
        ldrsh r9,[r0,#2]
        mov r8,r8,lsl #9
        mov r9,r9,lsl #9

        ; Start both walking animations.
        mov r0,r4
        mov r1,#0
        mov r2,r11
        bl ChangeMonsterAnimation

        mov r0,r5
        mov r1,#0
        ldr r2,[sp]
        bl ChangeMonsterAnimation

        mov r10,#12

    @@walk_loop:
        ; Move both sprites BEFORE advancing the frame.
        mov r0,r4
        mov r1,r6
        mov r2,r7
        bl IncrementEntityPixelPosXY

        mov r0,r5
        mov r1,r8
        mov r2,r9
        bl IncrementEntityPixelPosXY

        mov r0,#0
        bl AdvanceFrame

        subs r10,r10,#1
        bne @@walk_loop

        ; Restore idle animations; leave sprite positions where they are.
        mov r0,r4
        mov r1,#7
        mov r2,r11
        bl ChangeMonsterAnimation

        mov r0,r5
        mov r1,#7
        ldr r2,[sp]
        bl ChangeMonsterAnimation

        add sp,sp,#4
        pop {r4-r11,pc}

.pool