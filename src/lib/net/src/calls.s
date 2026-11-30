;
; calls.s
;
; The Net library's wrappers around Mega-IP's jump tables
;
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; Each routine calls one Mega-IP routine through netFarCall (tramp.s), which
; passes A, X, Y and Z in trA to trZ. Before NetLoad has read eth.bin, every
; routine does nothing and returns 0 (or -1 from TcpRecv).

.include "runtime.inc"

.p4510

.export netReset, netAbiVersion
.export setLocalIP, getLocalIP, setGateway, getGateway
.export setSubnetMask, getSubnetMask, setDNS, getDNS
.export setRemoteIP, getRemoteIP, setRemotePort, setLocalPort
.export setAsciiMode
.export dhcpStart, dhcpPoll, dhcpState
.export dnsStart, dnsState, dnsResult
.export tcpConnect, tcpConnectPoll, tcpConnectCancel
.export netPoll, tcpSendByte, tcpSend, tcpRecv
.export tcpClose, tcpForceClose, tcpTxIdle
.export tcpListen, tcpListenStop, tcpAcceptPoll

.import netFarCall, netLoaded, trA, trX, trY, trZ

; Mega-IP's jump table, as bank 4 sees it (api.asm in mega-ip)
MIP_INIT            = $2000
MIP_SET_GATEWAY     = $2003
MIP_SET_LOCAL_IP    = $2006
MIP_SET_LOCAL_PORT  = $2009
MIP_SET_REMOTE_IP   = $200c
MIP_SET_REMOTE_PORT = $200f
MIP_SET_SUBNET      = $2012
MIP_SET_XLATE       = $2015
MIP_DISCONNECT      = $2021
MIP_STATUS_POLL     = $2024
MIP_CONNECT_START   = $2027
MIP_CONNECT_POLL    = $202a
MIP_CONNECT_CANCEL  = $202d
MIP_GET_DNS_RESULT  = $2033
MIP_GET_DNS_STATE   = $2036
MIP_LISTEN_START    = $2039
MIP_LISTEN_STOP     = $203c
MIP_ACCEPT_POLL     = $203f
MIP_DHCP_START      = $2042
MIP_DHCP_POLL       = $2045
MIP_GET_DHCP_STATE  = $2048
MIP_SET_DNS         = $204b
MIP_GET_LOCAL_IP    = $204e
MIP_GET_GATEWAY     = $2051
MIP_GET_SUBNET      = $2054
MIP_GET_DNS         = $2057
MIP_GET_REMOTE_IP   = $205a
MIP_FORCE_CLOSE     = $205d
MIP_GET_ABI_INFO    = $2060
MIP_TX_IDLE         = $2066
; Its machine-code extension table
MIP_SEND_BYTE       = $7600
MIP_DNS_START_BUF   = $760f
MIP_RECV_BYTE       = $761e

.bss

target: .res 2          ; the Mega-IP routine the helpers call
count: .res 1           ; TcpSend's bytes queued
index: .res 1           ; and the string's next character

.code

; Helpers. Each takes the Mega-IP routine in A/X.

; Calls it with no arguments and returns nothing
.proc call0
    ldy netLoaded
    beq :+
    jmp netFarCall
:   rts
.endproc

; Calls it with no arguments and returns its A as a Byte (or Boolean)
.proc callA
    ldy netLoaded
    beq retZero
    jsr netFarCall
    lda trA
    ; fall through
.endproc

; Returns the byte in A
.proc retByte
    ldx #0
    stx sreg
    stx sreg+1
    jmp rtLibReturnValue
.endproc

.proc retZero
    lda #0
    beq retByte
.endproc

; Calls it with the four Byte parameters in A, X, Y and Z
.proc setIP4
    ldy netLoaded
    beq DN
    sta target
    stx target+1
    lda #0
    jsr rtLibLoadParam
    sta trA
    lda #1
    jsr rtLibLoadParam
    sta trX
    lda #2
    jsr rtLibLoadParam
    sta trY
    lda #3
    jsr rtLibLoadParam
    sta trZ
    lda target
    ldx target+1
    jmp netFarCall
DN: rts
.endproc

