; ROM EU overlay29. First call is original v0.7 burn hook.
.org BurnIconHookSiteEU
.area 0x4
    bl BurnIconHookCodeEU
.endarea

; Head status icon drawing only, center icons remain untouched.
; Original instruction (0x022DE348): bl DisplayStatusIcon (0xEBFFFB84)
.org HpRotationHookSiteEU
.area 0x4
    bl HpRotationHookCodeEU
.endarea
