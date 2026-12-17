(* Test 16 - Constants of every kind share one type a kind
TPU 1 8 0 xxxx 64af
USE system bf05
INT 9e6 41
COD 72
HDR UNIT test16 0 0 0
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
LOC LBL test16.0
UIR
LOC LBL test16.2
PSH IWU 3e8
PSH IBS 2
MUL IBS 3 IBS 1 IBS 5
PSH RET 
SET IBS 3 IBS 5
RTS
EOM IBU 0
*)

// Two constants of each kind a constant can have. Each kind's type is
// one record in the interface section (INT), shared by its constants.
// The implementation's constant shares its kind's type too.

Unit Test16;

Interface

Const
    B1 = 1;
    B2 = 200;
    S1 = -1;
    S2 = -100;
    W1 = 1000;
    W2 = 60000;
    I1 = -1000;
    I2 = -30000;
    C1 = 100000;
    C2 = 4000000;
    L1 = -100000;
    L2 = -4000000;
    R1 = 1.5;
    R2 = -2.25;
    T1 = True;
    T2 = False;
    H1 = 'a';
    H2 = 'z';
    St1 = 'ab';
    St2 = 'hello';
    P1 = Nil;
    P2 = Nil;

Function Twice : Word;

Implementation

Const
    Local = 2;

Function Twice : Word;
Begin
    Twice := W1 * Local;
End;

End.
