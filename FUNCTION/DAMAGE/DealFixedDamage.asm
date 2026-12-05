;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef ApplyDamageAndEffectsWrapper
        .definelabel ApplyDamageAndEffectsWrapper, 0x230DB90
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/DealFixedDamage.asm"

DealFixedDamage:
    ;-----------------------------------------------------------------
    ; Deals a specified amount of fixed damage to a target.
    ;
    ; r0: Target entity pointer
    ; r1: Damage amount (> 0)
    ; r2: Damage source (e.g. 605 = Unseen Force, 585 = Poison)
    ;
    ; return r0: Damage dealt
    ;
    ; Note: revival/healing during native processing may hide damage
    ; from the net HP difference.
    ;-----------------------------------------------------------------

        push {r4-r8,lr}             ; 24 bytes, 8-byte aligned

        mov r4,r0                   ; Target
        mov r5,r1                   ; Damage amount
        mov r6,r2                   ; Damage source

        cmp r4,#0
        beq @@skip
        cmp r5,#0
        ble @@skip

        ldr r0,[r4,#0xB4]           ; Monster struct
        cmp r0,#0
        beq @@skip
        ldrsh r7,[r0,#0x10]         ; HP before
        cmp r7,#0
        ble @@skip

        mov r0,r4                   ; Target
        mov r1,r5                   ; Requested damage
        mov r2,#0                   ; Damage message flag
        mov r3,r6                   ; Damage source
        bl ApplyDamageAndEffectsWrapper

        ; The wrapper can change the monster's state. Read HP again.
        ldr r0,[r4,#0xB4]
        cmp r0,#0
        beq @@zero_hp_after
        ldrsh r0,[r0,#0x10]         ; HP after
        cmp r0,#0
        movlt r0,#0                 ; Treat negative HP as zero
        b @@compute_loss

    @@zero_hp_after:
        mov r0,#0

    @@compute_loss:

        sub r0,r7,r0                ; Net HP lost
        cmp r0,#0
        movlt r0,#0                 ; No negative "damage" on revival
        b @@end

    @@skip:
        mov r0,#0
    @@end:
        pop {r4-r8,pc}

.pool