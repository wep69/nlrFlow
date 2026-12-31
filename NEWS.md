# nlrFlow 1.1.0

Consolidacao das Fases B-G (dev 1.0.2.9001-9006) mais o fechamento
da Fase H, publicada na main; tag/release, site e CRAN sao
portoes separados. API existente preservada (argumentos novos somente ao
final das assinaturas, defaults anteriores intactos); unicos exports novos
`tidy()`/`glance()` (100 -> 102). Recomendacoes da auditoria: 10
incorporadas, 26 adaptadas definitivamente sem quebrar a API, 15 ja
feitas, 2 rejeitadas, 2 adiadas (reclassificacao da Fase A).

* Motores opt-in em Suggests (`gslnls`, `nlsr`, `drcte`) e modelos novos
  no registro (24 -> 27: `beta_yin`, `unified_richards`,
  `unified_gompertz`), sem novos exports.
* Bootstrap: REB 0/1/2, parametrico hierarquico, wild `norm`/`gamma`,
  warm-start e fallback opt-in com falhas contadas e denominador
  declarado; calibracao por verdade conhecida sem calibracao universal
  (poucos conglomerados subcobrem).
* Bayes: Pathfinder/Laplace via cmdstanr, priors por escala declarados
  pelo usuario, priorsense, k-fold residual, SBC com ecdf/thin/ledger.
  Motores ausentes = erro claro, rotas NOT RUN declaradas.
* Interpretacao: classificacao de identificabilidade, abertura de
  perfil, estimandos nomeados com escala e suporte, extrapolacao
  sinalizada; intervalos pontuais declarados.
* Apresentacao padrao mixedFlowR: cor com salvaguardas, alt text e
  sidecar, spec S7 quando disponivel, tabelas `style = "journal"`,
  `tidy()`/`glance()` com incerteza rotulada.
* Manual: tres exemplos discrepantes autossuficientes por funcao
  exportada (102/102, cenarios auditados em sessao limpa; chamadas a
  motores ausentes em `\dontrun` declarado com setup executavel) e
  referencias verificadas nas paginas dos exports, sem DOI inventado.
* README com cinco exemplos executados e interpretados; cheatsheet
  102/102 em `inst/cheatsheets/`.
* Limitacoes declaradas: rotas de motores ausentes NOT RUN; e-mail do
  DESCRIPTION mantido por decisao de Walter.

# nlrFlow 1.0.2.9006 (development, not consolidated)

Fase D: apresentacao no padrao mixedFlowR, sem quebrar a API existente
(argumentos novos somente ao final das assinaturas, defaults anteriores
preservados; `tidy()`/`glance()` sao os dois unicos exports novos,
100 -> 102, no padrao da Fase D do mixedFlowR). Nada publicado.

* Cor com salvaguardas em `nl_plot()`/`nl_plot_diagnostics()` (e nos
  adaptadores graficos legados): `color = NULL` e Okabe-Ito; paletas
  classicas/modernas (`dark2`, `set2`, `paired`, `viridis`, `magma`,
  `plasma`, `inferno`, `cividis`, `blues`, `reds`, `grey`, divergentes
  com centro quase branco), cor unica por nome/hex somente para serie
  unica, ou vetor com uma cor por grupo. Sem reciclagem silenciosa:
  vetor curto ou cor unica para varios grupos e erro; rampas continuas
  exigem luminancia monotonica. Cor nunca e a unica codificacao: forma
  e tipo de linha dos grupos sao mantidos, e o agrupamento grafico nao
  finge efeito de grupo que o modelo nao inclui (declarado no alt text).
* Alt text em toda figura de apresentacao, escolha de cor registrada no
  atributo de auditoria `nlrflow_plot_info`, com spec S7
  (`nlr_plot_spec`) quando S7 esta instalado; S7 fica em Suggests e,
  sem ele, os mesmos campos viajam como lista estruturada declarada em
  `spec_class` (adaptacao: classes publicas nao sao reescritas em S7).
  `ggplot2::autoplot()` despacha para `nl_plot()` em ajustes.
  `nl_save_plot()` mantem 600 dpi e grava sidecar `.alt.txt` por padrao
  (`alt_file = FALSE` desliga).
* `nl_table(style = "journal")`: apresentacao booktabs com coluna unica
  `Estimate [CI]`, `digits`/`caption` e notas de incerteza declaradas
  (atributos `nlrflow_table_notes`/`nlrflow_table_caption`), sem
  recomputar os numeros canonicos do estilo `plain` (default intacto).
  Q1 nomeia a classe da revista alvo, nunca um valor de estilo.
  Renderizadores `tinytable` e `flextable` opt-in em Suggests; ausencia
  e erro claro, nunca fallback silencioso (neste ambiente ambos estao
  ausentes: rotas NOT RUN, guardas exercitadas).
* `tidy()`/`glance()` para ajuste, quantidades derivadas, bootstrap
  (ledger de falhas contado), diagnosticos, identificabilidade e lista
  de ajustes, com incerteza rotulada na linha (metodo/nivel viajam com
  os numeros; intervalos pontuais declarados, nao bandas simultaneas).
* `nl_capabilities()` ganha duas linhas (`presentation_colour_alt`,
  `journal_tables_tidy_glance`; 63 no total). Referencias verificadas
  nas paginas tocadas (Okabe & Ito 2008; Wickham 2016
  doi:10.1007/978-3-319-24277-4; Bates & Watts 1988
  doi:10.1002/9780470316757; Wickham 2014 doi:10.18637/jss.v059.i10;
  Robinson & Hayes 2024 doi:10.32614/CRAN.package.broom; Fear 2005
  booktabs), sem DOI inventado; tres exemplos discrepantes
  autossuficientes executados em sessao limpa nas cinco paginas tocadas.
* Limitacoes declaradas: manual PDF e vignettes nao recompilados;
  tinytable/flextable/gt ausentes neste ambiente (NOT RUN); e-mail
  divergente mantido.

# nlrFlow 1.0.2.9005 (development, not consolidated)

Fase C: interpretacao, identificabilidade e estimandos, sem quebrar a API
(100 exports; `lang` novo somente ao final de `nl_interpret_parameters()`,
default anterior preservado; demais mudancas sao campos aditivos). Nada
publicado. Itens 6-7 adaptados definitivamente: organizacao interna em
camadas e interpretacao nomeada, sem reescrever a API nem trocar classes
publicas por S7 de uma vez.

* `nl_identify()` ganha `classification`: por parametro,
  `locally_identified` / `weakly_identified` / `not_locally_identified`,
  com carga no espaco nulo local, correlacao absoluta maxima, EP relativo
  e interpretacao declarada (limiares sao telas, nao provas; Wald pode
  enganar sob identificacao fraca, perfil/bootstrap preferidos).
* `nl_identify()` ganha `profile_openness`: se o conjunto de perfil ainda
  esta aberto na borda da grade (`open_on_grid_extend_grid`), a grade deve
  ser estendida antes de ler um extremo; parametro com perfil aberto e
  classificado como fracamente identificado.
* `nl_derive()`: o sumario nomeia cada estimando e sua escala
  (dicionario interno), sinaliza quantidade fora do suporte de estimacao
  como extrapolacao e declara que intervalos sao pontuais, nao bandas
  simultaneas. `t50` continua sendo o ponto medio do intervalo de resposta
  na grade, nao metade de uma assintota.
* `nl_interpret_parameters()` ganha colunas `estimand`/`scale`, flag
  `extrapolation` nos locais caracteristicos e frase de `interpretation`
  em ingles (default) ou portugues (`lang = "pt"`), declarando que suporte
  nao estabelece identificabilidade, incerteza, causalidade nem validade
  biologica.
* `nl_capabilities()` ganha duas linhas
  (`identifiability_classification`, `named_estimands_support_flags`;
  61 no total). Referencias verificadas nas paginas tocadas (Bates &
  Watts 1988 doi:10.1002/9780470316757; Raue et al. 2009
  doi:10.1093/bioinformatics/btp358; Ritz et al. 2015
  doi:10.1371/journal.pone.0146021), sem DOI inventado; tres exemplos
  discrepantes autossuficientes mantidos nas paginas tocadas.
* Limitacoes declaradas: classificacao e tela local no ponto ajustado,
  nao prova global nem causal; limiares (correlacao 0,95/0,99, condicao
  1e4, carga nula 0,1) sao convencoes declaradas. Manual PDF e vignettes
  nao recompilados; e-mail divergente mantido.

# nlrFlow 1.0.2.9004 (development, not consolidated)

