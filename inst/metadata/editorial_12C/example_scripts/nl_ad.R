nl_ad(function(p) (p$a-2)^2 + (p$b+1)^2, list(a=0,b=0))
nl_ad(function(p) (log(p$A)-log(20))^2 + (p$k-.1)^2, list(A=10,k=.05))
nl_ad(function(p) sum((c(1,2,3)-p$a*c(1,2,3)^p$b)^2), list(a=1,b=1))
