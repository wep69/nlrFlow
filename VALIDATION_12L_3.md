# nlrFlow 0.12.0.9020 | 12L.3

## Escopo

F11–F20 em SVG nativo, com visualizações PNG de 1500 × 1000 px distribuídas no ZIP complementar. As figuras são didáticas e não são resultados empíricos. O gerador determinístico mantém a identidade visual da 12L.2 e não usa geração raster por IA. A legenda treino/teste do F14 foi revisada para diferenciar também a forma dos símbolos. F15 usa integração de uma curva logística sobre efeitos aleatórios gaussianos; F16 usa quantis exatos de uma distribuição exponencial deslocada. F20 compara intervalos pontuais gaussianos sob hipóteses comuns; conformal é um método separado com cobertura marginal sob permutabilidade. A aprovação interdisciplinar, integração às vinhetas e PDF consolidado permanecem na 12L.6.

## Reprodução no Windows 11

1. Conferir o SHA-256 do snapshot com `Get-FileHash -Algorithm SHA256 <arquivo.tar.gz>`. Extrair em uma pasta de trabalho.
2. Instalar Python 3 e criar um ambiente virtual fora da árvore a empacotar. Instalar numpy, scipy, matplotlib e cairosvg. As versões efetivamente usadas constam em `inst/metadata/editorial_12L_3/runtime_versions.txt`.
3. Na raiz do pacote, executar `python tools/build_infographics_12l3.py --previews previews`. O script produz somente F11–F20. A reprodução byte a byte depende do ambiente, bibliotecas e fontes.
4. Executar `python tools/audit_infographics_12l3.py`. Conferir `inst/metadata/editorial_12L_3/reference_and_static_checks.csv`; 55 verificações de referência e 55 estruturais foram aprovadas nesta sessão. Comparar os SVGs com o manifesto e abrir cada figura em um navegador ou editor SVG. As prévias PNG do ZIP foram rasterizadas a partir dos SVGs com CairoSVG.
5. Conferir as figuras anteriores sem regenerá-las: `inst/metadata/editorial_12L_2/figure_manifest.csv` contém os hashes históricos. A auditoria 12L.2 original exige exatamente dez SVGs e deve ser executada sobre seu snapshot original, não sobre este.
6. Para validação do pacote, instalar R e dependências do DESCRIPTION, Rtools quando necessário e Julia para rotas opcionais. Em uma pasta superior executar `R CMD build nlrFlow` e `R CMD check --as-cran nlrFlow_0.12.0.9020.tar.gz`. Após instalação, verificar `length(list.files(system.file("infographics", package="nlrFlow"), pattern="\\.svg$"))`, esperado 20.

## Limitações

R, Rscript e Julia não disponíveis nesta sessão. Não houve execução de estimadores, testes R, compilação ou renderização nativa das vinhetas. A verificação matemática e lógica avalia as ilustrações, não o pacote. Inspeção visual preliminar das dez renderizações; revisão científica independente ainda pendente. Nenhuma pendência histórica foi encerrada. As 20 figuras F21–F40 ainda não foram produzidas.
