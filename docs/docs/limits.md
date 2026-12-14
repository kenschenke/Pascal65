## Limitations

Due to hardware and environmental realities, there are some limitations for Pascal65.

* Maximum source line length **120 characters**. The editor scrolls a line longer than the screen sideways. When it opens a file with longer lines, it keeps their first 120 characters, so saving the file loses the rest.
* String literals cannot be continued to subsequent lines.
* Arrays cannot contain more than 65,535 elements. Dynamic arrays cannot contain more than 32,767 elements.
* Variable, function, and procedure names cannot exceed 23 characters in length.
