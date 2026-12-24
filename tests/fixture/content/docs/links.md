---
title: Links
---

Script destinations, which the link render hook drops as Goldmark does:

- [lower](javascript:alert(1))
- [upper](JavaScript:alert(1))
- [vbscript](vbscript:msgbox)
- [vbscript-upper](VBScript:msgbox)
- [file](file:///etc/passwd)
- [data-html](data:text/html;base64,PHNjcmlwdD5hbGVydCgxKTwvc2NyaXB0Pg==)
- [data-svg](data:image/svg+xml;base64,PHN2Zz48L3N2Zz4=)
- [titled](javascript:alert(1) "a title")
- [reference][script]
- <javascript:alert(1)>

Destinations that pass through unchanged:

- [png](data:image/png;base64,iVBORw0KGgo=)
- [tel](tel:+491234)
- [ftp](ftp://example.org/x)
- [mail](mailto:a@example.org)
- [query](https://example.org/a?b=1&c=2#f)
- [relative](../target/)
- [fragment](#top)
- [sibling](target.md)
- [sibling-fragment](target.md#top)

[script]: javascript:alert(1)