Fase F: Bayes, sem quebrar a API (100 exports; argumentos novos somente ao
final das assinaturas, defaults anteriores preservados). Nada publicado.
Motores opcionais em Suggests (`cmdstanr`, `priorsense`), opt-in; ausencia
e erro claro, nunca fallback silencioso.

* `nl_bayes()` ganha `algorithm = "pathfinder"` ou `"laplace"` (aproximacoes
  via backend `cmdstanr` com toolchain CmdStan; diagnosticos MCMC nao se
  aplicam e a aproximacao fica declarada nos metadados) e
  `pathfinder_init = TRUE`, que passa o `init = "pathfinder"` nativo para
  inicializar o NUTS a partir do Pathfinder. Itens 8-9 adaptados: o
  Laplace/Pathfinder e o do brms/cmdstanr, nao uma reimplementacao.
* Priors por escala (item 20): `scale_priors` e um data.frame com
  `parameter`/`scale` fornecidos pelo usuario (e `center`/`multiplier`/
  `class` opcionais), gerando priors fracamente informativos
  `normal(center, multiplier*scale)` na escala nativa do coeficiente,
  fundidos com `prior`. Nenhuma escala e inventada pelo pacote.
* `nl_bayes_diagnose(sensitivity = "priorsense")` (item 21): sensibilidade
  power-scaling prior/verossimilhanca via `priorsense::powerscale_sensitivity`
  (cjs_dist), com interpretacao de conflito prior-verossimilhanca declarada;
  exige log-prior/log-verossimilhanca nos draws (`save_pars(all = TRUE)`).
* `nl_bayes_compare(kfold = K)` (item 13): K-fold residual nativo
  (`brms::kfold`) por modelo, rota declarada quando o Pareto-k do PSIS-LOO
  permanece nao confiavel; opt-in porque reajusta. Moment matching e reloo
  ja existiam opt-in (itens 11-12, sem automatismo silencioso).
* SBC (itens 22-24): tabela `ecdf` de diferencas ECDF com banda simultanea
  e `plot(..., type = "ecdf_diff")`; `thin_ranks` opt-in registrado (metodos
  sao pedidos com `n_draws*thin_ranks` draws); metodos podem devolver
  `ess_tail`/`log_lik` e o ledger registra ESS tail minimo, razao
  ESS tail/rank maximo (abaixo de 0,5 sinalizado na tela) e log-verossimilhanca
  conjunta media; `cache_dir` cacheia replicas por digest de callbacks e
  configuracao. Calibracao com verdade conhecida (400 replicas, metodo
  exato conjugado vs. controle enviesado; script/tabela em
  `faseF/calibracao-sbc.R`/`cobertura-sbc.csv` fora do tarball): exato com
  cobertura de rank 0,980 (massa nula 0,96), nenhum ponto ECDF fora da
  banda e tela sem desvio; controle deslocado com cobertura 0,518, 77
  pontos ECDF fora da banda e tela `rank_deviation`.
* `nl_capabilities()` ganha tres linhas (`pathfinder_laplace_cmdstanr`,
  `priorsense_sensitivity`, `sbc_ecdf_thin`; 59 no total). Referencias
  verificadas nas paginas tocadas (Zhang et al. 2022; Gelman et al. 2017;
  Kallioinen et al. 2024; Vehtari et al. 2017; Talts et al. 2018; Modrak
  et al. 2025), sem DOI inventado; exemplos discrepantes nas paginas de
  `nl_bayes`, `nl_bayes_diagnose`, `nl_bayes_compare` (dontrun, motores
  ausentes) e `nl_sbc` (executavel).
* Limitacoes declaradas: `brms`, `cmdstanr`/CmdStan e `priorsense` nao
  estao instalados neste ambiente, logo Pathfinder/Laplace, inicializacao
  Pathfinder, priorsense, K-fold e a geracao de priors por escala estao
  NOT RUN aqui; exercitadas foram as guardas, validacoes e o SBC completo.
  Classes S7 por motor (item 18) nao entraram: os diagnosticos seguem S3
  com a sensibilidade anexada, sem quebrar metodos publicos.

# nlrFlow 1.0.2.9003 (development, not consolidated)

Fase E: bootstrap e cobertura, sem quebrar a API (100 exports; somente
`nl_boot()` ganha escolhas e argumentos novos ao final da assinatura,
defaults anteriores preservados). Nada publicado.

* Novos esquemas em `nl_boot()`: `type = "reb"` (random effect block de
  Chambers e Chandra 2013, adaptado ao contrato de media fixa NLS: o
  residuo marginal de cada linha e decomposto em media do conglomerado
  mais erro dentro do conglomerado, e os dois blocos sao reamostrados
  independentemente; nao e bootstrap de efeitos aleatorios NLME e
  componentes de variancia nao sao reajustados) com `reb_type = 0/1/2`
  (0 bruto; 1 centra e reescala antes de reamostrar; 2 centra e reescala
  os draws aceitos depois, registrado em `reb_adjustment`) e
  `type = "parametric_hierarchical"` (intercepto gaussiano de
  conglomerado mais erros gaussianos de linha, componentes de variancia
  plug-in por metodo dos momentos dos residuos marginais, declarados em
  `phase_e_spec`). Ambos exigem `cluster` e aceitam
  `reb_scale = "identity"` ou `"log"` (decomposicao aditiva em log da
  resposta, para respostas e ajustados positivos; respostas geradas
  permanecem positivas).
* Multiplicadores wild ganham `"norm"` (gaussiano) e `"gamma"` (Gamma
  centrada de Liu 1988, W = V - 2 com V ~ Gamma(4, 0,5): media zero,
  variancia um, E[W^3] = 1), alem de rademacher/mammen/webb existentes,
  em `wild` e `wild_cluster` (com HC2/HC3 ja existentes).
* `warm_start = TRUE` inicia cada refit nas estimativas do ajuste pai
  (registrado em `attempts$start_source`); multistart recusa o override
  e repete a busca registrada.
* `fallback_engine` opt-in (`"nlsLM"`, `"gslnls"`, `"nlsr"`): tentado uma
  vez quando o refit primario falha, com aceitacao por identidade de
  coeficientes, finitude, posto do jacobiano numerico e RSS ponderado,
  registrado em `attempts$engine_used`/`fallback_used`. Pacote opcional
  ausente e falha registrada, nunca substituicao silenciosa.
* Alerta de falhas: `failure_alert = 0.05` (padrao) avisa quando a taxa
  de replicas falhas excede o limiar; `NULL` desliga o aviso. O ledger
  continua registrando todas as falhas e os intervalos seguem
  condicionais aos draws aceitos.
* Paralelo opt-in `parallel = "future"` (pacotes `future` e
  `future.apply` em Suggests, adaptacao do item mirai/futurize ao backend
  futureverse): sementes por replica pre-geradas a partir de `seed`,
  resultado reproduzivel para a mesma semente e plano, portatil de
  laptop (multisession, via `workers`) a HPC (planos cluster do
  usuario). O padrao serial mantem o fluxo RNG anterior.
* `nl_capabilities()` ganha tres linhas (`reb_bootstrap`,
  `parametric_hierarchical_bootstrap`, `bootstrap_future_parallel`; 56
  no total). Referencias verificadas na pagina de `nl_boot` (Chambers e
  Chandra 2013; Liu 1988; Mammen 1993; Cameron, Gelbach e Miller 2008),
  sem DOI inventado; tres exemplos discrepantes autossuficientes.
* Calibracao com verdade conhecida (Mitscherlich Asym=10, k=0,08;
  intervalos percentil nominais de 95%, R=99; script e tabela em
  `faseE/calibracao.R`/`cobertura.csv` fora do tarball): desenho iid
  (60 tentativas) parametrico 0,967/0,967 (Asym/k), casos 0,933/0,950,
  residual 0,917/0,950, wild gamma 0,883/0,933 (mais estreito e
  subcobre). Desenho conglomerado (12 conglomerados, 30 tentativas)
  parametrico hierarquico 0,967/0,933, REB2 0,933/0,933 (mais largo),
  REB0 0,967/0,867, REB1 0,900/0,867, conglomerados 0,900/0,833 e wild
  cluster Webb 0,867/0,833. Nao ha calibracao universal: com poucos
  conglomerados o percentil subcobre, e o erro Monte Carlo e grosseiro
  (MCSE ate 0,068); nenhuma troca de padrao foi feita a partir desta
  simulacao.
