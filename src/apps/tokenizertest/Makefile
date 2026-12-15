BINDIR := bin
OBJDIR := obj
SRCDIR := src
DRVDIR := drv

PROGRAM := tokenizertest
TARGET := mega65

BINTARGETDIR := $(BINDIR)/$(TARGET)
OBJTARGETDIR := $(OBJDIR)/$(TARGET)
D81FILE := $(BINTARGETDIR)/$(PROGRAM).d81

ASFLAGS = -I ../../asminc -t c64 --cpu 4510 -D __MEGA65__

ASMLIB = ../../lib/asmlib/bin/$(TARGET)/asmlib
TOKENIZER = ../../overlays/tokenizerasm/bin/$(TARGET)/tokenizer
PRGFILE = $(BINTARGETDIR)/tokenizertest

BINFILES += $(TOKENIZER)
BINFILES += $(ASMLIB)
BINFILES += $(PRGFILE)

SOURCES := $(wildcard $(SRCDIR)/*.s)
OBJECTS := $(addsuffix .o,$(basename $(addprefix $(OBJTARGETDIR)/,$(notdir $(SOURCES)))))
OBJECTS += $(OBJTARGETDIR)/testresult.o
DEPENDS := $(OBJECTS:.o=.d)
DEPFLAGS = --create-dep $(@:.o=.dep)
# ca65 is the Windows build, which names cc65's own headers by Windows
# paths. Their colons break make, and they never change, so drop them.
# sed writes a new file rather than renaming one (-i), which can fail on
# a OneDrive folder.
FIXDEP = sed -e 's/ [A-Za-z]:[^ :]*//g' $(@:.o=.dep) > $(@:.o=.d)

TXTFILES := test1.petscii test2.petscii test3.petscii test4.petscii test5.petscii \
	test6.petscii test7.petscii errormsgs.petscii

all: $(OBJTARGETDIR) $(BINTARGETDIR) $(PRGFILE) $(D81FILE)

test1.petscii: test1.pas
	dos2unix < test1.pas | petcat -w2 -text -o test1.petscii

test2.petscii: test2.pas
	dos2unix < test2.pas | petcat -w2 -text -o test2.petscii

test3.petscii: test3.pas
	dos2unix < test3.pas | petcat -w2 -text -o test3.petscii

test4.petscii: test4.pas
	dos2unix < test4.pas | petcat -w2 -text -o test4.petscii

test5.petscii: test5.pas
	dos2unix < test5.pas | petcat -w2 -text -o test5.petscii

test6.petscii: test6.pas
	dos2unix < test6.pas | petcat -w2 -text -o test6.petscii

test7.petscii: test7.pas
	dos2unix < test7.pas | petcat -w2 -text -o test7.petscii

# abortmsgs.petscii: src/shared/abortmsgs.txt
# 	dos2unix < src/shared/abortmsgs.txt | petcat -w2 -text -o abortmsgs.petscii

errormsgs.petscii: ../../shared/errormsgs.txt
	dos2unix < ../../shared/errormsgs.txt | petcat -w2 -text -o errormsgs.petscii

# runtimemsgs.petscii: src/shared/runtimemsgs.txt
# 	dos2unix < src/shared/runtimemsgs.txt | petcat -w2 -text -o runtimemsgs.petscii

$(OBJDIR):
	mkdir -p $@

$(OBJTARGETDIR): $(OBJDIR)
	mkdir -p $@

$(BINDIR):
	mkdir -p $@

$(BINTARGETDIR): $(BINDIR)
	mkdir -p $@

# The tokenizer and asmlib the disk holds, built here so the test runs
# after a clean. asmlib keeps its last MEMCHECK setting.
$(TOKENIZER): FORCE
	cd ../../overlays/tokenizerasm && $(MAKE) TARGET=$(TARGET)

$(ASMLIB): FORCE
	cd ../../lib/asmlib && $(MAKE) TARGET=$(TARGET)

include ../debug.mk

vpath %.s $(SRCDIR) ../testcommon
$(OBJTARGETDIR)/%.o: %.s $(FLAGSFILE) | $(OBJTARGETDIR)
	ca65 $(ASFLAGS) $(DEPFLAGS) -o $@ $<
	$(FIXDEP)

$(PRGFILE): $(OBJECTS)
	ld65 -o $(PRGFILE) -C tokenizertest.cfg $(OBJECTS)

$(D81FILE): $(BINFILES) $(TXTFILES)
	c1541 -format $(PROGRAM),8a d81 $(D81FILE) \
	-write $(PRGFILE) tokenizertest,prg \
	-write $(TOKENIZER) tokenizer,prg \
	-write $(ASMLIB) asm.lib,prg \
	-write test1.petscii test1.pas,seq \
	-write test3.petscii test3.pas,seq \
	-write test2.petscii test2.pas,seq \
	-write test4.petscii test4.pas,seq \
	-write test5.petscii test5.pas,seq \
	-write test6.petscii test6.pas,seq \
	-write test7.petscii test7.pas,seq \
	-write errormsgs.petscii errormsgs.txt,seq

clean:
	$(RM) $(TXTFILES)
	$(RM) $(D81FILE)
	$(RM) $(OBJECTS)
	$(RM) $(DEPENDS) $(DEPENDS:.d=.dep)

test:
	$(MAKE) TARGET=$(TARGET) DEBUG=1 all
	../testcommon/runtest.sh $(PROGRAM) $(PRGFILE) $(D81FILE)

.PHONY: test

run: $(D81FILE)
	xmega65 -besure -8 $(D81FILE)

load: $(D81FILE)
	mega65_ftp -e -c 'put $(D81FILE)' -c 'exit'
	etherload -m tokenizer.d81 -r $(BINTARGETDIR)/tokenizertest

-include $(DEPENDS)
