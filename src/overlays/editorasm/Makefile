CONFIG := cfg-$(TARGET).cfg

SRCDIR := src
OBJDIR := obj
BINDIR := bin

BINTARGETDIR = $(BINDIR)/$(TARGET)
OBJTARGETDIR = $(OBJDIR)/$(TARGET)
LIBFILE := $(BINTARGETDIR)/editor

# Add -D __DEBUG__ to enable F8 debug key in editor
ASFLAGS = -I ../../asminc -t c64 --cpu 4510 -D __MEGA65__
LDFLAGS =

# The overlay loads at EDITOR_BASE, which the apps call its jump table
# through. Reading it here keeps the link and the apps the same.
BASEINC := ../../asminc/editoroverlay.inc
EDITOR_BASE := $(shell sed -n \
	's/^EDITOR_BASE *= *\$$\([0-9A-Fa-f]*\).*/0x\1/p' $(BASEINC))
ifeq ($(EDITOR_BASE),)
$(error EDITOR_BASE not found in $(BASEINC))
endif
LDFLAGS += --start-addr $(EDITOR_BASE)

# The screens window (EDITOR_SCRWIN): the link writes the file screen and
# the directory screen to a second file, $(LIBFILE).scr, linked there. It
# goes on the disk as edscreens.
EDITOR_SCRWIN := $(shell sed -n \
	's/^EDITOR_SCRWIN *= *\$$\([0-9A-Fa-f]*\).*/0x\1/p' $(BASEINC))
ifeq ($(EDITOR_SCRWIN),)
$(error EDITOR_SCRWIN not found in $(BASEINC))
endif
LDFLAGS += -D __SCRWIN__=$(EDITOR_SCRWIN)

# make EDITORTEST=1 builds the overlay for the editor tests
# (src/apps/editortest) as editor-test. It has the hooks in editortest.s and
# two more jump table entries. Its objects are kept apart so the normal
# editor never picks them up.
EDITORTEST ?= 0
ifeq ($(EDITORTEST),1)
ASFLAGS += -D __EDITORTEST__
LDFLAGS += -D __JMPTBLSIZE__=12
OBJTARGETDIR = $(OBJDIR)/$(TARGET)-test
LIBFILE := $(BINTARGETDIR)/editor-test
endif

SOURCES := $(wildcard $(SRCDIR)/*.s)
OBJECTS := $(addsuffix .o,$(basename $(addprefix $(OBJTARGETDIR)/,$(notdir $(SOURCES)))))
DEPENDS := $(OBJECTS:.o=.d)
DEPFLAGS = --create-dep $(@:.o=.dep)
# ca65 is the Windows build, which names cc65's own headers by Windows
# paths. Their colons break make, and they never change, so drop them.
# sed writes a new file rather than renaming one (-i), which can fail on
# a OneDrive folder.
FIXDEP = sed -e 's/ [A-Za-z]:[^ :]*//g' $(@:.o=.dep) > $(@:.o=.d)

all: $(BINTARGETDIR) $(OBJTARGETDIR) $(LIBFILE)

$(BINDIR):
	mkdir -p $@

$(BINTARGETDIR): $(BINDIR)
	mkdir -p $@

$(OBJDIR):
	mkdir -p $@

$(OBJTARGETDIR): $(OBJDIR)
	mkdir -p $@

vpath %.s $(SRCDIR)
$(OBJTARGETDIR)/%.o: %.s | $(OBJTARGETDIR)
	ca65 $(ASFLAGS) $(DEPFLAGS) -o $@ $<
	$(FIXDEP)

# The link writes $(LIBFILE).scr too
$(LIBFILE): $(OBJECTS) $(CONFIG) $(BASEINC)
	ld65 $(LDFLAGS) -o $(LIBFILE) -m $(OBJTARGETDIR)/editor.map \
	-C $(CONFIG) $(OBJECTS)

clean:
	$(RM) $(LIBFILE) $(LIBFILE).scr $(OBJECTS)
	$(RM) $(DEPENDS) $(DEPENDS:.d=.dep)

-include $(DEPENDS)
