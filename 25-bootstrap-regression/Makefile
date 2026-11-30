# Quarto note: one self-contained HTML (results and math embedded), rendered locally;
# CI does not run R or Quarto. The two long Monte Carlos are precomputed by
# simulations/size.R and simulations/refinement.R (run them from simulations/),
# and the note only reads their CSVs.

NAME := $(notdir $(CURDIR))

.PHONY: all clean
all: $(NAME).html

$(NAME).html: index.qmd style.css simulations/size.csv simulations/refinement.csv
	quarto render index.qmd
	cp index.html $(NAME).html

clean:
	rm -rf index.html index_files index_cache $(NAME).html
