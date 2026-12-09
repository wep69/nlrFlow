# nlrFlow 0.3.0.9001 | 01F.1

## Escopo
Primeira revisão do código, sobre o ZIP original 0.3.0.9000. Corrige a infraestrutura de captura dos argumentos de ajuste, transporte dos pesos e seleção por evidência de convergência. A versão é de desenvolvimento, não uma liberação certificada.

## Alterações
- `R/fit-specification.R`: contrato interno v1 (`fit_spec`, `fit_status`), argumentos avaliados, backend, nomes e número de linhas de entrada, avisos e estado de convergência. `nls`/`nlsLM` e resultados multistart da classe nls usam `convInfo$isConv` e coeficientes finitos. Outros backends sem adaptador de convergência verificado permanecem desconhecidos. Não confundir convergência com identificabilidade ou admissibilidade biológica.
- `R/fit.R`, `R/advanced.R`: os adapters clássicos registram os argumentos fornecidos, inclusive controles, pesos, método, estrutura de variância/correlação, limites e opções multistart. Argumentos extras devem ser nomeados. Os limites nomeados são alinhados aos parâmetros. Opções incompatíveis são rejeitadas. A seleção múltipla retém somente ajustes com convergência confirmada.
- `R/aaa-helpers.R`: removida a implementação antiga de `.nl_refit`, que perdia opções e alterava o estimador multistart.
- `R/bootstrap-diagnostics.R`, `R/inference.R`, `R/phase-d-inference.R`: passam índices explícitos aos reajustes, inclusive duplicatas; motivos das falhas bootstrap são registrados; influência usa índices de toda a base mesmo quando max_cases limita a inspeção. A reamostragem de identificadores numéricos usa sample.int; NA em identificadores é rejeitado.
- `R/validation-helpers.R`: validação de nomes, comprimentos e ordem dos limites. `R/methods.R`: imprime estado de convergência quando registrado.
- Documentação Rd e roxygen atualizadas para as restrições e sem alterar assinaturas públicas.

## Restrições deliberadas e pendências
- R e Julia não disponíveis. Os seis cenários testthat são propostos, NÃO executados. O TAR.GZ é snapshot fonte, NÃO artefato produzido por R CMD build.
- Objetos legados precisam ser ajustados novamente. Ajustes com subset ou nobs divergente da entrada são bloqueados para reajustes; ainda não há mapa completo de observações excluídas. O contrato registra argumentos explicitamente encaminhados, não congela dependências, opções globais ou objetos no ambiente da fórmula. O controle de integridade do conteúdo dos dados é futuro.
- GNLS, NLME, robustos, quantílicos e engines personalizadas sem evidência de convergência compatível continuam disponíveis para ajuste direto, mas a nova infraestrutura bloqueia seu reajuste/seleção automática se a convergência não for verificável. Adapters específicos exigem validação runtime (01F.5 e fases 03/07). O contrato inicial não representa suporte universal.
- Bootstrap residual, paramétrico e wild com pesos explícitos são bloqueados até implementar simulação específica da estrutura de erro. Validade inferencial, BCa por grupos, relabeling de conglomerados e identidade do estimando continuam na 01F.3. A agregação global de RMSE, partições por grupos e inicialização independente do conjunto de validação permanecem na 01F.4. A reprodução da estratégia multistart pode aumentar custo.
- Não foram corrigidas equações/quantidades biológicas da 01F.2, nem a admissibilidade científica de todos os parâmetros. O status numérico não prova validade científica.

## Validação
Cinco verificadores originais passaram. O gate Phase-E inicialmente falhou por versão fixa em 0.3.0.9000; tornou-se parametrizável e foi reexecutado com a nova versão esperada. Nove verificações estáticas adicionais passaram; delimitadores balanceados nos arquivos R modificados (não é análise sintática R). Testes completos devem ser executados localmente.

## Validação local Windows 11 (R, em diretório contendo o TAR.GZ)
```r
install.packages(c("testthat", "minpack.lm", "pkgload"))
untar("nlrFlow_0.3.0.9001_01F1_source_snapshot.tar.gz", exdir="nlrFlow_validation")
setwd("nlrFlow_validation/nlrFlow")
# Instalar Imports conforme DESCRIPTION antes de executar:
pkgload::load_all(".")
testthat::test_file("tests/testthat/test-fit-specification-01f1.R")
testthat::test_local(".")
```
Depois, com Rtools e dependências instalados, executar `R CMD build` e `R CMD check --as-cran` sobre o pacote gerado localmente. Registrar warnings, errors e notas; não considerar aprovado antes dos testes.

## Próxima subfase
01F.2: equações, parametrizações, restrições e quantidades biológicas derivadas. Usar contraprovas da 01C e conservar esta versão intermediária.
