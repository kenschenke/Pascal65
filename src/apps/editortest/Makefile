BINDIR := bin
OBJDIR := obj
SRCDIR := src

PROGRAM := editortest
TARGET := mega65

BINTARGETDIR := $(BINDIR)/$(TARGET)
OBJTARGETDIR := $(OBJDIR)/$(TARGET)

# The tests don't fit in one program. Program N runs the tests in
# src/testsN.s, from its own disk: bin/$(TARGET)/editortestN.prg and .d81.
TESTPROGS := 1 2 3 4 5 6 7 8 9 10 11
# Program 9's tests have a work disk on unit 9 (F_TWODISK in
# src/tests.inc). It is made fresh for each run, with workhello.txt as
# hello.txt, so the two disks each have a hello.txt.
TWODISKPROG := 9

ASFLAGS = -I ../../asminc -t c64 --cpu 4510 -D __MEGA65__

ASMLIBDIR := ../../lib/asmlib
EDITORDIR := ../../overlays/editorasm
ASMLIB = $(ASMLIBDIR)/bin/$(TARGET)/asmlib
# The test build of the editor overlay (make EDITORTEST=1). It goes on the
# disk as "editor", and the screens file its link writes beside it
# ($(EDITOR).scr) as "edscreens", next in the directory.
EDITOR = $(EDITORDIR)/bin/$(TARGET)/editor-test

PRGFILES := $(foreach n,$(TESTPROGS),$(BINTARGETDIR)/$(PROGRAM)$(n).prg)
D81FILES := $(PRGFILES:.prg=.d81)

# The files on each disk. The editor reads title.txt when it starts, and
# the help key opens help.txt. Each file in files/ is written as a SEQ file
# of the same name. The tests change the disk, so a test run makes the
# disks fresh.
FILEDIR := $(OBJTARGETDIR)/files
TITLETXT := $(FILEDIR)/title.txt
HELPTXT := $(FILEDIR)/help.txt
# In this order on the disk (see OPENFILE in src/tests.inc)
FIXNAMES := hello.txt lines200.txt noeol.txt prog.pas save.txt long.txt
FIXFILES := $(addprefix $(FILEDIR)/,$(FIXNAMES))
# Enough small files to fill the directory screen's two columns
MANYFILE := $(FILEDIR)/many
MANY := 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 \
	21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40
# A program the IDE ran and its overlays, last in the directory so no row
# moves. Restoring the editor state scratches them (tests4.s restoreRun).
ZZPRGWRITES := -write $(MANYFILE) zzprg.prg,prg \
	-write $(MANYFILE) zzprg.ovl,prg
DISKFILES := $(ASMLIB) $(TITLETXT) $(HELPTXT) $(FIXFILES) $(MANYFILE)
DISKWRITES := -write $(ASMLIB) asm.lib,prg \
	-write $(TITLETXT) title.txt,seq -write $(HELPTXT) help.txt,seq \
	$(foreach f,$(FIXNAMES),-write $(FILEDIR)/$(f) $(f),seq) \
	$(foreach i,$(MANY),-write $(MANYFILE) m$(i).txt,seq) \
	$(ZZPRGWRITES)
# $(call MKDISK,d81,program,editor overlay): the overlay's screens file is
# beside it, with .scr
MKDISK = c1541 -format $(PROGRAM),8a d81 $(1) -write $(2) $(PROGRAM),prg \
	-write $(3) editor,prg -write $(3).scr edscreens,prg $(DISKWRITES)
# The work disk on unit 9 for TWODISKPROG
WORKD81 := $(BINTARGETDIR)/work.d81
WORKHELLO := $(FILEDIR)/workhello.txt
# Sets W to the work disk image for program $$n, made fresh, or to nothing
MKWORK = W=; if [ $$n = $(TWODISKPROG) ]; then $(RM) $(WORKD81) && \
	c1541 -format work,9a d81 $(WORKD81) \
	-write $(WORKHELLO) hello.txt,seq && W=$(WORKD81); fi
