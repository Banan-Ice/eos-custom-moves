;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef MakeMonsterIdleInDirection
        .definelabel MakeMonsterIdleInDirection, 0x2305528
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetPositionAdjacentTile.asm"
    ; .include "lib/GetEntityAdjacentTile.asm"
    ; .include "lib/FindNearestSafeTileDirection.asm"
    ; .include "lib/CanForceMoveToTile.asm"
    ; .include "lib/MoveForwardOneTile.asm"
    ; .include "lib/AnimateWalkOneTile.asm"
    ; .include "lib/CheckTileTriggers.asm"
    ; .include "lib/IsNormalTile.asm"

TryTerrainSplash:
    ;-----------------------------------------------------------------
    ; Tries one emergency step toward normal ground within maxDistance.
    ; If no safe route exists, tries one step straight ahead.
    ; Only runs native tile triggers on NORMAL terrain.
    ;
    ; r0: Entity pointer
    ; r1: Maximum safe-path search distance (1 or 2)
    ;
    ; return r0: 1 = moved
    ;            0 = blocked / no valid destination
    ;-----------------------------------------------------------------

        push {r4-r8,lr}
        sub sp,sp,#8

        mov r4,r0                  ; Entity pointer
        mov r8,r1                  ; Max safe-path search distance
        cmp r4,#0
        beq @@fail

        ; Read current facing
        ldr r0,[r4,#0xB4]         ; Monster struct
        cmp r0,#0
        beq @@fail
        ldrb r5,[r0,#0x4C]        ; Current facing
        and r5,r5,#7

        ; Find the first direction of a safe route within maxDistance.
        mov r0,r4
        mov r1,r5
        mov r2,r8
        bl FindNearestSafeTileDirection
        cmp r0,#0
        bge @@safe_direction

        ; No safe path: try one step straight ahead.
        mov r6,r5
        mov r8,#1                  ; Fallback needs validation
        b @@calculate_destination

    @@safe_direction:
        mov r6,r0
        mov r8,#0                  ; Direction already validated

    @@calculate_destination:
        ; Calculate adjacent destination from the selected direction.
        mov r0,r4                  ; Entity pointer
        mov r1,r6                  ; Chosen direction
        mov r2,sp                  ; Output position (X, Y)
        bl GetEntityAdjacentTile

        ; Only the fallback direction requires an accessibility check.
        ; A safe-path direction was already validated by pathfinding.
        cmp r8,#0
        beq @@inspect_terrain
        mov r0,r4
        mov r1,sp
        bl CanForceMoveToTile
        cmp r0,#2
        blt @@fail

    @@inspect_terrain:

        mov r0,sp
        bl IsNormalTile
        mov r7,r0                  ; 1 = normal terrain, 0 = otherwise

        ; Face the chosen direction, then animate one tile of movement.
        mov r0,r4
        mov r1,r6
        bl MakeMonsterIdleInDirection

        mov r0,r4
        ldrsh r1,[sp]
        ldrsh r2,[sp,#2]
        bl MoveForwardOneTile 

        ; Native tile triggers can warp monsters on secondary terrain.
        cmp r7,#0
        beq @@success
        mov r0,r4
        bl CheckTileTriggers

    @@success:
        mov r0,#1
        b @@end

    @@fail:
        mov r0,#0

    @@end:
        add sp,sp,#8
        pop {r4-r8,pc}

.pool