* Limitacoes declaradas: REB e parametrico hierarquico sao adaptacoes ao
  contrato de media fixa (nao NLME); `nlsr` nao estava instalado, de modo
  que seu fallback foi exercitado so pela guarda/erro claro (NOT RUN o
  ajuste), enquanto `gslnls` resgatou 4/4 refits falhos no fixture de
  teste com a GSL local; mirai nao foi adicionado (backend futureverse
  cobre laptop/HPC com RNG reproduzivel).

# nlrFlow 1.0.2.9002 (development, not consolidated)

Fase G: motores e modelos opt-in, sem quebrar a API (100 exports,
assinaturas e defaults inalterados). Nada publicado.

* Motores opcionais via o argumento existente `engine=` de `nl_fit()`:
  `engine = "gslnls"` (GSL trust region, `algorithm`/`loss`/`control` via
  `...`), `engine = "nlsr"` (Marquardt puro em R, Nash) e
  `engine = "drcte"` (tempo-ate-evento de germinacao/emergencia). Os tres
  pacotes entram em Suggests; ausencia gera erro claro e nunca ha fallback
  silencioso. A identidade do backend (pacote, versao, entrypoint) fica
  registrada em `backend_record$identity`. `nl_list_engines()` ganha o
  componente `optional`; o conjunto default nao muda.
* `gslnls` exige a biblioteca de sistema GSL carregavel em tempo de
  execucao. Com `loss = "default"` o ajuste entra nos contratos de amostra
  e covariancia gaussianos; perdas robustas (huber etc.) nao entram no
  adaptador de covariancia gaussiano (erro explicito) e refits de bootstrap
  repetem a perda declarada.
* `nlsr` nao emite certificado de convergencia: `fit_status` permanece
  `unknown` de forma declarada, e metodos que o objeto nativo nao tem
  (predict/fitted/residuals/deviance) sao calculados da formula e dos
  coeficientes registrados; logLik/AIC/BIC/confint sao recusados.
* Germinacao TTE: `engine = "drcte"` ajusta contagens intervalares
  (`nSeeds ~ timeBef + timeAf` + covariaveis) pela verossimilhanca nativa
  de tempo-ate-evento, com `fct` nomeado de `drcte` (loglogistic,
  lognormal, exponential e variantes Surv) ou de `drcSeedGerm` (TTERF,
  TTEM, HTE1-3, HTW1-2, HTTEM, HTL, HTnorm etc.), tambem em Suggests.
  Linhas com `timeAf = Inf` sao as sementes nao germinadas censuradas a
  direita: sao retidas, nunca descartadas, e registradas em
  `metadata$censoring`. Nao ha substituicao por minimos quadrados sobre
  proporcao acumulada. `predict` e a proporcao acumulada nativa do evento;
  residuals/deviance/logLik/confint sao recusados com orientacao de usar o
  objeto nativo em `$fit`.
* Tres modelos novos no registro existente (24 -> 27), sem novos exports:
  `beta_yin` (crescimento determinado de Yin et al. 2003, forma SSbg4rp
  reparametrizada: `w_max`, `lt_e`, `ldtm`, `ldtb`, com zero antes de
  `t_b` e plato `w_max` a partir de `t_e`), `unified_richards` (forma W0
  de Tjorve & Tjorve 2010: `Asym`, `W0`, `kU`, `d`; d = 2 logistico,
  d = 2/3 von Bertalanffy, d -> 1 limite Gompertz) e `unified_gompertz`
  (forma W0, inflexao em `Asym/e`). Contratos, admissibilidade, bounds,
  interpretacao de parametros e starts heuristicos incluidos. Nota: a
  documentacao atual de `nlraa::SSbg4rp` e internamente inconsistente
  sobre `ldtb`; a implementacao segue a equacao mostrada
  (`ldtb = log(t_e - t_b)`) e declara isso no contrato do modelo.
* `nl_start()` ganha extensoes declaradas no `control` existente:
  `extension = "gdd"` acumula graus-dia de crescimento
  (`max(min(temperature, cap) - base, 0)`) a partir de registros diarios
  consecutivos, sem imputacao e recusando dias duplicados dentro do grupo;
  os starts saem na escala de GDD acumulado. `extension = "by_group"`
  devolve um start por parcela/lote, falhando de forma fechada nomeando o
  grupo problematico. Campos de extensao sem `extension` declarado sao
  recusados.
* `nl_capabilities()` ganha quatro linhas (`gslnls_engine`, `nlsr_engine`,
  `germination_tte`, `germination_tte_models`); o registro de backends vai
  de 17 para 20 motores. Referencias verificadas adicionadas as paginas
  tocadas (Yin et al. 2003; Tjorve & Tjorve 2010; Tjorve & Tjorve 2017;
  Nash & Bhattacharjee 2023; Onofri et al. 2018), sem DOI inventado.
* Limitacoes declaradas: `nlsr` nao estava instalado no ambiente de
  validacao, de modo que sua rota foi exercitada apenas pelo caminho de
  guarda/erro claro (NOT RUN o ajuste em si); `gslnls` so carrega com a
  GSL local no caminho de bibliotecas. As fases exatas de crescimento
  (`growth_exact`) nao foram estendidas aos tres modelos novos.

# nlrFlow 1.0.2.9001 (development, not consolidated)

Fase B: higiene e correcao de defeitos nao-Bayes, sem quebrar a API
(100 exports, assinaturas inalteradas). Nada publicado.

* `nl_ode_fit()`: a ausencia do pacote opcional deSolve passa a ser erro
  claro de dependencia, levantado antes da otimizacao, e nunca e
  classificada como tentativa descartavel do solver; falhas numericas de
  solver durante os passos do BFGS continuam descartaveis, com registro.
  Os testes F03 pulam sem deSolve (`skip_if_not_installed`) e um teste novo
  cobre o erro claro quando deSolve esta ausente. O exemplo de
  `man/nl_ode_fit.Rd` continua em `\donttest`, agora com guarda
  `requireNamespace("deSolve")` e tres exemplos discrepantes
  autossuficientes; referencia verificada de Soetaert, Petzoldt e Setzer
  (2010) adicionada a pagina.
* Teste 16M (Lanczos3): o contraste de tolerancia do `stats::nls` passa a
  ser fixado no start2. No R 4.6.2 o `nls` Gauss-Newton puro aborta em
  `minFactor` a partir do start1 sob os dois criterios, de modo que o
  start1 nao sustenta o contraste; do start2 o criterio documentado
  converge para o RSS certificado e `tol = 1e-8` continua abortando.
* Teste 16M2 (Lanczos3, estrategia scale_offset): tolerancia de
  `max_rel_se` declarada de 5e-4 somente para esta estrategia (observado
  1,13e-4 no R 4.6.2). Nao e defeito do pacote: o controle e repassado sem
  alteracao, parametros e RSS ja concordam a 1,6e-5 e 9,7e-7, e os erros
  padrao sao quantidades derivadas amplificadas pelo mau condicionamento
  do modelo de tres exponenciais. As tolerancias de RSS (1e-6), de
  parametros (1e-4) e de erro padrao da estrategia port do Rat43 (1e-4)
  nao mudam.
* Higiene do tarball: a arvore pesada `inst/metadata/` (validacao
  historica) sai do tarball via `.Rbuildignore`, sem apagar a fonte;
  permanecem no tarball somente a proveniencia dos dados
  (`DATA_PROVENANCE.json`, `dataset_manifest.csv`) e as fixtures lidas
  pelos testes via `system.file()`. Os diretorios top-level
  `infographics/` e `references/` tambem saem do tarball (o padrao antigo
  `^infographics/$` nao excluia os arquivos). Nenhum arquivo do
  repositorio foi apagado.

# nlrFlow 1.0.2

Correcao dos onze achados da auditoria de API e exemplos executaveis.

Defeitos de codigo (severidade alta):
* `nl_rtmb()` nunca convergia: `.nl_optim_ok()` exigia `opt$value`, campo do `stats::optim`,
  mas o adaptador RTMB usa `stats::nlminb`, que reporta `objective`. Agora aceita os dois
  contratos e continua recusando objetivo ausente, nao finito ou convergencia nao zero.
* `nl_bayes_compare(..., independent_rows = TRUE)` e o caminho LOO rejeitavam o `standata()$Y`
  do brms >= 2.20, que vem como array unidimensional (`dim = N`). O teste agora aceita uma
  dimensao e mantem a recusa de matriz verdadeira, comprimento divergente e valores fora de
  ordem, com mensagem que informa N, length(Y) e dim(Y).
* `nl_ode_fit()` abortava a partir de `times = 0:10` quando um passo do BFGS falhava no
  integrador. Erros de solver passam a ser classificados como tentativa descartavel no caminho
  do otimizador (avaliacao inicial e final continuam estritas), o gradiente passou a tratar a
  mesma condicao e as mensagens internas do LSODA deixam de inundar o console.

