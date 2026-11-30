Program NetSpike;

// The Net library (src/lib/net): reads Mega-IP's eth.bin into bank 4 and
// calls it through the trampoline below $2000, which maps $2000-$7FFF to
// bank 4 for the call. No network is needed: it sets and reads back the
// local address, and checks the trampoline puts back the zero page bytes
// Mega-IP may change.

Uses Net;

Var
    anyErrors : Boolean;
    errList : String;
    ip : Cardinal;
    a, b, c, d : Byte;
    s : String;
    r : Real;
    i : Byte;
    sv : Array[0..7] Of Byte;

Procedure Error(num : Integer);
Begin
    Writeln('NetSpike (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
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
    If Length(acc) < 150 Then acc := acc + 'netspike:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

// Splits ip into a.b.c.d, a from the low byte
Procedure SplitIP;
Begin
    a := Byte(ip Mod 256);
    ip := ip Div 256;
    b := Byte(ip Mod 256);
    ip := ip Div 256;
    c := Byte(ip Mod 256);
    ip := ip Div 256;
    d := Byte(ip Mod 256);
End;

Begin
    Writeln('Running Net library spike');

    anyErrors := false;
    errList := '';

    // The same check as 16, before any call into Mega-IP. A tolerance:
    // r * 2.0 = 3.0 is false in Pascal65 even with no library call.
    r := 1.5;
    Writeln('Before ', r * 2.0);
    If Abs(r * 2.0 - 3.0) > 0.001 Then Error(20);

    // Nothing is called before eth.bin is loaded
    If GetLocalIP <> 0 Then Error(1);
    If NetAbiVersion <> 0 Then Error(2);

    If Not NetLoad Then Error(3);
    If NetAbiVersion <> 256 Then Error(4);
    Writeln('ABI ', NetAbiVersion);

    // Mega-IP's default address
    ip := GetLocalIP;
    SplitIP;
    Writeln('Default IP ', a, '.', b, '.', c, '.', d);
    If (a <> 192) Or (b <> 168) Or (c <> 1) Or (d <> 75) Then Error(5);

    SetLocalIP(10, 0, 0, 42);
    ip := GetLocalIP;
    SplitIP;
    Writeln('New IP ', a, '.', b, '.', c, '.', d);
    If (a <> 10) Or (b <> 0) Or (c <> 0) Or (d <> 42) Then Error(6);

    // The zero page bytes Mega-IP may change come back as they were.
    // $45-$48 are the runtime's (FPBASE), so they're put back after.
    For i := 0 To 3 Do Begin
        sv[i] := Peek($45 + i);
        sv[i + 4] := Peek($FB + i);
    End;
    Poke($45, $11);
    Poke($46, $22);
    Poke($47, $33);
    Poke($48, $44);
    Poke($FB, $55);
    Poke($FC, $66);
    Poke($FD, $77);
    Poke($FE, $88);
    SetLocalIP(1, 2, 3, 4);
    If Peek($45) <> $11 Then Error(7);
    If Peek($46) <> $22 Then Error(8);
    If Peek($47) <> $33 Then Error(9);
    If Peek($48) <> $44 Then Error(10);
    If Peek($FB) <> $55 Then Error(11);
    If Peek($FC) <> $66 Then Error(12);
    If Peek($FD) <> $77 Then Error(13);
    If Peek($FE) <> $88 Then Error(14);
    For i := 0 To 3 Do Begin
        Poke($45 + i, sv[i]);
        Poke($FB + i, sv[i + 4]);
    End;

    // The program, runtime and heap are still there after the calls
    s := 'abc';
    r := 1.5;
    ip := GetLocalIP;
    s := s + 'def';
    If s <> 'abcdef' Then Error(15);
    Writeln('After ', r * 2.0);
    If Abs(r * 2.0 - 3.0) > 0.001 Then Error(16);
    SplitIP;
    If (a <> 1) Or (b <> 2) Or (c <> 3) Or (d <> 4) Then Error(17);

    // Loading again works
    If Not NetLoad Then Error(18);
    ip := GetLocalIP;
    SplitIP;
    If (a <> 192) Or (d <> 75) Then Error(19);

    // The controller reset (about 4 seconds, interrupts off), then every
    // routine that needs no network
    NetReset;
    SetGateway(10, 1, 2, 3);
    ip := GetGateway;
    SplitIP;
    If (a <> 10) Or (b <> 1) Or (c <> 2) Or (d <> 3) Then Error(21);
    SetSubnetMask(255, 255, 254, 0);
    ip := GetSubnetMask;
    SplitIP;
    If (a <> 255) Or (b <> 255) Or (c <> 254) Or (d <> 0) Then Error(22);
    SetDNS(9, 9, 9, 9);
    ip := GetDNS;
    SplitIP;
    If (a <> 9) Or (b <> 9) Or (c <> 9) Or (d <> 9) Then Error(23);
    SetRemoteIP(172, 16, 5, 6);
    ip := GetRemoteIP;
    SplitIP;
    If (a <> 172) Or (b <> 16) Or (c <> 5) Or (d <> 6) Then Error(24);
    SetRemotePort(23);
    SetLocalPort(49200);
    SetAsciiMode(true);
    SetAsciiMode(false);
    If DhcpState <> DhcpOff Then Error(25);
    If DnsState <> DnsIdle Then Error(26);
    // Not connected: nothing to receive, nothing can be sent
    If TcpRecv <> -1 Then Error(27);
    If TcpSendByte(65) Then Error(28);
    If TcpSend('abc') <> 0 Then Error(29);
    If Not TcpTxIdle Then Error(30);
    If NetPoll = 0 Then Error(31);
    If DnsStart('') Then Error(32);
    TcpClose;
    TcpForceClose;
    TcpListenStop;
    If TcpAcceptPoll <> 0 Then Error(33);

    If anyErrors Then ReportFailure;
    Writeln('Net library spike done');
End.
