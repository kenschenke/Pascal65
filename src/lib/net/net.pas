(*
 * Net library
 *
 * TCP/IP for the MEGA65's Ethernet, through Mega-IP (eth.bin), which
 * runs from banks 4 and 5. One TCP connection at a time.
 *
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Unit Net;

Interface

// An address is four bytes a.b.c.d. The routines that return one give a
// Cardinal with a in the low byte and d in the high byte.

Const
    // DhcpPoll and DhcpState
    DhcpOff = 0;
    DhcpDiscoverSent = 1;
    DhcpOfferSeen = 2;
    DhcpRequestSent = 3;
    DhcpBound = 4;
    DhcpFailed = 127;

    // DnsState
    DnsIdle = 0;
    DnsWait = 1;
    DnsDone = 2;
    DnsFail = 3;

    // TcpConnect and TcpConnectPoll bits
    ConnConnected = 1;
    ConnFailed = 2;
    ConnInProgress = 4;
    ConnArpWait = 8;
    ConnSynSent = 16;

    // NetPoll bits, 0 while connected and nothing happened
    NetClosed = 1;
    NetPeerClosed = 2;
    NetLocalClosed = 4;
    NetTimeWaitDone = 8;
    NetConnectFailed = 16;
    NetTxTimeout = 32;

// Reads eth.bin into bank 4 from the program's disk or, if it isn't there,
// unit 8. Call it first: the other routines do nothing (or return 0)
// until it succeeds.
Function NetLoad : Boolean;
// Mega-IP's ABI version: the major number in the high byte
Function NetAbiVersion : Word;
// Resets the Ethernet controller
Procedure NetReset;

Procedure SetLocalIP(a, b, c, d : Byte);
Function GetLocalIP : Cardinal;
Procedure SetGateway(a, b, c, d : Byte);
Function GetGateway : Cardinal;
Procedure SetSubnetMask(a, b, c, d : Byte);
Function GetSubnetMask : Cardinal;
Procedure SetDNS(a, b, c, d : Byte);
Function GetDNS : Cardinal;
Procedure SetRemoteIP(a, b, c, d : Byte);
Function GetRemoteIP : Cardinal;
Procedure SetRemotePort(port : Word);
Procedure SetLocalPort(port : Word);
// True: the peer's ASCII is turned into PETSCII as it is received.
// TcpSend and TcpSendByte send their bytes as they are.
Procedure SetAsciiMode(on : Boolean);

// Starts DHCP. Call DhcpPoll until it returns DhcpBound or DhcpFailed.
Procedure DhcpStart;
Function DhcpPoll : Byte;
Function DhcpState : Byte;

// Starts a lookup (up to 127 characters). Call NetPoll and DnsState until
// it is DnsDone (DnsResult has the address) or DnsFail.
Function DnsStart(host : String) : Boolean;
Function DnsState : Byte;
Function DnsResult : Cardinal;

// Connects to the remote address and port. Call TcpConnectPoll until it
// has ConnConnected or ConnFailed.
Function TcpConnect : Byte;
Function TcpConnectPoll : Byte;
Procedure TcpConnectCancel;

// Receives, sends what is queued and retransmits. Call it often. It
// returns 0 while the connection is up and nothing happened.
Function NetPoll : Byte;
Function TcpSendByte(b : Byte) : Boolean;
// Queues the string's characters and returns how many went
Function TcpSend(s : String) : Byte;
// The next byte received, or -1 if none
Function TcpRecv : Integer;
// Closes after what is queued has gone
Procedure TcpClose;
// Forgets the connection at once, keeping the addresses
Procedure TcpForceClose;
Function TcpTxIdle : Boolean;

Procedure TcpListen(port : Word);
Procedure TcpListenStop;
Function TcpAcceptPoll : Byte;

Implementation Library

End.
