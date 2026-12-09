# Validação local da 03E (Windows 11)

Estado: R e Julia indisponíveis no ambiente de desenvolvimento; nenhum teste R foi executado. O TAR.GZ é um snapshot fonte, não um binário instalado nem um resultado de R CMD build.

## 1. Preparação

Extraia o snapshot 03D (0.3.2.9004) e o 03E (0.4.0) em diretórios distintos, por exemplo `C:\nlrflow\03D\nlrFlow` e `C:\nlrflow\03E\nlrFlow`. Confira os SHA-256 com `Get-FileHash -Algorithm SHA256`. Use a mesma versão do R, os mesmos pacotes de backend e bibliotecas locais separadas. Não sobrescreva RDS originais. Instale Rtools correspondente ao R se necessário. Instale `testthat`, `minpack.lm`, `magrittr`, `digest` e dependências necessárias antes dos testes.

## 2. Teste de instalação e migração efetiva (PowerShell)

Com R e Rscript no PATH, execute em sequência; não prossiga se `$LASTEXITCODE` for diferente de zero. Ajuste caminhos, mantendo as bibliotecas e os resultados separados.

```powershell
New-Item -ItemType Directory -Force C:\nlrflow\lib03D,C:\nlrflow\lib03E
R.exe CMD INSTALL --library=C:\nlrflow\lib03D C:\nlrflow\03D\nlrFlow
R.exe CMD INSTALL --library=C:\nlrflow\lib03E C:\nlrflow\03E\nlrFlow
Rscript.exe C:\nlrflow\03E\nlrFlow\tools\validate_migration_03e.R create C:\nlrflow\lib03D C:\nlrflow\fixture03D
Rscript.exe C:\nlrflow\03E\nlrFlow\tools\validate_migration_03e.R check C:\nlrflow\lib03E C:\nlrflow\fixture03D
```

O diretório fixture03D deve ser novo. Repita com o snapshot 03C, outra biblioteca e outro diretório de fixtures. O script produz três ajustes reais por versão (pesos, delineamento e omissões), guarda os resultados originais e verifica a migração em sessão distinta. Execute o teste somente com RDS criados localmente. Mudanças de versão do R ou backend devem exigir reajuste. Uma execução malsucedida não deve ser convertida em aprovação por alteração de metadados.

## 3. Validação integrada

```powershell
Rscript.exe C:\nlrflow\03E\nlrFlow\tools\validate_release.R C:\nlrflow\03E\nlrFlow core C:\nlrflow\check03E-core
Rscript.exe C:\nlrflow\03E\nlrFlow\tools\validate_release.R C:\nlrflow\03E\nlrFlow full C:\nlrflow\check03E-full
```

Use diretórios de saída novos; o perfil full exige todos os Suggests. Examine os logs de instalação, parse, testes e R CMD check. O gate exige `Status: OK`, mas skips e métodos opcionais ainda requerem evidência separada. Os 171 blocos test_that incluem os 10 cenários 03E; a contagem não comprova execução. Valide os testes 03A (delineamento), 03B (amostra), 03C (backend), 03D (cache/ambiente) e 03E (migração). Execute também os protocolos Julia/PySR das etapas anteriores, com ambiente efetivamente resolvido. Preserve logs, sessionInfo, hashes e Project/Manifest. Os testes de concorrência real, validade científica e benchmarks continuam pendentes.
