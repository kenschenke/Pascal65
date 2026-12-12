// Constants have no slots (plans/constslots.md Phase 2). This program
// and its unit, McUnit, declare 300 constants between them, which once
// took 300 level 1 slots and reported errTooManyVariables. Variables
// declared among the constants keep their own values, and a routine's
// constants take none of its slots either.

Program ManyConsts;

Uses McUnit;

Const
    P000 = 0; P001 = 3; P002 = 6; P003 = 9; P004 = 12;
    P005 = 15; P006 = 18; P007 = 21; P008 = 24; P009 = 27;
    P010 = 30; P011 = 33; P012 = 36; P013 = 39; P014 = 42;
    P015 = 45; P016 = 48; P017 = 51; P018 = 54; P019 = 57;
    P020 = 60; P021 = 63; P022 = 66; P023 = 69; P024 = 72;
    P025 = 75; P026 = 78; P027 = 81; P028 = 84; P029 = 87;
    P030 = 90; P031 = 93; P032 = 96; P033 = 99; P034 = 102;
    P035 = 105; P036 = 108; P037 = 111; P038 = 114; P039 = 117;
    P040 = 120; P041 = 123; P042 = 126; P043 = 129; P044 = 132;
    P045 = 135; P046 = 138; P047 = 141; P048 = 144; P049 = 147;
    P050 = 150; P051 = 153; P052 = 156; P053 = 159; P054 = 162;
    P055 = 165; P056 = 168; P057 = 171; P058 = 174; P059 = 177;
    P060 = 180; P061 = 183; P062 = 186; P063 = 189; P064 = 192;
    P065 = 195; P066 = 198; P067 = 201; P068 = 204; P069 = 207;
    P070 = 210; P071 = 213; P072 = 216; P073 = 219; P074 = 222;

Var
    anyErrors : Boolean;
    errList : String;
    a : Integer = 4321;

Const
    P075 = 225; P076 = 228; P077 = 231; P078 = 234; P079 = 237;
    P080 = 240; P081 = 243; P082 = 246; P083 = 249; P084 = 252;
    P085 = 255; P086 = 258; P087 = 261; P088 = 264; P089 = 267;
    P090 = 270; P091 = 273; P092 = 276; P093 = 279; P094 = 282;
    P095 = 285; P096 = 288; P097 = 291; P098 = 294; P099 = 297;
    P100 = 300; P101 = 303; P102 = 306; P103 = 309; P104 = 312;
    P105 = 315; P106 = 318; P107 = 321; P108 = 324; P109 = 327;
    P110 = 330; P111 = 333; P112 = 336; P113 = 339; P114 = 342;
    P115 = 345; P116 = 348; P117 = 351; P118 = 354; P119 = 357;
    P120 = 360; P121 = 363; P122 = 366; P123 = 369; P124 = 372;
    P125 = 375; P126 = 378; P127 = 381; P128 = 384; P129 = 387;
    P130 = 390; P131 = 393; P132 = 396; P133 = 399; P134 = 402;
    P135 = 405; P136 = 408; P137 = 411; P138 = 414; P139 = 417;
    P140 = 420; P141 = 423; P142 = 426; P143 = 429; P144 = 432;
    P145 = 435; P146 = 438; P147 = 441; P148 = 444; P149 = 447;
    PStr = 'prog';

Var
    total : LongInt;
    s : String;

