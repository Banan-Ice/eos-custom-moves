;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef CalcDamageFixedWrapper
        .definelabel CalcDamageFixedWrapper, 0x230DE68
    .endif
    .ifndef GetMoveType
        .definelabel GetMoveType, 0x201390C
    .endif
    .ifndef GetMoveCategory
        .definelabel GetMoveCategory, 0x2015270
    .endif
    .ifndef GetFaintReasonWrapper
        .definelabel GetFaintReasonWrapper, 0x23258AC
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/DealMoveFixedDamage.asm"

DealMoveFixedDamage:
    ;-----------------------------------------------------------------
    ; Deals a fixed amount of damage using the move-damage pipeline.
    ;
    ; r0: User entity pointer
    ; r1: Target entity pointer
    ; r2: Move pointer
    ; r3: Fixed damage amount (> 0)
    ;
    ; return r0: Damage dealt
    ;
    ; Note: revival/healing during native processing may hide damage
    ; from the net HP difference.
    ;-----------------------------------------------------------------

        push {r4-r8,lr}             
        sub sp,sp,#0x20          

        mov r4,r0                     ; Attacker
        mov r5,r1                     ; Defender
        mov r6,r2                     ; Move
        mov r7,r3                     ; Requested damage

        cmp r4,#0
        beq @@skip
        cmp r5,#0
        beq @@skip
        cmp r6,#0
        beq @@skip
        cmp r7,#0
        ble @@skip

        ldr r0,[r5,#0xB4]
        cmp r0,#0
        beq @@skip
        ldrsh r8,[r0,#0x10]           ; HP before
        cmp r8,#0
        ble @@skip

        ; Output scratch byte/struct at sp + 0x1C.
        mov r0,#0
        str r0,[sp,#0x1C]
        add r0,sp,#0x1C
        str r0,[sp,#0x00]

        ; Stack argument 1: attack type
        mov r0,r6
        bl GetMoveType
        str r0,[sp,#0x04]

        ; Stack argument 2: move category
        ldrh r0,[r6,#0x04]
        bl GetMoveCategory
        str r0,[sp,#0x08]

        ; Stack argument 3: damage source / faint reason
        mov r0,r6
        mov r1,r5
        bl GetFaintReasonWrapper
        str r0,[sp,#0x0C]

        ; Stack arguments 4..6
        mov r0,#0
        str r0,[sp,#0x10]       ; Damage message
        mov r0,#1
        str r0,[sp,#0x14]       ; Defender response flag
        mov r0,#0
        str r0,[sp,#0x18]       ; Is fissure

        mov r0,r4                     ; Attacker
        mov r1,r5                     ; Defender
        mov r2,r7                     ; Fixed damage
        mov r3,#1                     ; Experience flag (as in Absorb)
        bl CalcDamageFixedWrapper

        ; Return net HP loss.
        ldr r0,[r5,#0xB4]
        cmp r0,#0
        beq @@zero_hp_after
        ldrsh r0,[r0,#0x10]
        cmp r0,#0
        movlt r0,#0
        b @@compute_loss
    @@zero_hp_after:
        mov r0,#0
    @@compute_loss:
        sub r0,r8,r0
        cmp r0,#0
        movlt r0,#0
        b @@end

    @@skip:
        mov r0,#0
    @@end:
        add sp,sp,#0x20
        pop {r4-r8,pc}

.pool