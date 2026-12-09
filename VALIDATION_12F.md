# nlrFlow 0.12.0.9008 | 12F

## Escopo e situação

Seis vinhetas em inglês ampliadas a partir de 12E-R2 (0.12.0.9007, SHA-256 conferido). Meta editorial ainda não atingida; consultar `inst/metadata/editorial_12F/length_comparison.csv`. Nenhuma alteração nos estimadores, dados, manuais ou interfaces.

## Windows 11: integridade e extração

No PowerShell, na pasta dos downloads:

```powershell
Get-FileHash .\nlrFlow_0.12.0.9008_12F_source_snapshot.tar.gz -Algorithm SHA256
tar -xzf .\nlrFlow_0.12.0.9008_12F_source_snapshot.tar.gz
cd nlrFlow
```

Compare o hash com SHA256SUMS antes de instalar. Este é um snapshot de código-fonte, não o resultado de `R CMD build`.

## Referências independentes

Instale Python, NumPy e SciPy. A partir da raiz extraída:

```powershell
python tools/reference_vignettes_12f.py validation-python-12F
python tools/replay_09_for_12f.py
```

Esperado: 62/62 novas verificações e 320/320 nas referências 09A–09E (100, 66, 58, 40 e 56). O executor utiliza uma pasta temporária para não sobrescrever os registros históricos. Os CSV e logs da execução nesta sessão estão em `inst/metadata/editorial_12F`. Não são testes nativos do pacote.

## Instalação e renderização

Instale R, Rtools correspondente, Pandoc ou RStudio e as dependências declaradas em DESCRIPTION. Consulte as instruções anteriores para Julia e PySR opcionais. A partir da pasta que contém a raiz extraída, execute `R CMD INSTALL nlrFlow`. Depois, na raiz extraída:

```powershell
Rscript -e "stopifnot(as.character(packageVersion('nlrFlow'))=='0.12.0.9008')"
Rscript tools/render_vignettes_12f.R
```

Os seis Rmd serão renderizados em processos separados. Consulte `vignette-validation-12F/render_status.csv` e os logs. Os blocos com `eval=FALSE` não são executados pelo renderizador; execute-os individualmente com os backends e dados necessários, verificando os contratos e as falhas. O inventário `chunk_inventory.csv` registra essa condição. Em especial, verifique os novos exemplos conformais com grupos distintos, a análise de candidato simbólico e a comparação de modelos. Não trate renderização como validação de blocos desativados.

## Auditoria final local

Execute os testes testthat e, em pasta separada, `R CMD build nlrFlow` e `R CMD check --as-cran` sobre o tar.gz construído pelo R. Registre versão do R, sistema, dependências, erros, avisos e notas. Preserve logs e não feche pendências até comprovar as condições de aceitação científica. A ampliação 12F-R2, as figuras, a revisão bibliográfica integral e os testes nativos continuam pendentes.
