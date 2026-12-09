x <- 0:10
nl_decision(x, 10 - 8*exp(-.3*x), product_price=2, input_cost=.7)
x <- c(0,40,80,120)
yy <- cbind(dry=c(2,3,3.2,3.1),wet=c(2,4,6,7))
nl_decision(x, yy, 300, 8, weights=c(dry=.4,wet=.6),
            objective="lower_tail", tail_prob=.2)
nl_decision(x, yy, product_price=c(250,350), input_cost=c(7,9),
            feasible=x<=80, min_yield=3, min_probability=.9,
            objective="minimax_regret")
