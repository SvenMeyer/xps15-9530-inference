The current draft contains the following error codes: 

**Table 4. Draft IJS Error Codes** 

|**Table 4. Draft IJS Error Codes**|||
|---|---|---|
|**Symbolic defnition**|**Numeric value**|**Meaning**|
|<br>IJS_EIO|-2|I/O error|
|IJS_EPROTO|-3|protocol error|
|IJS_ERANGE|-4|out of range|
|IJS_EINTERNAL|-5|internal error|
|IJS_ENYI|-6|notyet implemented|
|IJS_ESYNTAX|-7|syntax error|
|IJS_ECOLORSPACE|-8|unknown color space|
|IJS_EUNKPARAM|-9|unknownparameter|
|IJS_EJOBID|-10|job id doesn’t match|
|IJS_ETOOMANYJOBS|-11|reached limit of server’s #jobs|
|IJS_EBUF|-12|buffer isn’t bigenough|



However, I see that this list overlaps the status codes for IPP operations (section 13.2 of [RFC 2911]) to a large extent. I am strongly considering unifying these. 

## **7. Acknowledgements** 

spec also benefited from comments and suggestions from Robert Krawitz, Grant Taylor, Glen Petrie, Russell Lang, Michael Sweet, and the Omni team at IBM: Mark VanderWiele, Mark Hamzy, and Pete Zannucci. 

- _Please add your name here. Incidentally, the <ackno> tag of DocBook seems more reasonable than a section, but I can’t get it to format with a nice title._ 

## **References** 

- [RFC 2911] T. Hastings, R. Herriot, R. deBry, S. Isaacson, and P. Powell, _Internet Printing Protocol/1.1: Model and Semantics_ , September 2000. 

- [IEEE1284] _IEEE Std.1284-1994 Standard Signaling Method for a Bi-directional Parallel Peripheral Interface for Personal Computers_ , 1994. 

- [USBPrint] , 1.1, January 2000. 

- [PLRM] _PostScript Language Reference_ , third edition, Adobe Systems Incorporated, Addison-Wesley, 1999. 

- [PPD] _PostScript Printer Description File Format_ , version 4.3, Adobe Systems Incorporated, Technical Note 5003, 9 February 1996. 

_12_ 

