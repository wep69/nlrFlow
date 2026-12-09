# nlrFlow 0.12.0.9016 | Validação da vinheta integradora em português (12J)

## Escopo

Snapshot de desenvolvimento, não arquivo produzido por `R CMD build`. V42 PT contém os mesmos 14 capítulos, 33 blocos R, 123 ocorrências de expressões matemáticas e cinco referências selecionadas de V42 EN. Os blocos R, incluindo comentários e rótulos em inglês, estão intactos; 11 têm `eval=FALSE`. Os títulos oficiais das demais vinhetas e manuais foram mantidos em inglês para facilitar a consulta. A extensão lexical aproximada da versão brasileira é 10.859 palavras. A tradução não constitui certificação de equivalência semântica por revisores independentes. As duas edições mantêm a distinção entre exemplos de referência e análises empíricas.

A auditoria estática passou em 32 verificações. As 64 referências matemáticas da 12I foram reexecutadas em cópia isolada, com CSV idêntico. Não são testes de execução nativa. R, Rscript e Julia não estão disponíveis no ambiente de elaboração. A renderização com knitr, a inspeção visual, a execução dos backends, a validação dos links HTML e `R CMD check` permanecem pendentes. As 38 pendências científicas históricas continuam abertas.

## 1. Verificação e extração no Windows 11

Em PowerShell, na pasta dos arquivos baixados, confira cada SHA-256 com o arquivo de somas entregue. Por exemplo:

```powershell
Get-FileHash -Algorithm SHA256 .\nlrFlow_0.12.0.9016_12J_source_snapshot.tar.gz
mkdir nlrFlow-12J
tar -xzf .\nlrFlow_0.12.0.9016_12J_source_snapshot.tar.gz -C .\nlrFlow-12J
cd .\nlrFlow-12J\nlrFlow
```

Mantenha uma cópia limpa do pacote e a versão 12I anterior para comparação. Execute, a partir da raiz do pacote, a auditoria estática (substitua o caminho pelo local real):

```powershell
python tools/audit_vignettes_12j.py C:\Pacotes\nlrFlow_0.12.0.9015_12I_source_snapshot.tar.gz
```

Para repetir as verificações numéricas, copie `tools/reference_vignettes_12i.py` para a subpasta `tools` de um diretório temporário isolado e execute-o nessa cópia com Python, NumPy e SciPy instalados. Compare `inst/metadata/editorial_12I/reference_checks.csv` gerado na cópia com `inst/metadata/editorial_12J/reference_replay.csv` do snapshot. Não sobrescreva registros históricos. Diferenças de representação numérica entre plataformas devem ser avaliadas pelas tolerâncias e pelos estados PASS/FAIL, não aceitas silenciosamente.

## 2. Instalação e renderização bilíngue

Use R compatível com DESCRIPTION (R >= 4.2.0), Rtools correspondente quando exigido, Pandoc, knitr e rmarkdown. Instale as dependências declaradas em DESCRIPTION. Configure separadamente os backends opcionais e não inicialize Julia ou Stan durante a renderização. Em PowerShell, na pasta que contém o diretório `nlrFlow` extraído:

```powershell
R CMD INSTALL nlrFlow
cd nlrFlow
Rscript --vanilla tools/render_vignettes_12j.R *> render-12J.log
```

Se R e Rscript não estiverem em PATH, use seus caminhos completos com o operador `&`. Confirme a versão instalada `0.12.0.9016`. O script registra o estado de ambas as edições e `sessionInfo()` em `vignette-validation-12J`. Confira código de saída, mensagens e os dois arquivos HTML. Se falhar, preserve a mensagem e o rótulo do bloco, sem esconder erros por alteração silenciosa de opções de avaliação.

## 3. Revisão científica e visual

- Compare os 14 capítulos, fórmulas, resultados numéricos, unidades, avisos e terminologia EN/PT. Observe que o texto usa vírgula decimal em prosa e ponto em código e fórmulas para preservar a identidade matemática.
- Confira equações, tabelas, acentos, títulos, quebra de linhas e acessibilidade. Os 33 blocos são idênticos, mas seus rótulos e saídas continuam em inglês. A tradução de saídas do próprio pacote não faz parte desta etapa.
- Valide separadamente os 11 laboratórios desabilitados com seus pré-requisitos. Uma execução `dry_run` não é treinamento real. O assistente interativo não deve ser executado sem interação. Consulte `VALIDATION_12I.md` para os escopos de cada laboratório.
- Os 47 links complementares de cada edição apontam para páginas esperadas. A existência dos Rmd foi verificada; os links só devem ser aceitos após renderização de todo o conjunto de 48 vinhetas na estrutura final. Os 40 infográficos são índices planejados, não imagens existentes.
- Execute os testes e a validação de exemplos anteriores, `R CMD build` e `R CMD check` em árvore limpa. Registre todas as falhas, NOTEs e WARNINGs. Não confunda uma checagem reduzida sem dependências opcionais com a aceitação integral. Consulte `VALIDATION_11G.md`, `VALIDATION_12C.md`, `VALIDATION_12I.md` e os demais roteiros históricos.

## 4. Critérios de aceitação

A equivalência estrutural foi verificada em nível de fonte. A aceitação final requer revisão linguística e científica humana, execução nativa das duas edições, validação das rotas opcionais, revisão dos exemplos e verificação visual/HTML/PDF na etapa 12M. A versão 12J não certifica lançamento.
