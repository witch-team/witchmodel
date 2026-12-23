#-------------------------------------------------------------------------------
# WITCH 6.0-ScenarioMIP - tools/globiom/globiom2025.R
# GLOBIOM 2025
# Interpolate values according to a CO2 tax path
# try to improve speed, and filesize
# Rscript tools/globiom/globiom2025.R -i results_ssp2_ctax.gdx -d data_witch17 \
#                                     -o globiom.gdx
#-------------------------------------------------------------------------------

library(witchtools)

# Packages
require_package(c("data.table", "RSQLite", "stringr", "docopt", "here"))
require_gdxtools()
igdx(dirname(Sys.which("gams")))

# Usage
doc <- "Usage:
globiom2025.R [-i <gdx>] [-d <data_path>] [-o <gdx>] [-s scenario]

Options:
-i <gdx>       gdx containing cluprice
-d <data_path> directory containing witch data (ex: ../data_witch17)
-s <scenario>  scenario={ssp1_lussp1,ssp2_lussp2,ssp3_lussp3}
-o <gdx>       GDX output file for WITCH"
opts <- docopt(doc)

# Read command parameters
if (is.null(opts[["i"]])) {
  cluprice_gdx <- here("results_ssp2_bau.gdx")
} else {
  cluprice_gdx <- as.character(opts["i"])
}

if (is.null(opts[["d"]])) {
  data_path <- "data_witch17"
} else {
  data_path <- as.character(opts["d"])
}

if (is.null(opts[["s"]])) {
  scen <- "ssp2_lussp2"
} else {
  scen <- tolower(as.character(opts["s"]))
}

if (is.null(opts[["o"]])) {
  finalgdx <- NULL
} else {
  finalgdx <- as.character(opts["o"])
}

# Load globiom LUT
sqldb <- dbConnect(SQLite(),
                   dbname = here(data_path, "data_globiom2025.sqlite"))
# Instantiate gdx
clupricegdx <- gdx(cluprice_gdx)

# Load emi_sys parameter
emi_sys <- setDT(clupricegdx["emi_sys"])
names(emi_sys) <- c("sys", "t", "n", "value")

# Load carbon price for the land-use sector
clupricegdx <- gdx(cluprice_gdx)
cluprice <- setDT(clupricegdx["cluprice"])
names(cluprice) <- c("t", "n", "cprice")

# Fill missing indices with NA [GAMS don't extract them from GDX]
time_inc <- readLines(file.path(data_path, "time.inc"))
start_time <- (grep("set t", time_inc)[1] + 1)
end_time <- (grep(";", time_inc)[1] - 1)
time_inc <- time_inc[start_time:end_time]
allt <- time_inc
alln <- readLines(file.path(data_path, "n.inc"))
comb <- setDT(expand.grid(t = allt, n = alln))
cluprice <- cluprice[comb, , on = c("t", "n")]

# Load GHG price [USD2005/tCe]
query <- paste0("SELECT * FROM ghg_price")
ghg_price <- setDT(DBI::dbGetQuery(sqldb, query))
setnames(ghg_price, "value", "ghg_price")

# Ensure cluprice is in the range
min_co2 <- ghg_price[, .(min_cprice = min(ghg_price)), by = "t"]
cluprice <- merge(cluprice, min_co2, by = "t")
max_co2 <- ghg_price[, .(max_cprice = max(ghg_price)), by = "t"]
cluprice <- merge(cluprice, max_co2, by = "t")
cluprice[is.na(cprice) | cprice < min_cprice, cprice := min_cprice]
cluprice[cprice > max_cprice, cprice := max_cprice]
cluprice[, c("min_cprice", "max_cprice") := NULL]

