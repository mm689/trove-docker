#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)

package.list <- "package-list.r"
if ("--lambda" %in% args) {
  package.list <- "package-list.lambda.r"
}
source(package.list)

# Dated Posit Package Manager snapshot of CRAN, so package versions are reproducible.
# Bump the date (keeping it at least ~2 weeks old) to pick up newer package versions.
cran.snapshot <- "2026-11-20"

# On Ubuntu, Posit serves prebuilt Linux binaries, which avoids compiling packages from source
# (slow, and noisy enough to overflow CI logs). Elsewhere (e.g. the AL2023 lambda image), use source.
os.release <- if (file.exists("/etc/os-release")) readLines("/etc/os-release") else character(0)
os.field <- function(name) sub(paste0("^", name, "="), "", grep(paste0("^", name, "="), os.release, value = TRUE))
cran.repo <- if (identical(os.field("ID"), "ubuntu")) {
  sprintf("https://packagemanager.posit.co/cran/__linux__/%s/%s", os.field("VERSION_CODENAME"), cran.snapshot)
} else {
  sprintf("https://packagemanager.posit.co/cran/%s", cran.snapshot)
}
# Posit only serves binaries to clients that identify their R version and platform.
options(HTTPUserAgent = sprintf(
  "R/%s R (%s)", getRversion(),
  paste(getRversion(), R.version["platform"], R.version["arch"], R.version["os"])
))
cat("Installing from", cran.repo, "\n")

cat("\nAttempting to load all R packages...\n")

missing.packages <- list.of.packages[! vapply(
  list.of.packages,
  require,
  quietly = TRUE,
  character.only = TRUE,
  FUN.VALUE = logical(1)
)]

if (length(missing.packages) == 0) {
  cat("All packages loaded successfully.\n")

} else if ("--validate" %in% args) {
  cat("The following packages failed to load:\n")
  print(missing.packages)
  quit(status = 1)

} else {
  cat("At least one package failed to load. Installing missing packages:\n")
  print(missing.packages)
  install.packages(missing.packages, repos = cran.repo)

  cat("\nStatus: all packages installed. Loading them for verification...\n")
  for (package in list.of.packages) {
    library(package, character.only = TRUE)
  }
}
