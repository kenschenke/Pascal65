Program Telnet;

// A telnet client for the MEGA65's Ethernet, with the Net library
// (Mega-IP). Like Mega-IP's BASIC terminal: DHCP or a manual address,
// ASCII or C/G (PETSCII) translation, and a connection by address or by
// host name. It answers telnet option negotiation and turns the common
// ANSI sequences into the MEGA65's own.
//
// eth.bin must be on the disk it runs from or on unit 8, and runtimeN on
// the disk it runs from.
//
// In the terminal: F1 switches translation, F3 local echo, F7 disconnects.

Uses Net;

Const
    KeyF1 = 133;
    KeyF3 = 134;
    KeyF7 = 136;
    KeyUp = 145;
    KeyDown = 17;
    KeyRight = 29;
    KeyLeft = 157;
    KeyDel = 20;

    ChWhite = 5;
    ChRvsOn = 18;
    ChRvsOff = 146;
    ChClear = 147;
    ChHome = 19;
    ChLower = 14;

    Esc = 27;
    Iac = 255;
    IacSe = 240;
    IacSb = 250;
    IacWill = 251;
    IacWont = 252;
    IacDo = 253;
    IacDont = 254;
    OptEcho = 1;
    OptSga = 3;

    // Frames (about 60 a second)
    DhcpFrames = 1200;
    DnsFrames = 900;
    ConnectFrames = 1200;
    CloseFrames = 120;

Var
    oct : Array[0..3] Of Byte;
    ascii, echo, quit : Boolean;
    port : Word;
    frames : Word;
    lastFrame : Byte;
    // The receive state: 0 text, 1 after IAC, 2 after IAC and a command,
    // 3 in a subnegotiation, 4 after IAC in one, 10 after ESC, 11 in a
    // CSI sequence, 12 one byte to skip
    rxState : Byte;
    iacCmd : Byte;
    params : String;
    nums : Array[0..7] Of Integer;

// The frame counter, for time limits

Procedure ResetTimer;
Begin
    frames := 0;
    lastFrame := Peek($D7FA);
End;

Procedure Tick;
Var
    f : Byte;
    d : Integer;
Begin
    f := Peek($D7FA);
    d := f - lastFrame;
    If d < 0 Then d := d + 256;
    frames := frames + Word(d);
    lastFrame := f;
End;

// Addresses

// Splits ip (a in the low byte) into oct
Procedure SplitIP(ip : Cardinal);
Var
    i : Byte;
Begin
    For i := 0 To 3 Do Begin
        oct[i] := Byte(ip Mod 256);
        ip := ip Div 256;
    End;
End;

Function IPStr(ip : Cardinal) : String;
Begin
    SplitIP(ip);
    IPStr := WriteStr(oct[0], '.', oct[1], '.', oct[2], '.', oct[3]);
End;

// Reads a.b.c.d into oct. False unless it is four numbers to 255.
Function ParseIP(s : String) : Boolean;
Var
    i, part, digits : Byte;
    n : Integer;
    ch : Char;
    ok : Boolean;
Begin
    ok := Length(s) > 0;
    part := 0;
    digits := 0;
    n := 0;
    For i := 1 To Length(s) Do Begin
        ch := s[i];
        If ch = '.' Then Begin
            If (digits = 0) Or (part > 2) Then
                ok := false
            Else Begin
                oct[part] := Byte(n);
                part := part + 1;
                n := 0;
                digits := 0;
            End;
        End Else If (ch >= '0') And (ch <= '9') Then Begin
            n := n * 10 + (Ord(ch) - 48);
            digits := digits + 1;
            If (n > 255) Or (digits > 3) Then ok := false;
        End Else
            ok := false;
    End;
    If (digits = 0) Or (part <> 3) Then ok := false;
    If ok Then oct[3] := Byte(n);
    ParseIP := ok;
End;

// Asks for an address until one is given, into oct. An empty line takes
// def, if there is one.
Procedure AskIP(prompt, def : String);
Var
    s : String;
    ok : Boolean;
