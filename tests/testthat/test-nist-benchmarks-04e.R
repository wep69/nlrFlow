fixture04e <- function(name) utils::read.csv(system.file('benchmarks','04E',name,package='nlrFlow',mustWork=TRUE),stringsAsFactors=FALSE)
test_that('NIST fixtures preserve original counts and explicit Rat43 df discrepancy', {
 c0 <- fixture04e('nist_cases.csv'); d <- fixture04e('nist_observations.csv'); p <- fixture04e('nist_parameters.csv')
 expect_equal(nrow(c0),6L); expect_equal(nrow(d),93L); expect_equal(c0$n-c0$p,c0$df)
 expect_equal(c0$ascii_df[c0$case=='Rat43'],9L);expect_equal(c0$df[c0$case=='Rat43'],11L)
 for(i in seq_len(nrow(c0))) {expect_equal(sum(d$case==c0$case[i]),c0$n[i]);expect_equal(sum(p$case==c0$case[i]),c0$p[i])}
})
test_that('transcribed certified coefficients reproduce NIST RSS', {
 c0<-fixture04e('nist_cases.csv');d<-fixture04e('nist_observations.csv');p<-fixture04e('nist_parameters.csv')
 for(i in seq_len(nrow(c0))) {
  x<-d$x[d$case==c0$case[i]];y<-d$y[d$case==c0$case[i]];b<-p[p$case==c0$case[i],]
  env<-list2env(c(list(x=x),as.list(stats::setNames(b$certified,b$parameter))),parent=baseenv())
  pred<-eval(parse(text=c0$rhs[i]),env);expect_equal(sum((y-pred)^2),c0$rss[i],tolerance=1e-8)
 }
})
test_that('near-start NIST Michaelis-Menten registry fit matches reference', {
 d<-subset(fixture04e('nist_observations.csv'),case=='Misra1d',select=c(x,y));rownames(d)<-NULL
 f<-nl_fit(data=d,model='michaelis_menten',response='y',predictor='x',start=list(Vmax=450,Km=1/.0003),engine='nls')
 p<-coef(f);expect_equal(unname(p),c(437.36970754,1/.00030227324449),tolerance=1e-4)
 expect_equal(sum(residuals(f)^2),.056419295283,tolerance=1e-6)
})
test_that('near-start logistic NIST fit and inflection match reference', {
 d<-subset(fixture04e('nist_observations.csv'),case=='Rat42',select=c(x,y));rownames(d)<-NULL
 f<-nl_fit(data=d,model='logistic',response='y',predictor='x',start=list(Asym=75,xmid=2.5/.07,scal=1/.07),engine='nls')
 expect_equal(sum(residuals(f)^2),8.0565229338,tolerance=1e-6)
 z<-nl_derive(f,quantities='growth_exact');expect_equal(z$summary$estimate[match('inflection_exact',z$summary$quantity)],2.6180768402/.067359200066,tolerance=1e-4)
})
test_that('synthetic reference plateau and ED50 are finite and distinct', {
 r<-fixture04e('04E_synthetic_reference.csv');d<-fixture04e('synthetic_observations.csv')
 expect_equal(nrow(d),120L);expect_equal(nrow(r),2L);expect_true(all(is.finite(r$rss)&r$rss>0));expect_equal(r$estimand_name,c('breakpoint','ED50'))
})
