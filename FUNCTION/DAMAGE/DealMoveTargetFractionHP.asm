;-----------------------------------------------------------------
; CUSTOM DEPENDENCY
;-----------------------------------------------------------------

    ; .include "lib/DealMoveFixedDamage.asm"
    ; .include "lib/DealMoveTargetFractionHP.asm"

DealMoveTargetFractionHP:
    ;-----------------------------------------------------------------
    ; Deals a fraction of the target's current or maximum HP as 
    ; move-based fixed damage.
    ;
    ; r0: Attacker entity pointer
    ; r1: Defender entity pointer
    ; r2: Move pointer
    ; r3: Division exponent (0 = 100%, 1 = 50%, 2 = 25%, ...)
    ; stack[0]: HP reference (0 = current HP, 1 = maximum HP)
    ;
    ; return r0: Damage dealt
    ;-----------------------------------------------------------------

        push {r4-r8,lr}             

        mov r4,r0                     ; Attacker
        mov r5,r1                     ; Defender
        mov r6,r2                     ; Move
        mov r7,r3                     ; Exponent
        ldr r8,[sp,#24]               ; HP reference

        cmp r4,#0
        beq @@skip
        cmp r5,#0
        beq @@skip
        cmp r6,#0
        beq @@skip
        cmp r7,#15
        bhi @@skip
        cmp r8,#1
        bhi @@skip

        ldr r0,[r5,#0xB4]           ; Monster structure
        cmp r0,#0
        beq @@skip
        ldrsh r1,[r0,#0x10]         ; Current HP
        cmp r1,#0
        ble @@skip

        cmp r8,#0
        beq @@calculate
        ldrsh r1,[r0,#0x12]         ; Max HP stat
        ldrsh r2,[r0,#0x16]         ; Max HP boost
        add r1,r1,r2
        cmp r1,#0
        ble @@skip

    @@calculate:

        ; ceil(HP / 2^n) = ((HP - 1) >> n) + 1 for HP > 0
        sub r1,r1,#1
        mov r1,r1,lsr r7
        add r3,r1,#1                ; Fixed damage argument
        mov r0,r4
        mov r1,r5
        mov r2,r6
        bl DealMoveFixedDamage
        b @@end

    @@skip:
        mov r0,#0
    @@end:
        pop {r4-r8,pc}

.pool