;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------
; .include "lib/GetAlignedTileAndEntity.asm"

FindNextAdjacentEntity:
    ;-----------------------------------------------------------------
    ; Finds the first adjacent monster, searching from the center
    ; entity's facing direction, either clockwise or counterclockwise.
    ; Skips all entities in a NULL-terminated array of 32-bit pointers.
    ;
    ; r0: Center entity pointer
    ; r1: Pointer to NULL-terminated exclusion array (.word), or 0
    ; r2: Search direction (0 = clockwise, 1 = counterclockwise)
    ;
    ; return r0: First non-excluded adjacent entity pointer, or 0
    ;-----------------------------------------------------------------

        push {r4-r8,lr} 

        mov r4,r0                   ; Center entity
        mov r5,r1                   ; NULL-terminated exclusion array
        mov r7,r2                   ; Search direction selector
        mov r6,#0                   ; Relative direction index (0..7)

        cmp r4,#0
        beq @@not_found

    @@check_direction:
        ; Get the adjacent occupant in the selected order.
        mov r0,r4
        mov r1,#1                   ; One tile away
        cmp r7,#1
        moveq r2,r6                 ; Counterclockwise
        rsbne r2,r6,#0              ; Clockwise/default
        bl GetAlignedTileAndEntity  ; r3 = occupant pointer, or 0

        mov r8,r3                   ; Candidate entity pointer
        cmp r8,#0
        beq @@next_direction

        ; No list supplied: candidate is valid.
        cmp r5,#0
        beq @@found

        mov r2,r5
    @@check_exclusion:
        ldr r1,[r2],#4              ; Read one pointer, advance 4 bytes
        cmp r1,#0                   ; NULL terminator -> not excluded
        beq @@found
        cmp r1,r8                   ; Compare addresses, not entity data
        beq @@next_direction        ; Excluded: try another adjacent tile
        b @@check_exclusion

    @@found:
        mov r0,r8
        b @@end

    @@next_direction:
        add r6,r6,#1
        cmp r6,#8
        blo @@check_direction

    @@not_found:
        mov r0,#0

    @@end:
        pop {r4-r8,pc}

.pool