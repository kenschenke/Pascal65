
; The editor overlay loads below the other overlays ($4000), into program
; space the editor app and the editortest programs leave free. Their
; configs (editor.cfg, editortest.cfg) end their programs here. The
; overlay's Makefile reads this line for ld65's start address.
EDITOR_BASE = $3B00

; The screens window: the file screen and the directory screen are a
; second file, edscreens, that the editor loads here when it shows one
; (edscreens.s in the overlay). The overlay ends below it. The overlay's
; Makefile reads this line for ld65's __SCRWIN__.
EDITOR_SCRWIN = $7E00

editorRun = EDITOR_BASE

; Only in the test build of the overlay (make EDITORTEST=1). See
; editortest.s in the overlay.
editorTestSetup = EDITOR_BASE + 3
editorTestCleanup = EDITOR_BASE + 6
editorTestState = EDITOR_BASE + 9
