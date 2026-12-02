;
; net.s
;
; Jump table for the Net library
;
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.import netInit, netLoad, netReset, netAbiVersion
.import setLocalIP, getLocalIP, setGateway, getGateway
.import setSubnetMask, getSubnetMask, setDNS, getDNS
.import setRemoteIP, getRemoteIP, setRemotePort, setLocalPort
.import setAsciiMode
.import dhcpStart, dhcpPoll, dhcpState
.import dnsStart, dnsState, dnsResult
.import tcpConnect, tcpConnectPoll, tcpConnectCancel
.import netPoll, tcpSendByte, tcpSend, tcpRecv
.import tcpClose, tcpForceClose, tcpTxIdle
.import tcpListen, tcpListenStop, tcpAcceptPoll

.segment "JMPTBL"

jmp netInit         ; initialization
rts                 ; cleanup
nop
nop

; In the order of net.pas's interface
jmp netLoad
jmp netAbiVersion
jmp netReset
jmp setLocalIP
jmp getLocalIP
jmp setGateway
jmp getGateway
jmp setSubnetMask
jmp getSubnetMask
jmp setDNS
jmp getDNS
jmp setRemoteIP
jmp getRemoteIP
jmp setRemotePort
jmp setLocalPort
jmp setAsciiMode
jmp dhcpStart
jmp dhcpPoll
jmp dhcpState
jmp dnsStart
jmp dnsState
jmp dnsResult
jmp tcpConnect
jmp tcpConnectPoll
jmp tcpConnectCancel
jmp netPoll
jmp tcpSendByte
jmp tcpSend
jmp tcpRecv
jmp tcpClose
jmp tcpForceClose
jmp tcpTxIdle
jmp tcpListen
jmp tcpListenStop
jmp tcpAcceptPoll
