;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef EntityIsValid
    .definelabel EntityIsValid, 0x02312314
.endif
.ifndef SafeguardIsActive
    .definelabel SafeguardIsActive, 0x0230236C
.endif
.ifndef IsProtectedFromNegativeStatus
    .definelabel IsProtectedFromNegativeStatus, 0x02302E5C
.endif
.ifndef DefenderAbilityIsActive
    .definelabel DefenderAbilityIsActive, 0x023125F4
.endif
.ifndef MonsterIsType
    .definelabel MonsterIsType, 0x0230287C
.endif
.ifndef GetMessageLogPreprocessorArgs
    .definelabel GetMessageLogPreprocessorArgs, 0x0234BC34
.endif
.ifndef SetPreprocessorArgsStringToName
    .definelabel SetPreprocessorArgsStringToName, 0x02300E38
.endif
.ifndef LogMessageByIdWithPopupCheckUserTarget
    .definelabel LogMessageByIdWithPopupCheckUserTarget, 0x0234BF50
.endif

CanInflictBurn:
    ; ------------------------------------------------------------------------------
    ; Check if a target can be burned. Does NOT reject an already-burned target.
    ;
    ; r0: user entity pointer
    ; r1: target entity pointer
    ;
    ; Logs native failure messages for Safeguard, status protection,
    ; Water Veil, Fire type, and water terrain (never for invalid target).
    ;
    ; return r0: 0 = blocked
    ;            1 = burn can be inflicted.
    ; ------------------------------------------------------------------------------

        push {r4-r6,lr}
        mov r4,r0                       ; User
        mov r5,r1                       ; Target

        ; 1. Valid target.
        mov r0,r5
        bl EntityIsValid
        cmp r0,#0
        beq @@blocked

        ; 2. Safeguard protection.
        mov r0,r4
        mov r1,r5
        mov r2,#1
        bl SafeguardIsActive
        cmp r0,#0
        bne @@blocked

        ; 3. Other protections against negative statuses.
        mov r0,r4
        mov r1,r5
        mov r2,#1
        bl IsProtectedFromNegativeStatus
        cmp r0,#0
        bne @@blocked

        ; 4. Water Veil (accounts for Mold Breaker).
        mov r0,r4
        mov r1,r5
        mov r2,#0x42                   ; ABILITY_WATER_VEIL
        mov r3,#1                      ; Attacker's ability enabled
        bl DefenderAbilityIsActive
        cmp r0,#0
        bne @@water_veil_blocked

        ; 5. Fire-type immunity.
        mov r0,r5
        mov r1,#2                      ; TYPE_FIRE
        bl MonsterIsType
        cmp r0,#0
        bne @@fire_type_blocked

        ; 6. Custom terrain rule: only water blocks burn.
        mov r0,r5
        bl GetEntitySecondaryTerrainType
        cmp r0,#0                     ; Water?
        beq @@water_terrain_blocked

    @@allowed:
        mov r0,#1
        pop {r4-r6,pc}

    @@water_veil_blocked:
        ldr r6,=0xDAB                ; Water Veil failure message
        b @@log_failure

    @@fire_type_blocked:
        ldr r6,=0xDAC                ; Fire-type immunity message
        b @@log_failure

    @@water_terrain_blocked:
        ldr r6,=0xDB9                ; Water terrain failure message

    @@log_failure:
        ; Set [string:0] to the target name.
        sub sp,sp,#8
        bl GetMessageLogPreprocessorArgs
        mov r1,#0                    ; [string:0]
        ldr r2,[r5,#0xB4]            ; Target monster struct
        mov r3,#0                    ; Unused / normal monster name
        str r3,[sp]                  ; Fifth argument = 0
        bl SetPreprocessorArgsStringToName
        add sp,sp,#8

        ; Display the corresponding native failure message.
        mov r0,r4                    ; User
        mov r1,r5                    ; Target
        mov r2,r6                    ; Message ID
        bl LogMessageByIdWithPopupCheckUserTarget

    @@blocked:
        mov r0,#0
        pop {r4-r6,pc}

.pool