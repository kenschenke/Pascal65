SRCDIR := src
OBJDIR := obj
BINDIR := bin

# The Net library, in the v2 format (mkreloc.py, a relocation table), and
# Mega-IP's eth.bin, which it reads into bank 4 at run time. eth.bin here
# is a copy of the mega-ip repo's build (build.bat, target/eth.bin), from
# its commit a5c5ea9. make refresh-eth copies a newer one from MEGAIP,
# the mega-ip repo, next to this one by default.
PROGRAM := net
BINTARGETDIR := $(BINDIR)/$(TARGET)
OBJTARGETDIR := $(OBJDIR)/$(TARGET)
PRGFILE := $(BINTARGETDIR)/$(PROGRAM)
CC65TARGET = c64
MKRELOC := ../mkreloc.py
MEGAIP ?= ../../../../mega-ip
ETHBIN := $(BINTARGETDIR)/eth.bin

ASFLAGS = -I ../../asminc -D __MEGA65__

SOURCES := $(wildcard $(SRCDIR)/*.s)
OBJECTS := $(addsuffix .o,$(basename $(addprefix $(OBJTARGETDIR)/,$(notdir $(SOURCES)))))

DEPENDS := $(OBJECTS:.o=.d)
DEPFLAGS = --create-dep $(@:.o=.dep)
# ca65 is the Windows build, which names cc65's own headers by Windows
# paths. Their colons break make, and they never change, so drop them.
FIXDEP = sed -e 's/ [A-Za-z]:[^ :]*//g' $(@:.o=.dep) > $(@:.o=.d)

all: $(BINTARGETDIR) $(OBJTARGETDIR) $(PRGFILE) $(ETHBIN)

$(BINDIR):
	mkdir -p $@

$(BINTARGETDIR): $(BINDIR)
	mkdir -p $@

$(OBJTARGETDIR):
	mkdir -p $@

vpath %.s $(SRCDIR)
$(OBJTARGETDIR)/%.o: %.s | $(OBJTARGETDIR)
	ca65 -t $(CC65TARGET) $(ASFLAGS) $(DEPFLAGS) -o $@ $<
	$(FIXDEP)

$(PRGFILE): $(OBJECTS) net.cfg $(MKRELOC)
	python3 $(MKRELOC) -C net.cfg -S 0x3000 -o $(PRGFILE) $(OBJECTS)

$(ETHBIN): eth.bin | $(BINTARGETDIR)
	cp $< $@

refresh-eth:
	cp $(MEGAIP)/target/eth.bin eth.bin

.PHONY: refresh-eth

clean:
	$(RM) $(OBJECTS)
	$(RM) $(DEPENDS) $(DEPENDS:.d=.dep)
	$(RM) $(BINTARGETDIR)/*

-include $(DEPENDS)
