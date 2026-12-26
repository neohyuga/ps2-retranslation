; =============================================================================
; field_music: a field-menu entry, Music, below Stats. The port draws the screen
; and changes the music pack (climatrol/musicscreen.c). On other hardware the
; register is not there.
; =============================================================================
	if field_music
	if field_stats==0
	error "field_music needs field_stats"
	endif

FMU_SCREEN	= $A1502C		; write: show the music packs

; (MAC_MenuEntry; d1 = event_routine, from 1)
FMU_MenuEntry:
	cmpi.w	#1, d1
	bne.s	+
	move.w	#1, (FMU_SCREEN).l
	jmp	(CloseAllWindows).l
+
	rts
	endif
