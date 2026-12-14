;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef DIRECTIONS_XY
        .definelabel DIRECTIONS_XY, 0x2352328
    .endif

GetAttackPosition:
    ;-----------------------------------------------------------------
    ; Determines the attacker's position relative to the target's
    ; facing direction, regardless of the attacker's orientation.
    ;
    ; Front and back each cover a 90-degree cone around the target facing axis.
    ; Cone boundaries (45 degrees) are excluded and treated as sides.
    ;
    ; r0: attacker entity pointer
    ; r1: target entity pointer
    ;
    ; return:
    ; r0 = -1 : Same tile (undefined position)
    ; r0 =  0 : Front
    ; r0 =  1 : Side
    ; r0 =  2 : Back
    ; r0 =  3 : Invisible attacker (overrides position)
    ;-----------------------------------------------------------------

        push {r4-r6,lr}

        ; Invisible attacker always has priority over geometric position.
        ldr r2,[r0,#0xB4]        ; Attacker monster struct
        ldrb r2,[r2,#0xEF]       ; statuses.invisible
        cmp r2,#1                ; STATUS_INVISIBLE_INVISIBLE
        moveq r0,#3
        beq @@end

        ; Calculate delta X (attacker X - target X)
        ldrh r2,[r0,#0x4]
        ldrh r3,[r1,#0x4]
        sub r4,r2,r3

        ; Calculate delta Y (attacker Y - target Y)
        ldrh r2,[r0,#0x6]
        ldrh r3,[r1,#0x6]
        sub r5,r2,r3

        ; Check if attacker and target share the same tile
        orrs r2,r4,r5
        beq @@same_tile

        ; Get target's direction
        ldr r2,[r1,#0xB4]
        ldrb r3,[r2,#0x4C]

        ; Get direction vector from DIRECTIONS_XY
        ldr r2,=DIRECTIONS_XY
        add r2,r2,r3,lsl #2

        ldrsh r3,[r2]         ; Direction X
        ldrsh r6,[r2,#0x2]    ; Direction Y

        ; Absolute cross product: lateral displacement from facing axis.
        ; abs(deltaX * dirY - deltaY * dirX)
        mul r2,r4,r6
        mul r12,r5,r3
        sub r0,r2,r12
        cmp r0,#0
        rsblt r0,r0,#0

        ; Dot product: positive = ahead, negative = behind.
        mul r2,r4,r3
        mul r12,r5,r6
        add r2,r2,r12

        ; Front: within the open 90-degree forward cone.
        ; abs(cross) < dot
        cmp r2,#0
        bgt @@front_check
        beq @@side

        ; Back: within the open 90-degree rear cone.
        ; abs(cross) < -dot
        rsb r2,r2,#0
        cmp r0,r2
        movlt r0,#2
        blt @@end
        b @@side

    @@front_check:
        cmp r0,r2
        movlt r0,#0
        blt @@end
        b @@side

    @@side:
        mov r0,#1
        b @@end

    @@same_tile:
        mvn r0,#0                ; -1 (undefined position)

    @@end:
        pop {r4-r6,pc}

.pool