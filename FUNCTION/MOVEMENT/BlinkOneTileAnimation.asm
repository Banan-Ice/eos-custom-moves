;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef GetDirectionTowardsPosition
    .definelabel GetDirectionTowardsPosition, 0x22E99D0
.endif
.ifndef DIRECTIONS_XY
    .definelabel DIRECTIONS_XY, 0x2352328
.endif
.ifndef ChangeMonsterAnimation
    .definelabel ChangeMonsterAnimation, 0x23053D4
.endif
.ifndef IncrementEntityPixelPosXY
    .definelabel IncrementEntityPixelPosXY, 0x22E23D0
.endif
.ifndef UpdateEntityPixelPos
    .definelabel UpdateEntityPixelPos, 0x22E2380
.endif
.ifndef AdvanceFrame
    .definelabel AdvanceFrame, 0x22EA990
.endif
.ifndef PlayEffectAnimationPos
    .definelabel PlayEffectAnimationPos, 0x22E418C
.endif

BlinkOneTileAnimation:
    ;-----------------------------------------------------------------
    ; Animates a warp WITHOUT changing logical tile occupancy.
    ; 6 walking frames -> sprite appears 6 walking increments before destination -> 6 frames.
    ;
    ; r0: Entity pointer
    ; r1: Destination position pointer (X/Y signed int16)
    ; r2: Visual origin position pointer, or 0 for entity logical XY
    ;
    ; return r0: Movement direction (0..7)
    ;-----------------------------------------------------------------

        push {r4-r8,lr}
        sub sp,sp,#0x18             ; Pixel positions + frame counter (24 bytes)

        mov r4,r0                   ; Entity
        mov r5,r1                   ; Destination XY pointer (owned by caller)

        ; Use an explicit visual origin for reverse animation.
        cmp r2,#0
        addeq r2,r4,#0x4
        str r2,[sp,#0x14]           ; Save origin pointer across native calls

        ; Direction from the selected visual origin to the destination.
        mov r0,r2
        mov r1,r5                   ; Destination XY pointer
        bl GetDirectionTowardsPosition
        mov r8,r0                   ; r8 = movement direction

        ; Direction increments in graphical units (512 / frame)
        ldr r0,=DIRECTIONS_XY
        add r0,r0,r8,lsl #2
        ldrsh r6,[r0]
        ldrsh r7,[r0,#2]
        mov r6,r6,lsl #9        ; r6 = increments X per frame
        mov r7,r7,lsl #9        ; r7 = increments Y per frame

        ; Calcul destination graphical center
        ; Destination pixel X = current sprite X + (destX - originX)*6144
        ldrsh r1,[r5]              ; Destination X
        ldr r2,[sp,#0x14]          ; Visual origin pointer
        ldrsh r2,[r2]              ; Origin X
        sub r1,r1,r2
        add r1,r1,r1,lsl #1
        mov r1,r1,lsl #11

        ldr r2,[r4,#0xC]           ; Current X
        add r1,r1,r2
        str r1,[sp]                ; Destination pixel X

        ; Destination pixel Y = current sprite Y + (destY - originY)*6144
        ldrsh r1,[r5,#2]           ; Destination Y
        ldr r2,[sp,#0x14]          ; Visual origin pointer
        ldrsh r2,[r2,#2]           ; Origin Y
        sub r1,r1,r2
        add r1,r1,r1,lsl #1
        mov r1,r1,lsl #11

        ldr r2,[r4,#0x10]          ; Current Y
        add r1,r1,r2
        str r1,[sp,#0x4]           ; Destination pixel Y

        ; Begin walking in the chosen direction
        mov r0,r4
        mov r1,#0
        mov r2,r8
        bl ChangeMonsterAnimation

        ; First 6 frames
        mov r0,#6
        str r0,[sp,#0x10]
    @@first_half:
        mov r0,r4                  ; Entity
        mov r1,r6                  ; X increment
        mov r2,r7                  ; Y increment
        bl IncrementEntityPixelPosXY
        mov r0,#0
        bl AdvanceFrame
        ldr r0,[sp,#0x10]
        subs r0,r0,#1
        str r0,[sp,#0x10]
        bne @@first_half

        ; Play warp effect at the destination tile
        mov r0,r5                  ; Destination XY pointer
        mov r1,#4
        mov r2,#0
        bl PlayEffectAnimationPos

        ; Place sprite 6 walking increments before destination
        ; Calcul X
        ldr r0,[sp]
        add r1,r6,r6,lsl #1
        mov r1,r1,lsl #1
        sub r0,r0,r1
        str r0,[sp,#0x8]

        ; Calcul Y
        ldr r0,[sp,#0x4]
        add r1,r7,r7,lsl #1
        mov r1,r1,lsl #1
        sub r0,r0,r1
        str r0,[sp,#0xC]

        mov r0,r4
        add r1,sp,#0x8
        bl UpdateEntityPixelPos

        ; Last 6 frames
        mov r0,#6
        str r0,[sp,#0x10]
    @@second_half:
        mov r0,r4
        mov r1,r6
        mov r2,r7
        bl IncrementEntityPixelPosXY
        mov r0,#0
        bl AdvanceFrame
        ldr r0,[sp,#0x10]
        subs r0,r0,#1
        str r0,[sp,#0x10]
        bne @@second_half

        mov r0,r8                  ; Return direction
        add sp,sp,#0x18
        pop {r4-r8,pc}

.pool