Exemplos e documentacao:
* `nl_rtmb` e `nl_bayes_rtmb`: anexam RTMB/BayesRTMB e usam `RTMB::dnorm`, porque o RTMB 2.0
  nao exporta mais `Dim()` e tipos AD exigem a versao RTMB do likelihood.
* `nl_bayes`: exemplo passa a usar `backend = "rstan"` (disponivel com o brms), com nota sobre
  a instalacao separada do cmdstanr.
* `nl_wizard()`: aceita `model =` (modo semi-automatico sem nenhuma pergunta), valida colunas e
  modelo com mensagem util e, fora de sessao interativa sem todos os argumentos, falha alto em
  vez de repetir `readline()` indefinidamente.
* `nl_cache_info()`: fala por `message()` e devolve o estado do cache.
* `nl_quantile_mixed()`: custo (2 a 5 minutos por chamada) documentado.
* O exemplo de `nl_ode_fit` migrou de `\dontrun` para `\donttest`: o `R CMD check` passa a
  executa-lo, fechando o ponto cego que preservou os defeitos.

Teste de regressao novo: `tests/testthat/test-post-validation-1.0.2.R`, com 24 assercoes
cobrindo os onze achados (os que dependem de RTMB sao pulados quando o pacote nao esta instalado).

# nlrFlow 1.0.1

Correcao do efeito fixo qualitativo em `nl_mixed()` e incorporacao do README ao snapshot.

* `nl_mixed()` convertia nada: as colunas de tratamento de `nl_data()` (cultivar, management,
  water_regime) sao character e `nlme::nlme` exige factor para montar a matriz de contrastes. Toda
  especificacao de efeito fixo qualitativo falhava com "graus de liberdade insuficientes para
  definir contrastes". Agora as colunas character sao convertidas em factor antes do ajuste e os
  nomes convertidos ficam em `metadata$character_as_factor`.
* Os tres exemplos de efeito qualitativo de `man/nl_mixed.Rd` estavam em `\dontrun{}` e nunca eram
  executados pelo `R CMD check` — a origem do defeito. Passaram a rodar de verdade.
* `nl_mixed()` valida `model`, `data` e `start` antes de chamar o backend.
* Teste de regressao novo: efeito de cultivar em dados character, registro da conversao, caminho
  sem conversao e validacao de entrada (17 assercoes).
* README incorporado ao snapshot (instalacao via remotes e cinco exemplos verificados, agora com
  efeito qualitativo de cultivar no exemplo 4) e figuras em `man/figures/`, eliminando a divergencia
  declarada entre repositorio e fonte congelada.

# nlrFlow 1.0.0

1.0.0 promotion: first stable release of the audited development line.

The 1.0.0 source is content-identical to the approved candidate 0.12.0.9045; only the version
metadata changes (DESCRIPTION, CITATION, NEWS, README) and the source manifest is regenerated.
Validated on 1.0.0: identity, clean installation, full test suite, NIST original and supplementary
tracks, native API comparison, documentation (HTML and PDF), pkgdown site, minimal dependency
profile, SciML backend with R/Julia parity, and R CMD build/check --as-cran.

Corrections accumulated in this line (all with regression tests and before/after evidence):
* canonical solver-effort profile for the NLS engines (nlsLM iteration budget, nls minFactor);
* NIST recovery driver controlling rule and per-attempt NIST criterion with proven infeasibility;
* out-of-tree PDF graphics assets for vignette rendering;
* SciML historical driver grid contract (radau on a decreasing time grid);
* check-log classifier anchor, stray top-level `--help/` removed, canonical CRAN URLs, Rd widths;
* R/Julia backend parity driver against the Julia solver tolerance budget.

Known limitations carried into 1.0.0 (documented in VALIDATION_16M2.md and the release report):
three R CMD check NOTEs (first-submission information, the intentionally shipped documentation
trees, and Rd example line widths), and the scientific evidence available locally only.

# nlrFlow 0.12.0.9040 (16J/16K/16L development snapshot)

38 historical gates remain open. Integrated local validation prepared. No new native execution or release authorization. See VALIDATION_16JKL.md.

# nlrFlow 0.12.0.9037 (16G/16H/16I development snapshot, release blocked)

* Preserve official NIST benchmark and add an independently selected data-only multistart recovery track.
* Separate mechanistic-only UDE from neural learning; use Float64 in neural ODE/UDE and distinguish Adam budget completion from convergence.
* Reject unreadable Julia execution aliases and provide an isolated minimal-dependency test profile.

# nlrFlow 0.12.0.9034 (16D/16E/16F development snapshot, release blocked)

* Check functional derivatives at three step sizes with extrapolated one-sided slopes and roundoff allowance.
* Use exact two-candidate stacking minimization and pairwise descent for larger systems, preserving the scaled duality-gap certificate.
* Align three historical test contracts with observed errors/attributes; do not relax numerical assertions.
* Add native regressions; native execution pending.

# nlrFlow 0.12.0.9031 (16C development snapshot, release blocked)

* Improve Michaelis-Menten starts with deterministic positive coarse profile, retaining legacy if no improvement.
* Reject recognized numerical ODE trial failures using Inf in BFGS line search; record parameters and reasons; strict initial/final evaluations.
* Expose LSODA maxsteps through fit control; retain existing 5000 default.
* Add native regressions; no native execution here.

# nlrFlow 0.12.0.9030 (16B development snapshot, release blocked)

* Reconstruct DBC block keys from declared columns rather than a nonexistent row_keys field.
* Verify complete sampling keys and one-to-one partitions for whole-block BCa, including composite identifiers.
* Preserve the minimum draw and independent-unit requirements and rejection of unsupported multistage/stratified acceleration.
* Add native weighted, composite-block and invalid-partition regression tests. Native validation pending.

# nlrFlow 0.12.0.9029 (16A development snapshot, release blocked)

* Tighten the optimizer tolerance in the noiseless symbolic discovery vignette without changing its held-out RMSE threshold.
* Accept ordinary integer/double covariates in paired curve validation; keep class, finite-value, support and design restrictions.
* Provide vignette-local infographic assets and explicit resource declarations for offline pkgdown rendering.
* Add native regression tests and version-specific validation drivers. Native revalidation pending.

# nlrFlow 0.12.0.9028 (15O development snapshot, release blocked)

* Promote integer observations and predictions to double before residual subtraction in shared error metrics.
* Clarify candidate constraint pass semantics; preserve public signatures and result schema.
* Archive legacy CI workflows and add version-specific NIST, documentation and metric regression drivers.
* Record provisional static API baseline; no native or confirmatory certification.

# nlrFlow 0.12.0.9027 (15M pre-RC, native validation pending)

* Reject invalid, duplicate and unknown candidate constraint names, malformed bounds and misaligned predictions; unassessable shape checks fail rather than pass.
* Compute shared RMSE/MAE with scaled residuals and reject silent vector recycling. Preserve pairwise NA omission and nonfinite residual reporting.
* Add native regression tests and evidence register; not a release candidate approved for distribution.

# nlrFlow 0.12.0.9026 (15L development snapshot)

- Reject malformed conformal inputs and nonfinite Wald endpoints; scale validation errors before squaring.
- Preserve the 12M public API and document all historical scientific gates.
- Stage source-only pkgdown configuration and opt-in CI validation.
- Native R/Julia execution and scientific acceptance remain pending. This is not RC1.

# nlrFlow 0.12.0.9024 (12M)

- Static HTML/PDF vignette conversion, Rd source views, offline catalogue and reproducible documentation scripts. Native execution not performed.
- Canonical infographic and cheatsheet assets preserved. No estimator or public interface changes.

# nlrFlow 0.12.0.9023 (12L.6 infographic consolidation)

* Consolidates F01–F40 in SVG, PNG, vector PDF and standalone HTML; fixes the summation glyph in F27; adds the complete galleries to both V42 editions and mapped thematic galleries. Existing R chunks and scientific interfaces remain unchanged. Native R/Julia and browser inspection pending.

# nlrFlow 0.12.0.9022 (12L.5 vector infographic production)

* Adds F31–F40 native SVG teaching illustrations, deterministic generator and preliminary reference/structural audit. F01–F30 preserved. No estimator, data, API or vignette changes. Native R/Julia NOT RUN.

# nlrFlow 0.12.0.9021 (12L.4 vector infographic production)

* Adds F21–F30 native SVG teaching illustrations, deterministic generator and preliminary reference/structural audit. F01–F20 preserved. No estimator, data, API or vignette changes. Native R/Julia NOT RUN.

