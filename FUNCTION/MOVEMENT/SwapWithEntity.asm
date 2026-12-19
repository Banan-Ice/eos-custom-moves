;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef MoveMonsterToPos
        .definelabel MoveMonsterToPos, 0x22F8FFC
    .endif
    .ifndef UpdateEntityPixelPos
        .definelabel UpdateEntityPixelPos, 0x22E2380
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/SendMessageCustom.asm"
    ;.include "lib/IsEntityImmobilized.asm"
    ;.include "lib/IsEntityAlive.asm"
    ;.include "lib/IsEntityAirborne.asm"
    ;.include "lib/IsEntityBurnt.asm"
    ;.include "lib/GetFrontTile.asm"
    ;.include "lib/GetEntityDirection.asm"
    ;.include "lib/GetPositionAdjacentTile.asm"
    ;.include "lib/GetTileTerrainInfo.asm"
    ;.include "lib/GetCurrentSecondaryTerrainType.asm"
    ;.include "lib/GetEntitySecondaryTerrainType.asm"
    ;.include "lib/CanForceMoveToTile.asm"
    ;.include "lib/FindNearestSafeTileDirection.asm"
    ;.include "lib/MoveForwardOneTileAnimation.asm"
    ;.include "lib/MoveForwardOneTile.asm"
    ;.include "lib/TryTerrainSplash.asm"
    ;.include "lib/DealFixedDamageWithMessage.asm"
    ;.include "lib/DealTargetFractionHPWithMessage.asm"
    ;.include "lib/WaterTilePenalty.asm"
    ;.include "lib/LavaTilePenalty.asm"
    ;.include "lib/ChasmTilePenalty.asm"
    ;.include "lib/ApplySecondaryTerrainPenalty.asm"
    ;.include "lib/CheckTileTriggers.asm"
    ;.include "lib/ResolveEntityArrival.asm"
    ;.include "lib/SwapWithEntity.asm"

SwapWithEntity:
    ;-----------------------------------------------------------------
    ; Swaps the logical positions of two entities. 
    ; Neither entity may be immobilized.
    ; Both destination terrains are validated, ignoring occupancy.
    ; Arrival effects are optional.
    ;
    ; r0: User entity pointer
    ; r1: Target entity pointer
    ; r2: Resolve arrival effects (0 = no, nonzero = yes)
    ; r3: Update graphical positions (0 = no, nonzero = yes)
    ;
    ; return r0: 1 = swapped, 0 = invalid / immobilized / blocked
    ;-----------------------------------------------------------------

        push {r4-r7,lr}
        sub sp,sp,#12                 ; 8 bytes positions + 4 alignment

        mov r4,r0                     ; Initiator
        mov r5,r1                     ; Other entity
        mov r7,r2                     ; Resolve arrival flag
        mov r6,r3                     ; Update graphical positions flag

        cmp r4,#0
        beq @@fail
        cmp r5,#0
        beq @@fail
        cmp r4,r5
        beq @@fail

        ; Reject the swap if either entity is immobilized.
        mov r0,r4
        bl IsEntityImmobilized
        cmp r0,#0
        bne @@fail

        mov r0,r5
        bl IsEntityImmobilized
        cmp r0,#0
        bne @@fail

        ; Save positions before any movement.
        ldr r0,[r4,#4]
        str r0,[sp]                   ; Initiator original XY
        ldr r0,[r5,#4]
        str r0,[sp,#4]                ; Other entity original XY
        ldr r0,[sp]
        ldr r1,[sp,#4]
        cmp r0,r1
        beq @@fail                    ; Overlapping positions: no swap

        ; Validate both destinations, ignoring monster occupancy.
        mov r0,r4
        add r1,sp,#4                  ; Initiator goes to other's XY
        mov r2,#0                     ; Ignore occupancy during swap
        mov r3,#1                     ; Allow corner cutting
        bl CanForceMoveToTile
        cmp r0,#2                     ; 2/3 = allowed terrain
        blt @@fail

        mov r0,r5
        mov r1,sp                     ; Other goes to initiator's XY
        mov r2,#0                     ; Ignore occupancy during swap
        mov r3,#1                     ; Allow corner cutting
        bl CanForceMoveToTile
        cmp r0,#2                     ; 2/3 = allowed terrain
        blt @@fail

        ; Perform logical swap using original coordinates.
        mov r0,r4
        ldrsh r1,[sp,#4]
        ldrsh r2,[sp,#6]
        mov r3,#0  
        bl MoveMonsterToPos
        mov r0,r5
        ldrsh r1,[sp]
        ldrsh r2,[sp,#2]
        mov r3,#0
        bl MoveMonsterToPos

        ; Optionally synchronize both sprites with their logical positions.
        cmp r6,#0
        beq @@skip_graphical_update
        mov r0,r4
        mov r1,#0
        bl UpdateEntityPixelPos
        mov r0,r5
        mov r1,#0
        bl UpdateEntityPixelPos

    @@skip_graphical_update:

        ; Log the completed swap.
        str r5,[sp]                     ; Fifth arg: [string:1] = Target
        mov r0,r4                       ; Message context = Initiator
        ldr r1,=swap_table
        mov r2,r4                       ; [string:0] = Initiator
        mov r3,#3                       ; STRING_0 | STRING_1
        bl SendMessageCustom

        ; Optionally resolve arrival for both entities.
        cmp r7,#0
        beq @@swap_success

        mov r0,r5
        mov r1,#1
        bl ResolveEntityArrival
        mov r0,r4
        mov r1,#1
        bl ResolveEntityArrival

    @@swap_success:
        mov r0,#1
        b @@end

    @@fail:
        mov r0,#0

    @@end:
        add sp,sp,#12
        pop {r4-r7,pc}

;-----------------------------------------------------------------;
;                            STRING                               ;
;-----------------------------------------------------------------;

.align 4
swap_table:
    .word swap_en       ; Index 0 = English
    .word swap_fr       ; Index 1 = French

    swap_en:
        .asciiz "[string:0] swaps places with [string:1]!"

    swap_fr:
        .asciiz "[string:0] change de place avec [string:1]!"

.align 4