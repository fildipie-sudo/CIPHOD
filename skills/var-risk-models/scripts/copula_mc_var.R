# copula_mc_var.R: portfolio VaR/ES via GARCH marginals + copula Monte Carlo, and DCC-GARCH
# Input: returns_multi.csv with date + one column per asset (log returns); weights below
suppressPackageStartupMessages({
  library(rugarch); library(rmgarch); library(copula); library(data.table); library(xts)
})
set.seed(20261218)
dt <- fread("data/returns_multi.csv")
R  <- xts(as.matrix(dt[, -1]), as.Date(dt$date)); k <- ncol(R)
w  <- rep(1 / k, k)                      # portfolio weights
alpha <- c(0.01, 0.025); Nsim <- 100000

# --- 1. Marginals: AR(1)-GJR-GARCH(1,1)-t ------------------------------------
uspec <- ugarchspec(variance.model = list(model = "gjrGARCH", garchOrder = c(1, 1)),
                    mean.model = list(armaOrder = c(1, 0)), distribution.model = "std")
fits <- lapply(seq_len(k), function(i) ugarchfit(uspec, R[, i], solver = "hybrid"))
Z    <- sapply(fits, function(f) as.numeric(residuals(f, standardize = TRUE)))
nu   <- sapply(fits, function(f) coef(f)["shape"])
fc   <- lapply(fits, ugarchforecast, n.ahead = 1)
mu1  <- sapply(fc, function(f) as.numeric(fitted(f)))
sig1 <- sapply(fc, function(f) as.numeric(sigma(f)))

# --- 2. PIT: parametric standardized-t CDF (or pobs(Z) semi-parametric) -------
U <- sapply(seq_len(k), function(i) pdist("std", Z[, i], 0, 1, shape = nu[i]))
U <- pmin(pmax(U, 1e-6), 1 - 1e-6)

# --- 3. Fit copulas and compare ----------------------------------------------
cops <- list(
  gaussian = normalCopula(dim = k, dispstr = "un"),
  t        = tCopula(dim = k, dispstr = "un", df = 6),
  clayton  = claytonCopula(2, dim = k))
cfits <- lapply(cops, function(cp) fitCopula(cp, U, method = "ml"))
ic <- sapply(cfits, function(f) c(logLik = logLik(f), AIC = AIC(f), BIC = BIC(f)))
print(ic)
print(sapply(cfits, function(f) lambda(f@copula)))   # tail dependence coefficients
# Goodness of fit (slow; parametric bootstrap): gofCopula(cops$t, U, N = 200)

# --- 4. Simulate portfolio P&L, VaR/ES per copula ----------------------------
sim_var <- function(cop) {
  Us <- rCopula(Nsim, cop)
  Zs <- sapply(seq_len(k), function(i) qdist("std", Us[, i], 0, 1, shape = nu[i]))
  Rs <- sweep(sweep(Zs, 2, sig1, `*`), 2, mu1, `+`)
  P  <- as.numeric((exp(Rs) - 1) %*% w)          # simple-return portfolio P&L
  t(sapply(alpha, function(a) {
    q <- quantile(P, a)
    c(alpha = a, VaR = -q, ES = -mean(P[P <= q]))
  }))
}
mc <- rbindlist(lapply(names(cfits), function(nm)
  data.table(copula = nm, sim_var(cfits[[nm]]@copula))))
print(mc)

# --- 5. DCC-GARCH (aDCC, multivariate t) and parametric portfolio VaR ---------
dspec <- dccspec(multispec(replicate(k, uspec)), dccOrder = c(1, 1),
                 model = "aDCC", distribution = "mvt")
dfit  <- dccfit(dspec, data = R)
dfc   <- dccforecast(dfit, n.ahead = 1)
H1    <- rcov(dfc)[[1]][, , 1]; m1 <- as.numeric(fitted(dfc))
sp    <- sqrt(drop(t(w) %*% H1 %*% w)); mp <- sum(w * m1)
shape <- coef(dfit)["[Joint]mshape"]
print(data.table(alpha = alpha,
  VaR_DCC_t = -(mp + sp * qt(alpha, shape) * sqrt((shape - 2) / shape))))
# Component VaR (Euler, normal approximation): contributions sum to total
cvar <- w * (H1 %*% w) / sp * qnorm(1 - alpha[1]); print(cvar)
plot(rcor(dfit)[1, 2, ], type = "l", main = "aDCC correlation, asset 1-2")
