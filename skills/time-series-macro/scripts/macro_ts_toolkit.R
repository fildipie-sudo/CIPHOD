# macro_ts_toolkit.R: R mirror of the macro time-series pipeline
# Input: macro_q.csv (date, gdp, infl, rate, spread, unemp, y, x1, x2, shock, z, state)
#        panel_regions.csv (id, year, y, x, y1, y2, y3)
suppressPackageStartupMessages({
  library(data.table); library(forecast); library(urca); library(vars); library(svars)
  library(ARDL); library(lpirfs); library(plm); library(MSwM); library(strucchange)
})
d  <- fread("data/clean/macro_q.csv")
ts_q <- function(v) ts(v, start = c(year(d$date[1]), quarter(d$date[1])), frequency = 4)
y <- ts_q(d$y)

# 1. Unit roots --------------------------------------------------------------------
summary(ur.df(y, type = "trend", selectlags = "AIC"))
summary(ur.ers(y, type = "DF-GLS", model = "trend", lag.max = 8))
summary(ur.pp(y, type = "Z-tau", model = "trend", lags = "short"))
summary(ur.kpss(y, type = "tau", lags = "short"))
summary(ur.za(y, model = "both", lag = 4))
summary(ur.df(diff(y), type = "drift", selectlags = "AIC"))       # confirm I(1)
bp <- breakpoints(diff(y) ~ 1, h = 0.15); summary(bp)               # Bai-Perron

# 2. ARIMA / SARIMA ------------------------------------------------------------
fit <- auto.arima(y, stepwise = FALSE, approximation = FALSE)
checkresiduals(fit)                                                 # Ljung-Box + plots
fc  <- forecast(fit, h = 8); autoplot(fc)
cv  <- tsCV(y, function(x, h) forecast(Arima(x, order = arimaorder(fit)[1:3]), h = h), h = 1)
sqrt(mean(cv^2, na.rm = TRUE))                                      # rolling-origin RMSE

# 3. Johansen + VECM -------------------------------------------------------------
Y3 <- d[, .(y, x1, x2)]
K  <- VARselect(Y3, lag.max = 8, type = "const")$selection["SC(n)"]
jo <- ca.jo(Y3, type = "trace", ecdet = "const", K = max(2, K), spec = "transitory")
summary(jo)
vecm <- cajorls(jo, r = 1); vecm$beta; summary(vecm$rlm)
blrtest(jo, H = matrix(c(1, -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1), 4, 3), r = 1)  # beta_y = -beta_x1
var_lev <- vec2var(jo, r = 1)                                       # VECM in VAR form for IRFs

# 4. ARDL bounds test ------------------------------------------------------------
ardl_fit <- auto_ardl(y ~ x1 + x2, data = as.data.frame(d), max_order = 4, selection = "AIC")$best_model
bounds_f_test(ardl_fit, case = 3)
bounds_t_test(ardl_fit, case = 3)
multipliers(ardl_fit)                                               # long-run coefficients
uecm(ardl_fit)                                                      # unrestricted ECM

# 5. VAR / SVAR ------------------------------------------------------------------
Y <- d[, .(gdp, infl, rate, spread)]
p <- VARselect(Y, lag.max = 8, type = "const")$selection["HQ(n)"]
v <- VAR(Y, p = p, type = "const")
roots(v); serial.test(v, lags.pt = 12); normality.test(v)
causality(v, cause = "rate")
ir <- irf(v, impulse = "rate", response = c("gdp", "infl"), n.ahead = 20,
          ortho = TRUE, boot = TRUE, runs = 1000, ci = 0.68); plot(ir)
fevd(v, n.ahead = 20)
# Short-run AB SVAR: NA = free parameter
Amat <- diag(4); Amat[lower.tri(Amat)] <- NA
sv <- SVAR(v, Amat = Amat, Bmat = NULL, estmethod = "direct")
# Long-run Blanchard-Quah
bq <- BQ(VAR(d[, .(dgdp = c(NA, diff(gdp)), unemp)][-1], p = 4)); summary(bq)
# Statistical identification and historical decomposition (svars)
sv_cv <- id.chol(v)                                    # or id.cv / id.ngml / id.dc
hd_gdp <- hd(sv_cv, series = 1); plot(hd_gdp)
# Sign restrictions: bsvarSIGNs (Bayesian) - specify sign matrix per shock

# 6. Local projections ------------------------------------------------------------
endog <- as.data.frame(d[, .(gdp, infl, rate)])
lp  <- lp_lin(endog, lags_endog_lin = 4, trend = 0, shock_type = 1,
              confint = 1.645, hor = 16); plot(lp)
lpi <- lp_lin_iv(endog_data = as.data.frame(d[, .(gdp, infl)]),
                 shock = as.data.frame(d[, .(rate)]), instrum = as.data.frame(d[, .(z)]),
                 use_twosls = TRUE, lags_endog_lin = 4, trend = 0, confint = 1.645, hor = 16)
plot(lpi)
lpn <- lp_nl(endog, lags_endog_lin = 4, lags_endog_nl = 4, trend = 0, shock_type = 1,
             confint = 1.645, hor = 16, switching = d$state, lag_switching = TRUE,
             use_logistic = FALSE, use_hp = FALSE)
plot(lpn)

# 7. Panel: CIPS, Panel VAR ------------------------------------------------------
pdat <- pdata.frame(fread("data/clean/panel_regions.csv"), index = c("id", "year"))
cipstest(pdat$y, lags = 2, type = "trend")
pcdtest(plm(y ~ x, data = pdat, model = "within"))                  # Pesaran CD
library(panelvar)
pv <- pvargmm(dependent_vars = c("y1", "y2", "y3"), lags = 2, transformation = "fod",
              data = as.data.frame(pdat), panel_identifier = c("id", "year"),
              steps = "twostep", system_instruments = FALSE,
              max_instr_dependent_vars = 4, collapse = TRUE)
summary(pv); stability(pv); plot(oirf(pv, n.ahead = 10))

# 8. Markov-switching --------------------------------------------------------
g  <- 400 * diff(log(d$gdp))
ms <- msmFit(lm(g ~ 1), k = 2, sw = c(TRUE, TRUE), p = 1)
summary(ms); plotProb(ms, which = 1)

# 9. Forecast comparison ------------------------------------------------------
e_ar <- tsCV(ts_q(g), function(x, h) forecast(Arima(x, order = c(2, 0, 0)), h = h), h = 1)
e_rw <- tsCV(ts_q(g), rwf, h = 1)
ok <- complete.cases(e_ar, e_rw)
dm.test(e_ar[ok], e_rw[ok], h = 1, power = 2, alternative = "two.sided")
