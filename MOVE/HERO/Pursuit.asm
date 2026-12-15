; ------------------------------------------------------------------------------
; PURSUIT
; ---
; [Action]
; Deals damage to a foe.
; Amplifies positional damage bonuses and penalties by an additional 25% :
; stronger attacks from behind, weaker attacks from the front.
; ---
; Target : Foe
; Range  : Front
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

; File creation
.create "./code_out.bin", 0x02330B74
    .org MoveStartAddress
    .area MaxSize

;-----------------------------------------------------------------;
;                          MOVE EFFECT                            ;
;-----------------------------------------------------------------;

Pursuit:

        mov r0,r9                  ; User
        mov r1,r4                  ; Target
        bl GetAttackPosition       ; 0=front, 1=side, 2=back, 3=invisible

        mov r3,#0x100              ; Side: 100% (8.8 fixed)
        cmp r0,#0
        moveq r3,#0xC0             ; Front: 75%
        cmp r0,#2
        movge r3,#0x140            ; Back/invisible: 125%

        mov r0,r9                  ; User
        mov r1,r4                  ; Target
        mov r2,r8                  ; Move pointer
        bl DealMoveDamage          ; Applies its own position effect as well

	@@end_move:

        ; ACTION: Restore PP
        mov r0,r9
        bl RestoreAllPPIfNeeded

        b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/IsEntityAlive.asm"
.include "lib/GetAttackPosition.asm"
.include "lib/SendMessageCustom.asm"
.include "lib/HandleAttackPosition.asm"
.include "lib/TryThawFireMove.asm"
.include "lib/DealMoveDamage.asm"
.include "lib/RestoreAllPPIfNeeded.asm"

.pool
.endarea
.close