# var_es_engine.R: rolling out-of-sample 1-day VaR / ES for a single return series
# Methods: HS, age-weighted HS, Hull-White (EWMA), FHS (GJR-GARCH), delta-normal,
#          GARCH-t family (sGARCH / eGARCH / gjrGARCH), HAR-RV (optional, needs RV)
# Usage: Rscript var_es_engine.R returns.csv  (columns: date, ret [log returns])
suppressPackageStartupMessages({
  library(rugarch); library(xts); library(PerformanceAnalytics); library(data.table)
})
args  <- commandArgs(trailingOnly = TRUE)
dt    <- fread(if (length(args)) args[1] else "data/returns.csv")
r     <- xts(dt$ret, as.Date(dt$date)); colnames(r) <- "ret"
alpha <- c(0.01, 0.025)
W     <- 1000          # estimation window
refit <- 25            # GARCH refit frequency
n     <- NROW(r); oos <- (W + 1):n

# --- 0. Stylised facts --------------------------------------------------------
print(table.Stats(r)); print(Box.test(r^2, lag = 20, type = "Ljung-Box"))

# --- helpers ------------------------------------------------------------------
hs_var_es <- function(x, a, w = NULL) {
  if (is.null(w)) w <- rep(1 / length(x), length(x))
  o <- order(x); xs <- x[o]; cw <- cumsum(w[o])
  q <- xs[which(cw >= a)[1]]
  c(VaR = -q, ES = -sum(xs[xs <= q] * w[o][xs <= q]) / sum(w[o][xs <= q]))
}
ewma_sigma <- function(x, lambda = 0.94) {
  s2 <- numeric(length(x) + 1); s2[1] <- var(x)
  for (t in seq_along(x)) s2[t + 1] <- lambda * s2[t] + (1 - lambda) * x[t]^2
  sqrt(s2)   # s2[t] = variance for day t using info to t-1; last = forecast
}

# --- 1. Non-parametric & delta-normal (rolling) -------------------------------
res <- rbindlist(lapply(oos, function(t) {
  x <- as.numeric(r[(t - W):(t - 1)])
  aw <- 0.98^((W - 1):0); aw <- aw / sum(aw)                     # age weights
  s  <- ewma_sigma(x); xhw <- x * s[W + 1] / s[1:W]               # Hull-White
  rbindlist(lapply(alpha, function(a) data.table(
    t = t, alpha = a,
    method = c("HS", "AgeHS", "HullWhite", "DeltaNormal"),
    VaR = c(hs_var_es(x, a)[1], hs_var_es(x, a, aw)[1], hs_var_es(xhw, a)[1],
            -(mean(x) + sd(x) * qnorm(a))),
    ES  = c(hs_var_es(x, a)[2], hs_var_es(x, a, aw)[2], hs_var_es(xhw, a)[2],
            -(mean(x) - sd(x) * dnorm(qnorm(a)) / a)))))
}))

# --- 2. GARCH family with Student-t / skew-t (ugarchroll) ---------------------
garch_roll <- function(model, dist = "sstd") {
  spec <- ugarchspec(variance.model = list(model = model, garchOrder = c(1, 1)),
                     mean.model = list(armaOrder = c(1, 0)), distribution.model = dist)
  roll <- ugarchroll(spec, r, n.start = W, refit.every = refit, refit.window = "moving",
                     window.size = W, solver = "hybrid", calculate.VaR = FALSE, keep.coef = TRUE)
  if (!is.null(roll@model$noncidx)) roll <- resume(roll, solver = "gosolnp")
  d <- as.data.frame(roll)       # Mu, Sigma, Skew, Shape, Shew, Realized
  rbindlist(lapply(alpha, function(a) {
    q  <- qdist(dist, a, mu = 0, sigma = 1, skew = d$Skew, shape = d$Shape)
    # ES of standardized innovation by numerical integration of the quantile function
    es <- sapply(seq_len(nrow(d)), function(i) integrate(function(p)
      qdist(dist, p, 0, 1, skew = d$Skew[i], shape = d$Shape[i]), 0, a)$value / a)
    data.table(t = oos, alpha = a, method = paste0(model, "-", dist),
               VaR = -(d$Mu + d$Sigma * q), ES = -(d$Mu + d$Sigma * es),
               z = (d$Realized - d$Mu) / d$Sigma, sigma = d$Sigma, mu = d$Mu)
  }))
}
g <- rbindlist(lapply(c("sGARCH", "eGARCH", "gjrGARCH"), garch_roll), fill = TRUE)

# --- 3. FHS: GJR-GARCH filtered residuals, empirical quantile -----------------
fhs <- g[method == "gjrGARCH-sstd"][, {
  # rolling empirical quantile of past standardized residuals (window W, ex-ante)
  a  <- alpha                                     # group value inside by = alpha
  zq <- frollapply(shift(z), W, function(v) quantile(v, a), align = "right")
  .(t = t, VaR = -(mu + sigma * zq))
}, by = alpha]
fhs[, `:=`(method = "FHS", ES = NA_real_)]   # first W OOS days are NA (residual history burn-in)

# --- 4. Combine & save --------------------------------------------------------
all <- rbindlist(list(res, g[, .(t, alpha, method, VaR, ES)], fhs[, .(t, alpha, method, VaR, ES)]),
                 use.names = TRUE)
all[, `:=`(date = index(r)[t], ret = as.numeric(r)[t])]
all[, hit := as.integer(ret < -VaR)]
fwrite(all, "output/var_forecasts.csv")
print(all[, .(exceed = sum(hit, na.rm = TRUE), expected = .N * alpha[1], rate = mean(hit, na.rm = TRUE)),
          by = .(method, alpha)])

# --- 5. HAR-RV (if daily realized variance rv available in input) -------------
if ("rv" %in% names(dt)) {
  rv <- dt$rv
  har <- data.table(y = shift(rv, -1), d = rv, w = frollmean(rv, 5), m = frollmean(rv, 22))
  fit <- lm(log(y) ~ log(d) + log(w) + log(m), data = har)
  print(lmtest::coeftest(fit, vcov = sandwich::NeweyWest(fit, lag = 22)))
}