Procedure Error(num : Integer);
Begin
    Writeln('ManyConsts (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

// Twenty local constants and two variables
Function LocalSum(n : Integer) : LongInt;
Const
    L000 = 1; L001 = 2; L002 = 3; L003 = 4; L004 = 5;
    L005 = 6; L006 = 7; L007 = 8; L008 = 9; L009 = 10;
    L010 = 11; L011 = 12; L012 = 13; L013 = 14; L014 = 15;
    L015 = 16; L016 = 17; L017 = 18; L018 = 19; L019 = 20;
Var
    x : LongInt;
    y : Integer;
Begin
    x := 0;
    x := x + L000 + L001 + L002 + L003 + L004;
    x := x + L005 + L006 + L007 + L008 + L009;
    x := x + L010 + L011 + L012 + L013 + L014;
    x := x + L015 + L016 + L017 + L018 + L019;
    y := n;
    LocalSum := x + y;
End;

Procedure ReportFailure;
Var
    f : Text;
    acc : String;
Begin
    // Keep entries from earlier tests
    acc := '';
    Assign(f, 'testfailed');
    Reset(f);
    If IOResult = 0 Then Readln(f, acc);
    Close(f);
    If Length(acc) < 150 Then acc := acc + 'manyconsts:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
    anyErrors := false;
    errList := '';

    // The variables keep their initial values
    If a <> 4321 Then Error(1);
    If uFirst <> 1111 Then Error(2);
    If uSecond <> 222222 Then Error(3);

    // The program's constants
    total := 0;
    total := total + P000 + P001 + P002 + P003 + P004 + P005 + P006 + P007;
    total := total + P008 + P009 + P010 + P011 + P012 + P013 + P014 + P015;
    total := total + P016 + P017 + P018 + P019 + P020 + P021 + P022 + P023;
    total := total + P024 + P025 + P026 + P027 + P028 + P029 + P030 + P031;
    total := total + P032 + P033 + P034 + P035 + P036 + P037 + P038 + P039;
    total := total + P040 + P041 + P042 + P043 + P044 + P045 + P046 + P047;
    total := total + P048 + P049 + P050 + P051 + P052 + P053 + P054 + P055;
    total := total + P056 + P057 + P058 + P059 + P060 + P061 + P062 + P063;
    total := total + P064 + P065 + P066 + P067 + P068 + P069 + P070 + P071;
    total := total + P072 + P073 + P074 + P075 + P076 + P077 + P078 + P079;
    total := total + P080 + P081 + P082 + P083 + P084 + P085 + P086 + P087;
    total := total + P088 + P089 + P090 + P091 + P092 + P093 + P094 + P095;
    total := total + P096 + P097 + P098 + P099 + P100 + P101 + P102 + P103;
    total := total + P104 + P105 + P106 + P107 + P108 + P109 + P110 + P111;
    total := total + P112 + P113 + P114 + P115 + P116 + P117 + P118 + P119;
    total := total + P120 + P121 + P122 + P123 + P124 + P125 + P126 + P127;
    total := total + P128 + P129 + P130 + P131 + P132 + P133 + P134 + P135;
    total := total + P136 + P137 + P138 + P139 + P140 + P141 + P142 + P143;
    total := total + P144 + P145 + P146 + P147 + P148 + P149;
    If total <> 33525 Then Error(4);

    // The unit's interface constants
    total := 0;
    total := total + U000 + U001 + U002 + U003 + U004 + U005 + U006 + U007;
    total := total + U008 + U009 + U010 + U011 + U012 + U013 + U014 + U015;
    total := total + U016 + U017 + U018 + U019 + U020 + U021 + U022 + U023;
    total := total + U024 + U025 + U026 + U027 + U028 + U029 + U030 + U031;
    total := total + U032 + U033 + U034 + U035 + U036 + U037 + U038 + U039;
    total := total + U040 + U041 + U042 + U043 + U044 + U045 + U046 + U047;
    total := total + U048 + U049 + U050 + U051 + U052 + U053 + U054 + U055;
    total := total + U056 + U057 + U058 + U059 + U060 + U061 + U062 + U063;
    total := total + U064 + U065 + U066 + U067 + U068 + U069 + U070 + U071;
    total := total + U072 + U073 + U074 + U075 + U076 + U077 + U078 + U079;
    total := total + U080 + U081 + U082 + U083 + U084 + U085 + U086 + U087;
    total := total + U088 + U089 + U090 + U091 + U092 + U093 + U094 + U095;
    total := total + U096 + U097 + U098 + U099;
    If total <> 134650 Then Error(5);

    // Its implementation's, read in the unit
    If UnitSum <> 93575 Then Error(6);
    If UnitHidden <> 1840 Then Error(7);

    // Writing the variables changes no other
    a := P010 + P020;
    uFirst := U010;
    uSecond := U099 + 100000;
    total := -1;
    If a <> 90 Then Error(8);
    If uFirst <> 1070 Then Error(9);
    If uSecond <> 101693 Then Error(10);
    If UnitHidden <> 1840 Then Error(11);

    s := UStr + PStr;
    If s <> 'unitprog' Then Error(12);
    If LocalSum(5) <> 215 Then Error(13);
    If a <> 90 Then Error(14);

    If anyErrors Then ReportFailure;
End.
