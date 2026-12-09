test_that('Julia executable provenance rejects empty aliases before hashing', {
 p <- tempfile();file.create(p);on.exit(unlink(p),add=TRUE)
 expect_false(nlrFlow:::.nl_sciml_executable_ok(p))
 expect_error(nlrFlow:::.nl_sciml_assert_executable(p),'WindowsApps alias')
 writeBin(as.raw(1:4),p)
 expect_true(nlrFlow:::.nl_sciml_executable_ok(p))
 expect_false(nlrFlow:::.nl_sciml_executable_ok(paste0(p,'missing')))
})
