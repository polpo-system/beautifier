MODULE Beautifier0; 	(** the Beautifier's work on a text: indentation, fonts, semicolons, spaces (Robert Lichtenberger, 1996) *)

IMPORT Files, Texts := Texts0, Objects := Objects0;

CONST
	Tab = 09X; 	LF = 0DX;
	SK = 0; 			(* Section - Keyword *)
	IK = 1; 			 (* Indent Keyword *)
	IEK = 2; 			(* Indent ending Keyword *)
	IBK = 3; 			(* Indent breaking Keyword *)
	NK = -1; 			(* No keyword -- used when end of text is reached*)
	TwoCharOp = 0; SpcAfterOnly = 1; SpcAllOps = 2;

TYPE
	Keyword = RECORD
		word: ARRAY 10 OF CHAR;
		class: SHORTINT
	END; 

VAR
	w: Texts.Writer;
	b: Texts.Buffer;
	fC, lC: ARRAY 23 OF INTEGER;
	hashT: ARRAY 51 OF Keyword;

(* readers and scanners are opened as in Oberon V4, for which this code was written: a position beyond the end of
	the text is its end (a reader of Texts0 opened there reads the text again from its start), and a scanner reads
	its first character only when it scans (Texts0 reads it at once, which puts Texts.Pos one character further) *)
PROCEDURE OpenReader (VAR r: Texts.Reader; t: Texts.Text; pos: LONGINT); 
BEGIN
	IF pos > t.len THEN pos := t.len END;
	Texts.OpenReader(r, t, pos)
END OpenReader;

PROCEDURE OpenScanner (VAR s: Texts.Scanner; t: Texts.Text; pos: LONGINT); 
BEGIN
	IF pos > t.len THEN pos := t.len END;
	Texts.OpenReader(s, t, pos); s.line := 0; s.class := Texts.Inval; s.nextCh := " "
END OpenScanner;

PROCEDURE Init (VAR k: Keyword; s: ARRAY OF CHAR; class: SHORTINT); 
BEGIN
	COPY(s, k.word);
	k.class := class
END Init;

PROCEDURE passComments (VAR s: Texts.Reader); 
	VAR cmt: INTEGER; ch: CHAR;
BEGIN
	cmt := 1;
	WHILE ~s.eot & (cmt > 0) DO
		Texts.Read(s, ch);
		WHILE ch = "(" DO Texts.Read(s, ch); IF ch = "*" THEN INC(cmt) END END; 	(* Nested comment opening *)
		WHILE ch = "*" DO Texts.Read(s, ch); IF ch = ")" THEN DEC(cmt) END END (* comment closing *)
	END
END passComments;

(* after a ' scanned as a character: the rest of the constant in single quotes, which Texts.Scan does not know (it
	took a double quote in it for the start of a string and the rest of the line for that string) *)
PROCEDURE passQuote (VAR s: Texts.Scanner); 
	VAR ch: CHAR;
