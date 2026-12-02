# Net Library

The **Net** library connects a program to a network through the MEGA65's
Ethernet port. It can look up host names, get an address by DHCP, and
open one TCP connection at a time, either to another computer or from
one. You must reference the library in a *Uses* statement.

    Uses Net;

The library calls Mega-IP, a TCP/IP stack for the MEGA65. Mega-IP's code
is in a file named `eth.bin`, which the program loads when it runs.

## eth.bin

*NetLoad* reads `eth.bin` from the disk the program was loaded from. If
it isn't there, *NetLoad* tries unit 8. The Pascal65 disk has `eth.bin`,
so a program run from the IDE finds it on the system disk, even when the
program is on a work disk on another unit. A program you give to someone
else needs `eth.bin` beside it, or on their unit 8.

Call *NetLoad* before any other routine in the library. Until it
succeeds, the other routines do nothing: a function returns 0, False, or
-1 for *TcpRecv*.

Then call *NetReset* once. It resets the Ethernet controller, which takes
about four seconds.

    If Not NetLoad Then
        Writeln('eth.bin not found')
    Else Begin
        NetReset;
        // Set up the addresses, then connect
    End;

## Polling

Mega-IP doesn't run in the background. It reads the network, sends what
is waiting and retries what was lost only while the program calls it. A
program must call *NetPoll* often: in its main loop while connected, and
in every loop that waits for something, such as a name lookup.

*DhcpPoll* and *TcpConnectPoll* also read the network, so a loop that
waits for DHCP or a connection can call either of those alone.

Mega-IP counts time in frames, but only while it is polled: it notices
that a frame has passed when it sees the raster has gone back to the top
of the screen. A program that polls less often than once a frame makes
Mega-IP's time limits, such as how long it waits before sending something
again, last longer.

## Addresses

An IP address is four numbers, *a.b.c.d*. The routines that set an
address take the four numbers as Bytes:

    SetLocalIP(192, 168, 1, 76);

The routines that return one return a Cardinal with *a* in its low byte
and *d* in its high byte. This procedure splits one up:

```
Var
    a, b, c, d : Byte;

Procedure SplitIP(ip : Cardinal);
Begin
    a := Byte(ip Mod 256);
    ip := ip Div 256;
    b := Byte(ip Mod 256);
    ip := ip Div 256;
    c := Byte(ip Mod 256);
    d := Byte(ip Div 256);
End;
```

*NetLoad* starts Mega-IP with these settings. Each call to *NetLoad*
loads `eth.bin` again and starts over with them. *NetReset* doesn't
change them.

|Setting         |Default      |Set with                        |
|----------------|-------------|--------------------------------|
|Local address   |192.168.1.75 |[SetLocalIP](setlocalip.md)     |
|Gateway         |192.168.1.1  |[SetGateway](setgateway.md)     |
|Subnet mask     |255.255.255.0|[SetSubnetMask](setsubnetmask.md)|
|DNS server      |8.8.8.8      |[SetDNS](setdns.md)             |
|Remote address  |192.168.1.1  |[SetRemoteIP](setremoteip.md)   |
|Remote port     |23           |[SetRemotePort](setremoteport.md)|
|Local port      |49152        |[SetLocalPort](setlocalport.md) |

The local address, gateway and subnet mask come from the network's DHCP
server (see below) or from the program. Another computer on the same
network as the MEGA65, as the subnet mask decides, is reached directly.
Any other is reached through the gateway.

## DHCP

Most networks give out addresses by DHCP. *DhcpStart* asks for one, and
*DhcpPoll* moves the request on and returns how far it has got. When it
returns *DhcpBound*, the local address, subnet mask and gateway are set,
and the DNS server too if the network named one.

