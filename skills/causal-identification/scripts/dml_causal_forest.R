# dml_causal_forest.R: DoubleML (PLR / IRM) and grf causal forest with CATE validation
# y outcome, d treatment (binary for IRM/forest), x1..xp controls, cl cluster
suppressPackageStartupMessages({
  library(DoubleML); library(mlr3); library(mlr3learners); library(grf)
  library(data.table); library(haven)
})
lgr::get_logger("mlr3")$set_threshold("warn")
set.seed(20261218)
df <- as.data.table(read_dta("data/clean/analysis.dta"))
xcols <- grep("^x", names(df), value = TRUE)

# 1. PLR with random forest and lasso nuisances ----------------------------------
dml_data <- DoubleMLData$new(df, y_col = "y", d_cols = "d", x_cols = xcols)
plr_rf <- DoubleMLPLR$new(dml_data,
  ml_l = lrn("regr.ranger", num.trees = 500, min.node.size = 5),
  ml_m = lrn("regr.ranger", num.trees = 500, min.node.size = 5),
  n_folds = 5, n_rep = 5)
plr_rf$fit(); plr_rf$summary()
plr_lasso <- DoubleMLPLR$new(dml_data, ml_l = lrn("regr.cv_glmnet", s = "lambda.min"),
                             ml_m = lrn("regr.cv_glmnet", s = "lambda.min"), n_folds = 5)
plr_lasso$fit(); plr_lasso$summary()
# Clustered: DoubleMLClusterData$new(df, y_col="y", d_cols="d", x_cols=xcols, cluster_cols="cl")

# 2. IRM: ATE and ATTE with trimmed propensity --------------------------------
irm <- DoubleMLIRM$new(dml_data, ml_g = lrn("regr.ranger"),
                       ml_m = lrn("classif.ranger", predict_type = "prob"),
                       score = "ATE", trimming_threshold = 0.01, n_folds = 5)
irm$fit(store_predictions = TRUE); irm$summary()
hist(irm$predictions$ml_m[, 1, 1], main = "Propensity overlap")   # check overlap

# 3. Causal forest --------------------------------------------------------------
X <- as.matrix(df[, ..xcols]); Y <- df$y; W <- df$d
Y.hat <- predict(regression_forest(X, Y, clusters = df$cl))$predictions
W.hat <- predict(regression_forest(X, W, clusters = df$cl))$predictions
cf <- causal_forest(X, Y, W, Y.hat = Y.hat, W.hat = W.hat,
                    clusters = df$cl, num.trees = 4000, tune.parameters = "all")
average_treatment_effect(cf, target.sample = "all")
average_treatment_effect(cf, target.sample = "treated")
average_treatment_effect(cf, target.sample = "overlap")
test_calibration(cf)                              # differential forest prediction
best_linear_projection(cf, X[, xcols[1:3]])       # pre-specified moderators
vi <- variable_importance(cf); xcols[order(-vi)][1:10]

# 4. RATE with sample split (train priorities on A, evaluate on B) -----------
idx <- sample(nrow(df), nrow(df) / 2)
cf_a <- causal_forest(X[idx, ], Y[idx], W[idx])
cf_b <- causal_forest(X[-idx, ], Y[-idx], W[-idx])
prio <- predict(cf_a, X[-idx, ])$predictions
rate <- rank_average_treatment_effect(cf_b, prio, target = "AUTOC")
rate; plot(rate)

# 5. GATES by predicted CATE quintile ---------------------------------------
tau_hat <- predict(cf)$predictions               # out-of-bag
q <- cut(tau_hat, quantile(tau_hat, 0:5 / 5), include.lowest = TRUE, labels = 1:5)
gates <- t(sapply(levels(q), function(k)
  average_treatment_effect(cf, subset = q == k)))
gates
