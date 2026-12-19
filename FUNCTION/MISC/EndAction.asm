;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef RestoreAllMovePP
    .definelabel RestoreAllMovePP, 0x02318680
.endif
.ifndef EndInvisibleClassStatus
    .definelabel EndInvisibleClassStatus, 0x0230742C
.endif

EndAction:
    ;-----------------------------------------------------------------
    ; r0: Action type
    ;     0 = BONUS ACTION : immediately allow another action
    ;     1 = NORMAL ACTION: restore all move PP, reveal if invisible
    ;
    ; r1: Prevent the current move from consuming PP after this effect
    ;     0 = No
    ;     1 = Yes 
    ;-----------------------------------------------------------------

        push {r4,lr}               ; Preserve PP flag; 8-byte stack alignment
        mov r4,r1

        cmp r0,#0
        bne @@normal_action

    @@bonus_action:
        ldr r0,[r9,#0xB4]
        mov r1,#1
        strb r1,[r0,#0x101]        ; Request another action
        b @@prevent_pp_if_requested

    @@normal_action:
        ; Restore all of the user's moves to their maximum PP.
        mov r0,r9                  ; User
        mov r1,r9                  ; Target = user
        mov r2,#99                 ; PP restoration amount
        mov r3,#0                  ; Native message behavior
        bl RestoreAllMovePP

        ; Reveal the USER only if they are invisible.
        ldr r0,[r9,#0xB4]          ; User's monster structure
        ldrb r0,[r0,#0xEF]         ; monster.statuses.invisible
        cmp r0,#1                  ; STATUS_INVISIBLE_INVISIBLE
        bne @@prevent_pp_if_requested

        mov r0,r9                  ; User = status remover
        mov r1,r9                  ; Target = the same user
        mov r2,#0                  ; Native message behavior
        bl EndInvisibleClassStatus

    @@prevent_pp_if_requested:
        cmp r4,#0
        beq @@end

        ; Prevent UseMove from charging PP after our effect.
        ldrh r0,[r8,#2]            ; Current move.flags2
        bic r0,r0,#0x08            ; Clear pending f_consume_pp
        orr r0,r0,#0x04            ; Tell UseMove to skip new consumption
        strh r0,[r8,#2]

    @@end:
        pop {r4,pc}

.pool