ARCH_SRC := tms-architecture.md
ARCH_OUT := TMS.pdf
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

all: $(ARCH_OUT)

# ── White paper ──
$(ARCH_OUT): $(ARCH_SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(ARCH_SRC) $(PANDOC_OPTS) -o $@

# ── Figures (standalone TikZ → PDF) ──
$(FIGDIR)/%.pdf: $(FIGDIR)/%.tex $(FIGDIR)/tms-common.tex
	cd $(FIGDIR) && $(ENGINE) -interaction=nonstopmode $(<F) && \
		rm -f $(*F).aux $(*F).log

figures: $(FIGPDF)

# ── Alternate outputs ──
TMS.html: $(ARCH_SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(ARCH_SRC) --citeproc --standalone --mathjax -o $@

TMS.docx: $(ARCH_SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(ARCH_SRC) --citeproc -o $@

html: TMS.html
docx: TMS.docx

clean:
	rm -f TMS.pdf TMS.html TMS.docx
	rm -f $(FIGDIR)/*.pdf $(FIGDIR)/*.aux $(FIGDIR)/*.log

.PHONY: all html docx clean figures