Begin
    Repeat
        Write(prompt);
        If Length(def) > 0 Then Write(' [', def, ']');
        Write(': ');
        Readln(s);
        If Length(s) = 0 Then s := def;
        ok := ParseIP(s);
        If Not ok Then Writeln('   not an address');
    Until ok;
End;

// A port, 1 to 65535, or 0
Function ParsePort(s : String) : Word;
Var
    i : Byte;
    n : Cardinal;
    ok : Boolean;
Begin
    n := 0;
    ok := Length(s) > 0;
    For i := 1 To Length(s) Do Begin
        If (s[i] >= '0') And (s[i] <= '9') And (n < 100000) Then
            n := n * 10 + Cardinal(Ord(s[i]) - 48)
        Else
            ok := false;
    End;
    If (n > 65535) Or (n = 0) Then ok := false;
    If ok Then ParsePort := Word(n) Else ParsePort := 0;
End;

// Waits for one of two keys, each as lower or upper case. True for the
// first.
Function YesKey(a, upA, b, upB : Char) : Boolean;
Var
    ch : Char;
Begin
    Repeat
        ch := GetKey;
    Until (ch = a) Or (ch = upA) Or (ch = b) Or (ch = upB);
    YesKey := (ch = a) Or (ch = upA);
End;

Procedure Title;
Begin
    Write(Chr(ChClear), Chr(ChLower), Chr(ChWhite));
    Writeln(Chr(ChRvsOn), ' Pascal65 Telnet - Mega-IP ', Chr(ChRvsOff));
End;

// Network setup

Function DoDhcp : Boolean;
Var
    st, last, ev : Byte;
Begin
    Writeln;
    Writeln(' Attempting DHCP...');
    DhcpStart;
    last := 255;
    ResetTimer;
    Repeat
        ev := NetPoll;
        st := DhcpPoll;
        If st <> last Then Begin
            Case st Of
                DhcpDiscoverSent: Writeln('   DISCOVER sent');
                DhcpOfferSeen: Writeln('   OFFER seen');
                DhcpRequestSent: Writeln('   REQUEST sent');
                DhcpBound: Writeln('   Address bound');
            End;
            last := st;
        End;
        Tick;
    Until (st = DhcpBound) Or (st = DhcpFailed) Or (frames > DhcpFrames);
    If st <> DhcpBound Then Writeln('   DHCP failed or timed out');
    DoDhcp := st = DhcpBound;
End;

Procedure Manual;
Begin
    Writeln;
    AskIP(' Local IP       ', '192.168.1.76');
    SetLocalIP(oct[0], oct[1], oct[2], oct[3]);
    AskIP(' Gateway        ', '192.168.1.1');
    SetGateway(oct[0], oct[1], oct[2], oct[3]);
    AskIP(' Subnet mask    ', '255.255.255.0');
    SetSubnetMask(oct[0], oct[1], oct[2], oct[3]);
    AskIP(' DNS server     ', '8.8.8.8');
    SetDNS(oct[0], oct[1], oct[2], oct[3]);
End;

Procedure Configure;
Var
    done : Boolean;
Begin
    Repeat
        Writeln;
        Writeln(' [D]HCP or [M]anual configuration?');
        If YesKey('d', 'D', 'm', 'M') Then
            done := DoDhcp
        Else Begin
            Manual;
            done := true;
        End;
    Until done;
    // Forget any connection state, keeping the addresses
    TcpForceClose;
    Title;
    Writeln;
    Writeln('   Local IP    : ', IPStr(GetLocalIP));
    Writeln('   Gateway     : ', IPStr(GetGateway));
    Writeln('   Subnet mask : ', IPStr(GetSubnetMask));
    Writeln('   DNS server  : ', IPStr(GetDNS));
End;

// Finding the host. True with the remote address set.

Function Resolve : Boolean;
Var
    host : String;
    st, ev : Byte;
