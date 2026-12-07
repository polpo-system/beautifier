Beautifier - Oberon sources made uniform (Robert Lichtenberger, 1996)

In the desktop, on the marked viewer (*), on the file named by the selection (^) or on
a file named after the command, which opens in a viewer; Edit.Store writes it back:

  Beautifier.Format *            indentation by tabs, blanks and tabs at line ends
                                 removed, comments in italic and exported names in bold
  Beautifier.RemoveSemicolons *  semicolons before END, ELSE, ELSIF and UNTIL removed
  Beautifier.SpaceOps *          blanks around operators and before formal parameter
                                 lists, runs of blanks inside lines removed
  Beautifier.Beautify *          Format, RemoveSemicolons and the blanks SpaceOps adds;
                                 runs of blanks stay

In the console, on files, which are written back at once (the old one as name.Bak):

  beautifier.Format name...      beautifier.RemoveSemicolons name...
  beautifier.SpaceOps name...    beautifier.Beautify name...
  beautifier.Help

A source from a plain-text file gets no bold or italic font, so that it stays plain text
(Edit.Store keeps a plain file plain while its text has one font). The indentation
follows the keywords and the style guide of the Johannes Kepler University Linz: the
declarations and statements of a procedure one tab in, its PROCEDURE, BEGIN and END
not. Give it sources that compile and keep a copy: the commands do not parse.

Edit.Open Beautifier.Text   the author's description of 1996 (its FoldProc needed the
                            fold elements of Oberon V4, which polpo has not)
