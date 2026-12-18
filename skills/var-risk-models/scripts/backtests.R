# backtests.R: VaR / ES backtest battery for forecasts produced by var_es_engine.R
# Input: output/var_forecasts.csv (date, method, alpha, VaR, ES, ret) - VaR/ES positive losses
suppressPackageStartupMessages({ library(data.table); library(rugarch) })
fc <- fread("output/var_forecasts.csv")[!is.na(VaR)]

kupiec <- function(hit, a) {
  T <- length(hit); x <- sum(hit); p <- x / T
  lr <- -2 * ((T - x) * log(1 - a) + x * log(a)) +
         2 * ((T - x) * log(1 - p + (p == 1)) + x * log(p + (p == 0)))
  c(x = x, expected = T * a, LR_uc = lr, p_uc = 1 - pchisq(lr, 1),
    p_binom = binom.test(x, T, a)$p.value)
}
christoffersen <- function(hit, a) {
  h0 <- head(hit, -1); h1 <- tail(hit, -1)
  n00 <- sum(h0 == 0 & h1 == 0); n01 <- sum(h0 == 0 & h1 == 1)
  n10 <- sum(h0 == 1 & h1 == 0); n11 <- sum(h0 == 1 & h1 == 1)
  p01 <- n01 / (n00 + n01); p11 <- ifelse(n10 + n11 > 0, n11 / (n10 + n11), 0)
  p <- (n01 + n11) / (n00 + n01 + n10 + n11)
  ll <- function(n, q) ifelse(n > 0, n * log(q), 0)
  lr_ind <- -2 * (ll(n00 + n10, 1 - p) + ll(n01 + n11, p)) +
             2 * (ll(n00, 1 - p01) + ll(n01, p01) + ll(n10, 1 - p11) + ll(n11, p11))
  lr_cc <- kupiec(hit, a)["LR_uc"] + lr_ind
  c(LR_ind = lr_ind, p_ind = 1 - pchisq(lr_ind, 1),
    LR_cc = unname(lr_cc), p_cc = unname(1 - pchisq(lr_cc, 2)))
}
dq_test <- function(hit, VaR, a, K = 4) {           # Engle-Manganelli (2004)
  H <- hit - a; T <- length(H)
  X <- cbind(1, sapply(1:K, function(l) c(rep(0, l), head(H, -l))), VaR)[(K + 1):T, ]
  y <- H[(K + 1):T]
  b <- solve(crossprod(X), crossprod(X, y))
  dq <- drop(t(b) %*% crossprod(X) %*% b) / (a * (1 - a))
  c(DQ = dq, p_DQ = 1 - pchisq(dq, ncol(X)))
}
traffic_light <- function(hit) {                    # last 250 days, 99% VaR
  x <- sum(tail(hit, 250))
  zone <- if (x <= 4) "green" else if (x <= 9) "yellow" else "red"
  plus <- c(0, 0, 0, 0, 0, .40, .50, .65, .75, .85, 1)[min(x, 10) + 1]
  list(exc250 = x, zone = zone, multiplier = 3 + plus)
}
acerbi_z2 <- function(ret, VaR, ES, a) {            # 0 under H0; < 0 => ES too low
  I <- ret < -VaR
  sum(ret * I / ES) / (length(ret) * a) + 1
}
tick_loss <- function(ret, VaR, a) mean((a - (ret < -VaR)) * (ret + VaR))

out <- fc[order(date), {
  hit <- as.integer(ret < -VaR); a <- alpha[1]
  res <- c(as.list(kupiec(hit, a)), as.list(christoffersen(hit, a)),
           as.list(dq_test(hit, VaR, a)), tick = tick_loss(ret, VaR, a),
           Z2 = if (all(!is.na(ES))) acerbi_z2(ret, VaR, ES, a) else NA_real_)
  tl <- if (abs(a - 0.01) < 1e-9) traffic_light(hit) else
    list(exc250 = NA_real_, zone = NA_character_, multiplier = NA_real_)
  c(res, tl)
}, by = .(method, alpha)]
print(out); fwrite(out, "output/backtest_table.csv")

# Cross-check with rugarch implementations for one model
m <- fc[method == "gjrGARCH-sstd" & alpha == 0.01][order(date)]
if (nrow(m)) {
  print(VaRTest(0.01, m$ret, -m$VaR))          # rugarch expects VaR as a (negative) quantile
  print(VaRDurTest(0.01, m$ret, -m$VaR))
  print(ESTest(0.01, m$ret, -m$ES, -m$VaR, boot = TRUE))
}

# Comparative backtest: Diebold-Mariano on tick loss between two models
dm_tick <- function(m1, m2, a) {
  A <- fc[method == m1 & alpha == a][order(date)]; B <- fc[method == m2 & alpha == a][order(date)]
  AB <- merge(A, B, by = "date")
  d  <- (a - (AB$ret.x < -AB$VaR.x)) * (AB$ret.x + AB$VaR.x) -
        (a - (AB$ret.y < -AB$VaR.y)) * (AB$ret.y + AB$VaR.y)
  fit <- lm(d ~ 1)
  tstat <- coef(fit) / sqrt(sandwich::NeweyWest(fit, lag = 5))
  c(mean_diff = mean(d), t_DM = drop(tstat), p = 2 * pnorm(-abs(drop(tstat))))
}
print(dm_tick("HS", "gjrGARCH-sstd", 0.01))
# Model Confidence Set over all models: MCS::MCSprocedure(Loss = loss_matrix, alpha = 0.1)
