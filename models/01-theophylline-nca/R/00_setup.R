# =============================================================================
# 00_setup.R — install the packages this project needs
# Run this ONCE. After that you never need to run it again on this computer.
# =============================================================================

install.packages(c(  # download and install these packages from CRAN
  "tidyverse",  # data handling (dplyr, tidyr, readr) and plotting (ggplot2)
  "PKNCA",      # non-compartmental analysis (NCA)
  "knitr"       # nice tables in the Quarto report
))

# Check that everything loads. If any line errors, read the message:
# it usually names a missing package you can install the same way.
library(tidyverse)  # switch on the tidyverse for this session
library(PKNCA)      # switch on PKNCA
library(knitr)      # switch on knitr

cat("All packages installed and loading correctly.\n")  # print a success message
