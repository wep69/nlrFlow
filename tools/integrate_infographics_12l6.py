"""Integrate canonical 12L.6 PNGs in R Markdown. Idempotent gallery regeneration.
Run from package root after consolidate_infographics_12l6.py. No R execution.
"""
import csv,json,re
from collections import defaultdict
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]; META=ROOT/'inst/metadata/editorial_12L_6'
rows=list(csv.DictReader((ROOT/'inst/metadata/editorial_12L_1/prompt_manifest.csv').open(encoding='utf-8')))
# Portuguese captions preserve the estimand and limits of the original English captions.
pt=[
'O fluxo não linear é iterativo: o delineamento define o estimando e o alvo de validação, e falhas diagnósticas podem exigir revisão.',
'A curvatura em relação ao preditor não determina se a regressão é não linear nos parâmetros desconhecidos.',
'Múltiplos valores iniciais podem revelar mínimos concorrentes; avalie a convergência juntamente com a admissibilidade e os diagnósticos do ajuste.',
'Famílias sigmoidais crescentes diferem na assimetria e na fração da resposta no ponto de máximo crescimento absoluto.',
'Na curva logística crescente, o máximo crescimento absoluto coincide com aceleração nula, e não com a máxima massa acumulada.',
'A tabela de médias de quiabo deriva dos registros brutos; a hierarquia experimental e a unidade de comprimento ainda não foram confirmadas.',
'Modelos de resposta à adubação representam a saturação por uma assíntota ou por um platô finito, com implicações distintas para a escolha da dose.',
'A taxa de infiltração é a derivada temporal da infiltração acumulada; sua integração recupera a lâmina de água acumulada.',
'A curva de retenção de van Genuchten relaciona o conteúdo volumétrico de água à magnitude da sucção, definida de modo consistente.',
'Langmuir e Freundlich podem apresentar ajustes semelhantes no domínio observado, mas diferem na extrapolação e no significado dos parâmetros.',
'Neste modelo, a fotossíntese bruta e a líquida diferem pela respiração no escuro; a compensação ocorre quando a assimilação líquida é zero.',
'Diagnósticos de resíduos, distribuição e influência levantam questões sobre o modelo e as observações, sem provar uma causa única.',
'A heterocedasticidade diz respeito à dispersão residual condicional e exige justificativa para o modelo de variância, não alteração automática da média.',
'A dependência experimental afeta a inferência, a reamostragem e a definição de uma divisão válida dos dados para predição.',
'Em modelos não lineares mistos, a curva dos parâmetros típicos pode diferir da resposta média populacional.',
'Resistência a observações extremas e estimação de quantis condicionais respondem a perguntas científicas distintas.',
'A censura preserva informação parcial sobre a observação registrada, enquanto o truncamento altera quais observações entram na amostra.',
'A regressão com erro de mensuração distingue o preditor latente do observado e exige pressupostos explícitos sobre os erros.',
'O bootstrap deve seguir a unidade amostral independente e preservar a estrutura de dependência necessária à análise.',
'A incerteza da média condicional difere da incerteza de uma observação futura; especifique o método e o alvo.',
'O fluxo bayesiano conecta prioris, observações e verificações preditivas posteriores, distinguindo a predição a priori da posterior.',
'Diagnósticos MCMC avaliam o comportamento e a precisão da amostragem, mas não provam a adequação científica do modelo.',
'A calibração por simulação utiliza conjuntos de dados preditivos a priori repetidos para avaliar os postos posteriores sob o modelo especificado.',
'PSIS-LOO aproxima a avaliação preditiva por exclusão de uma unidade; exige unidades compatíveis e verificação diagnóstica.',
'As partições de validação devem corresponder ao alvo preditivo: novas observações, novos grupos ou tempos futuros.',
'A predição conformal por conglomerados distingue a cobertura simultânea de um novo grupo da cobertura de uma linha escolhida aleatoriamente nesse grupo.',
'Ponderação por critérios de informação e stacking preditivo combinam modelos com objetivos distintos e requerem avaliação apropriada.',
'Sensibilidades quase colineares podem resultar em baixa identificabilidade prática, mesmo com convergência numérica.',
'Morris e decomposição de variância de Sobol respondem a questões complementares sobre a influência das entradas sob distribuições especificadas.',
'O planejamento ótimo local utiliza sensibilidades e precisão observacional para escolher medições informativas no espaço de planejamento definido.',
'Decisões de dose técnica e econômica diferem porque custos e desfechos incertos alteram a função objetivo.',
'Modelos de compartimentos distinguem estoques de fluxos; transferências internas se cancelam no balanço total de massa.',
'A estimação de parâmetros dinâmicos relaciona o modelo de observação às trajetórias numéricas, sensibilidades e informação local.',
'Neural ODEs aprendem a dinâmica diretamente, enquanto UDEs combinam um componente mecanístico explícito com uma correção aprendida.',
'O treinamento informado pela física para a formulação hídrica suportada exige verificar resíduos, condições iniciais e de contorno e balanço de água.',
'A descoberta simbólica produz equações candidatas que devem passar por verificações matemáticas, físicas e preditivas independentes.',
'O controle dinâmico seleciona um calendário limitado sob um modelo determinístico e objetivo especificados; sem validação, não é recomendação de campo.',
'Contrastes científicos comparam quantidades de curvas predefinidas usando a covariância e a escala adequadas ao modelo conjunto.',
'Equivalência frequentista e relevância prática bayesiana são procedimentos distintos, com margens cientificamente significativas predefinidas.',
'A interpretação híbrida separa magnitude de componentes, cancelamento, diagnósticos preditivos e limitações, sem alegações causais.'
]
assert len(pt)==40
ptmap=dict(zip([r['id'] for r in rows],pt))
# Original mapping and additional links explicitly justified by existing figure briefs.
main=['vignettes/v42-getting-started-tutorial.Rmd','vignettes/v42-getting-started-tutorial-pt.Rmd']
extras={'vignettes/v14-publication-outputs.Rmd':['F38','F39','F40'],'vignettes/v35-missing-physics-fertility-and-soils.Rmd':['F40'],'vignettes/v40-full-sciml-discovery-cycle.Rmd':['F40']}
mp=defaultdict(list)
for r in rows:
 for p in r['vignette_files'].split(';'):
  if p not in main: mp[p].append(r)
 for p,ids in extras.items():
  if r['id'] in ids and r not in mp[p]: mp[p].append(r)
