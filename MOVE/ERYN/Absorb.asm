; ------------------------------------------------------------------------------
; ABSORB
; ---
; [Action]
; Foe  : Deals damage and restores HP up to 50% of the damage dealt.
; Ally : Reduces the target's HP to 1 and inflicts Heal Block.
;		 Restores HP up to 50% of the HP lost by the target.
; 
; If an enemy faints or an ally is targeted, adds a Reviver Seed
; directly to the Treasure Bag, then seals this move on success.
; ---
; Target : Everyone
; Range  : Front
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

.definelabel TryInflictHealBlockStatus, 0x02319008
.definelabel PlayEffectAnimationEntityStandard, 0x22E4C98
.definelabel TryIncreaseHp, 0x2315D44

; File creation
.create "./code_out.bin", 0x02330B74
	.org MoveStartAddress
	.area MaxSize

;-----------------------------------------------------------------;
;                          MOVE EFFECT                            ;
;-----------------------------------------------------------------;

Absorb:

		; Check if target is ally or foe
		mov r0, r9
		mov r1, r4
		bl IsTargetAlly
		cmp r0,#1
		beq @@ally_target

	@@foe_target:

		; Deal damage
		mov r0,r9
		mov r1,r4
		mov r2,r8
		mov r3,#0x100
		bl DealMoveDamage

		; No damage dealt
		cmp r0,#0
		ble @@end_move

		sub sp,sp,#8
		str r1,[sp,#4]              ; Preserve KO flag across TryIncreaseHp

		; Heal user for half the damage dealt
		mov r2,r0,lsr #1		; Heal 50% of damage dealt
		mov r0,r9				; User
		mov r1,r9				; Target
		mov r3,#1
        str r3,[sp]				; Failure message flag
		mov r3,#0				; No max HP increase
		bl TryIncreaseHp

		; Check if this attack KO'd the target.
		ldr r0,[sp,#4]              ; KO flag (1=KO, 0=survived)
		cmp r0,#0
		beq @@foe_cleanup

		; Create Reviver Seed in the bag and seal Absorb on success.
		bl Animation_CreateReviverSeed_SealMove

		b @@foe_cleanup

	@@ally_target:

        ; Determine how much HP can be removed without fainting the ally.
        ldr r0,[r4,#0xB4]
        ldrsh r0,[r0,#0x10]
        subs r10,r0,#1              ; Leave the target at 1 HP
        ble @@already_one_hp

        sub sp,sp,#8

        ; Deal move-based fixed damage.
        mov r0,r9       
        mov r1,r4             
        mov r2,r8               
        mov r3,r10                 
        bl DealMoveFixedDamage

        ; Do not heal, inflict Heal Block, or spawn a seed if no HP was lost.
        cmp r0,#0
        ble @@ally_cleanup

        ; Heal user by half the actual HP loss.
		mov r2,r0,lsr #1		; Heal 50% of damage dealt
		mov r0,r9				; User
		mov r1,r9				; Target
		mov r3,#1
        str r3,[sp]				; Failure message flag
		mov r3,#0				; No max HP increase
		bl TryIncreaseHp

        ; Inflict Heal Block on the ally.
        mov r0,r9
        mov r1,r4
        mov r2,#1
        mov r3,#0
        bl TryInflictHealBlockStatus

        ; Create Reviver Seed in the bag and seal Absorb on success.
        bl Animation_CreateReviverSeed_SealMove
		
        b @@ally_cleanup

	@@already_one_hp:

        ; Display the target's name in the message.
        mov r0,r9                  ; Message context
        ldr r1,=one_hp_table
        mov r2,r4                  ; [string:0] = target
        mov r3,#1
        bl SendMessageCustom

        b @@end_move

	@@foe_cleanup:
		add sp,sp,#8
		b @@end_move
	
	@@ally_cleanup:
        add sp,sp,#8
		b @@end_move

	@@end_move:
        mov r0,#1
		mov r1,#1
		bl EndAction

		b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

Animation_CreateReviverSeed_SealMove:

		push {r4,lr}

		; Play animation.
		mov r0,r9
		ldr r1,=186
		bl PlayEffectAnimationEntityStandard

		; Add a Reviver Seed directly to the bag; log success or failure.
		mov r0,r9
		mov r1,#0x49              ; Reviver Seed
		mov r2,#0                 ; Harvest message
		bl CreateItemInBag

		; Seal the move only if the item was successfully added.
		cmp r0,#0
		beq @@end

		mov r0,r8                  ; Move pointer
		mov r1,r9                  ; Message context
		mov r2,#1                  ; Seal move
		bl SealUniqueAction

	@@end:
		pop {r4,pc}

.include "lib/CreateItemInBag.asm"
.include "lib/SendMessageCustom.asm"
.include "lib/EndAction.asm"
.include "lib/IsTargetAlly.asm"
.include "lib/GetAttackPosition.asm"
.include "lib/IsEntityAlive.asm"
.include "lib/DealMoveDamage.asm"
.include "lib/DealMoveFixedDamage.asm"
.include "lib/SealUniqueAction.asm"
.include "lib/TryThawFireMove.asm"
.include "lib/handleattackposition.asm"

.pool

	;-----------------------------------------------------------------;
	;                            STRING                               ;
	;-----------------------------------------------------------------;

.align 4
one_hp_table:
    .word one_hp_msg_en
    .word one_hp_msg_fr

	one_hp_msg_en:
		.asciiz "[string:0] couldn't lose any more HP!"

	one_hp_msg_fr:
		.asciiz "[string:0] ne peut pas perdre davantage de PV !"

.align 4
.endarea
.close