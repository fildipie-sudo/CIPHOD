# covar_srisk.R: Delta-CoVaR (Adrian-Brunnermeier 2016), MES and SRISK (Brownlees-Engle 2017)
# Input: banks.csv  -> date, firm, ret (weekly equity/asset returns), mcap, debt (book liabilities)
#        system.csv -> date, sys_ret (system/market return)
#        state.csv  -> date + lagged state variables (vix, liq_spread, d_tbill, d_term, d_credit, mkt)
suppressPackageStartupMessages({ library(quantreg); library(data.table) })
banks <- fread("data/banks.csv"); sys <- fread("data/system.csv"); st <- fread("data/state.csv")
q <- 0.05
M <- setdiff(names(st), "date")
st[, (M) := lapply(.SD, shift), .SDcols = M]            # lag state variables one period
d <- na.omit(merge(merge(banks, sys, by = "date"), st, by = "date"))
fm <- function(lhs, rhs) as.formula(paste(lhs, "~", paste(rhs, collapse = " + ")))

# --- 1. Delta-CoVaR ----------------------------------------------------------
covar <- d[, {
  # firm VaR at q and median, conditional on state variables
  r_q  <- rq(fm("ret", M), tau = q,   data = .SD)
  r_50 <- rq(fm("ret", M), tau = 0.5, data = .SD)
  VaR_q <- fitted(r_q); VaR_50 <- fitted(r_50)
  # system return conditional on firm return and states
  s_q  <- rq(fm("sys_ret", c("ret", M)), tau = q, data = .SD)
  beta <- coef(s_q)["ret"]
  se   <- summary(s_q, se = "boot", R = 500)$coefficients["ret", "Std. Error"]
  .(date = date, beta_q = beta, beta_se = se,
    dCoVaR = beta * (VaR_q - VaR_50))
}, by = firm]
print(covar[, .(mean_dCoVaR = mean(dCoVaR), beta_q = first(beta_q), se = first(beta_se)),
            by = firm][order(mean_dCoVaR)])

# --- 2. MES (static, 5% worst market days in a rolling window) --------------
mes <- d[, .(date, firm, ret, sys_ret)][order(firm, date)]
mes[, MES := frollapply(seq_len(.N), 260, function(ix) {
  s <- sys_ret[ix]; -mean(ret[ix][s <= quantile(s, 0.05)])
}, align = "right"), by = firm]
# For daily data: use 260 obs; for weekly data adjust window and LRMES mapping below

# --- 3. SRISK --------------------------------------------------------------
k <- 0.08                                               # prudential ratio (V-Lab Europe ~0.055)
latest <- merge(mes[!is.na(MES), .SD[.N], by = firm][, .(firm, date, MES)],
                banks, by = c("firm", "date"))
latest[, LRMES := 1 - exp(-18 * MES)]                   # Acharya-Engle-Richardson (daily MES)
latest[, SRISK := k * debt - (1 - k) * mcap * (1 - LRMES)]
latest[, SRISK_pos := pmax(SRISK, 0)]
latest[, SRISK_share := SRISK_pos / sum(SRISK_pos)]
latest[, LVG := (debt + mcap) / mcap]
print(latest[order(-SRISK), .(firm, MES, LRMES, LVG, SRISK, SRISK_share)])
fwrite(latest, "output/srisk_latest.csv"); fwrite(covar, "output/dcovar.csv")
# Dynamic LRMES via GJR-DCC simulation (Brownlees-Engle): simulate 126-day paths with
# rmgarch::dccsim, LRMES = -E[firm cum. return | market cum. return < -40%].
