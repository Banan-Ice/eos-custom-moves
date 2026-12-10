
;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetEntityDirection.asm"

GetEntityDirection:
    ;-----------------------------------------------------------------
    ; Retrieves the facing direction of an entity.
    ;
    ; r0: Entity pointer
    ;
    ; return r0:
    ;   0-7 = Facing direction
    ;   -1  = Invalid entity / monster info
    ;-----------------------------------------------------------------

        cmp r0,#0
        beq @@invalid

        ldr r0,[r0,#0xB4]        ; Monster info
        cmp r0,#0
        beq @@invalid

        ldrb r0,[r0,#0x4C]       ; Facing direction
        and r0,r0,#7
        bx lr

    @@invalid:
        mvn r0,#0               ; -1
        bx lr