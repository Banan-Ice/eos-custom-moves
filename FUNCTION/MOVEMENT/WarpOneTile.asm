;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef MoveMonsterToPos
    .definelabel MoveMonsterToPos, 0x22F8FFC
.endif
.ifndef UpdateEntityPixelPos
    .definelabel UpdateEntityPixelPos, 0x22E2380
.endif
.ifndef PlayEffectAnimationPos
    .definelabel PlayEffectAnimationPos, 0x22E418C
.endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------
; .include "lib/IsEntityImmobilized.asm"
; .include "lib/CanForceMoveToTile.asm"
; .include "lib/ResolveEntityArrival.asm"
; .include "lib/SendMessageCustom.asm"

WarpOneTile:
    ;-----------------------------------------------------------------
    ; Warps an entity to a specified free, valid tile.
    ; Plays effects at origin and destination, hiding the sprite between.
    ;
    ; r0: Entity pointer
    ; r1: Destination position pointer (X/Y signed int16)
    ; r2: Resolve arrival effects (0=no, nonzero=yes)
    ;
    ; return r0: 0 = Failed / immobilized / occupied / unchanged
    ;            1 = Warped, no secondary terrain penalty
    ;            2 = Warped, secondary terrain penalty processed
    ;-----------------------------------------------------------------

        push {r4,r5,lr}  
        sub sp,sp,#4   

        mov r4,r0                  ; Entity
        mov r5,r2                  ; Arrival-effects flag
        cmp r4,#0
        beq @@fail
        cmp r1,#0
        beq @@fail

        ; Save destination XY before calling other functions.
        ldrh r0,[r1]               ; Destination X
        strh r0,[sp]
        ldrh r0,[r1,#2]            ; Destination Y
        strh r0,[sp,#2]

        ; Do nothing if already at the destination.
        ldr r0,[sp]                ; Packed destination X/Y
        ldr r1,[r4,#0x4]           ; Packed origin X/Y
        cmp r0,r1
        beq @@fail

        ; Check whether the entity is immobilized.
        mov r0,r4
        bl IsEntityImmobilized
        cmp r0,#1
        beq @@fail

        ; Validate destination terrain and occupancy.
        mov r0,r4
        mov r1,sp
        mov r2,#1                  ; Check occupancy
        mov r3,#1                  ; Allow corner cutting
        bl CanForceMoveToTile
        cmp r0,#2                  ; 2 = normal, 3 = forced
        blo @@fail

        ; Announce teleportation after validation, before the first effect.
        mov r0,r4                  ; Message context: user
        ldr r1,=warp_teleport_msg 
        mov r2,r4                  ; Entity for [string:0]
        mov r3,#1                  ; Enable [string:0] substitution
        bl SendMessageCustom

        ; Play departure effect 160 at the logical origin.
        add r0,r4,#0x4             ; Origin XY pointer
        mov r1,#160                ; Effect ID
        mov r2,#1                  ; Wait if blocking
        bl PlayEffectAnimationPos

        ; Hide the sprite (native U-turn flag = 1).
        ldr r0,[r4,#0xB4]          ; Monster struct pointer
        mov r1,#1
        strb r1,[r0,#0x170]        ; U-turn hide flag

        ; Play departure effect 164 at the logical origin.
        add r0,r4,#0x4             ; Origin XY pointer
        mov r1,#164                ; Effect ID
        mov r2,#1                  ; Wait if blocking
        bl PlayEffectAnimationPos

        ; Move the monster logically while its sprite is hidden.
        mov r0,r4
        ldrsh r1,[sp]              ; Destination X
        ldrsh r2,[sp,#2]           ; Destination Y
        mov r3,#0                  ; Preserve position history
        bl MoveMonsterToPos

        ; Synchronize the sprite to its new logical position.
        mov r0,r4
        mov r1,#0
        bl UpdateEntityPixelPos

        ; Play arrival effect 160 at the destination.
        mov r0,sp                  ; Destination XY pointer
        mov r1,#160                ; Effect ID
        mov r2,#1                  ; Wait if blocking
        bl PlayEffectAnimationPos

        ; Show the sprite (native U-turn flag = 0).
        ldr r0,[r4,#0xB4]          ; Monster struct pointer
        mov r1,#0
        strb r1,[r0,#0x170]        ; U-turn hide flag

        ; Play arrival effect 163 at the destination.
        mov r0,sp                  ; Destination XY pointer
        mov r1,#163                ; Effect ID
        mov r2,#1                  ; Wait if blocking
        bl PlayEffectAnimationPos

        ; Resolve normal triggers or secondary terrain penalties.
        cmp r5,#0
        beq @@moved
        mov r0,r4
        bl ResolveEntityArrival
        cmp r0,#0
        movne r0,#2
        bne @@end

    @@moved:
        mov r0,#1
        b @@end

    @@fail:
        mov r0,#0

    @@end:
        add sp,sp,#4
        pop {r4,r5,pc}

.pool

;-----------------------------------------------------------------;
;                            STRING                               ;
;-----------------------------------------------------------------;

.align 4
warp_teleport_msg:
    .word warp_teleport_msg_en
    .word warp_teleport_msg_fr

    warp_teleport_msg_en:
        .asciiz "[string:0] teleports!"
    warp_teleport_msg_fr:
        .asciiz "[string:0] se téléporte !"

.align 4