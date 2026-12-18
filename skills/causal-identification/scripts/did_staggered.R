# did_staggered.R: heterogeneity-robust staggered DiD battery
# Panel: id year y gvar (first treated year, 0 = never) x1 x2 (pre-period) cl
suppressPackageStartupMessages({
  library(did); library(fixest); library(didimputation); library(did2s)
  library(DIDmultiplegtDYN); library(HonestDiD); library(haven); library(dplyr)
})
df <- read_dta("data/clean/panel.dta") |>
  mutate(D = as.integer(gvar > 0 & year >= gvar),
         rel = ifelse(gvar > 0, year - gvar, -Inf),   # -Inf = never treated
         cohort_sa = ifelse(gvar > 0, gvar, 10000))   # sunab: never-treated outside window
W <- 5

# 0. TWFE benchmark -------------------------------------------------------------
twfe <- feols(y ~ D | id + year, df, cluster = ~cl)

# 1. Callaway-Sant'Anna --------------------------------------------------------
cs <- att_gt(yname = "y", tname = "year", idname = "id", gname = "gvar",
             xformla = ~ x1 + x2, data = df, control_group = "notyettreated",
             est_method = "dr", base_period = "universal", clustervars = "cl",
             anticipation = 0)
aggte(cs, type = "simple")
aggte(cs, type = "group")
cs_es <- aggte(cs, type = "dynamic", min_e = -W, max_e = W, na.rm = TRUE)
ggdid(cs_es)

# 2. Sun-Abraham -----------------------------------------------------------------
sa <- feols(y ~ sunab(cohort_sa, year, ref.p = -1) | id + year, df, cluster = ~cl)
iplot(sa); summary(sa, agg = "att")

# 3. Borusyak-Jaravel-Spiess ---------------------------------------------------
df_bjs <- df |> mutate(gvar_bjs = ifelse(gvar == 0, 0, gvar))
bjs <- did_imputation(df_bjs, yname = "y", gname = "gvar_bjs", tname = "year",
                      idname = "id", horizon = 0:W, pretrends = -W:-1, cluster_var = "cl")

# 4. Gardner two-stage ---------------------------------------------------------
g2s <- did2s(df, yname = "y", first_stage = ~ 0 | id + year,
             second_stage = ~ i(rel, ref = c(-1, -Inf)), treatment = "D",
             cluster_var = "cl")

# 5. de Chaisemartin-D'Haultfoeuille -------------------------------------------
dcdh <- did_multiplegt_dyn(df = as.data.frame(df), outcome = "y", group = "id",
                           time = "year", treatment = "D", effects = W,
                           placebo = W - 1, cluster = "cl")

# 6. HonestDiD (relative magnitudes) on Sun-Abraham event study ---------------
b  <- coef(sa); V <- vcov(sa)
keep <- grepl("year::", names(b))
rels <- as.numeric(sub(".*year::", "", names(b)[keep]))
win  <- rels >= -W & rels <= W
b <- b[keep][win]; V <- V[keep, keep][win, win]
ord <- order(rels[win]); b <- b[ord]; V <- V[ord, ord]
npre <- sum(sort(rels[win]) < 0); npost <- length(b) - npre
rm_res <- createSensitivityResults_relativeMagnitudes(
  betahat = b, sigma = V, numPrePeriods = npre, numPostPeriods = npost,
  Mbarvec = seq(0.5, 2, by = 0.5))
orig <- constructOriginalCS(betahat = b, sigma = V, numPrePeriods = npre, numPostPeriods = npost)
createSensitivityPlot_relativeMagnitudes(rm_res, orig)
sd_res <- createSensitivityResults(betahat = b, sigma = V, numPrePeriods = npre,
                                   numPostPeriods = npost, Mvec = seq(0, 0.02, by = 0.005))

# 7. Comparison figure ---------------------------------------------------------
es <- bind_rows(
  tibble(est = "CS", e = cs_es$egt, b = cs_es$att.egt, se = cs_es$se.egt),
  tibble(est = "SA", e = sort(rels[win]), b = b, se = sqrt(diag(V))))
library(ggplot2)
ggplot(es, aes(e, b, colour = est)) +
  geom_point(position = position_dodge(.4)) +
  geom_errorbar(aes(ymin = b - 1.96 * se, ymax = b + 1.96 * se), width = .2,
                position = position_dodge(.4)) +
  geom_hline(yintercept = 0) + geom_vline(xintercept = -0.5, linetype = 2) +
  labs(x = "Periods since treatment", y = "ATT", colour = NULL) + theme_minimal()
ggsave("output/es_compare.png", width = 7, height = 4.5, dpi = 300)
