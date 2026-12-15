(*
    Error Test 113 - expect errSourceLineTooLong on line 9
    A line of 121 characters: one more than a line holds
*)

Program Test;

Begin
  Writeln('abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefg');
End.