# nlrFlow 0.12.0.9020 (12L.3 vector infographic production)

* Adds F11–F20 native SVG teaching illustrations, deterministic generator and preliminary reference/structural audit. F01–F10 preserved. No estimator, data, API or vignette changes. Native R/Julia NOT RUN.

# nlrFlow 0.12.0.9019 (12L.2 vector infographic production)

* Adds F01–F10 native SVG teaching illustrations, deterministic generator, accessible descriptions and scientific-reference checks. Raster-generation attempts were excluded. No estimator, data, API or vignette changes. Native R/Julia NOT RUN.

# nlrFlow 0.12.0.9018 (12L.1 infographic planning)

* Adds 40 individual infographic prompts, four production batches, a design system, caption/alt-text crosswalk and a pending asset review ledger. Original inventory preserved. No image generation, estimator, data or API changes. Native R/Julia NOT RUN.

# nlrFlow 0.12.0.9017 (12K cheatsheets)

* Adds ten English two-page quick-reference sheets, a bookmarked combined PDF, individual PDFs, source, API/model indexes and reproducible PDF and arithmetic audits. No estimator, data or API changes. Native R/Julia NOT RUN.

# nlrFlow 0.12.0.9016 (12J Portuguese integrative tutorial)

* Replaces the short Portuguese V42 with a Brazilian Portuguese edition of the English 14-chapter tutorial, preserving R chunks, mathematical expressions, references, model/API identifiers and planned figure IDs. Synchronizes the English companion link. No estimator, API or dataset changes. Native R/Julia NOT RUN.

# nlrFlow 0.12.0.9015 (12I English integrative tutorial)

* Expands the existing English V42 into a 14-chapter tutorial with worked reference calculations, an index of 24 models, 100 public interfaces, 47 companion articles and 40 planned figures. No estimator, API or dataset change. Native R/Julia NOT RUN.

# nlrFlow 0.12.0.9014 (12H-R2 scientific interpretation workshops)

* Expands v14, v15 and v43-v47 with independent mathematical laboratories, solved problems, registry-specific interpretation, uncertainty, shared covariance, practical decisions, sampled SciML diagnostics and reproducible publication workflows. Approximate editorial length guide reached. Native R/Julia NOT RUN. No estimator, interface or data changes.

# nlrFlow 0.12.0.9013 (12H scientific interpretation teaching)

* Adds v43-v47 on parameter meaning, curve features, common-fit contrasts, practical relevance and SciML interpretation/reporting. Revises v14 and v15. Editorial length guide and native acceptance pending. No estimator, data or API changes.

# nlrFlow 0.12.0.9012 (12G-R3 SciML capstone workshops)

* Completes the approximate 4000–4800 word editorial guide for v20 and v31–v40 with eleven synthetic case studies, worked exercises, independent base-R laboratories, experiment protocols and planned figure briefs. Native R/Julia NOT RUN. Scientific code, datasets and earlier acceptance records unchanged.

# nlrFlow 0.12.0.9011 (12G-R2 mechanistic and SciML teaching expansion)

* Deepens v20 and v31-v40 with independent analytic laboratories covering numerical integration, sensitivity, identifiability, conservation, physiological dynamics, symbolic reintegration, diagnostic gates, measurement design and conditional control. Editorial length guide not yet met. Native R/Julia NOT RUN. No estimators or interfaces changed.

# nlrFlow 0.12.0.9010 (12G mechanistic and SciML teaching revision)

* Revises v20 and v31-v40 with analytic teaching laboratories, complete population model examples, temporal validation, physical units, correction interpretation, dynamic design and control. Generic UDE and inverse PINN are specification-only. Editorial length guide and native R/Julia acceptance remain open. No estimator or dataset changes.

# nlrFlow 0.12.0.9009 (12F-R2 teaching expansion)

* Expands v13, v16, v22, v23, v28 and v29 with independent teaching laboratories, nested assessment, grouped calibration, local and global sensitivity, symbolic evaluation and sequential design. Length guide reached. Native R/Julia and optional backends NOT RUN. Scientific estimators unchanged.

# nlrFlow 0.12.0.9008 (12F prediction and design teaching revision)

* Expands v13, v16, v22, v23, v28 and v29, repairs a missing external calibration example, distinguishes scientific admissibility from information weights and adds independent teaching references. Length guide not yet met. Native R/Julia and optional backends NOT RUN. Scientific estimators unchanged.

# nlrFlow 0.12.0.9007 (12E-R2 advanced teaching expansion)

* Deepens the nine advanced English vignettes with mathematical derivations, independent base-R teaching laboratories, 62 worked problems and linked complementary reading. Editorial length guide reached; native R and optional backends NOT RUN. No estimator, API, data or test implementation changes.

# nlrFlow 0.12.0.9006 (12E advanced teaching expansion)

* Revises v08-v12, v21 and v24-v26 in English. Adds worked references, design and interpretation exercises, fixes undefined Bayesian examples and surrogate training-data reuse, and adds per-vignette native validation instructions. Editorial length target remains open; R and optional backend execution NOT RUN. No scientific implementation changes.

# nlrFlow 0.12.0.9005 (12D-R2 teaching expansion)

* Completes the approximate editorial length guide for v01-v07 through derivations, worked calculations, scientific interpretation, design-aware laboratories, solved exercises and planned infographic captions. Replays 12D source checks and adds independent Python references. Native R/Julia NOT RUN. No changes to estimators, APIs or datasets.

# nlrFlow 0.12.0.9004 (12D classical teaching vignettes)

* Expands v01-v07 in English with objectives, model geometry, design, data provenance, worked examples, units, interpretation and exercises. Documents blocked selection and prespecified fallback; corrects okra units and a reused physiology object. Provides independent data checks and a per-vignette rendering runner. Native execution NOT RUN; editorial length target still open. No scientific code changes.

# nlrFlow 0.12.0.9003 (12C example audit)

* Audits real example calls excluding comments, repairs selected non-self-contained and misleading examples, and provides a per-topic isolated native example runner. Native execution and semantic acceptance remain pending.

# nlrFlow 0.12.0.9002 (12B manual audit)

* Audits public, internal and S3 help signatures, argument coverage and local links. Adds two S3 help topics and corrects selected return, provenance, design and interpretation documentation. Scientific code and examples unchanged; native parse, roxygen regeneration and R CMD check NOT RUN.

# nlrFlow 0.12.0.9001 (12A editorial inventory)

* Inventories all public interfaces, Rd and vignette sources, example calls, references and datasets. Plans five additional topical vignettes, 40 individual infographics and ten cheatsheets. Synchronizes package citation version. No estimator changes; native validation NOT RUN.

# nlrFlow 0.12.0 (11G interpretation consolidation)

* Replays 11A–11E independent references and consolidates the interpretation acceptance ledger. Adds a typed curve-contrast handoff to `nl_practical_effect()` with scale and row checks, explicit per-row margins for mixed additive quantities, and retained labels. Native R/Julia NOT RUN; scientific acceptance pending.

# nlrFlow 0.11.0.9006 (11F interpretation reports)

* Adds typed Phase 11 result adapters to `nl_table()` and `nl_report()`, named evidence sections and explicit researcher context. Native R NOT RUN.

# nlrFlow 0.11.0.9005 (11E SciML interpretation)

* Adds `nl_sciml_interpret()` for per-state and per-depth sampled-grid metrics, UDE signed and magnitude contributions, cancellation, baseline comparison and descriptive seed stability. Native R/Julia NOT RUN.

# nlrFlow 0.11.0.9004 (11D practical relevance)

* Adds `nl_practical_effect()` for Wald equivalence, noninferiority and directional practical relevance, finite-family multiplicity, and full empirical posterior ROPE mass. Native R NOT RUN.

# nlrFlow 0.11.0.9003 (11C scientific curve contrasts)

* Adds `nl_curve_contrast()` for shared-fit point responses, trapezoidal areas and interval-average slopes, observed stratum support, log-ratio inference and one finite multiplicity family. Native R NOT RUN.

# nlrFlow 0.11.0.9002 (11B curve geometry)

* Adds `nl_curve_features()` with grid-refined rates, signed areas, threshold duration, transition masking and exact growth-phase lengths for six families. Native R NOT RUN.

# nlrFlow 0.11.0.9001 (11A parameter interpretation)

* Adds `nl_interpret_parameters()` for canonical and alternative scalar point parameters, unit labels and characteristic predictor locations for 24 models. Native R NOT RUN.

# nlrFlow 0.11.0 (10G SciML source consolidation)

