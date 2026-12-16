;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef CannotStandOnTileNoMonsterCheck
        .definelabel CannotStandOnTileNoMonsterCheck, 0x2300384
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------
    ; .include "lib/CanForceMoveToTile.asm"
    ; .include "lib/GetAlignedTileAndEntity.asm"

FindAvailableTileAroundEntity:
    ;-----------------------------------------------------------------
    ; Finds the first free, normally standable tile adjacent to an entity.
    ; Search priority is relative to that entity's facing:
    ;   start, start-1, start+1, start-2, start+2,
    ;   start-3, start+4, start+3 (all modulo 8).
    ;
    ; r0: Center entity pointer (target whose surrounding tiles are searched)
    ; r1: Moving entity pointer (terrain compatibility is checked for this entity)
    ; r2: Relative priority direction (signed; 0=front, 4=back, etc.)
    ; r3: Terrain mode (0 = normal standing rules;
    ;                   nonzero = forced movement / secondary allowed)
    ;
    ; return:
    ;   r0: 1 = valid destination found, 0 = none
    ;   r1: Destination X (0 on failure)
    ;   r2: Destination Y (0 on failure)
    ;
    ; Occupied tiles are rejected. If the moving entity occupies ANY
    ; candidate reached during the search, stop immediately and return 0.
    ;-----------------------------------------------------------------

        push {r4-r8,lr}   
        sub sp,sp,#8             

        mov r4,r0                     ; Center entity
        mov r5,r1                     ; Moving entity
        and r6,r2,#7                  ; First relative direction
        mov r7,#0                     ; Priority index
        mov r8,r3                     ; Terrain mode, preserved across calls

        cmp r4,#0
        beq @@not_found
        cmp r5,#0
        beq @@not_found

    @@search_loop:
        ldr r0,=available_tile_priority
        ldrb r2,[r0,r7]               ; Relative offset from priority start
        add r2,r2,r6
        and r2,r2,#7

        mov r0,r4                     ; Center entity
        mov r1,#1                     ; One adjacent tile
        bl GetAlignedTileAndEntity    ; X, Y, tile*, occupant*

        cmp r2,#0                     ; Invalid tile
        beq @@next_direction

        ; Stop searching If the moving entity occupies the CURRENT candidate,
        cmp r3,r5                     ; Candidate occupied by moving entity?
        beq @@not_found               ; Stay in place, no teleportation

        cmp r3,#0                     ; Other occupied tiles are skipped
        bne @@next_direction

        strh r0,[sp]
        strh r1,[sp,#2]

        mov r0,r5                     ; Entity which must stand on candidate
        mov r1,sp                     ; Candidate XY
        cmp r8,#0
        bne @@force_check

        ; Normal standing rules: 0 means accessible.
        bl CannotStandOnTileNoMonsterCheck
        cmp r0,#0
        bne @@next_direction
        b @@found

    @@force_check:
        ; Forced movement: 2=normal, 3=secondary/chasm allowed.
        mov r2,#0                     ; Do not recheck occupancy
        mov r3,#1                     ; Allow corner cutting
        bl CanForceMoveToTile
        cmp r0,#2
        blt @@next_direction

    @@found:
        ldrsh r1,[sp]                 ; Return destination X
        ldrsh r2,[sp,#2]              ; Return destination Y
        mov r0,#1
        b @@end

    @@next_direction:
        add r7,r7,#1
        cmp r7,#8
        blt @@search_loop

    @@not_found:
        mov r0,#0
        mov r1,#0
        mov r2,#0

    @@end:
        add sp,sp,#8
        pop {r4-r8,pc}

.pool

;-----------------------------------------------------------------;
;                        PRIORITY TABLE                           ;
;-----------------------------------------------------------------;

; Direction order relative to the requested priority:
;  0, -1, +1, -2, +2, -3, +4, +3 modulo 8.

available_tile_priority:
    .db 0,7,1,6,2,5,4,3

.align 4