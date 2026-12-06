;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef PlayEffectAnimationEntityStandard
        .definelabel PlayEffectAnimationEntityStandard, 0x22E4C98
    .endif
    .ifndef SetMessageLogGroupStartFlag
        .definelabel SetMessageLogGroupStartFlag, 0x234BC24
    .endif

    .ifndef DAMAGE_SOURCE_KNOCKED_FLYING
        .definelabel DAMAGE_SOURCE_KNOCKED_FLYING, 600
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/DealFixedDamageWithMessage.asm"
    ; .include "lib/DealCollisionDamage.asm"

;-----------------------------------------------------------------
; COLLISION TYPES
;-----------------------------------------------------------------

    .ifndef COLLISION_WALL
        .definelabel COLLISION_WALL, 0
    .endif
    .ifndef COLLISION_MONSTER
        .definelabel COLLISION_MONSTER, 1
    .endif
    .ifndef COLLISION_BLOCKER
        .definelabel COLLISION_BLOCKER, 2
    .endif

DealCollisionDamage:
    ;-----------------------------------------------------------------
    ; Deals collision damage based on the target's maximum HP.
    ; 6.25% max HP per blocked tile, minimum 1 HP per tile.
    ;
    ; r0: Target entity pointer
    ; r1: Number of blocked tiles (> 0)
    ; r2: Collision type:
    ;     0 = Target hit a wall
    ;     1 = Target hit another monster
    ;     2 = Target was hit by the pushed monster (blocker)
    ;
    ; return r0: Net HP lost (0 when skipped)
    ;-----------------------------------------------------------------

        push {r4-r8,lr}

        mov r4,r0                  ; Target
        mov r5,r1                  ; Blocked tiles
        mov r6,r2                  ; Collision type

        cmp r4,#0
        beq @@skip
        cmp r5,#0
        ble @@skip
        cmp r6,#COLLISION_BLOCKER
        bhi @@skip                  ; Only collision types 0-2

        ldr r0,[r4,#0xB4]         ; Monster struct
        cmp r0,#0
        beq @@skip

        ldrsh r1,[r0,#0x10]       ; Current HP
        cmp r1,#0
        ble @@skip

        ldrsh r1,[r0,#0x12]       ; max_hp_stat
        ldrsh r2,[r0,#0x16]       ; max_hp_boost
        add r1,r1,r2              ; Actual max HP
        cmp r1,#0
        ble @@skip

        mul r1,r5,r1              ; maxHP * blockedTiles
        mov r1,r1,lsr #4          ; 6.25% per blocked tile
        cmp r1,r5
        movlt r1,r5               ; Minimum 1 HP per blocked tile

        ; Choose collision message
        cmp r6,#COLLISION_WALL
        ldreq r3,=collision_message_wall
        beq @@deal_damage

        cmp r6,#COLLISION_MONSTER
        ldreq r3,=collision_message_monster
        ldrne r3,=collision_message_blocker

    @@deal_damage:
    
        ; Preserve damage and message across the animation call.
        mov r7,r1                  ; Fixed collision damage
        mov r8,r3                  ; Custom message

        ; Wall: animation 54; monster/blocker: animation 131.
        mov r0,r4                  ; Target
        ldr r1,=306
        cmp r6,#COLLISION_WALL
        moveq r1,#54
        bl PlayEffectAnimationEntityStandard

        ; Start a new message group
        mov r0,#1
        bl SetMessageLogGroupStartFlag

        mov r0,r4                  ; Target
        mov r1,r7                  ; Fixed collision damage
        ldr r2,=DAMAGE_SOURCE_KNOCKED_FLYING
        mov r3,r8                  ; Custom message
        bl DealFixedDamageWithMessage

        ; r0 already contains the net HP lost.
        b @@end

    @@skip:
        mov r0,#0

    @@end:
        pop {r4-r8,pc}

.pool

;-----------------------------------------------------------------
; STRINGS
;-----------------------------------------------------------------

collision_message_wall:
    .db "[string:0] crashed into a wall!",0
    .align 4

collision_message_monster:
    .db "[string:0] crashed into another Pokemon!",0
    .align 4

collision_message_blocker:
    .db "[string:0] was struck by another Pokemon!",0
    .align 4