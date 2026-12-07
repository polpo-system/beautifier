MODULE BeautifierDesktopTest;  (** loksh BeautifierDesktopTest.Run: Beautifier loads and answers a call without a selection;
  the work itself is BeautifierTest's *)

IMPORT Modules, Oberon, Texts, Out, Beautifier;

VAR checks, fails: LONGINT;

PROCEDURE Check(what: ARRAY OF CHAR; ok: BOOLEAN);
BEGIN
  INC(checks);
  IF ~ok THEN INC(fails); Out.String("FAIL "); Out.String(what); Out.Ln END
END Check;

PROCEDURE Run*;
VAR par: Oberon.ParList; T: Texts.Text; W: Texts.Writer; old: Oberon.ParList;
BEGIN
  checks := 0; fails := 0;
  Check("Beautifier loads", Modules.ThisMod("Beautifier") # NIL);
  NEW(T); Texts.Open(T, ""); Texts.OpenWriter(W); Texts.WriteString(W, "^"); Texts.Append(T, W.buf);
  old := Oberon.Par; NEW(par); par.text := T; par.pos := 0; Oberon.Par := par;
  Beautifier.Format;  (* no selection: it writes its usage *)
  Oberon.Par := old;
  Check("Format without a selection", TRUE);
  Out.String("BeautifierDesktopTest: "); Out.Int(checks, 0); Out.String(" checks, "); Out.Int(fails, 0); Out.String(" failed"); Out.Ln
END Run;

END BeautifierDesktopTest.
