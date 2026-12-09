# nlrFlow 0.12.0.9014: validação da subfase 12H-R2 no Windows 11

## Escopo e critérios de aceitação

Sete vinhetas em inglês (V14, V15, V43–V47) ampliadas. Meta lexical editorial de 4.000 a 4.800 palavras atingida nas sete, segundo a métrica anterior (exclui blocos de código e linhas de tabela; inclui palavras em fórmulas, cabeçalhos e referências). O total de vinhetas permanece 48. Os estimadores, dados, manuais Rd, NAMESPACE, testes anteriores e backends foram preservados. A validação matemática independente (176 novas verificações e 64 reexecutadas) e a auditoria estática (76 verificações) foram realizadas; não equivalem à execução dos laboratórios R. R, Rscript e Julia não estão disponíveis no ambiente de desenvolvimento. Instalação, renderização, testes nativos, inspeção visual, validação de backends opcionais e R CMD check: **NÃO EXECUTADOS**.

## 1. Integridade e ambiente

Baixe o snapshot 12H-R2, o arquivo SHA256SUMS e, para a comparação estática, o snapshot anterior 12H. Extraia em uma pasta nova. Em PowerShell, use:

```powershell
Get-FileHash .\nlrFlow_0.12.0.9014_12H_R2_source_snapshot.tar.gz -Algorithm SHA256
tar -xzf .\nlrFlow_0.12.0.9014_12H_R2_source_snapshot.tar.gz
Set-Location .\nlrFlow
Rscript --version
python --version
```

Compare o SHA-256 com o registro. Use R (>= 4.2, conforme DESCRIPTION), Rtools correspondente, Pandoc, knitr e rmarkdown. Instale dependências obrigatórias; os backends opcionais devem ser validados nas versões efetivamente instaladas, conforme os roteiros anteriores. Use uma biblioteca de testes isolada, registre as versões e não substitua dependências silenciosamente. Em uma cópia descartável, a reexecução dos scripts produz novos CSV; não sobrescreva os registros históricos no arquivo original.

## 2. Referências independentes e auditoria estática

```powershell
python -m pip install numpy scipy
python tools/reference_vignettes_12h_r2.py
python tools/audit_vignettes_12h_r2.py ..\nlrFlow_0.12.0.9013_12H_source_snapshot.tar.gz
```

O primeiro script calcula as referências matemáticas em Python. O segundo verifica a preservação dos arquivos e a cobertura editorial contra o snapshot 12H, inclusive o índice dos 24 modelos. Esperam-se 176 referências e 76 verificações estáticas aprovadas na configuração registrada. Para refazer as 64 verificações da 12H, extraia o snapshot anterior em outro diretório e execute `python tools/reference_vignettes_12h.py` a partir de sua raiz; compare as colunas numéricas e o estado dos resultados com `inst/metadata/editorial_12H_R2/replay_12H_checks.csv`. Não conte novamente os registros de 11A–11E como reexecutados nesta subfase. O roteiro 12H contém os procedimentos de replay da fase 11, se desejado.

## 3. Instalação e testes nativos

Em sessão R limpa, a partir da raiz do snapshot extraído:

```r
install.packages(c("remotes", "testthat", "rmarkdown", "knitr"))
remotes::install_deps(dependencies = TRUE)
remotes::install_local(".", dependencies = FALSE, build_vignettes = FALSE,
                       upgrade = "never")
stopifnot(as.character(packageVersion("nlrFlow")) == "0.12.0.9014")
testthat::test_local(".")
sessionInfo()
```

Se dependências opcionais indisponíveis impedirem a instalação de todos os Suggests, registre a ocorrência, instale as obrigatórias e valide as rotas opcionais em sessões separadas. Não marque testes ignorados como aprovados. Priorize os testes 11A–11G. Para a validação de SciML treinado, siga VALIDATION_10G.md e VALIDATION_11G.md; as fixtures da V47 não treinam modelos nem verificam Julia.

## 4. Renderização e exercícios de execução optativa

```powershell
Rscript --vanilla tools/render_vignettes_12h_r2.R
Rscript --vanilla tools/render_vignettes_12h_r2.R --contrast *> contrast-12H-R2.log
Rscript --vanilla tools/render_vignettes_12h_r2.R --sciml *> sciml-12H-R2.log
```

O primeiro comando executa apenas chunks habilitados e registra cada renderização separadamente em `vignette-validation-12H-R2`. Os dois comandos optativos extraem o código R das V45 e V47 em sessões novas, para executar os exemplos de ajuste NLS e de rejeição do fechamento derivativo, respectivamente. Confirme nos logs a execução dos chunks desabilitados pretendidos; se a versão de knitr omitir algum trecho na extração, execute manualmente os chunks em ordem, sem omitir as etapas de preparação. A V14 contém demonstrações desabilitadas de exportação opcional; teste cada formato em um diretório temporário, com os respectivos backends, e confira a leitura das tabelas e o aspecto visual. Um HTML renderizado não demonstra a execução dos chunks marcados `eval=FALSE`.

Inspecione as sete vinhetas: fórmulas, unidades, caracteres especiais, códigos, tabelas, bibliografia, hierarquia de seções e links. Confirme que os exemplos hipotéticos não foram descritos como resultados de campo. Verifique o índice de 24 modelos, as matrizes de contraste, a orientação das razões, a distinção de intervalos marginais e simultâneos, a classificação ajustada, e a diferença entre integração de derivados e mecanismo causal. Os sete planejamentos de figuras permanecem sem imagem renderizada.

## 5. Build e check

No diretório pai, depois de completar as verificações de dependências:

```powershell
R CMD build nlrFlow
R CMD check --as-cran nlrFlow_0.12.0.9014.tar.gz
```

Registre o log de build, `00check.log`, mensagens, avisos, notas e testes omitidos. Não confunda o snapshot TAR.GZ fornecido com o tarball gerado por R CMD build. A validação final deve usar o pacote efetivamente instalado da versão exata.

## 6. Aceitação e limites

- Confirmar 48 vinhetas, 124 manuais Rd, 100 exports e 74 blocos; a fase não adiciona funções.
- Confirmar execução dos novos laboratórios, inclusive as asserções independentes em R e as chamadas ao pacote, sem erros imprevistos.
- Documentar resultados da renderização, precisão e legibilidade dos artefatos; revisar a versão final das legendas quando as figuras forem geradas.
- Manter distintas as verificações Python, a auditoria textual, os testes de integração R/Julia, os benchmarks comparativos e a confirmação científica com dados independentes.
- Preservar as 38 pendências históricas. A validação bibliográfica integral, a certificação científica dos 279 cenários mínimos da fase 12C e a implementação complementar identificada em fases anteriores continuam abertas.

Próxima subfase: 12I, vinheta integradora em inglês. A fase 12M produzirá a consolidação HTML/PDF após renderização e revisão.