BEGIN
	ch := s.nextCh;
	WHILE ~s.eot & (ch # "'") & (ch # LF) DO Texts.Read(s, ch) END;
	s.nextCh := " "
END passQuote;

PROCEDURE passProcHead (VAR s: Texts.Scanner; bText: Texts.Text; VAR noProc: BOOLEAN; VAR procName: ARRAY OF CHAR); 
	VAR ch: CHAR;
BEGIN
	noProc := FALSE;
	Texts.Scan(s);
	(* --- Type-bound procedures can have Receiver *)
	WHILE ~s.eot & (s.class = Texts.Char) & (s.c = Texts.ElemChar) DO Texts.Scan(s) END;
	IF (s.class = Texts.Char) & (s.c = "(") THEN
		REPEAT Texts.Scan(s) UNTIL (s.class = Texts.Char) & (s.c = ")") OR s.eot;
		Texts.Scan(s)
	END;
	WHILE ~s.eot & (s.class = Texts.Char) & (s.c = Texts.ElemChar) DO Texts.Scan(s) END;
	(* --- Check name of procedure *)
	IF s.class # Texts.Name THEN noProc := TRUE; RETURN END;
	COPY(s.s, procName);
	(* --- Formal parameters *)
	OpenScanner(s, bText, Texts.Pos(s) - 1);
	Texts.Read(s, ch);
	WHILE ~s.eot & (ch # ";") DO
		IF ch = "(" THEN
			WHILE ~s.eot & (ch # ")") DO Texts.Read(s, ch) END
		ELSE
			Texts.Read(s, ch)
		END
	END
END passProcHead;

(** the names of the bold and the italic font of the font of the first character of T, as "Oberon10b.Scn.Fnt" for
	"Oberon10.Scn.Fnt"; empty when that character is not in a font *)
PROCEDURE FontNames* (T: Texts.Text; VAR bold, italic: ARRAY OF CHAR); 
VAR
	r: Texts.Reader;
	ch: CHAR;
	i, j, k: INTEGER;
BEGIN
	bold[0] := 0X; italic[0] := 0X;
	OpenReader(r, T, 0);
	Texts.Read(r, ch);
	IF (r.lib # NIL) & Texts.IsCharacterLibrary(r.lib) THEN
		i := 0; WHILE (r.lib.name[i] # 0X) & (r.lib.name[i] # ".") DO INC(i) END;
		IF (r.lib.name[i] = ".") & (i + 1 < LEN(bold)) & (i + 1 < LEN(italic)) THEN
			j := 0; k := 0;
			WHILE r.lib.name[j] # 0X DO
				IF j = i THEN
					IF k < LEN(bold) - 1 THEN bold[k] := "b"; italic[k] := "i"; INC(k) END
				END;
				IF k < LEN(bold) - 1 THEN bold[k] := r.lib.name[j]; italic[k] := r.lib.name[j]; INC(k) END;
				INC(j)
			END;
			bold[k] := 0X; italic[k] := 0X
		END
	END
END FontNames;

(** does the file hold plain text (no Oberon text)? FALSE for a file that is not there *)
PROCEDURE PlainFile* (name: ARRAY OF CHAR): BOOLEAN; 
VAR
	f: Files.File;
	r: Files.Rider;
	ch: CHAR;
BEGIN
	f := Files.Old(name);
	IF f = NIL THEN RETURN FALSE END;
	IF Files.Length(f) = 0 THEN RETURN TRUE END;
	Files.Set(r, f, 0); Files.Read(r, ch);
	RETURN (ch # 0F0X) & (ch # 0F7X) & (ch # 01X)
END PlainFile;

PROCEDURE getKeyword (t: Texts.Text; VAR s: Texts.Scanner; section: BOOLEAN): SHORTINT; 
	VAR i, firstC, lastC: INTEGER; pos: LONGINT; noProc: BOOLEAN; dummy: ARRAY 32 OF CHAR;
BEGIN
	WHILE ~s.eot DO
		Texts.Scan(s);
		IF s.class = Texts.Name THEN
			(* --- hash value calculation *)
			firstC := ORD(s.s[0]) - ORD('A');
			lastC := ORD(s.s[s.len - 1]) - ORD('A');
			IF (firstC >= 0) & (firstC < 23) & (lastC < 23) & (lastC >= 0) THEN
				i := (fC[firstC] + 11 * lC[lastC]) MOD 51;
				IF (i # 17) & (i # 35) & (i # 4) & (hashT[i].word = s.s) THEN
					RETURN hashT[i].class
				ELSIF (i = 35) & (s.nextCh = LF) & (s.s = "VAR") THEN
					RETURN SK 	(* as CONST: inside a section it is IBK, at the start it opens one *)
				ELSIF (i = 4) & (s.s = "BEGIN") THEN
					IF section THEN RETURN IBK ELSE RETURN IK END
				ELSIF (i = 17) THEN
					passProcHead(s, t, noProc, dummy);
					IF ~noProc THEN RETURN hashT[i].class END
				END
			END
		ELSIF (s.class = Texts.Char) THEN
			IF (s.c = "|") THEN RETURN IBK END;
			IF (s.c = "(") & (s.nextCh = "*") THEN Texts.Scan(s); passComments(s) END;
			IF s.c = "'" THEN passQuote(s) END
		END
	END;
	RETURN NK
END getKeyword;

PROCEDURE InsertInd (VAR r: Texts.Reader; VAR s: Texts.Scanner; t: Texts.Text; ind: SHORTINT; decInd: BOOLEAN); 
VAR
	ch, ch2: CHAR;
	lastLF, sPos: LONGINT;
	i: INTEGER;
BEGIN
	FOR i := 1 TO ind DO Texts.Write(w, Tab) END;
	sPos := Texts.Pos(s);
	lastLF := - 1;
	(* --- Trace reader to position of Scanner *)
	WHILE (Texts.Pos(r) + 1 < sPos) & ~r.eot DO
		Texts.Read(r, ch); Texts.Read(r, ch2); IF ~r.eot THEN OpenReader(r, t, Texts.Pos(r) - 1); END;
		IF (ch = LF) & (ch2 # LF) & (ind > 0) THEN
			lastLF := Texts.Pos(r);
			sPos := sPos + ind;
			Texts.Copy(w.buf, b);
			Texts.Insert(t, lastLF, b);
			OpenReader(r, t, lastLF + ind)
		END
	END;
	Texts.OpenBuf(w.buf); 										(* Flush buffer *)
	OpenScanner(s, t, sPos);
	(* --- Check if we have to move the last line one tab position to the left *)
	IF decInd & (lastLF # - 1) THEN
		Texts.Delete(t, lastLF, lastLF + 1);
		OpenScanner(s, t, Texts.Pos(s) - 1);
		OpenReader(r, t, Texts.Pos(r) - 1)
	END
END InsertInd;

PROCEDURE IndentCheck (bText: Texts.Text); 
VAR
	r: Texts.Reader; s: Texts.Scanner; ch: CHAR; ind, i: SHORTINT; pos: LONGINT; section: BOOLEAN; leadStart, trailStart: LONGINT;
BEGIN
	(* --- Kill leading and trailing Tabs/Blanks *)
	pos := 0;
	OpenReader(r, bText, pos);
	Texts.Read(r, ch);
	trailStart := 0;
	WHILE (~r.eot) DO
		IF ch = LF THEN
			leadStart := Texts.Pos(r);
			Texts.Read(r, ch);
			WHILE (ch = " ") OR (ch = Tab) DO Texts.Read(r, ch) END;
			pos := Texts.Pos(r) - 1;
			Texts.Delete(bText, leadStart, pos);
			OpenReader(r, bText, leadStart + 1)
		ELSE
			WHILE (ch # LF) & ~r.eot DO
				IF (ch = " ") OR (ch = Tab) THEN
					IF trailStart = - 1 THEN trailStart := Texts.Pos(r) - 1 END
				ELSE
					trailStart := - 1
				END;
				Texts.Read(r, ch)
			END;
			IF trailStart > - 1 THEN
				pos := Texts.Pos(r) - 1;
				Texts.Delete(bText, trailStart, pos);
				OpenReader(r, bText, trailStart + 1);
				trailStart := - 1
			END
		END
	END;

	(* --- Insert correct tabulation *)
	OpenScanner(s, bText, 0);
	OpenReader(r, bText, 0);
	Texts.Scan(s);
	section := FALSE;
	ind := 0;
	WHILE ~s.eot & (ind >= 0) DO
		i := getKeyword(bText, s, section);
		IF i = IK THEN
			InsertInd(r, s, bText, ind, FALSE);
			INC(ind)
		ELSIF i = IEK THEN
			InsertInd(r, s, bText, ind, TRUE);
			DEC(ind);
			IF ind = 0 THEN section := FALSE END
		ELSIF i = IBK THEN
			InsertInd(r, s, bText, ind, TRUE)
		ELSIF i = SK THEN
			InsertInd(r, s, bText, ind, section);
			IF ~section THEN INC(ind) END;
			section := TRUE
		END
	END
END IndentCheck;

PROCEDURE ChangeFont (bText: Texts.Text; expNamFnt, cmtFnt: Objects.Library); 
VAR
	s: Texts.Scanner; ch: CHAR; oPos, pos: LONGINT; exp: BOOLEAN; noExpLine: INTEGER;
BEGIN
	pos := 0; noExpLine := -1;
	exp := TRUE;
	OpenScanner(s, bText, pos);
	WHILE ~s.eot DO
		Texts.Scan(s);
		oPos := pos;
		pos := Texts.Pos(s);
		IF (s.class = Texts.Char) & (s.c = "(") & (s.nextCh = "*") THEN			(* comment *)
			oPos := pos;
			Texts.Scan(s);
			passComments(s);
			pos := Texts.Pos(s);
			IF cmtFnt # NIL THEN Texts.ChangeLooks(bText, oPos - 2, pos, {0}, cmtFnt, s.col, s.voff) END;
			OpenScanner(s, bText, pos)
		ELSIF (s.class = Texts.Char) & (s.c = "'") THEN
			passQuote(s)
		ELSIF (s.class = Texts.Char) & ((s.c = "=") OR (s.c = ":")) THEN
			noExpLine := s.line;
		ELSIF (s.class = Texts.Char) & (s.c = ";") THEN 
			noExpLine := -1;
		ELSIF (s.class = Texts.Name) THEN
			IF (s.s = "BEGIN") THEN exp := FALSE
			ELSIF (s.s = "PROCEDURE") THEN exp := TRUE
			ELSIF exp & (noExpLine # s.line) & (s.nextCh = " ") THEN				(* probably spaces between name and '*' *)
				Texts.Read(s, ch);
				WHILE ~s.eot & (ch = " ") DO Texts.Read(s, ch) END;
				IF (ch = "*") OR (ch = "-") THEN
					Texts.Delete(bText, pos - 1, Texts.Pos(s) - 1);
					IF expNamFnt # NIL THEN Texts.ChangeLooks(bText, oPos, pos, {0}, expNamFnt, s.col, s.voff) END;
					OpenScanner(s, bText, pos)
				ELSE  											 (* rewind *)
					OpenScanner(s, bText, Texts.Pos(s) - 1)
				END
			ELSIF exp & (noExpLine # s.line) & ((s.nextCh = "*") OR (s.nextCh = "-")) THEN		(* "regular" exported name *)
				IF expNamFnt # NIL THEN Texts.ChangeLooks(bText, oPos - 1, pos, {0}, expNamFnt, s.col, s.voff) END;
				OpenScanner(s, bText, pos)
			END
		END
	END
END ChangeFont;

PROCEDURE RemSemicolons (bText: Texts.Text); 
	VAR s: Texts.Scanner; lastSC, pos: LONGINT; eCount: INTEGER; err, body: BOOLEAN; procName: ARRAY 24 OF CHAR;
	i: INTEGER;
BEGIN
	lastSC := - 1; eCount := 0; body := FALSE;
	OpenScanner(s, bText, 0);
	Texts.Scan(s);
	WHILE ~s.eot DO
		IF (s.class = Texts.Char) THEN
			IF (s.c = ';') THEN
				lastSC := Texts.Pos(s) - 1;
				Texts.Scan(s)
			END
		END;
		IF (s.c = "(") & (s.nextCh = "*") THEN
			Texts.Scan(s);
			passComments(s); Texts.Scan(s)
		END;
		IF (s.class = Texts.Char) & (s.c = "'") THEN passQuote(s) END;

		IF (s.class = Texts.Name) THEN
			(* --- delete semicolons *)
			IF (lastSC # - 1) & ((eCount > 0) OR body) & ((s.s = "END") OR (s.s = "ELSE") OR (s.s = "ELSIF") OR (s.s = "UNTIL")) THEN
				pos := Texts.Pos(s);
				Texts.Delete(bText, lastSC - 1, lastSC);
				OpenScanner(s, bText, pos - 1)
			END;
			IF (s.s = "IF") OR (s.s = "WHILE") OR (s.s = "FOR") OR (s.s = "RECORD") OR (s.s = "WITH") OR (s.s = "LOOP") OR (s.s = "CASE") THEN
				INC(eCount)
			ELSIF (s.s = "END") THEN
				DEC(eCount)
			END;
			IF (s.s = "PROCEDURE") THEN
				passProcHead(s, bText, err, procName);
				IF ~err THEN INC(eCount) END
			END;
			IF (s.s = "BEGIN") & (eCount = 0) THEN body := TRUE END 	(* the statements of the module: its declarations
				end with semicolons that must stay *)
		END;
		lastSC := - 1;
		Texts.Scan(s)
	END
END RemSemicolons;

PROCEDURE ReadOperator (VAR r: Texts.Reader; VAR buf: ARRAY OF CHAR; VAR opFlags: SET); 
	VAR i, cmt: INTEGER; ch, ech: CHAR; opFound: BOOLEAN;
BEGIN
	opFound := FALSE;
	EXCL(opFlags, TwoCharOp); EXCL(opFlags, SpcAfterOnly);

	Texts.Read(r, ch);
	WHILE ~r.eot & ~opFound DO
		(* --- Move buffer content *)
		FOR i := 0 TO 7 DO buf[i] := buf[i + 1] END;
		buf[8] := ch;

		(* --- Leave out comments *)
		WHILE ~r.eot & (ch = "(") DO
			Texts.Read(r, ch);
			IF (ch = "*") THEN
				passComments(r); Texts.Read(r, ch)
			END
		END;

		(* --- Leave out String and Character constants *)
		IF (ch = "'") OR (ch = '"') THEN
			REPEAT
				Texts.Read(r, ech)
			UNTIL r.eot OR (ch = ech)
		END;

		(* --- Check for spcAllOps & Spacing of parameter lists *)
		IF (buf = "PROCEDURE") THEN
			EXCL(opFlags, SpcAllOps)

		END;
		IF (buf[4] = "B") & (buf[5] = "E") & (buf[6] = "G") & (buf[7] = "I") & (buf[8] = "N") THEN INCL(opFlags, SpcAllOps) END;

		(* --- Check for Operators *)
		IF (ch = "<") OR (ch = ">") OR (ch = ":") THEN
			opFound := TRUE;
			INCL(opFlags, TwoCharOp)
		ELSIF (ch = "+") OR ((SpcAllOps IN opFlags) & ((ch = "-") OR (ch = "*")) ) OR (ch = "/") OR (ch = "=") OR (ch = "#") OR (ch = "&") THEN
			opFound := TRUE
		ELSIF (ch = ";") OR (ch = ",") THEN
			opFound := TRUE;
			INCL(opFlags, SpcAfterOnly)
		END;

		Texts.Read(r, ch)
	END;

	IF opFound THEN
		FOR i := 0 TO 7 DO buf[i] := buf[i + 1] END;
		buf[8] := ch;
		IF (TwoCharOp IN opFlags) & (ch = "=") THEN
			FOR i := 0 TO 7 DO buf[i] := buf[i + 1] END;
			Texts.Read(r, ch); buf[8] := ch
		ELSE
			EXCL(opFlags, TwoCharOp);
			IF buf[7] = ":" THEN INCL(opFlags, SpcAfterOnly) END
		END
	END
END ReadOperator;

PROCEDURE InsertSpace (VAR r: Texts.Reader; bText: Texts.Text; pos: LONGINT); 
BEGIN
	Texts.Write(w, " ");
	Texts.Insert(bText, pos, w.buf);
	OpenReader(r, bText, pos)
END InsertSpace; 

PROCEDURE SpaceOperators (bText: Texts.Text); 
	VAR r: Texts.Reader; opFlags: SET; buffer: ARRAY 10 OF CHAR; ch: CHAR; pos: LONGINT;
BEGIN
	OpenReader(r, bText, 0);
	opFlags := {};
	COPY("         ", buffer);
	ReadOperator(r, buffer, opFlags);
	WHILE ~r.eot DO
		pos := Texts.Pos(r);
		IF TwoCharOp IN opFlags THEN
			IF (buffer[8] # " ") THEN InsertSpace(r, bText, pos - 1) END;
			IF (buffer[5] # " ") THEN InsertSpace(r, bText, pos - 3) END
		ELSE
			IF SpcAfterOnly IN opFlags THEN
				IF (buffer[8] # " ") & (buffer[8] # LF) THEN InsertSpace(r, bText, pos - 1) END
			ELSE
				IF (buffer[8] # " ") THEN InsertSpace(r, bText, pos - 1) END;
				IF (buffer[6] # " ") THEN InsertSpace(r, bText, pos - 2) END
			END
		END;
		ReadOperator(r, buffer, opFlags)
	END
END SpaceOperators;

PROCEDURE SpaceFormParms (bText: Texts.Text); 
	VAR s: Texts.Scanner; r: Texts.Reader; ch: CHAR;
BEGIN
	OpenScanner(s, bText, 0);
	Texts.Scan(s);
	WHILE ~s.eot DO
		IF (s.class = Texts.Name) & (s.s = "PROCEDURE") THEN
			OpenReader(r, bText, Texts.Pos(s) - 1);
			Texts.Read(r, ch);
			(* --- Search through the Procedure Heading *)
			WHILE ~r.eot & (ch # ";") DO
				IF (ch = "(") THEN
					(* --- Parameterlist found *)
					OpenReader(r, bText, Texts.Pos(r) - 2);
					Texts.Read(r, ch);
					IF ch # " " THEN
						(* --- Insert space *)
						Texts.Write(w, ' ');
						Texts.Insert(bText, Texts.Pos(r) , w.buf);
						OpenReader(r, bText, Texts.Pos(r))
					END;
					(* --- Search for end of parameterlist *)
					WHILE ~r.eot & (ch # ")") DO Texts.Read(r, ch) END;
					OpenScanner(s, bText, Texts.Pos(s))
				END;
				Texts.Read(r, ch)
			END
		END;
		Texts.Scan(s)
	END
END SpaceFormParms;

PROCEDURE RemSpaces (bText: Texts.Text); 
	VAR r: Texts.Reader; linStart: BOOLEAN; ch, ech: CHAR; start, end: LONGINT;
BEGIN
	linStart := TRUE;
	OpenReader(r, bText, 0);
	Texts.Read(r, ch);
	WHILE ~r.eot DO
		IF ch = LF THEN
			linStart := TRUE
		ELSIF ch # " " THEN
			linStart := FALSE;
			(* --- Pass by comments *)
			WHILE ~r.eot & (ch = "(") DO
				Texts.Read(r, ch);
				IF ch = "*" THEN passComments(r) END
			END;

			(* --- Pass by string & character constants *)
			IF (ch = "'") OR (ch = '"') THEN
				ech := ch;
				REPEAT Texts.Read(r, ch) UNTIL r.eot OR (ch = ech)
			END
		ELSIF ~linStart THEN
			start := Texts.Pos(r);
			REPEAT Texts.Read(r, ch) UNTIL r.eot OR (ch # " ");
			end := Texts.Pos(r);
			IF (end - start) > 1THEN
				Texts.Delete(bText, start, end - 1)
			END;
			OpenReader(r, bText, start)
		END;
		Texts.Read(r, ch)
	END
END RemSpaces;

(** indentation of the whole text, trailing blanks and tabs removed; comments in the italic font and exported names in
	the bold one, each only when it is not NIL *)
PROCEDURE Format* (T: Texts.Text; bold, italic: Objects.Library); 
BEGIN
	ChangeFont(T, bold, italic);
	IndentCheck(T)
END Format;

(** semicolons before END, ELSE, ELSIF and UNTIL removed *)
PROCEDURE RemoveSemicolons* (T: Texts.Text); 
BEGIN
	RemSemicolons(T)
END RemoveSemicolons;

(** blanks around operators and before formal parameter lists, runs of blanks inside lines removed *)
PROCEDURE SpaceOps* (T: Texts.Text); 
BEGIN
	SpaceOperators(T);
	SpaceFormParms(T);
	RemSpaces(T)
END SpaceOps;

(** Format, RemoveSemicolons and the blanks SpaceOps adds; runs of blanks stay, as in the original *)
PROCEDURE Beautify* (T: Texts.Text; bold, italic: Objects.Library); 
BEGIN
	ChangeFont(T, bold, italic);
	IndentCheck(T);
	RemSemicolons(T);
	SpaceOperators(T);
	SpaceFormParms(T)
END Beautify;

PROCEDURE InitHashTable; 
	VAR i: INTEGER;
BEGIN
	(* --- empty the Character Functions *)
	FOR i := 0 TO 22 DO
		fC[i] := 0;
		lC[i] := 0
	END;
	(* --- empty Hash-Table *)
	FOR i := 0 TO 50 DO
		COPY("", hashT[i].word)
	END
	(* --- Set Character Functions *) ;
	fC[1] := 0; 	fC[2] := 1; 	fC[4] := 2; 	fC[5] := 3; 	fC[8] := 4; 	fC[11] := 5; 	fC[15] := 6; 	fC[17] := 7;
	fC[20] := 8; 	fC[21] := 9; 	fC[22] := 10;
	lC[3] := 0; 	lC[4] := 1; 	lC[5] := 2; 	lC[7] := 3; 	lC[11] := 4; 	lC[13] := 5; 	lC[15] := 6; 	lC[17] := 7;
	lC[19] := 8;
	(* --- Put Keywords into hashtable *)
	Init(hashT[1], "UNTIL", IEK);
	Init(hashT[2], "END", IEK);
	Init(hashT[4], "BEGIN", IK); 														(* only if ~section , else BEGIN is IBK *)
	Init(hashT[7], "RECORD", IK);
	Init(hashT[11], "TYPE", SK);
	Init(hashT[12], "CASE", IK);
	Init(hashT[13], "ELSE", IBK);
	Init(hashT[17], "PROCEDURE", SK); 											(* only if not a type definition *)
	Init(hashT[20], "LOOP", IK);
	Init(hashT[21], "WHILE", IK);
	Init(hashT[24], "ELSIF", IBK);
	Init(hashT[26], "IF", IK);
	Init(hashT[29], "FOR", IK);
	Init(hashT[35], "VAR", SK); 															(* only if nextCh = LF *)
	Init(hashT[38], "CONST", SK);
	Init(hashT[41], "IMPORT", SK);
	Init(hashT[43], "WITH", IK);
	Init(hashT[44], "REPEAT", IK)

END InitHashTable;

BEGIN
	Texts.OpenWriter(w);
	NEW(b);
	Texts.OpenBuf(b);
	InitHashTable
END Beautifier0.
