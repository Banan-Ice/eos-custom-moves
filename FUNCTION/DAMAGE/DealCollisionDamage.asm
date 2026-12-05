;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef DAMAGE_SOURCE_KNOCKED_FLYING
        .definelabel DAMAGE_SOURCE_KNOCKED_FLYING, 600
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/DealFixedDamage.asm"
    ;.include "lib/DealCollisionDamage.asm"


DealCollisionDamage:
    ;-----------------------------------------------------------------
    ; Deals fixed collision damage based on the defender's maximum HP.
    ; (~6% per blocked tile).
    ;
    ; r0: Target entity pointer
    ; r1: Number of blocked tiles (> 0)
    ;
    ; return r0: Net HP lost (0 when skipped)
    ;-----------------------------------------------------------------

        push {r4-r6,lr}          ; 16 bytes, 8-byte aligned

        mov r4,r0                ; Defender
        mov r5,r1                ; Blocked tiles

        cmp r4,#0
        beq @@skip
        cmp r5,#0
        ble @@skip

        ldr r0,[r4,#0xB4]       ; Monster structure
        cmp r0,#0
        beq @@skip

        ldrsh r1,[r0,#0x10]     ; Current HP
        cmp r1,#0
        ble @@skip

        ldrsh r1,[r0,#0x12]     ; max_hp_stat
        ldrsh r2,[r0,#0x16]     ; max_hp_boost
        add r1,r1,r2            ; Actual max HP
        cmp r1,#0
        ble @@skip

        mul r6,r1,r5            ; maxHP * blockedTiles
        mov r6,r6,lsr #4        ; 6.25% max HP per blocked tile
        cmp r6,r5
        movlt r6,r5             ; Minimum damage: 1 HP per blocked tile

        mov r0,r4
        mov r1,r6
        ldr r2,=DAMAGE_SOURCE_KNOCKED_FLYING
        bl DealFixedDamage
        b @@end

    @@skip:
        mov r0,#0

    @@end:
        pop {r4-r6,pc}

.pool