Begin
    Resolve := false;
    Write(' Host name: ');
    Readln(host);
    If Not DnsStart(host) Then
        Writeln('   bad host name')
    Else Begin
        Write('   resolving...');
        ResetTimer;
        Repeat
            ev := NetPoll;
            st := DnsState;
            Tick;
        Until (st = DnsDone) Or (st = DnsFail) Or (frames > DnsFrames);
        Writeln;
        If st = DnsDone Then Begin
            Writeln('   ', host, ' is ', IPStr(DnsResult));
            SetRemoteIP(oct[0], oct[1], oct[2], oct[3]);
            Resolve := true;
        End Else If st = DnsFail Then
            Writeln('   lookup failed')
        Else
            Writeln('   timed out');
    End;
End;

Function ChooseHost : Boolean;
Var
    ch : Char;
    s : String;
    ok : Boolean;
Begin
    ok := false;
    Writeln;
    Writeln(' Connect by [I]P address, [H]ost name, or [Q]uit?');
    Repeat
        ch := GetKey;
    Until (ch = 'i') Or (ch = 'I') Or (ch = 'h') Or (ch = 'H')
        Or (ch = 'q') Or (ch = 'Q');
    If (ch = 'q') Or (ch = 'Q') Then
        quit := true
    Else If (ch = 'h') Or (ch = 'H') Then
        ok := Resolve
    Else Begin
        AskIP(' Remote IP', '');
        SetRemoteIP(oct[0], oct[1], oct[2], oct[3]);
        ok := true;
    End;
    If ok Then
        Repeat
            Write(' Port [23]: ');
            Readln(s);
            If Length(s) = 0 Then port := 23 Else port := ParsePort(s);
        Until port <> 0;
    ChooseHost := ok;
End;

Function Connect : Boolean;
Var
    st : Byte;
Begin
    SetRemotePort(port);
    // A fresh local port, as the BASIC terminal picks one
    SetLocalPort(Word($C000) + Word(Peek($D7EF)));
    Writeln(' Connecting to ', IPStr(GetRemoteIP), ':', port, '...');
    st := TcpConnect;
    ResetTimer;
    Repeat
        st := TcpConnectPoll;
        Tick;
    Until ((st & ConnConnected) <> 0) Or ((st & ConnFailed) <> 0)
        Or (frames > ConnectFrames);
    Connect := (st & ConnConnected) <> 0;
    If (st & ConnConnected) = 0 Then Begin
        If (st & ConnFailed) <> 0 Then Writeln('   connect failed')
        Else Writeln('   timed out');
        TcpConnectCancel;
    End;
End;

// The terminal

Procedure SendRaw(b : Byte);
Var
    ok : Boolean;
Begin
    ok := TcpSendByte(b);
End;

Procedure SendIac(cmd, opt : Byte);
Begin
    SendRaw(Iac);
    SendRaw(cmd);
    SendRaw(opt);
End;

// Answers the server's options: echo and suppress go-ahead from it, and
// nothing from us
Procedure Negotiate(cmd, opt : Byte);
Begin
    If cmd = IacWill Then Begin
        If (opt = OptEcho) Or (opt = OptSga) Then Begin
            SendIac(IacDo, opt);
            If opt = OptEcho Then echo := false;
        End Else
            SendIac(IacDont, opt);
    End Else If cmd = IacDo Then
        SendIac(IacWont, opt);
End;

Procedure ShowModes;
Begin
    Write(Chr(ChRvsOn));
    If ascii Then Write(' ASCII ') Else Write(' C/G ');
    If echo Then Write('echo on ') Else Write('echo off ');
    Writeln(Chr(ChRvsOff));
End;

Procedure Sgr(n : Integer);
Begin
    Case n Of
        0: Write(Chr(ChRvsOff), Chr(ChWhite));
        7: Write(Chr(ChRvsOn));
        27: Write(Chr(ChRvsOff));
        30, 90: Write(Chr(151));
        31, 91: Write(Chr(28));
        32, 92: Write(Chr(30));
        33, 93: Write(Chr(158));
        34, 94: Write(Chr(31));
        35, 95: Write(Chr(156));
        36, 96: Write(Chr(159));
        37, 97, 39: Write(Chr(ChWhite));
    End;
End;

// The numbers in params, separated by ;, into nums. Returns how many.
Function ParseParams : Byte;
Var
    i, count : Byte;
    n : Integer;