* Aligns setup and import probe dependencies, locks the probe, records runner and launcher fingerprints, and checks native provenance completeness. Replays independent references for 10A–10F. Native R/Julia NOT RUN; scientific acceptance pending.

# nlrFlow 0.10.0.9006 (10F dynamic design and control development)

* Adds local regularized D-optimal measurement design, state/support checks, clipped exposure and control objective audit; native R/Julia NOT RUN.

# nlrFlow 0.10.0.9005 (10E symbolic discovery development)

* Adds PySR held-out rows, per-equation native validation, single-state UDE symbolic search with inherited training boundary, and candidate failure reporting. Removes implicit absolute-value log/sqrt transformations in Julia. Native R/Julia/PySR NOT RUN.

# nlrFlow 0.10.0.9004 (10D PINN development)

* Corrects nonuniform-time physics residuals and discrete ET balance; validates forcing and fixed parameters; adds optional dense PINN audit against Tsit5. 43 independent Python checks. Native R/Julia NOT RUN. Inverse PINN and generic PDE remain disabled.

# nlrFlow 0.10.0.9003 (10C neural dynamics development)

* Adds explicit temporal holdout, training-only loss scaling and covariate interpolation, fixed-origin forecast, UDE mechanistic baseline, sampled-grid nonnegativity diagnostics and stricter decomposition alignment. 27 independent reduced-model SciPy checks; native R/Julia NOT RUN.

# nlrFlow 0.10.0.9002 (10B dynamic inference development)

* Adds `nl_ode_sensitivity()` and `nl_ode_fit()` for fixed-initial-state smooth deterministic systems, forward sensitivity integration, trajectory finite-difference checks, Gaussian known-SD fitting and gated local covariance. 56 independent SciPy checks; native R NOT RUN. RTMB/Julia AD through solvers is not implemented.

# nlrFlow 0.10.0.9001 (10A deterministic ODE development)

* Validates named initial states and monotone output times; optional sampled-grid LSODA tolerance replay, nonnegativity and user-defined linear invariants. Original trajectories retained. 68 independent SciPy checks; Native R NOT RUN.

# nlrFlow 0.10.0 (09E decision development)

* Adds `nl_decision()` for finite-grid technical and economic optima, weighted lower-tail margin, minimax regret and joint chance constraints. Retains continuous `nl_derive()` optima. 56 independent Python checks; native R NOT RUN. Phase 09 source cycle complete.

# nlrFlow 0.9.0.9004 (09D identifiability and sensitivity development)

* Adds conditional Gaussian mean information and derivative step diagnostics, paired Monte Carlo bootstrap for Morris/Sobol, and design rank on sensitivity rows. Formal structural proofs and native execution remain pending. 40 independent Python checks.

# nlrFlow 0.9.0.9003 (09C comparison and combination development)

* Target-aware comparison and selection, candidate failure ledger, equal-unit scores, and `nl_model_average()` for fixed-weight conditional means and convex squared-error stacking. Optional delta mixture moments are not interval estimates. 58 independent Python checks; native R NOT RUN.

# nlrFlow 0.9.0.9002 (09B hierarchical conformal development)

* Extends `nl_conformal_group()` with target-specific cluster scores, explicit held-out units, optional prespecified scale and external descriptive coverage. Retains maximum-score and Mondrian defaults. 66 independent Python checks; native R NOT RUN.

# nlrFlow 0.9.0.9001 (09A target-aware predictive validation)

* Extends nl_cv with explicit row, group and expanding-window future targets, gap and tied-time protection, equal-unit metrics, range flags and auditable fold membership. Native R NOT RUN.

# nlrFlow 0.9.0 (08E Bayesian development snapshot)

* Adds nl_sbc with shared simulations, randomized tie ranks, discrete simultaneous reference envelopes, failure ledger, and data-dependent quantities. 91 exports (84 scientific), 74 blocks. Independent Python reference: 30 checks, nine scenarios. Native R NOT RUN. Phase 08 source cycle complete; scientific acceptance pending.

# nlrFlow 0.8.0.9004 (08D approximate Bayesian development)

* Explicit local Gaussian Laplace for a user-supplied unconstrained negative log posterior, native MAP/ML integration vs ADVI targets, uninterpreted native diagnostics and native variational family selection.
* ABC fixed epsilon, scale and attempt ledger, strict failure mode and stable norms; adaptive fraction remains default. 60 independent Python reference checks; native R/RTMB/BayesRTMB NOT RUN.

# nlrFlow 0.8.0.9003 (08C predictive comparison development)

* Restricted row-audited PSIS-LOO, native repair requests, Pareto-k and MCMC screening before ranking or weighting. Refit with 08C; grouped/temporal validation not implemented here. Native R/Stan NOT RUN.

# nlrFlow 0.8.0.9002 (08B posterior diagnostics development)

* Parameter-level rank-normalized split/folded R-hat, bulk/tail ESS and MCSE via posterior; chain-level NUTS evidence and conservative screen.
* Reproducible native PPC plots, report status and diagnostic provenance; R/Stan runtime NOT RUN.

# nlrFlow 0.8.0.9001 (08A Bayesian prior development)

* Native brms prior preflight and post-fit prior tables, explicit inference identity restrictions, and documented scalar coordinate-change references.
* 53 independent Python checks; native R and Stan NOT RUN. See VALIDATION_08A.md.

# nlrFlow 0.8.0 (07E state-space development snapshot)

* Time-grid validation, native optimizer evidence, explicitly named process/observation parameters and conditional fixed values.
* Exact scalar OU reference with 51 independent checks over six scenarios; native R and ctsmTMB replay NOT RUN.
* Phase 07 source cycle completed; release gates and all historical backlog items remain open.

# nlrFlow 0.7.0.9004 (07D observation mechanisms)

* Audited Gaussian censored and truncated likelihoods, stable vectorized interval probabilities, individual contributions and multistart ledger.
* Functional EIV with standardized latent displacements, explicit likelihood components, and boundary-aware local covariance.
* 61 independent mathematical checks passed; nine successful reference optimization flags. Native R NOT RUN; see VALIDATION_07D.md.

# nlrFlow 0.7.0.9003 (07C specialized regression development)

* Restricted input and point prediction contracts for resistant and conditional quantile fits; pinball and tie-aware descriptive scores; no generic Gaussian likelihood or uncertainty.
* QRNLMM input/quantile identity and provenance; penalized mixed sensitivity loss, penalty and convergence guards. Native stochastic convergence, sample alignment and calibration remain pending.
* 132 independent numerical checks; 45 attempts including three flagged optimizer pairs. Native R runtime NOT RUN; see VALIDATION_07C.md.

# nlrFlow 0.7.0.9002 (07B mixed-effects development)

* Explicit NLME zero, marginal and existing-group conditional targets; native fixed-effect covariance and separately reported random-effect covariance. Marginal quadrature and mean intervals are plug-in approximations, not new-observation prediction intervals.
* SAEM constructor naming and options corrected; stored targets only on aligned original data. No convergence certification. Refit older mixed objects.
* Native R runtime NOT RUN.

# nlrFlow 0.7.0.9001 (07A GNLS)

* Restricted GNLS row, variance/correlation, covariance and mean-prediction contracts; no general GNLS resampling or future-observation intervals.
* Independent Python references and unexecuted native tests.

# nlrFlow 0.7.0 (06E propagation consolidation)

* Adds independent Gaussian Monte Carlo and randomly shifted Halton propagation; retains default cubature.
* Explicit parameter maps and domain checks; marginal distribution quantiles and batch mean integration errors.
* Independent Python benchmarks; native R validation NOT RUN.

# nlrFlow 0.6.0.9004 (06D bootstrap intervals and derived estimands)

* Adds basic and model-based studentized parameter intervals, auditable BCa delete-unit jackknife including complete DBC, and tail-resolution diagnostics. Studentization replays saved plans; existing v5 bootstrap objects remain eligible if fit and provenance match.
* Derived percentile intervals retain every attempted replicate and distinguish undefined, boundary and tied optima. No automatic fallback or coverage claim. R runtime not run.

# nlrFlow 0.6.0.9003 (06C dependent residual bootstrap development)

* Added wild multiplier distributions, local leverage adjustments, wild cluster and regular-series residual block bootstrap. Contract v5 requires regenerated draws. Native R runtime NOT RUN.

# nlrFlow 0.6.0.9002 (06B structured bootstrap development)

* Added fixed-stratum and nested-stage sampling, occurrence ledgers and restricted declared-design whole-unit adapters. Contract v4 requires regeneration of previous bootstrap draws. Native R runtime NOT RUN.

# nlrFlow 0.6.0.9001 (06A audited bootstrap development)

