# nlrFlow 0.12.0.9019 | 12L.2

## Escopo e resultado

Produção dos infográficos F01 a F10 em SVG nativo (proporção 3:2), com visualizações PNG de 1500 × 1000 para inspeção. Os prompts originais da 12L.1 foram preservados. As tentativas de geração raster não foram incorporadas: uma figura individual apresentou elementos extras e duas saídas foram pranchas-resumo com métricas fictícias. A solução adotada foi desenho vetorial determinístico com Python/Matplotlib; o código-fonte está disponível em `tools/build_infographics_12l2.py`. Os gráficos representam exemplos conceituais calculados, não ajustes empíricos. F06 apresenta exclusivamente contagens do conjunto de dados de quiabo. A hierarquia experimental e a unidade de comprimento continuam não confirmadas. A revisão final interdisciplinar e integração nas vinhetas são reservadas à 12L.6. Os 30 infográficos restantes ainda não foram produzidos.

## Reprodução local no Windows 11

1. Descompactar o snapshot em uma pasta sem espaços problemáticos. Conferir `Get-FileHash -Algorithm SHA256 <arquivo.tar.gz>` com o arquivo de checksums fornecido.
2. No PowerShell, navegar até a raiz `nlrFlow`. Com Python 3 instalado, criar um ambiente virtual: `py -3 -m venv .venv`; instalar dependências com `.\.venv\Scripts\python.exe -m pip install numpy scipy matplotlib`. Para comparação byte a byte, usar as versões registradas em `inst/metadata/editorial_12L_2/runtime_versions.txt`; pequenas diferenças de ambiente, fontes ou versão podem modificar a serialização SVG sem mudar o significado científico. Não instalar `.venv` dentro de uma cópia destinada a empacotamento.
3. Executar `.\.venv\Scripts\python.exe tools/build_infographics_12l2.py --previews previews` para regenerar SVGs e PNGs. Comparar títulos, unidades, curvas, símbolos matemáticos e textos de acessibilidade. Abrir SVGs no navegador ou editor vetorial. A geração das imagens é independente do R.
4. Executar `.\.venv\Scripts\python.exe tools/audit_infographics_12l2.py` e inspecionar `inst/metadata/editorial_12L_2/reference_and_static_checks.csv`. A auditoria verifica fórmulas e dados de referência, não o desempenho de estimadores R.
5. Em R, após instalar as dependências indicadas em DESCRIPTION, executar `R CMD build nlrFlow` e `R CMD check --as-cran nlrFlow_0.12.0.9019.tar.gz` a partir da pasta superior, considerando os procedimentos anteriores de validação do pacote. Usar Rtools quando exigido por dependências compiladas. Verificar a presença dos SVGs instalados com `list.files(system.file("infographics", package="nlrFlow"), pattern="\\.svg$")`. A pasta de prompts de nível superior é excluída de R CMD build, mas `inst/infographics` contém os ativos distribuídos.

## Estado da validação

97 verificações de referência e estrutura executadas: 42 matemáticas/de dados e 55 estruturais (51 SVG, 4 estáticas gerais). Dez SVGs renderizados por CairoSVG e seus hashes reproduzidos na mesma sessão. A inspeção visual foi preliminar, com correção de glifo de integral no F08. R, Rscript e Julia não disponíveis; testes nativos, compilação, renderização de vinhetas e R CMD check não executados. O PDF único e a vinculação efetiva aos arquivos Rmd serão realizados na 12L.6. Nenhuma pendência histórica encerrada.
