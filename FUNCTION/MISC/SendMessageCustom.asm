;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef SetPreprocessorArgsStringToName
        .definelabel SetPreprocessorArgsStringToName, 0x02300E38
    .endif
    .ifndef SetMessageLogGroupStartFlag
        .definelabel SetMessageLogGroupStartFlag, 0x0234BC24
    .endif
    .ifndef LogMessage
        .definelabel LogMessage, 0x0234C108
    .endif
    .ifndef GetLanguageType
        .definelabel GetLanguageType, 0x02020688
    .endif

;-----------------------------------------------------------------
; LOCAL VARIABLES
;-----------------------------------------------------------------

    .ifndef MESSAGE_STRING_0
        .definelabel MESSAGE_STRING_0, 1
    .endif
    .ifndef MESSAGE_STRING_1
        .definelabel MESSAGE_STRING_1, 2
    .endif
    .ifndef MESSAGE_NEW_GROUP
        .definelabel MESSAGE_NEW_GROUP, 4
    .endif

SendMessageCustom:
    ;-----------------------------------------------------------------
    ; Displays a message with optional Pokemon name substitutions.
    ;
    ; r0: Message context entity pointer
    ; r1: Pointer to an array of 2 string pointers: [English, French]
    ; r2: Entity for [string:0] (if bit 0 is set)
    ; r3: flags: bit 0 = [string:0], bit 1 = [string:1],
    ;            bit 2 = start new message group
    ; stack[0]: entity for [string:1] (if bit 1 is set)
    ;
    ; return: none
    ;-----------------------------------------------------------------

        push {r4-r8,lr}          ; 24 bytes, preserves 8-byte stack alignment
        sub sp,sp,#8             ; outgoing fifth argument for native function

        mov r4,r0               ; Context
        mov r5,r1               ; Message table (English, French)
        mov r6,r2               ; First entity
        mov r7,r3               ; Flags

        ; Choose message from table based on current language.
        ; GetLanguageType: English = 1, French = 2.
        ; Any other language defaults to English (index 0).
        bl GetLanguageType
        cmp r0,#2
        moveq r8,#4             ; French: table[1] (offset 4 bytes)
        movne r8,#0             ; English/fallback: table[0]
        ldr r5,[r5,r8]          ; r5 = selected message string

        tst r7,#MESSAGE_STRING_0
        beq @@string_1
        cmp r6,#0
        beq @@string_1

        mov r0,#0               ; Global log preprocessor args
        mov r1,#0               ; [string:0]
        ldr r2,[r6,#0xB4]       ; entity->info.monster
        mov r3,#0               ; Unused
        mov r8,#0               ; Normal monster name
        str r8,[sp]             ; Fifth argument
        bl SetPreprocessorArgsStringToName

    @@string_1:

        tst r7,#MESSAGE_STRING_1
        beq @@group
        ldr r8,[sp,#32]         ; Caller stack[0] after 24+8 bytes
        cmp r8,#0
        beq @@group

        mov r0,#0               ; Global log preprocessor args
        mov r1,#1               ; [string:1]
        ldr r2,[r8,#0xB4]       ; entity->info.monster
        mov r3,#0               ; Unused
        mov r8,#0               ; Normal monster name
        str r8,[sp]             ; Fifth argument
        bl SetPreprocessorArgsStringToName

    @@group:
    
        tst r7,#MESSAGE_NEW_GROUP
        beq @@send
        mov r0,#1
        bl SetMessageLogGroupStartFlag

    @@send:

        mov r0,r4               ; Message context entity
        mov r1,r5               ; Message string
        mov r2,#1               ; Show popup + record in log
        bl LogMessage

        add sp,sp,#8
        pop {r4-r8,pc}

.pool