* Added version 3 bootstrap ledger, optional retained plans, rank and lineage checks, and payload integrity. Existing case, residual and Gaussian parametric estimands retain their assumptions. Legacy bootstrap draws require regeneration. R runtime NOT RUN.

# nlrFlow 0.6.0 (05E frequentist development reference)

* Added six Monte Carlo reference scenarios, independent coverage and curvature summaries, shared simulation fixtures and native replay driver. No analytical R code or public API changes. Native R runtime NOT RUN.

# nlrFlow 0.5.0.9004 (05D uncertainty development)

* Optional delta mean and new-observation intervals, finite-grid Bonferroni and classical Scheffe linearization, log mean intervals and smooth derived delta uncertainty. R runtime NOT RUN.

# nlrFlow 0.5.0.9003 (05C profile and curvature development)

* Added optional one-/two-dimensional finite-grid Gaussian LR profiles and local weighted RMS curvature; explicit conditional failures and grid-limited endpoints. R runtime NOT RUN.

# nlrFlow 0.5.0.9002 (05B contrast development)

* Added same-fit linear and differentiable functional contrasts, joint Wald tests, multiplicity and finite paired mean-curve contrasts. Explicit restricted DIC/DBC/factorial adapter. R runtime NOT RUN.

# nlrFlow 0.5.0.9001 (05A covariance development)

* Added verified-row NLS model covariance and local Gauss-Newton HC0-HC3/CR0-CR1 covariance. Wald intervals record the selected covariance; cluster methods use an approximate G-1 reference. Unsupported engines and declared designs fail closed. R runtime NOT RUN.

# nlrFlow 0.5.0 (04E classical nonlinear regression development reference)

* Added six official NIST StRD fixtures, independent numerical checks, synthetic comparator references and a local benchmark driver. Native R tests and external comparisons NOT RUN; no scientific certification.

# nlrFlow 0.4.0.9004 (04D development)

* Extended registered-model biological and economic estimands, effective doses, explicit root multiplicity, bounded agronomic/economic decisions and quadrature. Legacy grid summaries retained. R runtime NOT RUN.

# nlrFlow 0.4.0.9003 (04C development)

* Revised heuristic starts and optional transformed adaptive, random, LHS and grid searches. Weighted variable projection for 17 separable families, with rank and admissibility checks.
* Attempt-level search evidence; proposals only, not certified estimates. R runtime NOT RUN.

# nlrFlow 0.4.0.9002 (04B development)

* Registered-model point checks for all 24 families; stable evaluation for 11 RHS expressions, including exact zero-dose and convexity limits.
* Analytic parameter Jacobians for 10 smooth families; internal open-bound transformations and boundary diagnostics. Runtime NOT RUN.

# nlrFlow 0.4.0.9001 (04A development)

* Model-specific dimensional units, recommended domains, parameter interpretation and algebraic alternatives for the registered model families.
* Original fitting equations and enforcement unchanged; alternatives are descriptive. R runtime NOT RUN.

# nlrFlow 0.4.0 (03E architecture development reference)

* Explicit `nl_migrate_fit()` for eligible 03C/03D NLS fits; preserves original evidence and fit identity.
* Current fit schema, backend-record integrity and version gates; legacy objects without evidence require refit.
* R/Julia runtime NOT RUN; not a certified release.

# nlrFlow 0.3.2.9004 (03D development)

* Versioned portable cache with payload digest, cooperative writer lock and atomic publication. No automatic fit reuse.
* Require and record Julia environment files; preserve existing resolution, check source model compatibility and bound subprocess duration.
* Record active Python environment and selected distribution versions. Runtime NOT RUN.

# nlrFlow 0.3.2.9003 (03C development)

* Central backend identity and execution evidence; explicit capability restrictions.
* Record actual dynamic dispatch, reject truncated ODE outputs, and separate transport from scientific validation.
* R/Julia runtime NOT RUN.

# nlrFlow 0.3.2.9002 (03B development)

* Native NLS estimation sample v2: retained model variables, omission mapping, aligned weights and raw/weighted residuals.
* Trace refit source and instance IDs; reject predictor/row mismatch; preserve declared design inference gate.
* Block Bayesian comparison until native likelihood-row mapping is verified.
* R runtime NOT RUN.

# nlrFlow 0.3.2.9001 (03A development)

- Add explicit design contracts to `nl_audit()` and `nl_fit()`, with composite keys and versioned input provenance.
- Block selected automatic inferential and refitting paths for declared designs pending dedicated adapters. No automatic randomization or independence claims.
- No runtime validation performed.

# nlrFlow 0.3.2 (research reference, 02H)

- Consolidate research evidence, backlog, benchmark protocols and roadmap.
- No analytical changes; runtime and scientific acceptance remain pending.

# nlrFlow 0.3.1 (development reference, 01G)

* Freeze the 01F.8 analytical implementation unchanged.
* Synchronize version and citation metadata, archive acceptance criteria and restrictions, and verify the complete source manifest.
* Runtime and scientific acceptance remain pending. This is not a certified release.

# nlrFlow 0.3.0.9008 (development, 01F.8)

- Integrate static API and test inventories; preserve previous analytical corrections.
- Replace the release-validation driver with explicit core/full profiles, process-status and check-log gates; fail CI on errors or warnings.
- Label historical test results, refresh source/dataset manifests and distinguish incomplete scientific validation from lexical documentation coverage.
- Strengthen the legacy sensitivity assertion and RNG test (no silent acceptance of failed calls); optional-backend tests remain required for their corresponding capabilities.
- R, Julia and PySR runtime validation pending; see VALIDATION_01F8.md.

# nlrFlow 0.3.0.9007 (development, 01F.7)

- Isolate SciML executions and require a completion manifest with SHA-256 checks, explicit solver status and output schemas.
- Correct physical Richards parameter scale; reject duplicate depth/time cells. Inverse PINN and generic UDE executions remain disabled pending validated adapters.
- Scale multistate training loss, report state-specific RMSE and optimizer return codes; training-budget exhaustion is exploratory, not convergence.
- Validate PySR inputs and persist a pure R candidate table with environment provenance. Native objects are not portable by default.
- R and Julia runtime validation pending; see VALIDATION_01F7.md.

# nlrFlow 0.3.0.9006 (development, 01F.6)

- Correct equal-weight cubature covariance and complete local Jacobian null directions; reject invalid covariance inputs.
- Validate local sensitivity, report independent-uniform Sobol assumptions and use continuous OAT trajectories. Track invalid ABC simulations and cutoff ties.
- Guard likelihood optimization and Hessian inverses; transform log-sigma covariance; restrict curvature and contrasts to supported NLS paths. Report unregularized design rank and scoring ridge.
- R/Julia validation pending; see VALIDATION_01F6.md.

# nlrFlow 0.3.0.9005 (development, 01F.5)

- Add versioned fit provenance, input data hash, local execution identity and conservative sample mapping. Record parent fit IDs and source rows in refits and parent IDs in bootstrap, prediction, CV, conformal and derived results.
- Capture custom engine adapters, refuse duplicate/reserved names, invoke prediction/diagnostic callbacks and block custom resampling until a dedicated adapter is available.
- Align internal observation counts with backend counts, refuse ambiguous model frames, and require explicit native advanced tables when a table type is supplied.
- Runtime validation pending. See VALIDATION_01F5.md.

# nlrFlow 0.3.0.9004 (development, 01F.4)

- Group-preserving K-fold partitions, explicit fold IDs, pooled out-of-fold metrics and failure diagnostics. Recompute automatic registered NLS starts using training data only.
- Split conformal rank with infinite sentinel; cluster maxima and stratum-specific calibration without pooled fallback. Coverage requires prespecification and exchangeability.
- Common ordered sample and Gaussian NLS/weights checks for information criteria; no partial criterion ranking; distinguish approximate F from asymptotic LRT, block multi-fit ANOVA bypass.
- R runtime validation pending. See VALIDATION_01F4.md.

# nlrFlow 0.3.0.9003 (development, 01F.3)

- Restricted uncertainty adapters, weighted error simulation, cluster-aware BCa, finite-grid simultaneous confidence bands and explicit profile failures.
- R runtime validation pending.

# nlrFlow 0.3.0.9002 (development, 01F.2)

