;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/IsEntityAlive.asm"

IsEntityAlive:
    ;-----------------------------------------------------------------
    ; Returns whether an entity has strictly positive current HP.
    ;
    ; r0: Entity pointer
    ;
    ; return r0: 1 = HP > 0, 
    ;            0 = null entity/monster or HP <= 0
    ;-----------------------------------------------------------------

        cmp r0,#0
        beq @@dead
        ldr r0,[r0,#0xB4]
        cmp r0,#0
        beq @@dead
        ldrsh r0,[r0,#0x10]     ; Current HP
        cmp r0,#0
        movgt r0,#1
        movle r0,#0
        bx lr
    @@dead:
        mov r0,#0
        bx lr