Program OvlBig;

// The compiler must refuse this program. Its three overlay units, made by
// mkovlbig.py, are each about 22K of string literals and code, more than
// the overlay cache's 56K together (OVL_CACHE_SIZE in rtlayout.inc), so
// the linker reports errOverlayCacheOverflow. compiletests.s compiles it
// on its own, expects exactly that error and doesn't run it.

Uses OvlG1, OvlG2, OvlG3;

Begin
    G1Write;
    G2Write;
    G3Write;
End.
