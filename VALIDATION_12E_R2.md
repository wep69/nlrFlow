# nlrFlow 0.12.0.9007 | 12E-R2

## Objetivo e escopo

Aprofundamento de nove vinhetas em inglês de inferência avançada e bayesiana. Base: snapshot 12E (0.12.0.9006), SHA-256 conferido. O código científico e os dados permanecem intactos. Os textos novos apresentam referências matemáticas hipotéticas, não resultados de ajustes nativos. A meta lexical de 4.000 a 4.800 palavras foi atingida em todos os nove documentos. O inventário explicita a contagem aproximada.

## Verificação de integridade no Windows 11

Abra PowerShell na pasta dos downloads. Execute:

```powershell
Get-FileHash .\nlrFlow_0.12.0.9007_12E_R2_source_snapshot.tar.gz -Algorithm SHA256
```

Compare com o arquivo SHA256SUMS. Extraia para uma pasta com caminho curto, por exemplo `C:\nlrflow-validation`.

```powershell
tar -xzf .\nlrFlow_0.12.0.9007_12E_R2_source_snapshot.tar.gz
cd nlrFlow
```

## Referências matemáticas independentes

Em um ambiente Python com NumPy e SciPy instalados, execute a partir da raiz extraída:

```powershell
python tools/reference_vignettes_12e_r2.py validation-python-12E-R2
python tools/reference_vignettes_12e.py validation-python-12E-replay
```

Esperados: 85/85 e 37/37 nas tolerâncias registradas. Os CSV originais estão em `inst/metadata/editorial_12E_R2`. O ambiente Python usado aqui executou esses dois scripts; isso não testa os backends R.

## Instalação e renderização nativa

Instale R, Rtools correspondente à versão de R, Pandoc (ou RStudio), e as dependências conforme DESCRIPTION e os manuais de validação anteriores. Para as rotas opcionais de Stan, RTMB, BayesRTMB, ctsmTMB e nlme, confirme as versões e toolchains. Não ignore mensagens de compilação. A instalação pode ser feita a partir da pasta que contém a raiz do pacote usando `R CMD INSTALL nlrFlow` ou `Rscript -e "install.packages('nlrFlow', repos=NULL, type='source')"` com o caminho da pasta extraída. Confirme `packageVersion('nlrFlow')` igual a `0.12.0.9007`. No diretório raiz do pacote extraído:

```powershell
Rscript tools/render_vignettes_12e_r2.R
```

O script executa cada vinheta em processo separado e registra status, logs e `sessionInfo()` na pasta `vignette-validation-12E-R2`. Para selecionar uma vinheta, informe seu nome de arquivo Rmd como argumento. Os trechos `eval=FALSE` permanecem intencionalmente desabilitados na renderização; execute-os separadamente em ambiente adequado, preservando pré-requisitos e objetos construídos por trechos anteriores. Um HTML renderizado não certifica os trechos desabilitados. Compare os valores dos laboratórios de referência com os CSV, examine alertas e falhas; não substitua resultados ausentes por valores hipotéticos.

## Validação final

Execute as instruções acumuladas em VALIDATION_12C.md, VALIDATION_11G.md e VALIDATION_10G.md; construa e verifique o pacote por `R CMD build` e `R CMD check`, com dependências disponíveis. Preserve o log de instalação, os resultados por exemplo, as versões dos backends e as divergências. Não marque aprovação científica antes da execução e revisão metodológica.

**Estado neste ambiente:** R, Rscript e Julia indisponíveis. Renderização HTML/PDF, execução dos exemplos R, validação dos backends e R CMD check pendentes. Nenhuma figura produzida nesta etapa. Revisão bibliográfica integral ainda pendente.
