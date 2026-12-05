;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
    .ifndef ApplyDamageAndEffectsWrapper
        .definelabel ApplyDamageAndEffectsWrapper, 0x230DB90
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/DealTargetFractionHP.asm"

DealTargetFractionHP:
    ;-----------------------------------------------------------------
    ; Deals a fraction of the target's current or maximum HP as fixed
    ; damage.
    ;
    ; r0: Target entity pointer
    ; r1: division exponent (0 = 100%, 1 = 50%, 2 = 25%, 3 = 12.5%, 4 = 6.25%, ...)
    ; r2: HP reference (0 = current HP, 1 = maximum HP)
    ; r3: Damage source (e.g. 605 = Unseen Force, 585 = Poison)
    ;
    ; return r0: Damage dealt
    ;
    ; Note: revival/healing during native processing may hide damage
    ; from the net HP difference.
    ;-----------------------------------------------------------------

        push {r4-r8,lr}       

        mov r4,r0                   ; Target
        mov r5,r1                   ; Division exponent
        mov r6,r2                   ; HP reference
        mov r7,r3                   ; Damage source

        cmp r4,#0
        beq @@skip
        cmp r5,#15
        bhi @@skip
        cmp r6,#1
        bhi @@skip

        ldr r0,[r4,#0xB4]           ; Monster struct
        cmp r0,#0
        beq @@skip

        ldrsh r8,[r0,#0x10]         ; HP before
        cmp r8,#0
        ble @@skip

        mov r1,r8                   ; Current HP by default
        cmp r6,#0
        beq @@calculate

        ldrsh r1,[r0,#0x12]         ; max_hp_stat
        ldrsh r2,[r0,#0x16]         ; max_hp_boost
        add r1,r1,r2                ; Actual maximum HP
        cmp r1,#0
        ble @@skip

    @@calculate:

        sub r1,r1,#1
        mov r1,r1,lsr r5
        add r1,r1,#1

        mov r0,r4
        mov r2,#0                   ; Damage message flag
        mov r3,r7                   ; Configurable damage source
        bl ApplyDamageAndEffectsWrapper

        ldr r0,[r4,#0xB4]
        cmp r0,#0
        beq @@zero_hp_after
        ldrsh r0,[r0,#0x10]         ; HP after
        cmp r0,#0
        movlt r0,#0
        b @@compute_loss

    @@zero_hp_after:
        mov r0,#0
        
    @@compute_loss:
        sub r0,r8,r0                ; Net HP lost
        cmp r0,#0
        movlt r0,#0
        b @@end

    @@skip:
        mov r0,#0
    @@end:
        pop {r4-r8,pc}

.pool