# With a work disk, the editor must not write to the system disk $(1):
# SYSSUM keeps its SHA-256 in S and CHECKSYS fails unless it is the same
SYSSUM = S=$$(sha256sum $(1))
CHECKSYS = { [ -z "$$W" ] || [ "$$(sha256sum $(1))" = "$$S" ] || \
	{ echo "$(1): FAIL (the system disk changed)"; false; }; }

COMMONSRC := $(filter-out $(SRCDIR)/tests%.s $(SRCDIR)/buildtest.s,\
	$(wildcard $(SRCDIR)/*.s))
COMMONOBJS := $(addprefix $(OBJTARGETDIR)/,$(notdir $(COMMONSRC:.s=.o)))
COMMONOBJS += $(OBJTARGETDIR)/testresult.o
TESTOBJS := $(foreach n,$(TESTPROGS),$(OBJTARGETDIR)/tests$(n).o)

# buildtest tests the IDE's build result (builderrors.s in the editor app)
# on its own, without the editor overlay. Its disk has only asmlib.
BUILDTEST := buildtest
BUILDPRG := $(BINTARGETDIR)/$(BUILDTEST).prg
BUILDD81 := $(BINTARGETDIR)/$(BUILDTEST).d81
BUILDOBJS := $(addprefix $(OBJTARGETDIR)/,buildtest.o builderrors.o \
	loadaddr.o m65hdr.o initlib.o loadfile.o testresult.o)

DEPENDS := $(COMMONOBJS:.o=.d) $(TESTOBJS:.o=.d) $(BUILDOBJS:.o=.d)
DEPFLAGS = --create-dep $(@:.o=.dep)
# ca65 is the Windows build, which names cc65's own headers by Windows
# paths. Their colons break make, and they never change, so drop them.
# sed writes a new file rather than renaming one (-i), which can fail on
# a OneDrive folder.
FIXDEP = sed -e 's/ [A-Za-z]:[^ :]*//g' $(@:.o=.dep) > $(@:.o=.d)

# The coverage build. make coverage runs the tests against instrumented
# copies of the editor overlay (see cov/mkcov.py) and lists the lines that
# never ran in bin/$(TARGET)/coverage.txt. Like test, it needs asmlib built
# with MEMCHECK=1.
#
# The probes make the overlay much bigger, and they don't all fit at once.
# Each set instruments some of the files and every test program runs once
# for each set. A set's map is COVSIZE bytes at COVMAP ($8F60), at the top
# of the overlay space. The screens window (edscreens) ends at the map and
# the overlay at the window, wherever the set's probes put it (see
# $(COVEDITOR)). A probe takes 5 bytes and a byte of the map, so a set has
# at most COVSIZE probes (mkcov.py checks). About 150 fit in the overlay
# (mkcov.py prints each set's count), or more in a set that instruments
# only the window's files. The sets hold about 130, at most 151,
# to leave room for the editor to grow. The map is 160 bytes,
# not a page, since no set has more probes: phase 5 of plans/editor40col.md
# grew the overlay, and with a 256-byte map twelve sets no longer fit.
COVMAP := 36704
COVSIZE := 160
# The overlay's load address, as its own Makefile reads it
BASEINC := ../../asminc/editoroverlay.inc
EDITOR_BASE := $(shell sed -n \
	's/^EDITOR_BASE *= *\$$\([0-9A-Fa-f]*\).*/0x\1/p' $(BASEINC))
COVSETS := $(shell seq 1 22)
COVSET ?= 1
# editor.s, editbuf.s, screen.s, dirscreen.s, clipboard.s and filescreen.s
# are too big for one set, so they are split at procs (see mkcov.py)
COVFILES1 := editor.s:-editorCursorDown filesavetoexisting.s
COVFILES2 := editor.s:editorCursorDown-editorNoFileKey
COVFILES3 := editor.s:editorNoFileKey-editorHandleWorkDisk \
	editorInsertLine.s
COVFILES4 := editor.s:editorHandleWorkDisk-
COVFILES5 := editbuf.s:-editHandleCursorLeft edscreens.s filefree.s
COVFILES6 := editbuf.s:editHandleCursorLeft- fileclose.s
COVFILES7 := screen.s:-editorDrawRows
COVFILES8 := screen.s:editorDrawRows-
COVFILES9 := syntaxhl.s syntaxWord.s syntaxNumber.s
COVFILES10 := fileread.s filewrite.s syntaxBinary.s syntaxHex.s \
	syntaxString.s
COVFILES11 := editorstate.s syntaxComment.s
COVFILES12 := clipboard.s:-editorPasteClipboard syntaxCharCode.s
COVFILES13 := filescreen.s:-clearFileArea
COVFILES14 := dirscreen.s:processKeypress-processScratchFile
COVFILES15 := dirscreen.s:processScratchFile- editorCombineLines.s
COVFILES16 := buildline.s editorEnterKey.s
COVFILES17 := buildnav.s filesaveas.s
COVFILES18 := dirscreen.s:-processKeypress
COVFILES19 := clipboard.s:editorPasteClipboard-
COVFILES20 := filescreen.s:clearFileArea-
COVFILES21 := keybuf.s
COVFILES22 := diskdir.s

EDSRCDIR := $(EDITORDIR)/src
EDSOURCES := $(wildcard $(EDSRCDIR)/*.s)
EDASFLAGS = -I ../../asminc -t c64 --cpu 4510 -D __MEGA65__ \
	-D __EDITORTEST__ -D COVMAP=$(COVMAP)
COVDIR := $(OBJTARGETDIR)/cov$(COVSET)
COVEDOBJS := $(addprefix $(COVDIR)/,$(notdir $(EDSOURCES:.s=.o)))
COVEDITOR := $(COVDIR)/editor
COVPRGDIR := $(OBJTARGETDIR)/cov
COVPRGS := $(foreach n,$(TESTPROGS),$(COVPRGDIR)/$(PROGRAM)$(n).prg)
COVPRGOBJS := $(COVPRGDIR)/main.o $(COVPRGDIR)/covsave.o
COVPRGOBJS += $(filter-out $(OBJTARGETDIR)/main.o,$(COMMONOBJS))
COVD81 := $(BINTARGETDIR)/editortestcov.d81
COVLIST := $(BINTARGETDIR)/coverage.txt
# The map of a set and the coverage files of its runs
COVARGS = $(foreach s,$(COVSETS),-m $(OBJTARGETDIR)/cov$(s)/editor.map \
	$(foreach n,$(TESTPROGS),$(BINTARGETDIR)/editor$(s)-$(n).cov))

all: $(OBJTARGETDIR) $(BINTARGETDIR) $(PRGFILES) $(D81FILES) \
	$(BUILDPRG) $(BUILDD81) $(WORKHELLO)

$(OBJDIR):
	mkdir -p $@

$(OBJTARGETDIR): $(OBJDIR)
	mkdir -p $@

$(FILEDIR): | $(OBJTARGETDIR)
	mkdir -p $@

$(BINDIR):
	mkdir -p $@

$(BINTARGETDIR): $(BINDIR)
	mkdir -p $@

$(ASMLIB): FORCE
	cd $(ASMLIBDIR) && $(MAKE) TARGET=$(TARGET)

$(EDITOR): FORCE
	cd $(EDITORDIR) && $(MAKE) TARGET=$(TARGET) EDITORTEST=1

# The text files on the disks, in PETSCII
$(TITLETXT): ../../shared/title.txt | $(FILEDIR)
	dos2unix < $< | petcat -w2 -text -o $@

$(HELPTXT): ../../shared/help.txt | $(FILEDIR)
	dos2unix < $< | petcat -w2 -text -o $@

$(FILEDIR)/%: files/% | $(FILEDIR)
	dos2unix < $< | petcat -w2 -text -o $@

$(MANYFILE): | $(FILEDIR)
	printf 'x\n' | petcat -w2 -text -o $@

include ../debug.mk

vpath %.s $(SRCDIR) ../testcommon
$(OBJTARGETDIR)/%.o: %.s $(FLAGSFILE) | $(OBJTARGETDIR)
	ca65 $(ASFLAGS) $(DEPFLAGS) -o $@ $<
	$(FIXDEP)

$(BINTARGETDIR)/$(PROGRAM)%.prg: $(COMMONOBJS) $(OBJTARGETDIR)/tests%.o \
	| $(BINTARGETDIR)
	ld65 -o $@ -C $(PROGRAM).cfg $(COMMONOBJS) $(OBJTARGETDIR)/tests$*.o

$(OBJTARGETDIR)/builderrors.o: ../editor/src/builderrors.s $(FLAGSFILE) \
	| $(OBJTARGETDIR)
	ca65 $(ASFLAGS) $(DEPFLAGS) -o $@ $<
	$(FIXDEP)

$(BUILDPRG): $(BUILDOBJS) | $(BINTARGETDIR)
	ld65 -o $@ -C $(PROGRAM).cfg $(BUILDOBJS)

$(BUILDD81): $(BUILDPRG) $(ASMLIB)
	$(RM) $@
	c1541 -format $(BUILDTEST),8a d81 $@ -write $< $(BUILDTEST),prg \
	-write $(ASMLIB) asm.lib,prg

$(BINTARGETDIR)/$(PROGRAM)%.d81: $(BINTARGETDIR)/$(PROGRAM)%.prg \
	$(EDITOR) $(DISKFILES)
	$(RM) $@
	$(call MKDISK,$@,$<,$(EDITOR))

# Every file of the overlay is copied, then the set's files are replaced by
# instrumented copies.
$(COVDIR)/stamp: $(EDSOURCES) cov/mkcov.py
	mkdir -p $(COVDIR)
	cp $(EDSOURCES) $(COVDIR)
	python3 cov/mkcov.py -D __MEGA65__ -D __EDITORTEST__ -m $(COVSIZE) \
	$(COVDIR) $(COVDIR)/editor.map \
	$(addprefix $(EDSRCDIR)/,$(COVFILES$(COVSET)))
	touch $@

$(COVDIR)/%.o: $(COVDIR)/stamp
	ca65 $(EDASFLAGS) -o $@ $(@:.o=.s)

# Linked twice (see cov/editorcov.cfg): the first link measures the
# screens with the window at $200, out of the way, and the second puts the
# window right below the map. It writes $(COVEDITOR).scr too.
COVLD = ld65 -D __JMPTBLSIZE__=12 --start-addr $(EDITOR_BASE) \
	-C cov/editorcov.cfg
# The screens' size in a map: SCRCODE and SCRDATA in its segment list
SCRSIZE = awk '($$1 == "SCRCODE" || $$1 == "SCRDATA") && $$2 !~ /=/ \
	{ s = s "+0x" $$4 } END { print "0" s }'
$(COVEDITOR): $(COVEDOBJS) cov/editorcov.cfg
	$(COVLD) -D __SCRWIN__=0x200 -D MAINEND=$(COVMAP) -D WINEND=0x3B00 \
	-m $(COVDIR)/measure.map -o $(COVDIR)/measure $(COVEDOBJS)
	W=$$(( $(COVMAP) - ($$($(SCRSIZE) $(COVDIR)/measure.map)) )) && \
	echo "coverage window at $$W" && \
	$(COVLD) -D __SCRWIN__=$$W -D MAINEND=$$W -D WINEND=$(COVMAP) \
	-m $(COVDIR)/link.map -o $@ $(COVEDOBJS)

$(COVPRGDIR)/main.o: $(SRCDIR)/main.s $(FLAGSFILE)
	mkdir -p $(COVPRGDIR)
	ca65 $(ASFLAGS) -D COVERAGE -o $@ $<

$(COVPRGDIR)/covsave.o: cov/covsave.s $(BASEINC)
	mkdir -p $(COVPRGDIR)
	ca65 $(ASFLAGS) -D COVMAP=$(COVMAP) -D COVSIZE=$(COVSIZE) -o $@ $<

$(COVPRGDIR)/$(PROGRAM)%.prg: $(COVPRGOBJS) $(OBJTARGETDIR)/tests%.o
	ld65 -o $@ -C $(PROGRAM).cfg $(COVPRGOBJS) $(OBJTARGETDIR)/tests$*.o

# Runs every test program against one set. The disk is made fresh for each
# run because the tests change it, and the test saves the map to it.
covrun: $(COVEDITOR) $(COVPRGS) $(DISKFILES) $(WORKHELLO) | $(BINTARGETDIR)
	for n in $(TESTPROGS); do \
	$(RM) $(COVD81) && \
	$(call MKDISK,$(COVD81),$(COVPRGDIR)/$(PROGRAM)$$n.prg,$(COVEDITOR)) && \
	$(MKWORK) && \
	../testcommon/runtest.sh editortestcov$(COVSET)-$$n \
	$(COVPRGDIR)/$(PROGRAM)$$n.prg $(COVD81) $$W && \
	c1541 -attach $(COVD81) \
	-read editor.cov $(BINTARGETDIR)/editor$(COVSET)-$$n.cov || exit 1; \
	done

# The copies are made fresh each time: they don't track the includes.
coverage:
	$(RM) -r $(COVPRGDIR) $(addprefix $(OBJTARGETDIR)/cov,$(COVSETS))
	$(RM) $(BINTARGETDIR)/editor*.cov
	for s in $(COVSETS); do \
	$(MAKE) TARGET=$(TARGET) DEBUG=1 COVSET=$$s covrun || exit 1; \
	done
	python3 cov/covreport.py $(COVLIST) $(COVARGS)

clean:
	$(RM) $(PRGFILES) $(D81FILES) $(COMMONOBJS) $(TESTOBJS)
	$(RM) $(BUILDPRG) $(BUILDD81) $(BUILDOBJS)
	$(RM) $(DEPENDS) $(DEPENDS:.d=.dep)
	$(RM) -r $(FILEDIR)
	$(RM) -r $(COVPRGDIR) $(addprefix $(OBJTARGETDIR)/cov,$(COVSETS))
	$(RM) $(COVD81) $(COVLIST) $(BINTARGETDIR)/editor*.cov $(WORKD81)

# The disks are made fresh, since the tests change them
test:
	$(RM) $(D81FILES)
	$(MAKE) TARGET=$(TARGET) DEBUG=1 all
	../testcommon/runtest.sh $(BUILDTEST) $(BUILDPRG) $(BUILDD81)
	for n in $(TESTPROGS); do \
	$(MKWORK) && $(call SYSSUM,$(BINTARGETDIR)/$(PROGRAM)$$n.d81) && \
	../testcommon/runtest.sh $(PROGRAM)$$n $(BINTARGETDIR)/$(PROGRAM)$$n.prg \
	$(BINTARGETDIR)/$(PROGRAM)$$n.d81 $$W && \
	$(call CHECKSYS,$(BINTARGETDIR)/$(PROGRAM)$$n.d81) || exit 1; \
	done

run: all
	xmega65 -besure -8 $(BINTARGETDIR)/$(PROGRAM)1.d81

.PHONY: all clean test run coverage covrun

# Keep the test objects, which make would otherwise delete as intermediate
.SECONDARY: $(TESTOBJS)

-include $(DEPENDS)
