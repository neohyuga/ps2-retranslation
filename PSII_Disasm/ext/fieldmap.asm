; =============================================================================
; field_map: a field-menu entry, Map, below Macro, on the map.
;
; The port draws the dungeon's map itself (climatrol/map.c): the entry closes
; the menu and asks for it through a word register. On other hardware the
; register is not there and the menu just closes.
; =============================================================================
	if field_map
	if (field_save==0)||(bestiary==0)||(battle_macros==0)
	error "field_map needs field_save, bestiary and battle_macros"
	endif

MAP_PORT	= $A15020		; write: show the map

; (MAC_MenuEntry; d1 = event_routine, from 1)
FM_MenuEntry:
	cmpi.w	#1, d1
	bne.s	+
	move.w	#1, (MAP_PORT).l
	jmp	(CloseAllWindows).l
+
	rts
	endif
