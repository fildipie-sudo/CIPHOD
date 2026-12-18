# iv_weak_instruments.R: 2SLS with weak-instrument diagnostics and robust inference
# Data: y outcome, x endogenous, z1 z2 instruments, w1-w3 controls, fe, cl
suppressPackageStartupMessages({
  library(fixest); library(ivmodel); library(modelsummary); library(haven)
})
df <- read_dta("data/clean/analysis.dta")

# 1. OLS, first stage, reduced form, 2SLS (fixest) ------------------------------
ols <- feols(y ~ x + w1 + w2 + w3 | fe, df, cluster = ~cl)
iv  <- feols(y ~ w1 + w2 + w3 | fe | x ~ z1, df, cluster = ~cl)
rf  <- feols(y ~ z1 + w1 + w2 + w3 | fe, df, cluster = ~cl)
summary(iv, stage = 1)
fitstat(iv, ~ ivf + ivwald + kpr + cd + wh)   # first-stage F, robust Wald F, KP rk, CD, Wu-Hausman

# 2. Weak-IV robust inference (ivmodel: homoskedastic AR/CLR; partial out FE) ---
d <- demean(as.matrix(df[, c("y", "x", "z1", "z2", "w1", "w2", "w3")]), df$fe)
m <- ivmodel(Y = d[, "y"], D = d[, "x"], Z = d[, "z1", drop = FALSE],
             X = d[, c("w1", "w2", "w3")])
AR.test(m)        # Anderson-Rubin test and CI
CLR(m)            # conditional likelihood ratio (over-identified case)
# Heteroskedastic/clustered AR + tF + effective F in one call:
# library(ivDiag)
# ivDiag(data = df, Y = "y", D = "x", Z = "z1", controls = c("w1","w2","w3"),
#        FE = "fe", cl = "cl", bootstrap = TRUE, nboots = 1000)

# 3. Over-identified: 2SLS vs LIML vs JIVE -----------------------------------
iv2  <- feols(y ~ w1 + w2 + w3 | fe | x ~ z1 + z2, df, cluster = ~cl)
fitstat(iv2, ~ sargan + ivwald)
m2 <- ivmodel(Y = d[, "y"], D = d[, "x"], Z = d[, c("z1", "z2")],
              X = d[, c("w1", "w2", "w3")])
LIML(m2)
# JIVE (Angrist-Imbens-Krueger) via SteinIV
library(SteinIV)
Xmat <- cbind(1, d[, "x"], d[, c("w1", "w2", "w3")])
Zmat <- cbind(1, d[, c("z1", "z2")], d[, c("w1", "w2", "w3")])
jive.est(y = d[, "y"], X = Xmat, Z = Zmat, SE = TRUE)

# 4. Few clusters: wild cluster bootstrap on reduced form ----------------------
# library(fwildclusterboot)
# boottest(feols(y ~ z1 + w1 + w2 + w3 | fe, df), param = "z1", clustid = "cl",
#          B = 9999, type = "webb")

# 5. Table ---------------------------------------------------------------------
modelsummary(list(OLS = ols, `Reduced form` = rf, `2SLS` = iv, `2SLS overid` = iv2),
             coef_map = c(fit_x = "x", x = "x", z1 = "z1"),
             gof_map = c("nobs", "r.squared", "ivf"), stars = c("*" = .1, "**" = .05, "***" = .01),
             output = "output/iv_main.tex")
