MODULE BeautifierTest;  (** loksh BeautifierTest.Run: Beautifier0 on small sources and the console commands on files *)

IMPORT Files, Fonts, Objects, Oberon0, Texts, Out, Beautifier0;

VAR checks, fails: LONGINT;

PROCEDURE Check(what: ARRAY OF CHAR; ok: BOOLEAN);
BEGIN
  INC(checks);
  IF ~ok THEN INC(fails); Out.String("FAIL "); Out.String(what); Out.Ln END
END Check;

(* a text of s in Oberon10, where | stands for a line end, ~ for a tab and ` for a double quote *)
PROCEDURE Make(s: ARRAY OF CHAR): Texts.Text;
VAR T: Texts.Text; W: Texts.Writer; i: LONGINT;
BEGIN
  NEW(T); Texts.Open(T, ""); Texts.OpenWriter(W); Texts.SetFont(W, Fonts.This("Oberon10.Scn.Fnt")); i := 0;
  WHILE s[i] # 0X DO
    IF s[i] = "|" THEN Texts.WriteLn(W)
    ELSIF s[i] = "~" THEN Texts.Write(W, 9X)
    ELSIF s[i] = "`" THEN Texts.Write(W, 22X)
    ELSE Texts.Write(W, s[i])
    END;
    INC(i)
  END;
  Texts.Append(T, W.buf);
  RETURN T
END Make;

(* the characters of T written as Make takes them *)
PROCEDURE Get(T: Texts.Text; VAR s: ARRAY OF CHAR);
VAR R: Texts.Reader; ch: CHAR; i: LONGINT;
BEGIN
  Texts.OpenReader(R, T, 0); Texts.Read(R, ch); i := 0;
  WHILE ~R.eot & (i < LEN(s) - 1) DO
    IF ch = 0DX THEN ch := "|" ELSIF ch = 9X THEN ch := "~" ELSIF ch = 22X THEN ch := "`" END;
    s[i] := ch; INC(i); Texts.Read(R, ch)
  END;
  s[i] := 0X
END Get;

PROCEDURE Is(what: ARRAY OF CHAR; T: Texts.Text; want: ARRAY OF CHAR);
VAR s: ARRAY 512 OF CHAR;
BEGIN
  Get(T, s); Check(what, s = want);
  IF s # want THEN Out.String("  got  "); Out.String(s); Out.Ln; Out.String("  want "); Out.String(want); Out.Ln END
END Is;

(* the library of the character at pos *)
PROCEDURE LibAt(T: Texts.Text; pos: LONGINT): Objects.Library;
VAR R: Texts.Reader; ch: CHAR;
BEGIN
  Texts.OpenReader(R, T, pos); Texts.Read(R, ch); RETURN R.lib
END LibAt;

PROCEDURE WriteFile(name, s: ARRAY OF CHAR);
VAR f: Files.File; R: Files.Rider; i: LONGINT;
BEGIN
  f := Files.New(name); Files.Set(R, f, 0); i := 0;
  WHILE s[i] # 0X DO
    IF s[i] = "|" THEN Files.Write(R, 0AX) ELSIF s[i] = "~" THEN Files.Write(R, 9X) ELSE Files.Write(R, s[i]) END;
    INC(i)
  END;
  Files.Register(f)
END WriteFile;

PROCEDURE FirstByte(name: ARRAY OF CHAR): CHAR;
VAR f: Files.File; R: Files.Rider; ch: CHAR;
BEGIN
  f := Files.Old(name); ch := 0X;
  IF f # NIL THEN Files.Set(R, f, 0); Files.Read(R, ch) END;
  RETURN ch
END FirstByte;

(* the console command cmd on the file name *)
PROCEDURE Command(cmd, name: ARRAY OF CHAR);
VAR par: Oberon0.ParList; res: INTEGER;
BEGIN
  NEW(par); par.text := Make(name); par.pos := 0;
  Oberon0.Call(cmd, par, FALSE, res)
END Command;

PROCEDURE Run*;
VAR T: Texts.Text; bold, italic: Objects.Library; b, i: ARRAY 64 OF CHAR; name: ARRAY 32 OF CHAR;
BEGIN
  checks := 0; fails := 0;
  (* the example of Beautifier.Text *)
  T := Make("MODULE A;|IMPORT Out;|VAR|a, b:INTEGER;|BEGIN|a:=b;|Out.String(`This = is a string`);|END A.|");
  Beautifier0.Format(T, NIL, NIL);
  Is("Format", T, "MODULE A;|IMPORT Out;|VAR|~a, b:INTEGER;|BEGIN|~a:=b;|~Out.String(`This = is a string`);|END A.|");
  Beautifier0.RemoveSemicolons(T);
  Is("RemoveSemicolons", T, "MODULE A;|IMPORT Out;|VAR|~a, b:INTEGER;|BEGIN|~a:=b;|~Out.String(`This = is a string`)|END A.|");
  Beautifier0.SpaceOps(T);
  Is("SpaceOps", T, "MODULE A;|IMPORT Out;|VAR|~a, b: INTEGER;|BEGIN|~a := b;|~Out.String(`This = is a string`)|END A.|");
  T := Make("MODULE A;|PROCEDURE P;|BEGIN|IF x > 0 THEN y := 1|ELSIF x = 0 THEN y := 0|ELSE y := -1|END|END P;|END A.|");
  Beautifier0.Format(T, NIL, NIL);
  Is("IF, ELSIF, ELSE, END", T, "MODULE A;|PROCEDURE P;|BEGIN|~IF x > 0 THEN y := 1|~ELSIF x = 0 THEN y := 0|~ELSE y := -1|~END|END P;|END A.|");
  T := Make("MODULE A;|VAR|a: INTEGER;|PROCEDURE P;|BEGIN|WHILE a > 0 DO|REPEAT DEC(a) UNTIL a < 10;|a := 0|END|END P;|END A.");
  Beautifier0.Format(T, NIL, NIL);
  Is("nested statements, no line end at the end", T, "MODULE A;|VAR|~a: INTEGER;|PROCEDURE P;|BEGIN|~WHILE a > 0 DO|~~REPEAT DEC(a) UNTIL a < 10;|~~a := 0|~END|END P;|END A.");
  T := Make("MODULE A;|  VAR  |   a: INTEGER;   |END A.|");
  Beautifier0.Format(T, NIL, NIL);
  Is("blanks at the start and the end of lines", T, "MODULE A;|VAR|~a: INTEGER;|END A.|");
  T := Make("MODULE B;|VAR a: INTEGER;|PROCEDURE Q;|END Q;|END B.|");
  Beautifier0.RemoveSemicolons(T);
  Is("semicolons of declarations stay", T, "MODULE B;|VAR a: INTEGER;|PROCEDURE Q;|END Q;|END B.|");
  T := Make("MODULE C;|CONST c* = 1;|VAR v*: INTEGER;|PROCEDURE P*(x: INTEGER);|BEGIN v := x*2-1|END P;|END C.|");
  Beautifier0.SpaceOps(T);
  Is("export marks, operators, parameters", T, "MODULE C;|CONST c* = 1;|VAR v*: INTEGER;|PROCEDURE P* (x: INTEGER);|BEGIN v := x * 2 - 1|END P;|END C.|");
  T := Make("MODULE G;|PROCEDURE P(c: CHAR);|BEGIN|IF (c = '`') OR (c = 'x') THEN c := 0X; END|END P;|END G.|");
  Beautifier0.RemoveSemicolons(T);
  Is("a double quote in single quotes", T, "MODULE G;|PROCEDURE P(c: CHAR);|BEGIN|IF (c = '`') OR (c = 'x') THEN c := 0X END|END P;|END G.|");
  T := Make("MODULE D;|(* a note *)|VAR x*: INTEGER;|END D.|");
  Beautifier0.FontNames(T, b, i);
  Check("names of the bold and italic fonts", (b # "") & (i # ""));
  bold := Fonts.This(b); italic := Fonts.This(i);
  Check("the bold and italic fonts", (bold # NIL) & (italic # NIL) & (bold # italic));
  Beautifier0.Format(T, bold, italic);
  Check("the comment in italic", (LibAt(T, 10) = italic) & (LibAt(T, 19) = italic) & (LibAt(T, 23) # italic));
  Check("the exported name in bold", (LibAt(T, 27) = bold) & (LibAt(T, 28) = bold) & (LibAt(T, 25) # bold) & (LibAt(T, 29) # bold));
  (* the console commands on files: a plain file stays plain, an Oberon text keeps its fonts *)
  WriteFile("zq_bt.Mod", "MODULE E;|(* plain *)|VAR|x*: INTEGER;|END E.|");
  Command("beautifier.Format", "zq_bt.Mod");
  Check("a plain file stays plain", (FirstByte("zq_bt.Mod") = "M") & (FirstByte("zq_bt.Mod.Bak") = "M"));
  NEW(T); Texts.Open(T, "zq_bt.Mod");
  Is("the plain file formatted", T, "MODULE E;|(* plain *)|VAR|~x*: INTEGER;|END E.|");
  T := Make("MODULE F;|(* fonts *)|VAR|x*: INTEGER;|END F.|");
  name := "zq_bt2.Mod"; Texts.StoreFile(name, T, FALSE);
  Command("beautifier.Format", "zq_bt2.Mod");
  NEW(T); Texts.Open(T, "zq_bt2.Mod");
  Check("an Oberon text stays one", FirstByte("zq_bt2.Mod") # "M");
  Is("the Oberon text formatted", T, "MODULE F;|(* fonts *)|VAR|~x*: INTEGER;|END F.|");
  Check("its comment in italic", LibAt(T, 10) = italic);
  Out.String("BeautifierTest: "); Out.Int(checks, 0); Out.String(" checks, "); Out.Int(fails, 0); Out.String(" failed"); Out.Ln
END Run;

END BeautifierTest.
