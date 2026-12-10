;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef MonsterHasImmobilizingStatus
        .definelabel MonsterHasImmobilizingStatus, 0x2300F2C
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/SendMessageCustom.asm"
    ; .include "lib/IsEntityImmobilized.asm"

IsEntityImmobilized:
    ;-------------------------------------------------------------
    ; r0: Entity pointer
    ;
    ; return r0:
    ;   1 = Immobilized / invalid entity
    ;   0 = Movement allowed
    ;-------------------------------------------------------------

        push {r4,lr}
        mov r4,r0

        cmp r4,#0
        beq @@immobilized

        bl MonsterHasImmobilizingStatus
        cmp r0,#0
        beq @@not_immobilized

        ; Display the failure message.
        mov r0,r4
        ldr r1,=cannot_move_table
        mov r2,r4
        mov r3,#1
        bl SendMessageCustom

    @@immobilized:
        mov r0,#1
        pop {r4,pc}

    @@not_immobilized:
        mov r0,#0
        pop {r4,pc}

.pool

;-----------------------------------------------------------------;
;                            STRING                               ;
;-----------------------------------------------------------------;

cannot_move_table:
    .word cannot_move_en
    .word cannot_move_fr

    cannot_move_en:
        .asciiz "[string:0] can't move!"

    cannot_move_fr:
        .asciiz "[string:0] ne peut pas bouger!"

.align 4