ARCH_SRC := tms-architecture.md
ARCH_OUT := TMS.pdf
ENG_SRC  := tms-engine.md
ENG_OUT  := TMS-engine.pdf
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

all: $(ARCH_OUT) $(ENG_OUT)

# ── Main paper ──
$(ARCH_OUT): $(ARCH_SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(ARCH_SRC) $(PANDOC_OPTS) -o $@

# ── TMS-engine guide ──
$(ENG_OUT): $(ENG_SRC) $(BIB) $(CSL)
	pandoc $(ENG_SRC) $(PANDOC_OPTS) -o $@

# ── Figures (standalone TikZ → PDF) ──
$(FIGDIR)/%.pdf: $(FIGDIR)/%.tex $(FIGDIR)/tms-common.tex
	cd $(FIGDIR) && $(ENGINE) -interaction=nonstopmode $(<F) && \
	rm -f $(*F).aux $(*F).log

figures: $(FIGPDF)

# ── Alternate outputs ──
TMS.html: $(ARCH_SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(ARCH_SRC) --citeproc --standalone --mathjax -o $@

TMS-engine.html: $(ENG_SRC) $(BIB) $(CSL)
	pandoc $(ENG_SRC) --citeproc --standalone --mathjax -o $@

html: TMS.html TMS-engine.html

TMS.docx: $(ARCH_SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(ARCH_SRC) --citeproc -o $@

TMS-engine.docx: $(ENG_SRC) $(BIB) $(CSL)
	pandoc $(ENG_SRC) --citeproc -o $@

docx: TMS.docx TMS-engine.docx

engine: $(ENG_OUT)
engine-html: TMS-engine.html
engine-docx: TMS-engine.docx

clean:
	rm -f TMS.pdf TMS.html TMS.docx
	rm -f TMS-engine.pdf TMS-engine.html TMS-engine.docx
	rm -f $(FIGDIR)/*.pdf $(FIGDIR)/*.aux $(FIGDIR)/*.log

.PHONY: all html docx engine engine-html engine-docx clean figures
