
;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/DealFixedDamageWithMessage.asm"
    ; .include "lib/DealTargetFractionHPWithMessage.asm"


DealTargetFractionHPWithMessage:
    ;-----------------------------------------------------------------
    ; Deals a fraction of the target's current or maximum HP as fixed
    ; damage, preceded by a custom message in the same log group.
    ;
    ; r0: Target entity pointer
    ; r1: Division exponent
    ;     (0 = 100%, 1 = 50%, 2 = 25%, 3 = 12.5%, ...)
    ; r2: HP reference
    ;     (0 = current HP, 1 = maximum HP)
    ; r3: Damage source (e.g. 605 = Unseen Force)
    ; stack[0]: Bilingual message table pointer [English, French]
    ;
    ; return r0: Net HP lost
    ;
    ; Note: Revival/healing during native processing may hide damage
    ; from the net HP difference.
    ;-----------------------------------------------------------------

        push {r4-r8,lr}

        mov r4,r0                  ; Target
        mov r5,r1                  ; Division exponent
        mov r6,r2                  ; HP reference
        mov r7,r3                  ; Damage source
        ldr r8,[sp,#24]           ; Custom message (5th argument)

        ; Validate arguments
        cmp r4,#0
        beq @@skip
        cmp r5,#15
        bhi @@skip
        cmp r6,#1
        bhi @@skip
        cmp r8,#0
        beq @@skip

        ; Get monster struct
        ldr r0,[r4,#0xB4]
        cmp r0,#0
        beq @@skip

        ; Validate current HP
        ldrsh r1,[r0,#0x10]
        cmp r1,#0
        ble @@skip

        ; Current HP by default
        ; r1 already contains current HP.
        cmp r6,#0
        beq @@calculate

        ; Maximum HP = max_hp_stat + max_hp_boost
        ldrsh r1,[r0,#0x12]
        ldrsh r2,[r0,#0x16]
        add r1,r1,r2
        cmp r1,#0
        ble @@skip

    @@calculate:

        ; ceil(HP / 2^n) = ((HP - 1) >> n) + 1
        sub r1,r1,#1
        mov r1,r1,lsr r5
        add r1,r1,#1

        ; Deal fixed damage with a custom message
        mov r0,r4                  ; Target
        ; r1 = Calculated damage
        mov r2,r7                  ; Damage source
        mov r3,r8                  ; Bilingual message table
        bl DealFixedDamageWithMessage

        b @@end

    @@skip:
        mov r0,#0

    @@end:
        pop {r4-r8,pc}

.pool