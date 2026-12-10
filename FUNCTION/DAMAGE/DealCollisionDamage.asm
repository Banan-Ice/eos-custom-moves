;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef PlayEffectAnimationEntityStandard
        .definelabel PlayEffectAnimationEntityStandard, 0x22E4C98
    .endif
        .ifndef SetMessageLogGroupStartFlag
        .definelabel SetMessageLogGroupStartFlag, 0x234BC24
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/SendMessageCustom.asm"
    ; .include "lib/DealFixedDamageWithMessage.asm"
    ; .include "lib/DealCollisionDamage.asm"

;-----------------------------------------------------------------
; LOCAL VARIABLES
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
    .ifndef DAMAGE_SOURCE_KNOCKED_FLYING
        .definelabel DAMAGE_SOURCE_KNOCKED_FLYING, 600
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
        ldreq r3,=collision_message_wall_table
        beq @@deal_damage

        cmp r6,#COLLISION_MONSTER
        ldreq r3,=collision_message_monster_table
        ldrne r3,=collision_message_blocker_table

    @@deal_damage:
    
        ; Preserve damage and message across the animation call.
        mov r7,r1                  ; Fixed collision damage
        mov r8,r3                  ; Bilingual message table

        ; Wall: animation 54; monster/blocker: animation 306.
        mov r0,r4                  ; Target
        ldr r1,=306
        cmp r6,#COLLISION_WALL
        moveq r1,#54
        bl PlayEffectAnimationEntityStandard

        mov r0,r4                  ; Target
        mov r1,r7                  ; Fixed collision damage
        ldr r2,=DAMAGE_SOURCE_KNOCKED_FLYING
        mov r3,r8                  ; Bilingual message table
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

.align 4
collision_message_wall_table:
    .word collision_message_wall_en
    .word collision_message_wall_fr

    collision_message_wall_en:
        .asciiz "[string:0] crashed into a wall!"

    collision_message_wall_fr:
        .asciiz "[string:0] s'est écrasé contre un mur !"

.align 4
collision_message_monster_table:
    .word collision_message_monster_en
    .word collision_message_monster_fr

    collision_message_monster_en:
        .asciiz "[string:0] crashed into another Pokemon!"

    collision_message_monster_fr:
        .asciiz "[string:0] a percuté un autre Pokémon !"

.align 4
collision_message_blocker_table:
    .word collision_message_blocker_en
    .word collision_message_blocker_fr

    collision_message_blocker_en:
        .asciiz "[string:0] was struck by another Pokemon!"

    collision_message_blocker_fr:
        .asciiz "[string:0] a été percuté par un autre Pokémon !"

.align 4