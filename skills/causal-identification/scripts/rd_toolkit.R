# rd_toolkit.R: sharp / fuzzy / geographic RD with validity battery
# y outcome, x running variable (cutoff c), d actual treatment, z1-z3 covariates, cl, seg, dist
suppressPackageStartupMessages({
  library(rdrobust); library(rddensity); library(rdlocrand); library(haven); library(ggplot2)
})
df <- read_dta("data/clean/rd.dta"); c0 <- 0
Z <- c("z1", "z2", "z3")

# 1. Plot + density -----------------------------------------------------------
rdplot(df$y, df$x, c = c0, binselect = "qsmv", p = 1)
dens <- rddensity(X = df$x, c = c0); summary(dens)
rdplotdensity(dens, df$x)

# 2. Sharp RD -----------------------------------------------------------------
s1 <- rdrobust(df$y, df$x, c = c0, p = 1, kernel = "triangular", bwselect = "mserd",
               cluster = df$cl, vce = "hc1")
s2 <- rdrobust(df$y, df$x, c = c0, bwselect = "cerrd", cluster = df$cl)
s3 <- rdrobust(df$y, df$x, c = c0, covs = as.matrix(df[, Z]), cluster = df$cl)
summary(s1)   # report Conventional coef + Robust CI / p-value

# 3. Fuzzy RD -----------------------------------------------------------------
summary(rdrobust(df$d, df$x, c = c0))                      # first-stage jump
f1 <- rdrobust(df$y, df$x, c = c0, fuzzy = df$d, cluster = df$cl); summary(f1)

# 4. Covariate balance ------------------------------------------------------
bal <- do.call(rbind, lapply(Z, function(v) {
  r <- rdrobust(df[[v]], df$x, c = c0)
  data.frame(var = v, tau = r$coef[1], p_rb = r$pv[3], h = r$bws[1, 1])
})); print(bal)

# 5. Bandwidth sensitivity, donut, placebo cutoffs --------------------------
h0 <- s1$bws[1, 1]
sens <- do.call(rbind, lapply(c(.5, .75, 1, 1.25, 1.5, 2), function(m) {
  r <- rdrobust(df$y, df$x, c = c0, h = h0 * m)
  data.frame(h = h0 * m, tau = r$coef[1], lo = r$ci[3, 1], hi = r$ci[3, 2])
}))
ggplot(sens, aes(h, tau)) + geom_pointrange(aes(ymin = lo, ymax = hi)) +
  geom_hline(yintercept = 0, linetype = 2) + theme_minimal() +
  labs(x = "Bandwidth", y = "RD estimate (robust 95% CI)")
ggsave("output/rd_bw_sensitivity.png", width = 6, height = 4, dpi = 300)
dn <- abs(df$x - c0) > 0.05 * h0
summary(rdrobust(df$y[dn], df$x[dn], c = c0))                           # donut
L <- df$x < c0; summary(rdrobust(df$y[L], df$x[L], c = median(df$x[L])))   # placebo left
R <- df$x >= c0; summary(rdrobust(df$y[R], df$x[R], c = median(df$x[R])))  # placebo right

# 6. Local randomization -----------------------------------------------------
rdwinselect(df$x, as.matrix(df[, Z]), cutoff = c0, wmin = 0.05, wstep = 0.05, nwindows = 20)
rdrandinf(df$y, df$x, cutoff = c0, wl = -0.2, wr = 0.2, reps = 2000, seed = 1)

# 7. Geographic RD: signed distance with border-segment FE -------------------
seg_fe <- model.matrix(~ factor(seg), df)[, -1]
g1 <- rdrobust(df$y, df$dist, c = 0, covs = seg_fe, cluster = df$seg); summary(g1)
# 2-D boundary RD: library(SpatialRDD) or rdmulti::rdms with boundary points

# 8. Discrete running variable: honest CIs (Kolesar-Rothe) ------------------
# library(RDHonest); RDHonest(y ~ x, data = df, cutoff = c0, M = 0.1)
