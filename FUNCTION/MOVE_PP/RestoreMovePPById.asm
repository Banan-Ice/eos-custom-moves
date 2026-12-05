;-----------------------------------------------------------------
; NATIVE DEPENDENCIES
;-----------------------------------------------------------------

    .ifndef FindMoveOnMonster
        .definelabel FindMoveOnMonster, 0x22FC3DC
    .endif

    .ifndef RestoreOneMovePP
        .definelabel RestoreOneMovePP, 0x23187B8
    .endif

RestoreMovePPById:
    ;-----------------------------------------------------------------
    ; Restores PP to a specific move identified by its move ID.
    ;
    ; r0: User entity pointer
    ; r1: Target entity pointer
    ; r2: Move ID to restore
    ; r3: Number of PP to restore (> 0)
    ;
    ; return:
    ;   r0 = 1: Move found; restoration requested
    ;   r0 = 0: Move not found or invalid PP amount
    ;-----------------------------------------------------------------

        push {r4-r7,lr}
        sub sp,sp,#4              ; Preserve 8-byte stack alignment

        mov r4,r0                  ; User
        mov r5,r1                  ; Target
        mov r6,r2                  ; Move ID
        mov r7,r3                  ; PP amount

        cmp r5,#0
        beq @@fail
        cmp r7,#0
        ble @@fail

        ; Find the move's slot in the target's moveset
        mov r0,r5
        mov r1,r6
        bl FindMoveOnMonster
        cmp r0,#0
        blt @@fail                 ; -1 = move not known

        ; Restore PP to the matching slot
        mov r2,r0                  ; Move slot (0..3)
        mov r0,r4                  ; User
        mov r1,r5                  ; Target
        mov r3,r7                  ; PP amount
        mov r12,#1
        str r12,[sp]               ; 1 = log a restoration message
        bl RestoreOneMovePP

        mov r0,#1
        b @@end

    @@fail:
        mov r0,#0

    @@end:
        add sp,sp,#4
        pop {r4-r7,pc}