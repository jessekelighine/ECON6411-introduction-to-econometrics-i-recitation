# Figure for main.tex (about 5 seconds)

.PHONY: all clean
all: time-series.pdf

time-series.pdf: simulation.R
	Rscript simulation.R

clean:
	rm -f time-series.pdf
