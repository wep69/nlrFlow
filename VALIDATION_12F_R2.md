# nlrFlow 0.12.0.9009 | 12F-R2

## Escopo
Seis vinhetas em inglês ampliadas a partir de 0.12.0.9008, cujo SHA-256 foi verificado. Meta lexical atingida em 6/6. Código científico, dados, manuais e testes anteriores preservados. A validação nativa permanece pendente.

## Windows 11
Na pasta de downloads, no PowerShell:

```powershell
Get-FileHash .\nlrFlow_0.12.0.9009_12F_R2_source_snapshot.tar.gz -Algorithm SHA256
tar -xzf .\nlrFlow_0.12.0.9009_12F_R2_source_snapshot.tar.gz
cd nlrFlow
```

Compare o hash com o arquivo SHA256SUMS. Este é um snapshot, não o resultado de R CMD build.

## Referências independentes
Instale Python, NumPy e SciPy. Na raiz extraída:

```powershell
python tools/reference_vignettes_12f_r2.py validation-python-12F-R2
python tools/reference_vignettes_12f.py validation-python-12F-replay
```

Esperados: 126/126 e 62/62, respectivamente. As simulações Python não reproduzem a sequência RNG de R; os exemplos analíticos fornecem referências. As cinco referências 09A–09E já haviam sido reexecutadas na 12F (320/320); não foram reexecutadas nesta etapa.

## Instalação e renderização
Instale R, Rtools correspondente, Pandoc ou RStudio e dependências do DESCRIPTION. Na pasta que contém a raiz extraída, execute `R CMD INSTALL nlrFlow`. Na raiz extraída execute:

```powershell
Rscript -e "stopifnot(as.character(packageVersion('nlrFlow'))=='0.12.0.9009')"
Rscript tools/render_vignettes_12f_r2.R
```

Consulte `vignette-validation-12F-R2/render_status.csv` e logs. Verifique separadamente cada bloco eval=FALSE, com as dependências e backends exigidos. Os novos laboratórios de referência usam R base/stats, mas ainda não foram executados. Compare o perfil de saturação e a validação aninhada, verifique a cobertura hierárquica, os índices de sensibilidade, a invariância de unidades, a seleção de candidatos e a viabilidade do planejamento. Não interprete renderização como aceitação científica.

Execute testthat, R CMD build e R CMD check --as-cran sobre o tar.gz construído pelo R. Registre versões, erros, avisos e notas. Não encerre pendências sem evidências de aceitação. Figuras e revisão bibliográfica integral permanecem pendentes.
