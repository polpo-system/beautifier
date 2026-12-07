MODULE beautifier; 	(** beautifier.Format, RemoveSemicolons, SpaceOps, Beautify name...: Oberon sources in their files *)

IMPORT Files, Fonts, Objects, Texts, Out, Beautifier0;

CONST
	FormatOp = 0; SemicolonsOp = 1; SpacesOp = 2; AllOp = 3;

PROCEDURE Usage (cmd: ARRAY OF CHAR);
BEGIN
	Out.String("usage: beautifier."); Out.String(cmd); Out.String(" name..."); Out.Ln;
	Out.String("  changes each Oberon source named and keeps the old one as name.Bak; beautifier.Help tells more"); Out.Ln
END Usage;

(* each file named after the command: read, changed and written back, plain text as plain text; the bold and italic
	fonts only in an Oberon text *)
PROCEDURE Do (op: INTEGER; cmd: ARRAY OF CHAR);
VAR
	R: Texts.Reader;
	name: ARRAY 256 OF CHAR;
	boldName, italicName: ARRAY 64 OF CHAR;
	T: Texts.Text;
	bold, italic: Objects.Library;
	plain, any: BOOLEAN;
BEGIN
	any := FALSE;
	Texts.OpenArgs(R);
	WHILE Texts.Arg(R, name) DO
		any := TRUE;
		IF Files.Old(name) = NIL THEN
			Out.String(name); Out.String(" not found"); Out.Ln
		ELSE
			plain := Beautifier0.PlainFile(name);
			NEW(T); Texts.Open(T, name);
			bold := NIL; italic := NIL;
			IF ~plain & ((op = FormatOp) OR (op = AllOp)) THEN
				Beautifier0.FontNames(T, boldName, italicName);
				IF boldName # "" THEN bold := Fonts.This(boldName); italic := Fonts.This(italicName) END
			END;
			IF op = FormatOp THEN Beautifier0.Format(T, bold, italic)
			ELSIF op = SemicolonsOp THEN Beautifier0.RemoveSemicolons(T)
			ELSIF op = SpacesOp THEN Beautifier0.SpaceOps(T)
			ELSE Beautifier0.Beautify(T, bold, italic)
			END;
			Texts.StoreFile(name, T, plain);
			Out.String(name); Out.String(" written, the old one is "); Out.String(name); Out.String(".Bak"); Out.Ln
		END
	END;
	IF ~any THEN Usage(cmd) END
END Do;

(** beautifier.Format name...: indentation; in an Oberon text also comments in italic and exported names in bold *)
PROCEDURE Format*;
BEGIN Do(FormatOp, "Format")
END Format;

(** beautifier.RemoveSemicolons name...: semicolons before END, ELSE, ELSIF and UNTIL removed *)
PROCEDURE RemoveSemicolons*;
BEGIN Do(SemicolonsOp, "RemoveSemicolons")
END RemoveSemicolons;

(** beautifier.SpaceOps name...: blanks around operators and before formal parameter lists, runs of blanks removed *)
PROCEDURE SpaceOps*;
BEGIN Do(SpacesOp, "SpaceOps")
END SpaceOps;

(** beautifier.Beautify name...: Format, RemoveSemicolons and the blanks SpaceOps adds; runs of blanks stay *)
PROCEDURE Beautify*;
BEGIN Do(AllOp, "Beautify")
END Beautify;

PROCEDURE Help*;
BEGIN
	Out.String("beautifier: Oberon sources made uniform (the Beautifier of Robert Lichtenberger, 1996)"); Out.Ln;
	Out.Ln;
	Out.String("  beautifier.Format name...            indentation by tabs, blanks and tabs at line ends removed;"); Out.Ln;
	Out.String("                                       in an Oberon text also comments in italic and exported"); Out.Ln;
	Out.String("                                       names in bold"); Out.Ln;
	Out.String("  beautifier.RemoveSemicolons name...  semicolons before END, ELSE, ELSIF and UNTIL removed"); Out.Ln;
	Out.String("  beautifier.SpaceOps name...          blanks around operators and before formal parameter"); Out.Ln;
	Out.String("                                       lists, runs of blanks inside lines removed"); Out.Ln;
	Out.String("  beautifier.Beautify name...          Format, RemoveSemicolons and the blanks SpaceOps adds;"); Out.Ln;
	Out.String("                                       runs of blanks stay"); Out.Ln;
	Out.Ln;
	Out.String("Each file is written back in place, the old one is kept as name.Bak; a plain-text file stays"); Out.Ln;
	Out.String("plain text. Give it sources that compile: the commands follow the keywords and do not parse."); Out.Ln;
	Out.String("Example: beautifier.Beautify Test.Mod. In the desktop: Beautifier.Format * | ^ | name."); Out.Ln
END Help;

END beautifier.
