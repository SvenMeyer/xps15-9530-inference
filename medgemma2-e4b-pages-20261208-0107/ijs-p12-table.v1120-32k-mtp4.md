IJS Protocol Specification

The current draft contains the following error codes:

Table 4. Draft IJS Error Codes

| Symbolic definition | Numeric value | Meaning |
| :--- | :--- | :--- |
| IJS\_EIO | -2 | I/O error |
| IJS\_EPROTO | -3 | protocol error |
| IJS\_ERANGE | -4 | out of range |
| IJS\_EINTERNAL | -5 | internal error |
| IJS\_ENYI | -6 | not yet implemented |
| IJS\_ESYNTAX | -7 | syntax error |
| IJS\_ECOLORSPACE | -8 | unknown color space |
| IJS\_EUNKPARAM | -9 | unknown parameter |
| IJS\_EJOBID | -10 | job id doesn't match |
| IJS\_ETOOMANYJOBS | -11 | reached limit of server's #jobs |
| IJS\_EBUF | -12 | buffer isn't big enough |

However, I see that this list overlaps the status codes for IPP operations (section 13.2 of [RFC 2911]) to a large extent. I am strongly considering unifying these.

7. Acknowledgements

IJS is directly inspired by the HP IJS work done by the HP Vancouver team, particularly David Suffield. This spec also benefited from comments and suggestions from Robert Krawitz, Grant Taylor, Glen Petrie, Russell Lang, Michael Sweet, and the Omni team at IBM: Mark VanderWiele, Mark Hamzy, and Pete Zannucci.

* Please add your name here. Incidentally, the <ackno> tag of DocBook seems more reasonable than a section, but I can't get it to format with a nice title.

References

[RFC 2911] T. Hastings, R. Herriot, R. deBry, S. Isaacson, and P. Powell, Internet Printing Protocol/1.1: Model and Semantics, September 2000.

[IEEE1284] IEEE Std. 1284-1994 Standard Signaling Method for a Bi-directional Parallel Peripheral Interface for Personal Computers, 1994.

[USBPrint] Universal Serial Bus Device Class Definition for Printing Devices, 1.1, January 2000.

[PLRM] PostScript Language Reference, third edition, Adobe Systems Incorporated, Addison-Wesley, 1999.

[PPD] PostScript Printer Description File Format, version 4.3, Adobe Systems Incorporated, Technical Note 5003, 9 February 1996.

12