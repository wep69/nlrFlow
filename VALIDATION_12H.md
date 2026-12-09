# nlrFlow 0.12.0.9013: validação da subfase 12H (Windows 11)

## Escopo

Cinco novas vinhetas V43–V47 e duas revisadas V14–V15. Snapshot editorial intermediário: a meta de 4.000–4.800 palavras por vinheta temática permanece aberta. R, Rscript, Julia, instalação, renderização, testes nativos e R CMD check NÃO EXECUTADOS no ambiente de desenvolvimento. Os exemplos de SciML são fixtures sintéticas; não são ajustes treinados. Os exemplos de NLS da V45 estão desabilitados na renderização padrão e devem ser executados separadamente.

## 1. Integridade e ambiente

Baixe o tar.gz e SHA256SUMS da mesma entrega. Em PowerShell:

```powershell
Get-FileHash .\nlrFlow_0.12.0.9013_12H_source_snapshot.tar.gz -Algorithm SHA256
tar -xzf .\nlrFlow_0.12.0.9013_12H_source_snapshot.tar.gz
Set-Location .\nlrFlow
Rscript --version
python --version
```

Compare o hash com o arquivo de somas. Use R e Rtools correspondentes; instale dependências declaradas no DESCRIPTION. Instale Pandoc/R Markdown e knitr para renderização. Não altere as versões dos backends para obter um resultado favorável sem registrar a alteração. Consulte VALIDATION_11G.md e os roteiros específicos anteriores para os backends opcionais. Não reutilize resultados de validação de outra versão como se fossem deste snapshot.

## 2. Referências independentes e auditoria

```powershell
python -m pip install numpy scipy
python tools/reference_vignettes_12h.py
python tools/audit_vignettes_12h.py ..\nlrFlow_0.12.0.9012_12G_R3_source_snapshot.tar.gz
```

Use uma cópia separada para reexecutar os scripts `tools/reference_11a.py` a `tools/reference_11e.py` porque eles escrevem nos diretórios históricos de validação. O arquivo anterior deve estar disponível no diretório pai para a auditoria estática, ou passe seu caminho real. Os scripts Python conferem identidades matemáticas; não executam funções R.

## 3. Instalação e testes nativos

Em uma sessão R limpa, a partir da raiz extraída:

```r
install.packages(c("remotes","testthat","rmarkdown","knitr"))
remotes::install_deps(dependencies=TRUE)
remotes::install_local(".", dependencies=FALSE, build_vignettes=FALSE, upgrade="never")
stopifnot(as.character(packageVersion("nlrFlow")) == "0.12.0.9013")
testthat::test_local(".")
```

Use biblioteca isolada e registre `sessionInfo()`. Dependências opcionais podem exigir instalações específicas; não trate indisponibilidade como teste aprovado. Priorize os testes das fases 11A–11G antes de avaliar a documentação.

## 4. Renderização e exemplos desabilitados

```powershell
Rscript --vanilla tools/render_vignettes_12h.R
Rscript --vanilla tools/render_vignettes_12h.R --contrast *> contrast-12H.log
```

O primeiro comando executa somente chunks habilitados, em sessões distintas. Inspecione `vignette-validation-12H/render_status.csv` e logs. O segundo extrai o código da V45 e executa todos os exemplos sequencialmente (incluindo os chunks de ajuste originalmente desabilitados). Confirme que as três chamadas de contraste foram efetivamente executadas. Os exemplos de exportação opcional da V14 permanecem desabilitados, devendo ser testados separadamente com os backends correspondentes. Confira imagens, tabelas, caracteres matemáticos e equações no HTML. Não interprete renderização bem-sucedida como execução de todos os chunks.

## 5. Build e check

A partir do diretório pai, com as dependências instaladas:

```powershell
R CMD build nlrFlow
R CMD check --as-cran nlrFlow_0.12.0.9013.tar.gz
```

O arquivo produzido pelo R CMD build difere do snapshot-fonte distribuído. Registre erros, avisos e notas, dependências indisponíveis, versões e testes efetivamente executados. Preserve os logs e não encerre os 38 gates históricos apenas com este roteiro editorial.

## 6. Critérios de aceitação

- Os cinco novos documentos e V14/V15 renderizam; as fórmulas, links e unidades são legíveis.
- Exemplos contrastantes executam ou têm motivo documentado de indisponibilidade.
- Resultados de parâmetros são pontuais; taxas secantes e derivadas não se confundem.
- AUCs, razões, margens e covariâncias mantêm a escala correta.
- Fixtures SciML não são confundidas com ajustes; limites e dados ausentes ficam explícitos.
- CSV e Markdown são inspecionados; exportações opcionais têm validação específica.
- Ampliação editorial 12H-R2 e revisão bibliográfica integral continuam pendentes.