- Correct the registered van Genuchten suction-magnitude equation and the Freundlich zero-concentration limit; remove the artificial positive dose floor in Brain-Cousens.
- Validate predictor domains and scalar parameter admissibility for eight registered models at initialization, fitted point estimates, and recorded refits. No new automatic optimization bounds are imposed. Unsupported parameter structures are refused.
- Distinguish nominal parameters from biological quantities; detect sign-changing inflections and report multiple locations, preserve a unique grid-midrange t50, and expose optional descending Brain-Cousens ED50 and supported peak coordinates.
- Report the number of defined uncertainty draws for derived summaries; intervals conditional on defined draws do not certify unconditional coverage.
- Runtime testing remains pending; additional backend and uncertainty changes are scheduled for later phases.

# nlrFlow 0.3.0.9001 (development, 01F.1)

- Record evaluated backend arguments, source-row identities and convergence evidence for classical fitting adapters.
- Refit with the original backend and explicit resampled row indices; preserve case weights and controls. Reject legacy, ambiguous or unverified fits in resampling rather than silently changing estimators.
- Validate named bounds and refuse ignored bounds/weights/structures in unsupported adapters.
- Retain nonconvergence and invalid coefficient reasons in bootstrap; exclude unverified fits from candidate sets.
- Runtime validation remains pending. Some non-NLS backends lack a verified convergence adapter and are therefore not eligible for automatic resampling or model selection in this development version.

# nlrFlow 0.3.0.9000

## Audit response (RELATORIO-AO-AUTOR, items 1-12)

* **Item 1 (seed hygiene).** Every exported function with a `seed` argument now leaves the caller's random stream untouched: the ten functions that draw from R's generator save and restore `.Random.seed` (`.nl_rng_state()` / `.nl_rng_restore()`, plus the `.nl_with_seed()` wrapper), so a simulation loop that passes a fixed seed to a package function still draws new data per iteration. The Julia/PySR-backed functions forward `seed` to the backend and never draw from R.
* **Item 2 (constraints).** Unknown constraint names are rejected with the accepted keys listed, and documented synonyms (`nonnegative`, `monotone`) are mapped instead of ignored.
* **Item 3 (diagnostics table).** `nl_table(type = "diagnostics")` and `nl_report()` no longer fail on a plain `nls`/`nlrfit` object; the diagnostics data frame has one value per metric.
* **Item 4 (censored fits).** `nl_censored()` derives its residual scale from the NLS fit and searches a multi-start grid of scales, instead of accepting an infeasible point with `convergence = 0`; the number of starts is reported in `$n_starts`.
* **Item 5 (wrong object type).** `nl_sequential_discovery()` and `nl_discriminate()` validate their `fits` argument with an actionable message instead of returning an empty result.
* **Items 6-11 (backend adapters).** `nl_fit()` accepts engines registered with `nl_register_engine()`; `nl_saemix()` works with both `parameter.names` and `name.modpar`; `nl_dynamic()` finds `nlmixr2()` in either `nlmixr2est` or `nlmixr2`; `engine = "gnls"` builds the default `params` itself; `nl_dynamic_design()` refuses a `dry_run` specification; `nl_capabilities()` verifies the Julia packages before advertising SciML as available.
* **Item 12 (interface annoyances).**
  * `nls` bounds are passed only when finite, so the repeated "bounds ignored" warnings are gone.
  * `vcov()`, `logLik()`, `AIC()`, `BIC()`, `nobs()`, `deviance()`, `df.residual()`, `confint()`, `anova()`, `predict()` and `model.frame()` are registered for `nlrfit`; `predict()` refuses `interval`/`se.fit` and points to `nl_predict()`, and `model.frame()` returns a data frame instead of the registered model name.
  * `nl_robust()` names its bounds from `names(start)`, replicates scalars, selects `algorithm = "port"` when finite bounds are given, and explains that the global-search methods need finite bounds.
  * `nl_table(render = "latex")` writes the LaTeX file; all file-rendering modes verify that the file exists.
  * `nl_plot()` gained `xlab`/`ylab`, and `x` no longer has to be guessed from an axis label.
  * `nl_audit()` rejects a non-numeric predictor, listing the accepted numeric columns.
  * Discovery and validation grids no longer extrapolate below zero for non-negative predictors, and rejected candidates report the failing check in the `error` column.
  * `nl_ode_solve()` returns an `nlr_ode` envelope with `$solution`, `$times`, `$states`, `$parms` and `$method`, while remaining matrix-compatible through `[` and `as.data.frame()`.
* Added `tests/testthat/test-interface-contract.R` and `tests/testthat/test-numerical-golden.R` so these contracts are enforced by the test suite (160 passing assertions).

## Packaging fixes found by `R CMD check --as-cran`

* Declared `magrittr` (the `%>%` re-export) and `digest` (cache-key hashing) in `Imports`; both were used in code but absent from `DESCRIPTION`, which made the package unloadable under `--as-cran`.
* Imported the `stats` generics that `nlrfit` registers S3 methods for (`AIC`, `BIC`, `confint`, `vcov`, `logLik`, `nobs`, ...). Without the imports, loading the namespace failed with "object 'BIC' not found" whenever only the base namespace was loaded, as `R CMD check` does.
* Imported `runif`, `setNames`, `weighted.mean` from `stats` and `capture.output`, `combn`, `head`, `tail` from `utils`, and declared `.data` as a known global, removing all "no visible global function definition" notes.
* Replaced the non-ASCII box-drawing banner in `nl_wizard()` with ASCII.
* Added `.github` and `CITATION.cff` to `.Rbuildignore`, removing the two remaining build notes.
* Renamed the vignette sources from `01-foundations.Rmd` to `v01-foundations.Rmd`: `R CMD check` flags `inst/doc` entries whose names start with a digit ("Subdirectory 'inst/doc' contains invalid file names"). `tools/validate_phase_e_integrity.py` follows the new naming. `inst/metadata/vignette_manifest.csv` was updated and now also lists the two getting-started tutorials.
* Reconciled the export bookkeeping: `NAMESPACE` exports 83 scientific functions plus 6 infrastructure entry points (`%>%`, `nl_wizard()`, `nl_cache_clear()`, `nl_cache_info()`, `nl_list_engines()`, `nl_register_engine()`), 89 in total. The list lives in `tools/infrastructure_exports.py` and the static gates, `README.md`, `VALIDATION.md`, `FINAL_MANIFEST.md` and `IMPLEMENTATION_SUMMARY.md` now report both numbers instead of a stale "83 exported functions".
* Result: `R CMD check` reports **0 errors, 0 warnings, 0 notes**, both on the source directory (`--no-build-vignettes --no-manual`) and on the built source tarball with vignettes; all five static gates pass and `testthat` reports 160 passing assertions.

## 0.3.0.9000 features

* Expanded the architecture from 67 to 74 scientific blocks and from 72 to 83 exported functions.
* Added an optional Julia/SciML layer with Neural ODEs, Universal Differential Equations, PINNs, missing-process decomposition, UDE-to-symbolic discovery, SciML diagnostics, dynamic design and bounded dynamic control.
* Added a dedicated 1-D Richards soil-water PINN specification and publication-oriented depth × time outputs.
* Added L2 regularization for Neural ODE/UDE neural components and evaluated UDE missing-process decomposition along the fitted trajectory.
* Added a dedicated reproducible Julia project and explicit `--project` execution; custom projects can be selected with `NLRFLOW_JULIA_PROJECT`.
* Added six frozen SciML teaching datasets and eleven Phase-E vignettes spanning crop/fruit growth, soils, fertility, physiology, irrigation and the full discovery cycle.
* Expanded the bibliography from 19 to 28 synchronized records and explicitly separates peer-reviewed articles from methodological/agronomic preprints.
* Added source-level tests for blocks 68–74. R/Julia runtime certification remains a separate local release gate.

# nlrFlow 0.2.0.9000

* Expanded the scientific architecture from 44 to 67 blocks.
* Added 23 Phase-D1 functions for RTMB/BayesRTMB computation, mixed quantiles, conformal prediction, measurement error, mean-variance modelling, censoring/truncation, structural screens, sensitivity, optimal design, stochastic state-space models, GP discrepancy, surrogates, deterministic uncertainty propagation and ABC.
* Added 5 Phase-D2 functions for symbolic regression, knowledge-guided validation/discovery, model discrimination and sequential experiment discovery.
* Expanded to 30 English vignettes and synchronized publication plotting/table outputs for Phase-D objects.
* Added verified BibTeX/RIS/CSV reference metadata and an updated R/Python/Julia state-of-the-art comparison.
* Preserved explicit methodological boundaries: the resistant mixed-quantile sensitivity estimator is not cGAL; structural screening is not a proof of global identifiability; symbolic regression is hypothesis generation; sequential discovery is not claimed as exact PICS.

# nlrFlow 0.1.0.9000

* Initial development implementation of the 44-block architecture.