; Calls it and returns A, X, Y and Z as a Cardinal, A in the low byte
.proc getIP4
    ldy netLoaded
    beq retZero
    jsr netFarCall
    lda trY
    sta sreg
    lda trZ
    sta sreg+1
    lda trA
    ldx trX
    jmp rtLibReturnValue
.endproc

; Calls it with the Word parameter, high byte in A and low byte in X
.proc callPort
    ldy netLoaded
    beq DN
    sta target
    stx target+1
    lda #0
    jsr rtLibLoadParam
    sta trX
    stx trA
    lda target
    ldx target+1
    jmp netFarCall
DN: rts
.endproc

; Procedure NetReset: resets the Ethernet controller
.proc netReset
    lda #<MIP_INIT
    ldx #>MIP_INIT
    jmp call0
.endproc

; Function NetAbiVersion : Word: the major version in the high byte
.proc netAbiVersion
    ldy netLoaded
    beq retZero
    lda #<MIP_GET_ABI_INFO
    ldx #>MIP_GET_ABI_INFO
    jsr netFarCall
    lda #0
    sta sreg
    sta sreg+1
    lda trX                 ; minor
    ldx trA                 ; major
    jmp rtLibReturnValue
.endproc

.proc setLocalIP
    lda #<MIP_SET_LOCAL_IP
    ldx #>MIP_SET_LOCAL_IP
    jmp setIP4
.endproc

.proc getLocalIP
    lda #<MIP_GET_LOCAL_IP
    ldx #>MIP_GET_LOCAL_IP
    jmp getIP4
.endproc

.proc setGateway
    lda #<MIP_SET_GATEWAY
    ldx #>MIP_SET_GATEWAY
    jmp setIP4
.endproc

.proc getGateway
    lda #<MIP_GET_GATEWAY
    ldx #>MIP_GET_GATEWAY
    jmp getIP4
.endproc

.proc setSubnetMask
    lda #<MIP_SET_SUBNET
    ldx #>MIP_SET_SUBNET
    jmp setIP4
.endproc

.proc getSubnetMask
    lda #<MIP_GET_SUBNET
    ldx #>MIP_GET_SUBNET
    jmp getIP4
.endproc

.proc setDNS
    lda #<MIP_SET_DNS
    ldx #>MIP_SET_DNS
    jmp setIP4
.endproc

.proc getDNS
    lda #<MIP_GET_DNS
    ldx #>MIP_GET_DNS
    jmp getIP4
.endproc

.proc setRemoteIP
    lda #<MIP_SET_REMOTE_IP
    ldx #>MIP_SET_REMOTE_IP
    jmp setIP4
.endproc

.proc getRemoteIP
    lda #<MIP_GET_REMOTE_IP
    ldx #>MIP_GET_REMOTE_IP
    jmp getIP4
.endproc

.proc setRemotePort
    lda #<MIP_SET_REMOTE_PORT
    ldx #>MIP_SET_REMOTE_PORT
    jmp callPort
.endproc

.proc setLocalPort
    lda #<MIP_SET_LOCAL_PORT
    ldx #>MIP_SET_LOCAL_PORT
    jmp callPort
.endproc

; Procedure SetAsciiMode(on : Boolean): Mega-IP turns ASCII from the peer
; into PETSCII. It doesn't touch what TcpSend sends.
.proc setAsciiMode
    ldy netLoaded
    beq DN
    lda #0
    jsr rtLibLoadParam
    sta trA
    lda #<MIP_SET_XLATE
    ldx #>MIP_SET_XLATE
    jmp netFarCall
DN: rts
.endproc

.proc dhcpStart
    lda #<MIP_DHCP_START
    ldx #>MIP_DHCP_START
    jmp call0
.endproc

.proc dhcpPoll
    lda #<MIP_DHCP_POLL
    ldx #>MIP_DHCP_POLL
    jmp callA
.endproc

.proc dhcpState
    lda #<MIP_GET_DHCP_STATE
    ldx #>MIP_GET_DHCP_STATE
    jmp callA
.endproc

