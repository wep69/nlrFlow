nl_sciml_info()
subset(nl_sciml_info(), block == 69)
subset(nl_sciml_info(), grepl("design|control", role, ignore.case = TRUE))
