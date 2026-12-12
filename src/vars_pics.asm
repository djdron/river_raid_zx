; pics.asm's variables (the Next's and TS-Conf's)
op_t:		ds 1			; obj_pics (at the start): the type,
op_k:		ds 1			; the kind,
op_s:		ds 1			; the top row's shape byte (low; $B9xx),
op_c:		ds 1			; its colour (low; $B7xx),
op_left:	ds 1			; the rows left,
op_rows:	ds 1			; of the picture,
op_sp:		ds 2			; the next row's shape byte,
op_cp:		ds 2			; and colour,
op_p:		ds 1			; the next picture,
op_bank:	ds 1			; the bank, the palette (0 A, 1 B),
op_km:		ds 1			; the kind (+ 16 mirrored)
op_reach:	ds 16			; the kinds the type can have,
op_bankn:	ds 2			; the colours in each bank (palette),
op_bankc:	ds 32			; and which (place 1-15 in each 16)
obj_count:	ds 1			; obj_lookup's entries
op_tab:		ds 2			; pl_pics: the shapes' pointers,
op_out:		ds 2			; the pictures' table (the Next's: its patterns'),
op_buf:		ds 8			; rows of a missile
pl_plane:	ds 10			; the plane's frames' pictures ($FF none)
pl_tank:	ds 8			; the tank's
pl_shell:	ds 7			; the shell's
pl_bullet:	ds 1			; the bullet's
pl_missile:	ds 1			; the helicopter missile's
