; =============================================================================
; field_load: a field-menu entry, Load, above Save.
;
; The game's own slot window and title-screen messages: "Which game will you
; start?", the four slots (B back to the menu; an empty one is refused and the
; slots come back), then "Unsaved progress will be lost. Load this game?" (No:
; the slots again). Yes loads and arrives as Continue does, in the Data Memory
; room, which leaves for where the slot was saved.
;
; The load is made from the map with the menu still up. The building screen
; clears the objects and the window RAM; the panel's own flags are outside
; that, so they are cleared here.
; =============================================================================
	if field_load
	if field_save==0
	error "field_load needs field_save"
	endif

; The entry's routines (MAC_MenuEntry; d1 = event_routine, from 1).
FL_MenuEntry:
	subq.w	#1, d1
	cmpi.w	#(FL_RoutinesEnd-FL_Routines)/2, d1
	bcc.s	FL_None
	add.w	d1, d1
	move.w	FL_Routines(pc,d1.w), d1
	jmp	FL_Routines(pc,d1.w)
FL_None:
	rts
FL_Routines:
	dc.w	FL_Which-FL_Routines		; 1
	dc.w	FL_Slots-FL_Routines		; 2
	dc.w	FL_Picked-FL_Routines		; 3
	dc.w	FL_Ask-FL_Routines		; 4
	dc.w	FL_Answer-FL_Routines		; 5
FL_RoutinesEnd:

FL_Which:
	move.w	#$1305, (script_id).w		; "Which game will you start?"
	move.w	#WinID_ScriptMessage, (window_index).w
	move.w	#2, (event_routine).w
	rts

FL_Slots:
	clr.w	(event_routine_sub).w
	move.w	#WinID_SaveSlots, (window_index).w
	move.w	#3, (event_routine).w
	rts

FL_Picked:
	tst.w	(event_routine_sub).w
	bne.w	FS_SlotsBack			; B: back to the menu
	move.w	#$8002, (window_index).w	; the slots and the message
	move.w	#WinID_ScriptMessage, (window_index+2).w
	move.w	($FFFFDEBC).w, d0
	lea	($200739).l, a0			; the slot's first name letter
	lsl.w	#8, d0
	lsl.w	#3, d0
	tst.b	(a0,d0.w)
	beq.s	+
	move.w	#$30E, (script_id).w		; "Unsaved progress will be lost. ..."
	move.w	#4, (event_routine).w
	rts
+
	move.w	#$130A, (script_id).w		; "There's no data under that number. ..."
	move.w	#2, (event_routine).w
	rts

FL_Ask:
	move.w	#WinID_YesNo3, (window_index).w
	move.w	#5, (event_routine).w
	rts

FL_Answer:
	tst.w	(yes_no_input).w
	beq.s	+
	move.w	#$8001, (window_index).w	; the question (the Yes/No closed itself)
	move.w	#1, (event_routine).w		; No: the slots again
	rts
+
	clr.w	(PM_ROSTER_FLAG).w		; or the Data Memory's windows take the menu's places
	clr.w	(PM_OVER).w
	move.w	($FFFFDEBC).w, d0
	jsr	(LoadSavedData).l
	jmp	(Continue_Arrive).l		; the rest of the title screen's Continue
	endif
