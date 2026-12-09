# Identify available growth models and parameter names.
subset(nl_models(),category=="growth",select=c(model,parameters))
# Select fertilizer-response model candidates.
subset(nl_models(),category=="fertility")
# Inspect physiological response equations.
subset(nl_models(),category=="physiology",select=c(model,equation))
