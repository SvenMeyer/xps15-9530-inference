# IJS Protocol Specification

**Version 0.34 — 22 Feb 2002**

**Raph Levien**

This document contains a specification for the IJS protocol, which is intended to make it easier to deploy raster-based printer drivers in a wide variety of environments, including Unix desktops.

## 1. Introduction

IJS is, first and foremost, a protocol for transmission of raster page images. The protocol is a fairly traditional client-server design. In general, the client sends one or more page images to the server, along with various metadata. Communication is through simple "commands", which are essentially size-prefixed packets. The client sends a command to the server, then waits for a response command, either ACK or NAK.

Since, in the typical IJS scenario, there is only one client for any given server, it may be helpful to denote the client role as "master" and the server role as "slave". However, this document uses the terms "client" and "server".

On Unix systems, the server "speaks" IJS through stdin and stdout. One consequence of this design decision is that the server can be invoked remotely, for example through ssh.

* It's not clear yet how useful this will be, but at least people can experiment with it.

Other forms of communication (such as domain sockets) may be useful, as well, but are not specified in this version.

There are also a large number of things that the IJS specification does not address. It does not provide strings for a UI (although the parameter names and values may be used as a fallback when higher-level mechanisms designed to provide these fail). It does not address the task of discovering printers or drivers. It is not designed to dispatch jobs to multiple printers. It does not provide queue management features. It does not address higher level imaging models, or fonts. These are important components of a printing system, and should be addressed by other modules and interfaces.

## 2. Wire protocol

After a brief initialization handshake, all IJS communication occurs through commands. Most of these are sent from the client to the server, but three (IJS\_CMD\_PONG, IJS\_CMD\_ACK, and IJS\_CMD\_NAK) are sent from the server to the client.

With the exception of IJS\_CMD\_PING, the appropriate response to a command sent from the server is either IJS\_CMD\_ACK or IJS\_CMD\_NAK.

The initialization handshake is as follows. First, the client sends the string "IJS\n\x252v1\n" (with C backslash escaping). Upon receipt of this string, the server sends the string "IJS\n\x253v1\n". At this point, the client may send IJS commands to the server.

IJS is designed to have a simple wire encoding. Integers are encoded as 32-bit big-endian (ie "network order") values. The encoding for a command is as follows:

1