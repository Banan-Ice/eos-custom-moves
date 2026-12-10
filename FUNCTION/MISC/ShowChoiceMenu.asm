;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef GetLanguageType
    .definelabel GetLanguageType, 0x02020688
.endif
.ifndef GetWindowContents
    .definelabel GetWindowContents, 0x02028630
.endif
.ifndef CreateDialogueBox
    .definelabel CreateDialogueBox, 0x0202F3A4
.endif
.ifndef CloseDialogueBox
    .definelabel CloseDialogueBox, 0x0202F43C
.endif
.ifndef ShowStringInDialogueBox
    .definelabel ShowStringInDialogueBox, 0x0202F530
.endif
.ifndef GetMessageLogPreprocessorArgs
    .definelabel GetMessageLogPreprocessorArgs, 0x0234BC34
.endif
.ifndef CreateParentMenu
    .definelabel CreateParentMenu, 0x0202A984
.endif
.ifndef GetSimpleMenuResult
    .definelabel GetSimpleMenuResult, 0x0202AEA4
.endif
.ifndef CloseParentMenu
    .definelabel CloseParentMenu, 0x0202ADB0
.endif
.ifndef AdvanceFrame
    .definelabel AdvanceFrame, 0x022EA990
.endif
.ifndef GetParentMenuInputStatus
    .definelabel GetParentMenuInputStatus, 0x020285E8
.endif

ShowChoiceMenu:
    ;-----------------------------------------------------------------
    ; Displays a custom question dialogue and a menu with arbitrary options.
    ;
    ; r0: Pointer to question pointer table [English, French]
    ; r1: Pointer to menu-array pointer table [English, French]
    ; r2: Question text speed (1-4; other values use default 1)
    ;
    ; return r0: Selected item's result_value, or 0 if cancelled/failed
    ;
    ; Reserve result_value 0 for cancellation. The native window system
    ; determines how many options fit on a page; no artificial limit here.
    ; Both languages should use matching result_value codes.
    ;-----------------------------------------------------------------

        push {r4-r8,lr}          ; 24 bytes, 8-byte aligned

        mov r4,r2                ; Requested text speed (temporary; r4 later stores menu ID)
        cmp r4,#1
        movlt r4,#1              ; Invalid low value -> default
        cmp r4,#4
        movgt r4,#1              ; Invalid high value -> default

        mov r7,r0                ; Question table [English, French]
        mov r8,r1                ; Menu array table [English, French]
        mov r6,#0                ; Default result: cancelled
        mov r5,#-2               ; No dialogue window yet

        ; Reject missing input tables.
        cmp r7,#0
        beq @@done
        cmp r8,#0
        beq @@done

        ; GetLanguageType: English = 1, French = 2.
        ; All other languages fall back to English.
        bl GetLanguageType
        cmp r0,#2
        moveq r0,#4              ; French pointer at table[1]
        movne r0,#0              ; English pointer at table[0]
        ldr r7,[r7,r0]           ; Selected question string
        ldr r8,[r8,r0]           ; Selected menu item array

        ; Reject missing localized data or an empty menu.
        cmp r7,#0
        beq @@done
        cmp r8,#0
        beq @@done
        ldr r0,[r8]              ; First item's text pointer
        cmp r0,#0
        beq @@done               ; Empty menu

        ; Create question window.
        mov r0,#0
        bl CreateDialogueBox
        mov r5,r0
        cmp r5,#0
        blt @@create_menu

        ; Render the question as in the proven Movement prototype.
        bl GetMessageLogPreprocessorArgs
        mov r3,r0                ; preprocessor_args*
        mov r0,r5                ; Dialogue window ID
        ldr r1,=0x1004           ; Native dialogue flags
        mov r2,r7                ; Question string
        bl ShowStringInDialogueBox

        ; Apply the caller-selected question dialogue text speed.
        ; dialogue_box.display_ctx.display.text_speed = +0xC + 0x4 + 0x64 = 0x74
        ; Native normal value: 1; supported range: 1-4.
        mov r0,r5
        bl GetWindowContents
        cmp r0,#0
        beq @@create_menu
        str r4,[r0,#0x74]

    @@create_menu:
        ; CreateParentMenu(window_params=NULL, flags=0x13, extra_info=NULL, item array).
        mov r0,#0
        mov r1,#0x13             ; A accept | B cancel | sound
        mov r2,#0
        mov r3,r8                ; Caller-provided item array
        bl CreateParentMenu
        mov r4,r0                ; Parent menu window ID

        cmp r4,#0
        blt @@close_question

    @@wait:
        mov r0,#0x62
        bl AdvanceFrame

        mov r0,r4
        bl GetParentMenuInputStatus

        cmn r0,#4                ; -4: accepted a choice
        beq @@selected
        cmn r0,#5                ; -5: cancelled
        beq @@close_menu
        b @@wait

    @@selected:
        mov r0,r4
        bl GetSimpleMenuResult
        mov r6,r0                ; Preserve arbitrary result_value

    @@close_menu:
        mov r0,r4
        bl CloseParentMenu

    @@close_question:
        cmp r5,#0
        blt @@done
        mov r0,r5
        bl CloseDialogueBox

    @@done:
        mov r0,r6
        pop {r4-r8,pc}

.pool