for p in main: mp[p]=rows
beg='<!-- BEGIN 12L.6 FIGURE GALLERY -->';end='<!-- END 12L.6 FIGURE GALLERY -->'
q=lambda s:json.dumps(s,ensure_ascii=False)
records=[]
for p,rr in sorted(mp.items()):
 f=ROOT/p; s=f.read_text(encoding='utf-8'); s=re.sub(r'\n?'+re.escape(beg)+r'.*?'+re.escape(end)+r'\n?','\n',s,flags=re.S); ispt=p.endswith('-pt.Rmd')
 # These existing specific briefs remain as extension exercises; do not claim the new figure reproduces them exactly.
 s=s.replace('No figure asset is supplied yet.','The corresponding core illustrations are available in the gallery below; the brief can be used as an extension exercise.')
 s=s.replace('These are design briefs, not generated figures.','These are extension design briefs. The core illustrations are provided in the gallery below.')
 s=s.replace('They are planned illustrations, not generated or validated figures.','The core illustrations are included in the gallery below; they are not native model validation.')
 s=s.replace('They do not yet correspond to rendered figures.','Core illustrations F38–F40 are now provided in the gallery; additional brief details remain possible extension exercises.')
 s=re.sub(r'(\*\*Figure brief F\d+(?:–F\d+)?) \(planned\)(\.\*\*)',r'\1 (optional extension exercise)\2',s)
 if p in main:
  s=s.replace('## Planned scientific figures','## Scientific infographic index').replace('## Infográficos científicos planejados','## Índice dos infográficos científicos')
  s=s.replace('The 40 planned figures are indexed by topic, not embedded as finished artwork.','The 40 figures are indexed by topic and included in the gallery below.').replace('Os 40 infográficos planejados são indexados por tema, e não inseridos como ilustrações concluídas.','Os 40 infográficos são indexados por tema e incluídos na galeria abaixo.')
  s=s.replace('The 40 figure identifiers below correspond to the editorial plan. They are textual navigation entries only: no images have been created or inserted at this stage. These descriptions will guide figure production and caption review in 12L. They do not stand for actual observed figures or empirical results.','The 40 identifiers below link to the completed teaching illustrations in the gallery. The figures do not constitute empirical results or native package validation.')
  s=s.replace('Os 40 identificadores de figuras a seguir correspondem ao plano editorial. São apenas entradas textuais para navegação: nenhuma imagem foi criada ou inserida nesta etapa. Essas descrições orientarão a produção das figuras e a revisão de legendas na 12L. Não representam figuras observadas ou resultados empíricos.','Os 40 identificadores abaixo remetem às ilustrações didáticas concluídas na galeria. As figuras não constituem resultados empíricos nem validação nativa do pacote.')
  s=s.replace('| Figure ID | Planned topic |','| Figure ID | Topic |').replace('| ID da figura | Tema planejado |','| ID da figura | Tema |')
  s=re.sub(r'^\| (F\d{2}) \|',lambda m:f'| [{m[1]}](#fig-{m[1].lower()}) |',s,flags=re.M)
 hdr='## Galeria de infográficos científicos' if ispt else '## Scientific infographic gallery'
 desc=('As ilustrações têm rótulos originais em inglês e legendas em português. Os gráficos são conceituais ou calculados; somente F06 utiliza contagens registradas de quiabo. Não representam novos ajustes do pacote. As versões SVG editáveis estão em `inst/infographics` no pacote-fonte e em `system.file("infographics", package = "nlrFlow")` após a instalação.' if ispt else 'The figures are conceptual or computed teaching illustrations; only F06 uses recorded okra counts. They do not represent new native package fits. Any earlier figure briefs with more specific scenarios remain optional extension exercises, not exact descriptions of the artwork. Editable SVG originals are in `inst/infographics` in the source and `system.file("infographics", package = "nlrFlow")` after installation.')
 setup='''```{r infographic-path-12l6, include=FALSE, eval=TRUE}
.nlrflow_figure_path_12l6 <- function(name) {
  candidates <- c(file.path("..", "inst", "infographics", "png", name),
                  file.path("inst", "infographics", "png", name),
                  system.file("infographics", "png", name, package = "nlrFlow"))
  candidates <- candidates[nzchar(candidates) & file.exists(candidates)]
  if (!length(candidates)) stop("nlrFlow infographic missing: ", name)
  normalizePath(candidates[[1]], winslash = "/", mustWork = TRUE)
}
```'''
 blocks=[beg,hdr,desc,setup]
 for r in rr:
  id=r['id']; title=r['title_en']; cap=ptmap[id] if ispt else r['caption']; alt=(cap+' Rótulos da figura em inglês. '+r['alt_text']) if ispt else r['alt_text']; name=r['asset_stem']+'.png'; label=id.lower();
  blocks.append(f'### {id} | {title} {{#fig-{label}}}\n\n```{{r infographic-{label}-12l6, echo=FALSE, eval=TRUE, out.width="100%", fig.cap={q(id+". "+cap)}, fig.alt={q(alt)}, error=FALSE}}\nknitr::include_graphics(.nlrflow_figure_path_12l6({q(name)}), rel_path = FALSE, auto_pdf = FALSE)\n```')
  records.append(dict(vignette=p,id=id,asset=name,anchor='fig-'+label,language='pt-BR' if ispt else 'en',caption=cap,mapping='integrative_all' if p in main else ('original' if p in r['vignette_files'].split(';') else 'additional_existing_brief'),native_render='PENDING'))
 blocks.append(end); f.write_text(s.rstrip()+'\n\n'+'\n\n'.join(blocks)+'\n',encoding='utf-8')
with (META/'vignette_figure_mapping.csv').open('w',newline='',encoding='utf-8') as f:
 w=csv.DictWriter(f,fieldnames=list(records[0]));w.writeheader();w.writerows(records)
print(len(mp),'vignettes;',len(records),'figure placements')