Begin
    count := 0;
    n := 0;
    For i := 1 To Length(params) Do Begin
        If params[i] = ';' Then Begin
            If count < 8 Then nums[count] := n;
            count := count + 1;
            n := 0;
        End Else If (params[i] >= '0') And (params[i] <= '9') Then
            If n < 1000 Then n := n * 10 + (Ord(params[i]) - 48);
    End;
    If count < 8 Then nums[count] := n;
    count := count + 1;
    If count > 8 Then count := 8;
    ParseParams := count;
End;

Procedure Repeated(ch : Byte; n : Integer);
Var
    i : Integer;
Begin
    If n < 1 Then n := 1;
    If n > 80 Then n := 80;
    For i := 1 To n Do Write(Chr(ch));
End;

// An ANSI CSI sequence ending in final. In ASCII mode Mega-IP has already
// turned letters into PETSCII: m is $4D, H $C8, J $CA and so on.
Procedure Ansi(final : Byte);
Var
    count, i : Byte;
    row, col : Integer;
    more : Boolean;
Begin
    count := ParseParams;
    Case final Of
        $4D: Begin                              // m: colours
            // 38 and 48 take more numbers, which aren't colours
            more := true;
            For i := 0 To count - 1 Do Begin
                If (nums[i] = 38) Or (nums[i] = 48) Then more := false;
                If more Then Sgr(nums[i]);
            End;
        End;
        $C8, $46: Begin                         // H, f: position
            row := nums[0];
            If count > 1 Then col := nums[1] Else col := 1;
            Write(Chr(ChHome));
            If row > 1 Then Repeated(KeyDown, row - 1);
            If col > 1 Then Repeated(KeyRight, col - 1);
        End;
        $C1: Repeated(KeyUp, nums[0]);           // A
        $C2: Repeated(KeyDown, nums[0]);         // B
        $C3: Repeated(KeyRight, nums[0]);        // C
        $C4: Repeated(KeyLeft, nums[0]);         // D
        $CA: Begin                              // J: erase
            If nums[0] = 2 Then Write(Chr(ChClear))
            Else If nums[0] = 0 Then Write(Chr(Esc), '@');
        End;
        $CB: Begin                              // K: erase in line
            If nums[0] = 0 Then Write(Chr(Esc), 'q')
            Else If nums[0] = 1 Then Write(Chr(Esc), 'p')
            Else Write(Chr(Esc), 'q', Chr(Esc), 'p');
        End;
        $4E: Begin                              // n: status report
            SendRaw(Esc);
            SendRaw(91);
            If nums[0] = 6 Then Begin
                SendRaw(49);
                SendRaw(59);
                SendRaw(49);
                SendRaw(82);                    // 1;1R
            End Else Begin
                SendRaw(48);
                SendRaw(110);                   // 0n
            End;
        End;
    End;
End;

Procedure PutChar(c : Byte);
Var
    show : Boolean;
Begin
    show := c <> 0;
    If ascii Then Begin
        If (c = 10) Or (c = 7) Then show := false;
        If c = 8 Then c := KeyLeft;
    End;
    If show Then Begin
        Write(Chr(c));
        // A quote turns on quote mode, which shows control codes as symbols
        If c = 34 Then Write(Chr(Esc), Chr(Esc));
    End;
End;

Procedure Receive(c : Byte);
Begin
    Case rxState Of
        0: If c = Iac Then
                rxState := 1
            Else If ascii And (c = Esc) Then
                rxState := 10
            Else
                PutChar(c);
        1: If (c >= IacWill) And (c <= IacDont) Then Begin
                iacCmd := c;
                rxState := 2;
            End Else If c = IacSb Then
                rxState := 3
            Else Begin
                If c = Iac Then PutChar(c);
                rxState := 0;
            End;
        2: Begin
                Negotiate(iacCmd, c);
                rxState := 0;
            End;
        3: If c = Iac Then rxState := 4;
        4: If c = IacSe Then rxState := 0 Else rxState := 3;
        10: If c = 91 Then Begin
                params := '';
                rxState := 11;
            End Else If (c = 40) Or (c = 41) Then
                rxState := 12
            Else
                rxState := 0;
        11: If ((c >= $40) And (c <= $7E)) Or ((c >= $C1) And (c <= $DA))
            Then Begin
                Ansi(c);
                rxState := 0;
            End Else If Length(params) < 32 Then
                params := params + Chr(c)
            Else
                rxState := 0;
        12: rxState := 0;
    End;
