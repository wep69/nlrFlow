# nlrFlow 0.3.0.9002 | Subfase 01F.2

## Escopo e decisões

Base: snapshot 0.3.0.9001 da 01F.1. Foram corrigidos oito modelos prioritários. A convenção de van Genuchten é magnitude de sucção ou carga matricial assinada na região não saturada (abs(x)); não é uma curva para pressões positivas na zona saturada. O conteúdo volumétrico deve estar em fração. Freundlich usa concentração não negativa e resposta zero em concentração zero. Brain-Cousens mantém o nome EC50 por compatibilidade, mas o interpreta como localização nominal; a variante registrada adota top > bottom, f >= 0 e slope > 1. Richards é crescente; Gaussian Peak representa máximo; Quadratic Plateau representa platô máximo de dose não negativa. Essas escolhas restringem a variante registrada, não todas as formulações matemáticas possíveis.

| Modelo | Correção | Referência ou critério |
|---|---|---|
| van Genuchten | abs(x) e admissibilidade hidráulica | h=-5 e +5: 0.3828427125; h=0: 0.5 |
| Richards | Inflexão analítica e domínio | xmid=4, scal=2, nu=2: 2.6137056389 |
| Brain-Cousens | Remoção do piso artificial de dose, significado de EC50, ED50 descendente | bottom=2, top=12, EC50=3, slope=2, f=.5: y(3)=7.75, ED50=3.4835622624; y(ED50)=7 |
| Michaelis-Menten | Sem inflexão; Km não equivale ao t50 de amplitude observada | Vmax=10,Km=3: t50 em [0,10] = 1.875 |
| Gaussian Peak | Duas inflexões, ausência de escalar único | mu=0,sigma=2: -2,+2 |
| Quadratic Plateau | b1>0 e b2<0; breakpoint e altura do platô | b0=1,b1=4,b2=-1: 2,5 |
| Freundlich | Limite zero exato, domínio e parâmetros | Kf=2,n=2: q(0)=0 |
| Substrate Inhibition | Vmax é escala, não máximo atingido | Vmax=10,Km=2,Ki=8: máximo em 4 com y=5 |

## Implementação

`R/model-admissibility.R` reúne as verificações dos oito modelos. `nl_fit()` verifica domínio e valores iniciais quando a fórmula é construída pelo registro, valida estimativas finais e registra `metadata$model_predictor` e `metadata$model_admissibility`. Reajustes herdam os metadados. `predict.nlrfit()` valida novos preditores; `nl_simulate()` valida parâmetros e deslocamentos por grupo. Fórmulas explícitas são responsabilidade do usuário. Não foram impostos novos limites automáticos no otimizador: estimativas finais inadmissíveis são recusadas. Estruturas de coeficientes por grupo sem adaptador específico são recusadas quando não permitem verificar a admissibilidade. Não há garantia de que os pontos intermediários do otimizador sejam admissíveis.

`R/derived-geometry.R` usa diferenças finitas para grades não uniformes e busca cruzamentos de sinal, evitando a escolha do mínimo absoluto de curvatura como inflexão. As expressões analíticas de Richards e Gaussian Peak são usadas apenas com metadados do registro. Michaelis-Menten, Freundlich e Quadratic Plateau não têm inflexão suave interior nessa variante. A lista `inflections` retorna todas as localizações detectadas; `inflection` é NA quando nenhuma ou mais de uma é detectada. A mesma regra de unicidade vale para `t50` (meia amplitude na grade, não metade da assíntota). As quantidades opcionais ED50 e peak são limitadas ao suporte da grade, com ED50 definido no ramo descendente em relação ao ponto médio entre top e bottom. peak_x no platô é o primeiro ponto do platô. RGR só é definida para resposta positiva. Predição de covariáveis adicionais ainda condiciona à primeira linha, como explicitado na documentação. A detecção numérica depende da resolução; intervalos longos planos ou zeros não implicam uma raiz única.

Bootstrap e posterior retornam `n_defined` e `n_draws` por estimando; bootstrap também retorna `n_attempted`. Intervalos com menos de dois valores definidos são NA; com valores suficientes, são condicionais às réplicas elegíveis e não certificam cobertura incondicional. ED50 e peak específicos não estão disponíveis para Bayes nesta versão. Identidade entre objetos bootstrap/ajuste e calibração inferencial ainda serão aprofundadas em 01F.3/01F.5. Predições de intervalos continuam usando o mecanismo anterior, inclusive sorteios de parâmetros sem restrições; 01F.3 deve corrigir essa limitação. O backend Julia não foi modificado. As demais 16 famílias não receberam contratos específicos nesta etapa. Não há alteração dos dados originais.

## Validação

- Cinco verificadores originais e os verificadores 01F.1 e 01F.2: PASS (sete scripts).
- Nove verificações estáticas específicas e dezoito cálculos matemáticos independentes em Python: PASS. Não executam R nem demonstram desempenho do estimador.
- Dez cenários testthat preparados, não executados. R, Rscript e Julia indisponíveis.
- Manter como snapshot de desenvolvimento; não declarar R CMD build ou R CMD check aprovado.

## Validação local no Windows 11

Em sessão R com dependências básicas e testthat instalados:

```r
untar("nlrFlow_0.3.0.9002_01F2_source_snapshot.tar.gz", exdir="nlrFlow_validation")
pkg <- normalizePath("nlrFlow_validation/nlrFlow", winslash="/")
install.packages(pkg, repos=NULL, type="source")
library(nlrFlow)
testthat::test_file(file.path(pkg,"tests/testthat/test-model-math-01f2.R"))
testthat::test_file(file.path(pkg,"tests/testthat/test-fit-specification-01f1.R"))
testthat::test_dir(file.path(pkg,"tests/testthat"))
```

Com R no PATH, no terminal a partir do diretório que contém nlrFlow:

```powershell
R CMD build nlrFlow
R CMD check --as-cran nlrFlow_0.3.0.9002.tar.gz
```

Dependências opcionais e ferramentas de renderização deverão estar disponíveis para os respectivos testes. Conferir erros, warnings, skips e notas; não ignorar falhas. Rodar `python tools/validate_01f2.py` na pasta do pacote para repetir a referência independente.

Próxima etapa: 01F.3, bootstrap, intervalos de confiança e predição. Versão-alvo 0.3.0.9003.