The `eth.bin` on the Pascal65 disk never gives up on DHCP, so it never
returns *DhcpFailed*. A program must set its own time limit (see "Time
limits" below).

After DHCP, the address is lent to the MEGA65 for a time. Mega-IP renews
it while the program calls *NetPoll*.

## Looking up a host name

*DnsStart* starts looking up a host name, such as `example.com`, with
the DNS server. A program then calls *NetPoll* and *DnsState* until the
state is *DnsDone* or *DnsFail*. When it is *DnsDone*, *DnsResult*
returns the address.

## Connecting

To connect to another computer, set its address with *SetRemoteIP* and
its port with *SetRemotePort*. *TcpConnect* starts the connection and
*TcpConnectPoll* moves it on. Each returns these bits:

|Constant      |Value|Meaning                                   |
|--------------|-----|------------------------------------------|
|ConnConnected |1    |The connection is open                    |
|ConnFailed    |2    |The connection failed                     |
|ConnInProgress|4    |Still connecting                          |
|ConnArpWait   |8    |Finding the other computer on the network |
|ConnSynSent   |16   |The request to connect has gone out       |

A program waits until the result has *ConnConnected* or *ConnFailed* in
it. If the other computer doesn't answer, Mega-IP tries again a few
times, then returns *ConnFailed*. To give up sooner, call
*TcpConnectCancel*.

## Sending and receiving

*TcpSendByte* and *TcpSend* put bytes in a 2K send queue. The next
*NetPoll* sends them, so bytes queued one at a time go out together.
*TcpRecv* returns the next byte received, or -1 if none has arrived. The
received bytes wait in a 4K buffer until the program reads them, so a
program should read them every time round its main loop.

### ASCII and PETSCII

The bytes are sent as they are. Pascal65's strings and characters are
PETSCII, and most computers on a network expect ASCII. The letters are
where they differ: PETSCII's lowercase letters are ASCII's uppercase
codes, and PETSCII's uppercase letters are 128 higher. This procedure
sends a string as ASCII:

```
Procedure SendAscii(s : String);
Var
    i, c : Byte;
    ok : Boolean;
Begin
    For i := 1 To Length(s) Do Begin
        c := Byte(Ord(s[i]));
        If (c >= 65) And (c <= 90) Then
            c := Byte(c + 32)       // a to z
        Else If (c >= 193) And (c <= 218) Then
            c := Byte(c - 128);     // A to Z
        ok := TcpSendByte(c);
    End;
End;
```

*SetAsciiMode* with True turns the ASCII letters the program receives
into PETSCII, so *TcpRecv* returns characters a program can print. It
doesn't change what the program sends.

## Closing

*TcpClose* closes the connection once the queued bytes have gone. The
program keeps calling *NetPoll* until *TcpTxIdle* returns True. Then
*TcpForceClose* forgets the connection.

*TcpForceClose* alone forgets the connection at once, without telling the
other computer, and throws away any bytes not yet sent or read.

The library doesn't close the connection when the program ends. A
program should close it first.

### Events

*NetPoll* returns 0 while the connection is open and nothing has
happened. When something happens it returns these bits, once:

|Constant        |Value|Meaning                                        |
|----------------|-----|-----------------------------------------------|
|NetClosed       |1    |The other computer reset the connection        |
|NetPeerClosed   |2    |The other computer closed the connection       |
|NetLocalClosed  |4    |A close started by *TcpClose* has finished     |
|NetTimeWaitDone |8    |The closed connection's last wait has ended    |
|NetConnectFailed|16   |A connection failed                            |
|NetTxTimeout    |32   |Bytes sent weren't received, and the connection was dropped|

With no connection and nothing new to report, *NetPoll* returns 1.

## Accepting connections

To let another computer connect to the MEGA65, call *TcpListen* with the
port to listen on, then call *NetPoll* and *TcpAcceptPoll* until a
connection comes in. When *TcpAcceptPoll* returns 1, the connection is
open and *GetRemoteIP* returns the other computer's address. Mega-IP
accepts one connection and then stops listening. To accept another once
it closes, call *TcpListen* again.

## Time limits

Network operations can take a while, or never finish. A loop that waits
should give up after a time. The MEGA65 counts the frames it displays at
$D7FA, so a program can time a wait without interrupts. Mega-IP's calls
turn interrupts off, so a timer kept by an interrupt can fall behind.

```
Var
    frames : Word;
    lastFrame : Byte;

Procedure ResetTimer;
Begin
    frames := 0;
    lastFrame := Peek($D7FA);
End;

// Adds the frames since the last call to frames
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
```

There are 50 frames a second on a PAL MEGA65 and 60 on an NTSC one. Call
*Tick* at least every four seconds, before the counter wraps.

## Interrupts and memory

Each call into Mega-IP runs with interrupts off. Most calls are short,
but *NetReset* turns them off for about four seconds. Work done by the
raster interrupt, such as the Sound and SpriteMove libraries' and a
raster callback's, waits until the call returns.

Mega-IP uses memory in banks 4 ($42000-$47FFF) and 5 ($50000-$515FF),
which a Pascal65 program doesn't use. The library also puts a short
routine at $1E00. A program must not write there.

## Constants

|Constant        |Value|Used with                         |
|----------------|-----|----------------------------------|
|DhcpOff         |0    |DhcpPoll, DhcpState               |
|DhcpDiscoverSent|1    |DhcpPoll, DhcpState               |
|DhcpOfferSeen   |2    |DhcpPoll, DhcpState               |
|DhcpRequestSent |3    |DhcpPoll, DhcpState               |
|DhcpBound       |4    |DhcpPoll, DhcpState               |
|DhcpFailed      |127  |DhcpPoll, DhcpState               |
|DnsIdle         |0    |DnsState                          |
|DnsWait         |1    |DnsState                          |
|DnsDone         |2    |DnsState                          |
|DnsFail         |3    |DnsState                          |
|ConnConnected   |1    |TcpConnect, TcpConnectPoll        |
|ConnFailed      |2    |TcpConnect, TcpConnectPoll        |
|ConnInProgress  |4    |TcpConnect, TcpConnectPoll        |
|ConnArpWait     |8    |TcpConnect, TcpConnectPoll        |
|ConnSynSent     |16   |TcpConnect, TcpConnectPoll        |
|NetClosed       |1    |NetPoll                           |
|NetPeerClosed   |2    |NetPoll                           |
|NetLocalClosed  |4    |NetPoll                           |
|NetTimeWaitDone |8    |NetPoll                           |
|NetConnectFailed|16   |NetPoll                           |
|NetTxTimeout    |32   |NetPoll                           |

Test a bit with the `&` operator:

    If (st & ConnConnected) <> 0 Then Writeln('Connected');

## Routines

|Routine|Purpose|
|-------|-------|
|[NetLoad](netload.md)|Loads eth.bin|
|[NetAbiVersion](netabiversion.md)|Returns Mega-IP's version|
|[NetReset](netreset.md)|Resets the Ethernet controller|
|[SetLocalIP](setlocalip.md)|Sets the MEGA65's address|
|[GetLocalIP](getlocalip.md)|Returns the MEGA65's address|
|[SetGateway](setgateway.md)|Sets the gateway's address|
|[GetGateway](getgateway.md)|Returns the gateway's address|
|[SetSubnetMask](setsubnetmask.md)|Sets the subnet mask|
|[GetSubnetMask](getsubnetmask.md)|Returns the subnet mask|
|[SetDNS](setdns.md)|Sets the DNS server's address|
|[GetDNS](getdns.md)|Returns the DNS server's address|
|[SetRemoteIP](setremoteip.md)|Sets the address to connect to|
|[GetRemoteIP](getremoteip.md)|Returns the address of the other computer|
|[SetRemotePort](setremoteport.md)|Sets the port to connect to|
|[SetLocalPort](setlocalport.md)|Sets the MEGA65's port for a connection|
|[SetAsciiMode](setasciimode.md)|Turns received ASCII into PETSCII, or not|
|[DhcpStart](dhcpstart.md)|Asks the network for an address|
|[DhcpPoll](dhcppoll.md)|Moves DHCP on and returns its state|
|[DhcpState](dhcpstate.md)|Returns DHCP's state|
|[DnsStart](dnsstart.md)|Starts looking up a host name|
|[DnsState](dnsstate.md)|Returns the lookup's state|
|[DnsResult](dnsresult.md)|Returns the address a lookup found|
|[TcpConnect](tcpconnect.md)|Starts a connection|
|[TcpConnectPoll](tcpconnectpoll.md)|Moves a connection on and returns its state|
|[TcpConnectCancel](tcpconnectcancel.md)|Gives up on a connection|
|[NetPoll](netpoll.md)|Reads and sends, and returns what happened|
|[TcpSendByte](tcpsendbyte.md)|Queues a byte to send|
|[TcpSend](tcpsend.md)|Queues a string's characters to send|
|[TcpRecv](tcprecv.md)|Returns the next byte received|
|[TcpClose](tcpclose.md)|Closes the connection once the queue is sent|
|[TcpForceClose](tcpforceclose.md)|Forgets the connection at once|
|[TcpTxIdle](tcptxidle.md)|Returns True when everything sent has arrived|
|[TcpListen](tcplisten.md)|Listens for a connection on a port|
|[TcpListenStop](tcplistenstop.md)|Stops listening|
|[TcpAcceptPoll](tcpacceptpoll.md)|Returns whether a connection was accepted|

## Example

This program gets an address by DHCP, looks up `example.com`, asks its
web server for its home page and prints what comes back. It gives up on
each step after 1200 frames: 20 seconds on an NTSC MEGA65, 24 on a PAL
one.

```
Program WebPage;

Uses Net;

Const
    Limit = 1200;       // 20 seconds on an NTSC MEGA65, 24 on PAL

Var
    frames : Word;
    lastFrame : Byte;
    a, b, c, d : Byte;
    ok : Boolean;

Procedure ResetTimer;
Begin
    frames := 0;
    lastFrame := Peek($D7FA);
End;

Procedure Tick;
Var
    f : Byte;
    n : Integer;
Begin
    f := Peek($D7FA);
    n := f - lastFrame;
    If n < 0 Then n := n + 256;
    frames := frames + Word(n);
    lastFrame := f;
End;

Procedure SplitIP(ip : Cardinal);
Begin
    a := Byte(ip Mod 256);
    ip := ip Div 256;
    b := Byte(ip Mod 256);
    ip := ip Div 256;
    c := Byte(ip Mod 256);
    d := Byte(ip Div 256);
End;

// Sends a line as ASCII, ending it with CR and LF
Procedure SendLine(s : String);
Var
    i, ch : Byte;
Begin
    For i := 1 To Length(s) Do Begin
        ch := Byte(Ord(s[i]));
        If (ch >= 65) And (ch <= 90) Then
            ch := Byte(ch + 32)
        Else If (ch >= 193) And (ch <= 218) Then
            ch := Byte(ch - 128);
        ok := TcpSendByte(ch);
    End;
    ok := TcpSendByte(13);
    ok := TcpSendByte(10);
End;

Function GetAddress : Boolean;
Var
    st : Byte;
Begin
    Writeln('DHCP');
    DhcpStart;
    ResetTimer;
    Repeat
        st := DhcpPoll;
        Tick;
    Until (st = DhcpBound) Or (frames > Limit);
    GetAddress := st = DhcpBound;
End;

Function LookUp(host : String) : Boolean;
Var
    st, ev : Byte;
Begin
    Writeln('Looking up ', host);
    st := DnsFail;
    If DnsStart(host) Then Begin
        ResetTimer;
        Repeat
            ev := NetPoll;
            st := DnsState;
            Tick;
        Until (st = DnsDone) Or (st = DnsFail) Or (frames > Limit);
    End;
    If st = DnsDone Then Begin
        SplitIP(DnsResult);
        SetRemoteIP(a, b, c, d);
    End;
    LookUp := st = DnsDone;
End;

Function Connect(port : Word) : Boolean;
Var
    st : Byte;
Begin
    Writeln('Connecting');
    SetRemotePort(port);
    st := TcpConnect;
    ResetTimer;
    Repeat
        st := TcpConnectPoll;
        Tick;
    Until ((st & ConnConnected) <> 0) Or ((st & ConnFailed) <> 0)
        Or (frames > Limit);
    If (st & ConnConnected) = 0 Then TcpConnectCancel;
    Connect := (st & ConnConnected) <> 0;
End;

// Prints what the server sends until it closes the connection
Procedure PrintReply;
Var
    r : Integer;
    ev, ch : Byte;
    open : Boolean;
Begin
    open := True;
    While open Do Begin
        ev := NetPoll;
        If ev <> 0 Then open := False;
        Repeat
            r := TcpRecv;
            If r >= 0 Then Begin
                ch := Byte(r);
                Write(Chr(ch));
            End;
        Until r < 0;
    End;
End;

Begin
    If Not NetLoad Then
        Writeln('eth.bin not found')
    Else Begin
        Writeln('Resetting the Ethernet controller');
        NetReset;
        If Not GetAddress Then
            Writeln('No address')
        Else If Not LookUp('example.com') Then
            Writeln('Lookup failed')
        Else If Not Connect(80) Then
            Writeln('Could not connect')
        Else Begin
            SetAsciiMode(True);
            SendLine('GET / HTTP/1.0');
            SendLine('Host: example.com');
            SendLine('');
            PrintReply;
            TcpForceClose;
        End;
    End;
End.
```

`telnet.pas`, on the Pascal65 disk, is a larger example: a telnet client
that can connect by address or by name.