End;

// A key, turned into ASCII in ASCII mode
Procedure SendKey(k : Integer);
Var
    b : Byte;
Begin
    If ascii And ((k = KeyUp) Or (k = KeyDown) Or (k = KeyRight)
        Or (k = KeyLeft)) Then Begin
        SendRaw(Esc);
        SendRaw(91);
        If k = KeyUp Then SendRaw(65)
        Else If k = KeyDown Then SendRaw(66)
        Else If k = KeyRight Then SendRaw(67)
        Else SendRaw(68);
    End Else If ascii Then Begin
        If k = KeyDel Then k := 8
        Else If (k >= $41) And (k <= $5A) Then k := k + 32
        Else If (k >= $C1) And (k <= $DA) Then k := k - 128;
        b := Byte(k);
        SendRaw(b);
        If k = 13 Then SendRaw(10);
    End Else Begin
        b := Byte(k);
        SendRaw(b);
    End;
    If echo And (k <> KeyUp) And (k <> KeyDown) Then Begin
        If ascii And (k = 8) Then Write(Chr(KeyDel))
        Else If ascii And (k >= $61) And (k <= $7A) Then Write(Chr(k - 32))
        Else If ascii And (k >= $41) And (k <= $5A) Then Write(Chr(k + 128))
        Else Write(Chr(k));
    End;
End;

Procedure Disconnect;
Var
    ev : Byte;
Begin
    TcpClose;
    ResetTimer;
    Repeat
        ev := NetPoll;
        Tick;
    Until (TcpTxIdle) Or (frames > CloseFrames);
    ev := NetPoll;
    TcpForceClose;
End;

Procedure Terminal;
Var
    k, c, n : Integer;
    ev, b : Byte;
    running : Boolean;
Begin
    Writeln;
    Writeln(' Connected.  F1 translation  F3 echo  F7 disconnect');
    ShowModes;
    rxState := 0;
    running := true;
    While running Do Begin
        k := Ord(GetKeyNoWait);
        If k = KeyF7 Then Begin
            Disconnect;
            Writeln;
            Writeln(Chr(ChRvsOn), ' Disconnected ', Chr(ChRvsOff));
            running := false;
        End Else If k = KeyF1 Then Begin
            ascii := Not ascii;
            SetAsciiMode(ascii);
            ShowModes;
        End Else If k = KeyF3 Then Begin
            echo := Not echo;
            ShowModes;
        End Else If k <> 0 Then
            SendKey(k);
        If running Then Begin
            n := 0;
            Repeat
                c := TcpRecv;
                If c >= 0 Then Begin
                    b := Byte(c);
                    Receive(b);
                End;
                n := n + 1;
            Until (c < 0) Or (n >= 128);
            ev := NetPoll;
            If ev <> 0 Then Begin
                Repeat
                    c := TcpRecv;
                    If c >= 0 Then Begin
                        b := Byte(c);
                        Receive(b);
                    End;
                Until c < 0;
                Write(Chr(ChRvsOff), Chr(ChWhite));
                Writeln;
                Writeln(Chr(ChRvsOn), ' Connection terminated ',
                    Chr(ChRvsOff));
                TcpForceClose;
                running := false;
            End;
        End;
    End;
End;

Begin
    Title;
    If Not NetLoad Then
        Writeln(' Could not load eth.bin.')
    Else Begin
        Writeln;
        Writeln(' Resetting the Ethernet controller...');
        NetReset;
        Configure;
        quit := false;
        echo := false;
        Repeat
            Writeln;
            Writeln(' Translation: [A]SCII or [C]/G graphics?');
            ascii := YesKey('a', 'A', 'c', 'C');
            SetAsciiMode(ascii);
            If ChooseHost Then
                If Connect Then Terminal;
        Until quit;
        TcpForceClose;
        Writeln;
        Writeln(' Bye.');
    End;
End.
