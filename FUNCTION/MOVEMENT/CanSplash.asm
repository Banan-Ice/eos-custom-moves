;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef CannotStandOnTile
        .definelabel CannotStandOnTile, 0x23006C8
    .endif

    .ifndef DIRECTIONS_XY
        .definelabel DIRECTIONS_XY, 0x2352328
    .endif

CanSplash:
    ;-----------------------------------------------------------------
    ; Checks if an entity can move to at least one adjacent tile.
    ;
    ; r0: Entity pointer
    ; return:
    ;   r0 = 1 if an adjacent tile is available
    ;   r0 = 0 otherwise
    ;-----------------------------------------------------------------

    push {r4-r7,lr}
    sub sp,sp,#4

    ; Save entity pointer
    mov r4,r0

    ; Start checking directions
    mov r5,#0

@@check_direction:

    ; Get direction vector
    ldr r0,=DIRECTIONS_XY
    add r0,r0,r5,lsl #2

    ldrsh r6,[r0]         ; X offset
    ldrsh r7,[r0,#2]      ; Y offset

    ; Calculate adjacent X coordinate
    ldrsh r0,[r4,#0x4]
    add r0,r0,r6
    strh r0,[sp]

    ; Calculate adjacent Y coordinate
    ldrsh r0,[r4,#0x6]
    add r0,r0,r7
    strh r0,[sp,#2]

    ; Check if entity can stand on this tile
    mov r0,r4
    mov r1,sp
    bl CannotStandOnTile

    ; A return value of 0 means the tile is available
    cmp r0,#0
    beq @@success

    ; Try next direction
    add r5,r5,#1
    cmp r5,#8
    blt @@check_direction

    ; No adjacent tile available
    mov r0,#0
    b @@end

@@success:

    mov r0,#1

@@end:

    add sp,sp,#4
    pop {r4-r7,pc}
