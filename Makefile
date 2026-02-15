ARCH_SRC := tms-architecture.md
ARCH_OUT := TMS.pdf
DISC_SRC := tms-discovery.md
DISC_OUT := TMS-discovery.pdf
IMPL_SRC := tms-implementation.md
IMPL_OUT := TMS-implementation.pdf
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

all: $(ARCH_OUT) $(DISC_OUT) $(IMPL_OUT)

# ── Main paper ──
$(ARCH_OUT): $(ARCH_SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(ARCH_SRC) $(PANDOC_OPTS) -o $@

# ── Discovery companion ──
$(DISC_OUT): $(DISC_SRC) $(BIB) $(CSL)
	pandoc $(DISC_SRC) $(PANDOC_OPTS) -o $@

# ── Implementation companion ──
$(IMPL_OUT): $(IMPL_SRC) $(BIB) $(CSL)
	pandoc $(IMPL_SRC) $(PANDOC_OPTS) -o $@

# ── Figures (standalone TikZ → PDF) ──
$(FIGDIR)/%.pdf: $(FIGDIR)/%.tex $(FIGDIR)/tms-common.tex
	cd $(FIGDIR) && $(ENGINE) -interaction=nonstopmode $(<F) && \
	rm -f $(*F).aux $(*F).log

figures: $(FIGPDF)

# ── Alternate outputs ──
TMS.html: $(ARCH_SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(ARCH_SRC) --citeproc --standalone --mathjax -o $@

TMS-discovery.html: $(DISC_SRC) $(BIB) $(CSL)
	pandoc $(DISC_SRC) --citeproc --standalone --mathjax -o $@

TMS-implementation.html: $(IMPL_SRC) $(BIB) $(CSL)
	pandoc $(IMPL_SRC) --citeproc --standalone --mathjax -o $@

html: TMS.html TMS-discovery.html TMS-implementation.html

TMS.docx: $(ARCH_SRC) $(BIB) $(CSL) $(FIGPDF)
	pandoc $(ARCH_SRC) --citeproc -o $@

TMS-discovery.docx: $(DISC_SRC) $(BIB) $(CSL)
	pandoc $(DISC_SRC) --citeproc -o $@

TMS-implementation.docx: $(IMPL_SRC) $(BIB) $(CSL)
	pandoc $(IMPL_SRC) --citeproc -o $@

docx: TMS.docx TMS-discovery.docx TMS-implementation.docx

discovery: $(DISC_OUT)
discovery-html: TMS-discovery.html
discovery-docx: TMS-discovery.docx
implementation: $(IMPL_OUT)
implementation-html: TMS-implementation.html
implementation-docx: TMS-implementation.docx

clean:
	rm -f TMS.pdf TMS.html TMS.docx
	rm -f TMS-discovery.pdf TMS-discovery.html TMS-discovery.docx
	rm -f TMS-implementation.pdf TMS-implementation.html TMS-implementation.docx
	rm -f $(FIGDIR)/*.pdf $(FIGDIR)/*.aux $(FIGDIR)/*.log

.PHONY: all html docx discovery discovery-html discovery-docx implementation implementation-html implementation-docx clean figures
