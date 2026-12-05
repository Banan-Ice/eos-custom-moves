;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/IsEntityBurnt.asm"

IsEntityBurnt:
    ; ------------------------------------------------------------------------------
    ; Checks whether a monster has the Burn status.
    ;
    ; r0: Entity pointer
    ;
    ; return r0:
    ;   0 = Not burned / invalid entity
    ;   1 = Burned
    ; ------------------------------------------------------------------------------

        cmp r0,#0
        beq @@not_burnt

        ; Get monster pointer
        ldr r0,[r0,#0xB4]
        cmp r0,#0
        beq @@not_burnt

        ; monster::statuses.burn at 0xA9 + 0x16 = 0xBF
        ldrb r0,[r0,#0xBF]

        ; STATUS_BURN_BURN = 1
        cmp r0,#1
        moveq r0,#1
        movne r0,#0
        bx lr

    @@not_burnt:
        mov r0,#0
        bx lr
