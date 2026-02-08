SRC      := DRAFT.md
OUT      := TMS.pdf
BIB      := references.bib
CSL      := chicago-author-date.csl
ENGINE   := xelatex

FIGDIR   := figures
FIGSRC   := $(wildcard $(FIGDIR)/fig*.tex)
FIGPDF   := $(FIGSRC:.tex=.pdf)

PANDOC_OPTS := --citeproc \
               --pdf-engine=$(ENGINE) \
               -V geometry:margin=1in \
               -V colorlinks=true \
               -V linkcolor=blue \
               -V citecolor=blue \
               -V urlcolor=blue

# ── Main document ──
$(OUT): $(SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(SRC) $(PANDOC_OPTS) -o $@

# ── Figures (standalone TikZ → PDF) ──
$(FIGDIR)/%.pdf: $(FIGDIR)/%.tex $(FIGDIR)/tms-common.tex
	cd $(FIGDIR) && $(ENGINE) -interaction=nonstopmode $(<F) && \
	rm -f $(*F).aux $(*F).log

figures: $(FIGPDF)

# ── Alternate outputs ──
html: $(SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(SRC) --citeproc --standalone --mathjax -o TMS.html

docx: $(SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(SRC) --citeproc -o TMS.docx

clean:
	rm -f TMS.pdf TMS.html TMS.docx
	rm -f $(FIGDIR)/*.pdf $(FIGDIR)/*.aux $(FIGDIR)/*.log

.PHONY: html docx clean figures
