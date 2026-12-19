; ------------------------------------------------------------------------------
; TRUMP CARD
; ---
; [Bonus Action]
; Fully restores the PP of the user's first move.
; If that move is sealed, unseals it and seals Trump Card instead.
; Does nothing if the first move is Trump Card itself.
; ---
; Target : User
; Range  : User
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

.definelabel RestoreOneMovePP, 0x23187B8
.definelabel MOVE_TRUMP_CARD, 457 

; File creation
.create "./code_out.bin", 0x02330B74
.org MoveStartAddress
.area MaxSize

;-----------------------------------------------------------------;
;                          MOVE EFFECT                            ;
;-----------------------------------------------------------------;

TrumpCard:

        push {r4-r5,lr}
        sub sp,sp,#4     

        ; First move slot: monster + 0x124 (4 slots of 8 bytes).
        ldr r4,[r9,#0xB4]             ; User monster data
        add r4,r4,#0x100
        add r4,r4,#0x24               ; r4 = first move pointer

        ; Do not restore Trump Card's own PP.
        ldrh r0,[r4,#0x4]             ; First move ID
        ldr r1,=MOVE_TRUMP_CARD
        cmp r0,r1
        moveq r1,#1                   ; First move is Trump Card: preserve PP
        beq @@finish_move

        ; Check whether the first move is sealed.
        ldrh r0,[r4,#0x2]             ; Move flags2
        and r5,r0,#1                  ; f_sealed
        cmp r5,#0
        beq @@restore_pp

        ; Unseal the first move before restoring its PP.
        mov r0,r4                     ; First move pointer
        mov r1,r9                     ; Message context: user
        mov r2,#0                     ; Unseal
        bl SealUniqueAction

    @@restore_pp:

        ; Fully restore PP of the first move (slot 0).
        mov r0,r9                     ; User
        mov r1,r9                     ; Target
        mov r2,#0                     ; First move slot
        mov r3,#99                    ; PP restoration amount
        mov r12,#1
        str r12,[sp]                  ; Log restoration message
        bl RestoreOneMovePP

        ; Seal Trump Card only if we unsealed the first move.
        cmp r5,#0
        beq @@end_move
        mov r0,r8                     ; Current move pointer: Trump Card
        mov r1,r9                     ; Message context: user
        mov r2,#1                     ; Seal
        bl SealUniqueAction

    @@end_move:
        mov r1,#0                     ; Normal effect: consume PP

    @@finish_move:
        add sp,sp,#4
        pop {r4-r5,lr}

        mov r0,#0                     ; Bonus action
        bl EndAction

        b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/EndAction.asm"
.include "lib/SealUniqueAction.asm"
.include "lib/SendMessageCustom.asm"

.pool
.endarea
.close