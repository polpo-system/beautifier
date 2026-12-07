MODULE Beautifier; 	(** Beautifier.Format, RemoveSemicolons, SpaceOps, Beautify * | ^ | name: an Oberon source in a viewer
	(Robert Lichtenberger, 1996) *)

IMPORT Fonts, Objects, Oberon, Out, Texts, TextFrames, Viewers, MenuViewers, Beautifier0;

CONST
	FormatOp = 0; SemicolonsOp = 1; SpacesOp = 2; AllOp = 3;

PROCEDURE MarkedViewer (): TextFrames.Frame;
	VAR v: Viewers.Viewer;
BEGIN
	v := Oberon.MarkedViewer();
	IF (v # NIL) & (v.dsc # NIL) & (v.dsc.next IS TextFrames.Frame) THEN
		RETURN v.dsc.next(TextFrames.Frame)
	ELSE
		RETURN NIL
	END
END MarkedViewer;

PROCEDURE OpenText (fileName: ARRAY OF CHAR; VAR f: TextFrames.Frame);
	VAR menuF: TextFrames.Frame; v: Viewers.Viewer; x, y: INTEGER; t: Texts.Text;
BEGIN
	menuF := TextFrames.NewMenu(fileName, "Edit.Store System.Close");
	t := TextFrames.Text(fileName);
	f := TextFrames.NewText(t, 0);
	Oberon.AllocateUserViewer(0, x, y);
	v := MenuViewers.New(menuF, f, TextFrames.menuH, x, y)
END OpenText;

(* the frame the parameters name: * the marked viewer, ^ the file named by the selection, or a file named after the
	command, which is opened in a viewer; name is the name of its file, the first word of the menu of the viewer *)
PROCEDURE ParseCmdLine (VAR f: TextFrames.Frame; VAR name: ARRAY OF CHAR);
VAR
	beg, end, time: LONGINT;
	s: Texts.Scanner;
	t: Texts.Text;
	v: Viewers.Viewer;
BEGIN
	f := NIL; name[0] := 0X;
	Texts.OpenScanner(s, Oberon.Par.text, Oberon.Par.pos);
	Texts.Scan(s);
	IF (s.class = Texts.Name) OR (s.class = Texts.String) THEN 		(* Called by filename *)
		COPY(s.s, name); OpenText(s.s, f)
	ELSIF (s.class = Texts.Char) & (s.c = "*") THEN 		(* Called by selected viewer *)
		f := MarkedViewer();
		IF f # NIL THEN
			v := Oberon.MarkedViewer();
			IF v.dsc IS TextFrames.Frame THEN
				Texts.OpenScanner(s, v.dsc(TextFrames.Frame).text, 0); Texts.Scan(s);
				IF (s.class = Texts.Name) OR (s.class = Texts.String) THEN COPY(s.s, name) END
			END
		END
	ELSIF (s.class = Texts.Char) & (s.c = "^") THEN 		(* Called by selection *)
		Oberon.GetSelection(t, beg, end, time);
		IF time >= 0 THEN 												(* Selection found *)
			Texts.OpenScanner(s, t, beg); Texts.Scan(s);
			IF (s.class = Texts.Name) OR (s.class = Texts.String) THEN
				COPY(s.s, name); OpenText(s.s, f)
			END
		END
	END
END ParseCmdLine;

(* the work is done on a copy of the text, which then replaces the text of the viewer in one piece; a text from a
	plain file keeps its font, so that Edit.Store writes it as plain text again *)
PROCEDURE Do (op: INTEGER; cmd: ARRAY OF CHAR);
VAR
	f: TextFrames.Frame;
	name, boldName, italicName: ARRAY 64 OF CHAR;
	T: Texts.Text;
	B: Texts.Buffer;
	bold, italic: Objects.Library;
BEGIN
	ParseCmdLine(f, name);
	IF f = NIL THEN
		Out.String("usage: Beautifier."); Out.String(cmd); Out.String(" * | ^ | name"); Out.Ln
	ELSE
		NEW(T); Texts.Open(T, "");
		NEW(B); Texts.OpenBuf(B);
		Texts.Save(f.text, 0, f.text.len, B); Texts.Append(T, B);
		bold := NIL; italic := NIL;
		IF ((op = FormatOp) OR (op = AllOp)) & ~Beautifier0.PlainFile(name) THEN
			Beautifier0.FontNames(T, boldName, italicName);
			IF boldName # "" THEN bold := Fonts.This(boldName); italic := Fonts.This(italicName) END
		END;
		IF op = FormatOp THEN Beautifier0.Format(T, bold, italic)
		ELSIF op = SemicolonsOp THEN Beautifier0.RemoveSemicolons(T)
		ELSIF op = SpacesOp THEN Beautifier0.SpaceOps(T)
		ELSE Beautifier0.Beautify(T, bold, italic)
		END;
		Texts.Save(T, 0, T.len, B); Texts.Replace(f.text, 0, f.text.len, B)
	END
END Do;

(** indentation, comments in italic and exported names in bold *)
PROCEDURE Format*;
BEGIN Do(FormatOp, "Format")
END Format;

(** semicolons before END, ELSE, ELSIF and UNTIL removed *)
PROCEDURE RemoveSemicolons*;
BEGIN Do(SemicolonsOp, "RemoveSemicolons")
END RemoveSemicolons;

(** blanks around operators and before formal parameter lists, runs of blanks removed *)
PROCEDURE SpaceOps*;
BEGIN Do(SpacesOp, "SpaceOps")
END SpaceOps;

(** Format, RemoveSemicolons and the blanks SpaceOps adds; runs of blanks stay *)
PROCEDURE Beautify*;
BEGIN Do(AllOp, "Beautify")
END Beautify;

END Beautifier.
