# beautifier

The Beautifier of Robert Lichtenberger (1996) for [polpo](https://github.com/polpo-system/polpo):
Oberon sources made uniform. It sets the indentation by tabs, removes semicolons that are not
needed, puts blanks around operators and before formal parameter lists, and in an Oberon text
writes comments in italic and exported names in bold. It works in the console on files and in the
desktop on viewers; a plain-text source stays plain text.

```
portia.Install beautifier            the console commands
portia.Install beautifier-desktop    the desktop commands
```

## Using

In the console the commands change the files named and keep the old ones as `name.Bak`:

    beautifier.Format name...            indentation; in an Oberon text also the fonts
    beautifier.RemoveSemicolons name...  semicolons before END, ELSE, ELSIF and UNTIL
    beautifier.SpaceOps name...          blanks around operators and before parameter lists,
                                         runs of blanks inside lines removed
    beautifier.Beautify name...          Format, RemoveSemicolons and the blanks SpaceOps adds
    beautifier.Help

In the desktop the same commands take the marked viewer (`*`), the file named by the selection
(`^`) or a file named after the command, which opens in a viewer; `Edit.Store` writes it back:

    Beautifier.Format *
    Beautifier.Beautify Test.Mod

The indentation follows the keywords and the style guide of the Johannes Kepler University Linz:
the declarations and statements of a procedure one tab in, its PROCEDURE, BEGIN and END not. The
commands do not parse; give them sources that compile, and keep a copy. `tools/Beautifier.Tool`
lists the commands, and `share/Beautifier.Text` is the author's description.

## What is here

    src/Beautifier0.Mod        the work on a text (Files and Texts0 only)
    src/beautifier.Mod         the console commands
    src/Beautifier.Mod         the desktop commands
    share/Beautifier.Text      the author's description of 1996, as plain text
    tools/Beautifier.Tool
    test/BeautifierTest.Mod, BeautifierDesktopTest.Mod
    v4/                        the module, its description and its tool text as they came, Oberon V4
                               texts

The first commit has the three files as they are in the Oberon V4 sources of `oberon-oberonv4`
(directories `Linux` and `Common`); the second has the module and the description as plain text,
without the notes on the declarations that the module carries in balloon elements (they stay in
`v4/Beautifier.Mod`). It compiles with all eight of polpo's compilers.

## Changes for polpo

- The work on a text moved into Beautifier0, so that the console commands of `beautifier` can use
  it; `Beautifier` keeps the desktop commands Format, RemoveSemicolons, SpaceOps and Beautify.
  They work on a copy of the viewer's text and put it back in one piece.
- FoldProc is gone: it folded procedures with the fold elements of Oberon V4, which polpo does not
  have.
- A source from a plain-text file gets no bold or italic font.
- Readers and scanners open as they did in Oberon V4: a position beyond the end of a text is its
  end, and a scanner reads its first character when it scans. The readers of polpo's Texts0 read
  the text again from its start there, and its scanners read their first character at once:
  Format never ended on a text ending in a line end, and the indentation went wrong.
- A VAR at the start of the declarations indents the variables after it, as CONST and TYPE do;
  they stayed at the left edge in a module without IMPORT, CONST or TYPE before them.
- RemoveSemicolons removes the semicolon after the last statement of a module, as the description
  shows, and keeps the ones that end declarations.
- Constants in single quotes are passed over: in `'"'` the double quote was taken for the start of
  a string, which hid an END, and RemoveSemicolons then took a semicolon that was needed.
- The flags of SpaceOps start empty; they were read before they were set.

Beautify does what the code of 1996 did: the work of Format, RemoveSemicolons and SpaceOps except
the removal of runs of blanks, which would close up comments set apart by blanks. Each of these
changes is a commit of its own. Beautified, 45 of polpo's sources compile to the same objects as
before, and x86, ARMv7 and m68k make the same texts of them.

## Tests

    BeautifierTest.Run          18 checks: small sources formatted (the example of the
                                description among them), semicolons removed, blanks added, the
                                fonts of a comment and an exported name, the console commands on
                                a plain file and on an Oberon text
    BeautifierDesktopTest.Run   2 checks: Beautifier loads, Format without a selection

## License

Robert Lichtenberger published the Beautifier with Oberon V4 without terms of its own; its code
is in `src/Beautifier0.Mod` and `src/Beautifier.Mod`. The files written for polpo
(`src/beautifier.Mod`, `tools/`, `test/`, this README) are under the GNU General Public License,
version 3 (`LICENSE`).