; Function DnsStart(host : String) : Boolean
;
; Mega-IP copies the name with DMA from A/X in bank Y, Z bytes long. A
; String is its length, then its characters, in bank 0.
.proc dnsStart
    ldy netLoaded
    bne :+
    jmp retZero
:   lda #0
    jsr rtLibLoadParam
    sta ptr1
    stx ptr1+1
    ldy #0
    lda (ptr1),y
    bne :+
    jmp retZero             ; an empty name
:   sta trZ
    lda ptr1
    clc
    adc #1
    sta trA
    lda ptr1+1
    adc #0
    sta trX
    lda #0
    sta trY
    lda #<MIP_DNS_START_BUF
    ldx #>MIP_DNS_START_BUF
    jmp callA
.endproc

.proc dnsState
    lda #<MIP_GET_DNS_STATE
    ldx #>MIP_GET_DNS_STATE
    jmp callA
.endproc

.proc dnsResult
    lda #<MIP_GET_DNS_RESULT
    ldx #>MIP_GET_DNS_RESULT
    jmp getIP4
.endproc

.proc tcpConnect
    lda #<MIP_CONNECT_START
    ldx #>MIP_CONNECT_START
    jmp callA
.endproc

.proc tcpConnectPoll
    lda #<MIP_CONNECT_POLL
    ldx #>MIP_CONNECT_POLL
    jmp callA
.endproc

.proc tcpConnectCancel
    lda #<MIP_CONNECT_CANCEL
    ldx #>MIP_CONNECT_CANCEL
    jmp call0
.endproc

.proc netPoll
    lda #<MIP_STATUS_POLL
    ldx #>MIP_STATUS_POLL
    jmp callA
.endproc

; Function TcpSendByte(b : Byte) : Boolean: queued, sent by NetPoll
.proc tcpSendByte
    ldy netLoaded
    bne :+
    jmp retZero
:   lda #0
    jsr rtLibLoadParam
    sta trA
    lda #<MIP_SEND_BYTE
    ldx #>MIP_SEND_BYTE
    jmp callA
.endproc

; Function TcpSend(s : String) : Byte
;
; Queues each character, stopping at the first that won't go (not
; connected, or the 2K send queue is full), and returns how many went.
.proc tcpSend
    lda #0
    sta count
    ldy netLoaded
    beq DN
    lda #1
    sta index
L1: lda #0
    jsr rtLibLoadParam      ; the string again: netFarCall changes ptr1
    sta ptr1
    stx ptr1+1
    ldy #0
    lda (ptr1),y
    cmp index
    bcc DN                  ; past the last character
    ldy index
    lda (ptr1),y
    sta trA
    lda #<MIP_SEND_BYTE
    ldx #>MIP_SEND_BYTE
    jsr netFarCall
    lda trA
    beq DN
    inc count
    inc index
    bne L1
DN: lda count
    jmp retByte
.endproc

; Function TcpRecv : Integer: the next byte received, or -1 if none
.proc tcpRecv
    ldy netLoaded
    beq NO
    lda #<MIP_RECV_BYTE
    ldx #>MIP_RECV_BYTE
    jsr netFarCall
    lda trX
    beq NO
    lda trA
    jmp retByte
NO: lda #$ff
    tax
    sta sreg
    sta sreg+1
    jmp rtLibReturnValue
.endproc

.proc tcpClose
    lda #<MIP_DISCONNECT
    ldx #>MIP_DISCONNECT
    jmp call0
.endproc

.proc tcpForceClose
    lda #<MIP_FORCE_CLOSE
    ldx #>MIP_FORCE_CLOSE
    jmp call0
.endproc

.proc tcpTxIdle
    lda #<MIP_TX_IDLE
    ldx #>MIP_TX_IDLE
    jmp callA
.endproc

.proc tcpListen
    lda #<MIP_LISTEN_START
    ldx #>MIP_LISTEN_START
    jmp callPort
.endproc

.proc tcpListenStop
    lda #<MIP_LISTEN_STOP
    ldx #>MIP_LISTEN_STOP
    jmp call0
.endproc

.proc tcpAcceptPoll
    lda #<MIP_ACCEPT_POLL
    ldx #>MIP_ACCEPT_POLL
    jmp callA
.endproc
