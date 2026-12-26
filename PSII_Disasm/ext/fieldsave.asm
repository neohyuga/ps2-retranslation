; =============================================================================
; field_save: the last field-menu entry, Save, on the map.
;
; The game's own slot window and Data Memory messages: "Which number shall I
; save them under?", the four slots (B back to the menu), for a used slot the
; question before its data is erased (No: the slots again), the naming window
; only if the game has no file name yet, then "The saving process is complete."
; and back to the map.
;
; The save is SaveData's, with the party's position written into the map fields
; around it, so that Continue (which loads through the Data Memory room, and
; leaves it for level_index / level_y_pos / level_x_pos) puts the party back
; where it stood. The return points ($C646-$C650: Telepipe, Escapipe, Hinas)
; and the last Data Memory's town ($C65A, $C65C) are left as the game set them.
;
; The naming window draws its letters at a fixed address of plane A, which is
; only right with the camera at 0 (a building): FS_NameLetter draws them at
; the same place in the window, wherever it is on the plane.
; =============================================================================
	if field_save
	if battle_macros==0
	error "field_save needs battle_macros (its field-menu entry hook)"
	endif

FS_FILE_NAME	= $FFFFC680		; long: the file's name, shown by the slot window
FS_LEADER_LV	= $FFFFC684		; word: the level the slot window shows

; The entry's routines (MAC_MenuEntry; d1 = event_routine, from 1).
FS_MenuEntry:
	subq.w	#1, d1
	cmpi.w	#(FS_RoutinesEnd-FS_Routines)/2, d1
	bcc.s	FS_None
	add.w	d1, d1
	move.w	FS_Routines(pc,d1.w), d1
	jmp	FS_Routines(pc,d1.w)
FS_None:
	rts
FS_Routines:
	dc.w	FS_Which-FS_Routines		; 1
	dc.w	FS_Slots-FS_Routines		; 2
	dc.w	FS_Picked-FS_Routines		; 3
	dc.w	FS_Ask-FS_Routines		; 4
	dc.w	FS_Answer-FS_Routines		; 5
	dc.w	FS_Name-FS_Routines		; 6
	dc.w	FS_Naming-FS_Routines		; 7
	dc.w	FS_Write-FS_Routines		; 8
	dc.w	FS_Done-FS_Routines		; 9
FS_RoutinesEnd:

FS_Which:
	move.w	#$305, (script_id).w		; "Which number shall I save them under?"
	move.w	#WinID_ScriptMessage, (window_index).w
	move.w	#2, (event_routine).w
	rts

FS_Slots:
	clr.w	(event_routine_sub).w
	move.w	#WinID_SaveSlots, (window_index).w
	move.w	#3, (event_routine).w
	rts

FS_Picked:
	tst.w	(event_routine_sub).w
	beq.s	+
