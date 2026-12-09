# nlrFlow 0.12.0.9021 | 12L.4

## Escopo

F21–F30: dez SVGs nativos, três painéis por figura, prévias PNG de 1500 × 1000 px no ZIP complementar. Foram mantidos os títulos e os vínculos do inventário 12L.1. A produção usa Python e Matplotlib, não imagens raster geradas por IA. Os 20 SVGs anteriores foram preservados byte a byte.

F21 distingue simulação preditiva a priori e posterior. F22 e F23 apresentam traços e histogramas esquemáticos, sem valores de diagnósticos ou contagens empíricas. F24 apresenta a lógica PSIS-LOO, sem executar PSIS. F25 utiliza partições didáticas; F26 separa cobertura conjunta e marginal de uma linha sorteada por grupo. F27 usa pesos ilustrativos fixos (não estimados). F28 representa a aproximação quadrática local para a curva A(1-exp(-kt)), com A=k=1. F29 apresenta trajetórias de Morris e relações conceituais entre índices de Sobol sem índices estimados. F30 usa a mesma curva nominal, W identidade, oito tempos candidatos, melhor par por log-determinante seguido de uma adição gulosa distinta. Não é uma recomendação experimental ou prova de ótimo global. Nenhuma figura representa resultado empírico.

## Reprodução no Windows 11

1. Conferir os hashes com `Get-FileHash -Algorithm SHA256 <arquivo>` e extrair o snapshot. Trabalhar em uma cópia.
2. Instalar Python 3; criar ambiente virtual fora da pasta do pacote (`py -m venv .venv`, em pasta superior). Instalar numpy, scipy, matplotlib, cairosvg e pillow. CairoSVG no Windows pode exigir instalação das bibliotecas Cairo. Alternativamente, abrir os SVGs diretamente no navegador ou Inkscape. Consultar as versões registradas no arquivo `inst/metadata/editorial_12L_4/runtime_versions.txt`.
3. Na raiz do pacote, executar `python tools/build_infographics_12l4.py --previews previews`. O script escreve somente F21–F30. O diretório de prévias é opcional. Para reproduzir as prévias do ZIP, rasterizar os SVGs via CairoSVG a 1500 × 1000 px. A identidade binária depende de versões e fontes.
4. Executar `python tools/audit_infographics_12l4.py`. Conferir o CSV em `inst/metadata/editorial_12L_4/reference_and_static_checks.csv`: nesta sessão, 71 verificações matemáticas/lógicas e 75 estruturais passaram. O manifesto acumulado registra 30 SVGs; os 20 hashes anteriores foram conferidos. Os scripts de auditoria de lotes anteriores que exigem contagens exatas devem ser usados em seus snapshots originais.
5. Abrir individualmente os dez SVGs, confrontar com prompts, legendas e restrições científicas. Verificar fórmulas, legibilidade, acessibilidade e ausência de valores apresentados como resultados empíricos. Registrar revisão independente antes da aprovação 12L.6.
6. Instalar R, dependências do DESCRIPTION, Rtools se necessário e Julia para backends opcionais. Em uma pasta superior, executar `R CMD build nlrFlow` e `R CMD check --as-cran nlrFlow_0.12.0.9021.tar.gz`. Após instalação, conferir `length(list.files(system.file("infographics", package="nlrFlow"), pattern="\\.svg$"))`, esperado 30. Não incluir a pasta local de prévias no build.

## Limitações

R, Rscript e Julia indisponíveis nesta sessão. Não houve execução de estimadores, testes nativos, PSIS, MCMC, simulação SBC pelo pacote ou renderização das vinhetas. As referências independentes verificam identidades e lógica das ilustrações, não a implementação R. Inspeção visual preliminar por pranchas e ampliação pontual; revisão científica independente pendente. F31–F40 e integração/PDF consolidado permanecem pendentes. As pendências históricas não foram encerradas.
