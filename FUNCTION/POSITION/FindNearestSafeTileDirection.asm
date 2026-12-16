;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES (include once in the parent move)
;-----------------------------------------------------------------

    ; .include "lib/GetTileTerrainInfo.asm"
    ; .include "lib/CanForceMoveToTile.asm"
    ; .include "lib/GetPositionAdjacentTile.asm"
    ; .include "lib/FindNearestSafeTileDirection.asm"

FindNearestSafeTileDirection:
    ;-----------------------------------------------------------------
    ; Finds the FIRST STEP toward a free NORMAL tile reachable
    ; within maxDistance (1 or 2 steps).
    ; Only SECONDARY terrain (water/lava), never CHASM, may be an
    ; intermediate tile. Every step must be unoccupied and passable
    ; under CanForceMoveToTile's forced-movement rules.
    ;
    ; r0: Entity pointer
    ; r1: Preferred direction (0..7)
    ; r2: Maximum search distance (1 or 2)
    ;
    ; return r0: 0..7 = direction of the FIRST step toward safety
    ;           -1   = no route within maxDistance
    ;-----------------------------------------------------------------

        push {r4-r8,r10-r11,lr}
        sub sp,sp,#0x10           ; [sp] first XY, [sp+4] second XY

        cmp r0,#0
        beq @@not_found
        mov r4,r0                 ; Entity
        and r5,r1,#7              ; Original facing, for priority
        mov r8,r2                 ; Max search distance
        cmp r8,#1
        blt @@not_found
        cmp r8,#2
        bgt @@not_found

        ; PASS 1: look for an adjacent free NORMAL tile.
        mov r6,#0
    @@direct_loop:
        ldr r0,=nearest_safe_direction_priority
        ldrb r7,[r0,r6]
        add r7,r7,r5
        and r7,r7,#7              ; First-step direction

        add r0,r4,#4
        mov r1,r7
        mov r2,sp
        bl GetPositionAdjacentTile ; [sp] = entity position + direction

        mov r0,r4
        mov r1,sp
        mov r2,#1                 ; Check monster occupancy
        mov r3,#0                 ; No corner cutting
        bl CanForceMoveToTile
        cmp r0,#2
        blt @@direct_next

        mov r0,sp
        bl GetTileTerrainInfo      ; r0 = tile, r1 = terrain type
        cmp r0,#0
        beq @@direct_next
        cmp r1,#1                 ; Normal terrain only
        beq @@found

    @@direct_next:
        add r6,r6,#1
        cmp r6,#8
        blt @@direct_loop

        cmp r8,#1                 ; Only one step permitted?
        beq @@not_found

        ; PASS 2: from an adjacent free SECONDARY tile, search a NORMAL
        ; tile reachable with one more step. No CHASM intermediates.
        mov r6,#0
    @@first_step_loop:
        ldr r0,=nearest_safe_direction_priority
        ldrb r7,[r0,r6]
        add r7,r7,r5
        and r7,r7,#7              ; Keep FIRST direction in r7

        add r0,r4,#4
        mov r1,r7
        mov r2,sp
        bl GetPositionAdjacentTile

        mov r0,r4
        mov r1,sp
        mov r2,#1                 ; Check monster occupancy
        mov r3,#0                 ; No corner cutting
        bl CanForceMoveToTile
        cmp r0,#2
        blt @@first_step_next

        ; Only secondary terrain is allowed as an intermediate tile.
        mov r0,sp                 ; First-step position
        bl GetTileTerrainInfo      ; r0 = tile, r1 = terrain type
        cmp r0,#0
        beq @@first_step_next
        cmp r1,#2                 ; Secondary (water/lava), not chasm
        bne @@first_step_next

        mov r10,#0
    @@second_step_loop:
        ; Same priority order, relative to ORIGINAL facing.
        ldr r0,=nearest_safe_direction_priority
        ldrb r11,[r0,r10]
        add r11,r11,r5
        and r11,r11,#7

        mov r0,sp                 ; First position as input
        mov r1,r11                ; Second-step direction
        add r2,sp,#4              ; Write second position at sp+4
        bl GetPositionAdjacentTile

        mov r0,r4
        add r1,sp,#4
        mov r2,#1                 ; Check monster occupancy
        mov r3,#0                 ; No corner cutting
        bl CanForceMoveToTile
        cmp r0,#2
        blt @@second_step_next

        add r0,sp,#4
        bl GetTileTerrainInfo      ; r0 = tile, r1 = terrain type
        cmp r0,#0
        beq @@second_step_next
        cmp r1,#1                 ; Normal terrain only
        beq @@found               ; r7 still contains FIRST direction

    @@second_step_next:
        add r10,r10,#1
        cmp r10,#8
        blt @@second_step_loop

    @@first_step_next:
        add r6,r6,#1
        cmp r6,#8
        blt @@first_step_loop

    @@not_found:
        mvn r0,#0                 ; -1
        b @@end

    @@found:
        mov r0,r7
    @@end:
        add sp,sp,#0x10
        pop {r4-r8,r10-r11,pc}

;-----------------------------------------------------------------;
;                        PRIORITY TABLE                           ;
;-----------------------------------------------------------------;

nearest_safe_direction_priority:
    .db 0,1,7,2,6,3,5,4
    .align 4

.pool