FS_SlotsBack:					; (also Load's, ext/fieldload.asm)
	clr.w	(event_routine_sub).w		; B: back to the menu
	move.w	#$8002, (window_index).w	; the slots and the message
	move.w	#WinID_PlayerMenu, (window_index_saved).w
	move.w	#2, (window_routine).w
	move.w	#1, (event_routine).w
	rts
+
	move.w	#$8002, (window_index).w
	move.w	($FFFFDEBC).w, d0
	lea	($200739).l, a0			; the slot's first name letter
	lsl.w	#8, d0
	lsl.w	#3, d0
	tst.b	(a0,d0.w)
	beq.s	+
	move.w	#$306, (script_id).w		; "Something is already saved there. ..."
	move.w	#WinID_ScriptMessage, (window_index+2).w
	move.w	#4, (event_routine).w
	rts
+
	move.w	#6, (event_routine).w
	rts

FS_Ask:
	move.w	#WinID_YesNo3, (window_index).w
	move.w	#5, (event_routine).w
	rts

FS_Answer:
	move.w	#$8001, (window_index).w	; the question (the Yes/No closed itself)
	tst.w	(yes_no_input).w
	beq.s	+
	move.w	#1, (event_routine).w		; No: the slots again
	rts
+
	move.w	#6, (event_routine).w
	rts

FS_Name:
	lea	(FS_FILE_NAME).w, a0
	bsr.w	FS_Blank
	bne.s	+
	move.w	#$307, (script_id).w		; "Then, please give the file a name."
	move.w	#WinID_ScriptMessage, (window_index).w
	move.w	#7, (event_routine).w
	rts
+
	move.l	(FS_FILE_NAME).w, ($FFFFC63C).w
	move.w	#8, (event_routine).w
	rts

FS_Naming:
	move.w	#$8001, (window_index).w
	move.w	#WinID_NameInput, (window_index+2).w
	move.w	#8, (event_routine).w
	rts

FS_Write:
	lea	($FFFFC63C).w, a0
	bsr.w	FS_Blank
	bne.s	+
	move.w	(party_member_id).w, d0	; no name given: the leader's
	lsl.w	#2, d0
	lea	(character_names).w, a0
	move.l	(a0,d0.w), ($FFFFC63C).w
+
	move.l	($FFFFC63C).w, (FS_FILE_NAME).w
	move.w	($FFFFC00A).w, (FS_LEADER_LV).w
	move.w	#$FFFF, ($FFFFC69C).w
	move.w	(level_y_pos).w, -(sp)
	move.w	(level_x_pos).w, -(sp)
	move.w	($FFFFE40E).w, d0
	andi.w	#$FFF0, d0
	move.w	d0, (level_y_pos).w
	move.w	($FFFFE40A).w, d0
	andi.w	#$FFF0, d0
	move.w	d0, (level_x_pos).w
	move.w	($FFFFDEBC).w, d5
	jsr	(SaveData).l
	move.w	(sp)+, (level_x_pos).w
	move.w	(sp)+, (level_y_pos).w
	move.w	#$308, (script_id).w		; "The saving process is complete."
	move.w	#WinID_ScriptMessage, (window_index).w
	move.w	#9, (event_routine).w
	rts

FS_Done:					; the message has been read
	jmp	(CloseAllWindows).l

; Z set if the four-letter name at a0 is blank.
FS_Blank:
	moveq	#3, d1
-
	move.b	(a0)+, d0
	beq.s	+
	cmpi.b	#$C4, d0
	bne.s	FS_NotBlank
+
	dbf	d1, -
	moveq	#0, d0
FS_NotBlank:
	rts

; The naming window's letter d1 at position d0 / 2 of the name (d0 = the stock
; $412C + 2 x position): its two tiles, at the same place in the window on top.
FS_NameLetter:
	movem.l	d0/d2-d4/a0, -(sp)
	lea	($FFFFDF00).w, a0
	move.w	(current_active_objects_num).w, d2
	subq.w	#1, d2
	lsl.w	#4, d2
	move.w	(a0,d2.w), d2		; its corner (stock: $409C)
	subi.w	#$412C, d0
	move.w	d2, d3
	add.w	d0, d3
	addi.w	#$10, d3		; eight cells right
	andi.w	#$7F, d3
	move.w	d2, d4
	andi.w	#$F80, d4
	addi.w	#$80, d4		; one row down
	andi.w	#$F80, d4
	move.w	d1, d2
	add.w	d2, d2
	lea	(VDPCharacterMaps).l, a4
	adda.w	d2, a4
	lea	(vdp_control_port).l, a2
	lea	(vdp_data_port).l, a3
	move.w	#$8500, d2
	move	#$2700, sr
	move.w	d4, d0
	or.w	d3, d0
	ori.w	#$4000, d0
	move.w	d0, (a2)
	move.w	#3, (a2)
	move.b	(a4)+, d2
	move.w	d2, (a3)
	addi.w	#$80, d4
	andi.w	#$F80, d4
	move.w	d4, d0
	or.w	d3, d0
	ori.w	#$4000, d0
	move.w	d0, (a2)
	move.w	#3, (a2)
	move.b	(a4), d2
	move.w	d2, (a3)
	move	#$2500, sr
	movem.l	(sp)+, d0/d2-d4/a0
	rts
	endif