# Return interpolated values in the LUT
get_lut <- function(table_name, var_col = NULL) {

  # Some variables are zero for ssp3
  if (scen == "ssp3_lussp3" &
      table_name %in% c("co2_afolu_agr_crp",
                        "co2_afolu_agr_pas",
                        "co2_afolu_agr_sil",
                        "co2_afolu_agr_bch",
                        "cdr_lu_agf",
                        "cdr_lu_bch",
                        "cdr_lu_scm_crp",
                        "cdr_lu_scm_grs")) {
    
    # Extract variable from the database
    query <- paste0("SELECT * FROM ", table_name, ' WHERE "scenario"== :x')
    dd <- setDT(DBI::dbGetQuery(sqldb, query, params = list(x = "ssp2_lussp2")))
    dd[, value := 0]
    dd[, scenario := NULL]
    
  } else {
    
    # Extract variable from the database
    query <- paste0("SELECT * FROM ", table_name, ' WHERE "scenario"== :x')
    dd <- setDT(DBI::dbGetQuery(sqldb, query, params = list(x = scen)))
    dd[, scenario := NULL]
    
  }
  
  # Merge reference ghg_price and cluprice
  dd <- merge(dd, ghg_price, by = c("t", "ghg_class"))
  dd <- merge(dd, cluprice, by = c("t", "n"))

  # Split between 0 and non-0 ghg_price (historical versus projection)
  dd[, class0 := length(unique(ghg_price)), by = c("wbio_class", "t", "n")]
  dd0 <- dd[class0 == 1]
  dd1 <- dd[class0 > 1]

  # Interpolate value
  dd0 <- dd0[, .(value = value[1]), by = c("wbio_class", "t", "n")]

  # Interpolate value
  dd1 <- dd1[, .(value = ifelse(.N == 1,
                                value,
                                approx(x = ghg_price,
                                y = value,
                                xout = cprice[1],
                                rule = 2)$y)),
             by = c("wbio_class", "t", "n")]

  dd2 <- rbindlist(list(dd0,dd1))

  # add variable column
  if (!is.null(var_col)) {
    dd2[[var_col]] <- table_name
  }

  return(dd2)

}

# Collect parameters
params <- list()

# parameter biomass_max(wbio_class,t,n)
# Max woody biomass production per class - GLOBIOM [Twh]
params <- c(params, list(biomass_max = get_lut("wbio_max")))

# parameter emi_gb(e_gb,wbio_class,t,n) 'Emission - GLOBIOM [GtCeq/yr]';
emi_vars <- c("co2_afolu_gb",
              "co2_afolu_gb_pos",
              "co2_afolu_gb_neg",
              "co2_afolu_agr_crp",
              "co2_afolu_agr_pas",
              "co2_afolu_agr_sil",
              "co2_afolu_agr_bch",
              "co2_afolu_def",
              "co2_afolu_aff",
              "co2_afolu_fmg",
              "co2_afolu_olu",
              "co2_afolu_oth",
              "n2o_afolu_gb",
              "n2o_agr_manu",
              "n2o_agr_soil",
              "n2o_bio",
              "n2o_lnd_gbrn",
              "ch4_afolu_gb",
              "ch4_agr_rice",
              "ch4_agr_manu",
              "ch4_agr_entf",
              "ch4_bio",
              "ch4_lnd_gbrn",
              "cdr_lu_gb",
              "cdr_lu_agf",
              "cdr_lu_bch",
              "cdr_lu_fmg",
              "cdr_lu_raf",
              "cdr_lu_olu",
              "cdr_lu_scm_crp",
              "cdr_lu_scm_grs")
qemi_gb <- lapply(emi_vars, get_lut, var_col = "e_gb")
qemi_gb <- rbindlist(qemi_gb)


setcolorder(qemi_gb, c("e_gb", "wbio_class", "t", "n"))

params <- c(params, list(qemi_gb = qemi_gb))

# parameter avoided_co2_afolu_def(wbio_class,t,n)
# Avoided Deforestation - GLOBIOM [GtCeq/yr]
avoided_co2_afolu_def <- get_lut("co2_afolu_def_avoided")

params <- c(params, list(avoided_co2_afolu_def = avoided_co2_afolu_def))

# Close database
dbDisconnect(sqldb)

if (!is.null(finalgdx)) {
  # Write GDX with parameters
  invisible(write.gdx(finalgdx, params = params))
}
