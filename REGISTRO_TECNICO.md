# Portal3D - Registro técnico, retrospectiva e decisões de engenharia

**Projeto:** PSI3572 - Computação Visual, Escola Politécnica da USP, 2026  
**Equipe:** Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa  
**Referência:** [`release/portal3d`, commit `07fa892ebb37a7234e291dac0378fc0f0934be23`](https://github.com/VRoccoT/Godot-Portal-Game/tree/07fa892ebb37a7234e291dac0378fc0f0934be23).  
**Versão acadêmica:** [`Final`, commit `cb692e39443c34036b5e4616d9e6e832812c3276`](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276). A apresentação foi realizada em 11/12/2026. A release é um aprimoramento posterior independente, não uma substituição da entrega.

## 1. Finalidade e qualidade da evidência

Este documento registra o que foi desenvolvido, por que determinadas soluções foram adotadas, o que falhou durante o desenvolvimento, como foi tratado e o que permanece limitado. Complementa o [README.md](README.md), que explica como executar o projeto, e [MELHORIAS_FUTURAS.md](MELHORIAS_FUTURAS.md), que define propostas e critérios de evolução (M01-M23). Não constitui relatório de entrega acadêmica nem autorização para alterar código.

A evidência combina inspeção estática do código publicado, histórico de integração, scripts intermediários preservados durante o trabalho e relatos de testes do grupo. Os testes de execução aqui mencionados foram feitos pelo grupo; não foram reexecutados durante esta revisão. Os resultados de uma versão anterior não são automaticamente atribuídos à release ou à Final. Quando não há log bruto, não se infere precisão adicional. Os problemas recebem identificadores P; limitações atuais recebem L; decisões recebem D; riscos ainda sem reprodução recebem R.

**Estados utilizados:** corrigido nos testes relatados (não significa ausência universal de regressões); mitigado (solução reduz o problema, mas não o elimina em todos os casos); aceito (limitação ou escolha de escopo); pendente (validação ou investigação necessária). Hipóteses causais são distinguidas de defeitos demonstráveis por inspeção.

## 2. Resultado implementado e arquitetura

O protótipo integra um ambiente 3D navegável, dois portais relocáveis e interligados, câmeras virtuais, renderização recursiva de profundidade finita, travessia bidirecional, transformação da velocidade, um cubo transportável, controles e menu. A arena contém obstáculos, plataformas, cobertura parcial, janela transparente com abertura circular e recursos gráficos. O ambiente de referência foi Windows/Godot 4.7, Forward+ e Jolt Physics; Vulkan foi a configuração de renderização adotada após testes de estabilidade.

| Componente | Implementação consolidada | Dependência ou restrição relevante |
| --- | --- | --- |
| `jogador.gd` | Movimento, captura de entrada, raycasting, posicionamento, verificação da trajetória/cápsula, manipulação do cubo | Controlador concentra várias responsabilidades; dimensões e tolerâncias fixas |
| `portal.gd` | Transformação espacial, SubViewports, recursão, máscaras, teletransporte de jogador e corpos rígidos | Duas cadeias A/B; física do jogador também depende de `jogador.gd` |
| `portal.gdshader` | Composição da textura em `SCREEN_UV`, bordas, conversão de cor | Renderização indireta por textura, não abertura geométrica do mundo |
| `CenarioComCorte.gdshader`, `JanelaComCorte.gdshader` | Descarte por semiespaço e identificação da cadeia de câmera | Janela mantém transparência; recorte depende de plano e tolerâncias |
| `sala_grande.tscn` | Arena, geometrias e colisores, janela, personagem e instâncias | Suportes válidos de portal limitados às caixas compatíveis |
| `bloco.tscn` | Corpo rígido transportável de lado nominal 0,8 m, textura em material com clipping | Manipulação e margens calibradas para este objeto |
| `MenuControles.gd`, `MenuControles.tscn`, `project.godot` | Menu de início/pausa, mapeamentos de entrada e configurações do projeto | Gamepad integrado, não testado fisicamente na release |

### 2.1. Modelo geométrico e físico

Para referenciais de entrada e saída A/B com matrizes homogêneas `M_A` e `M_B`, a transformação é `T_AB = M_B R_y(pi) inverse(M_A)`. A câmera virtual usa a transformação completa; a velocidade linear e angular usam a parte rotacional (para referenciais ortonormais). O jogador permanece vertical no mundo: yaw e pitch são reconstruídos a partir da direção transformada, com pitch limitado a ±89°, sem preservar roll arbitrário.

A travessia do jogador verifica a trajetória próxima ao plano e a projeção da cápsula em ambas as aberturas, habilita temporariamente exceção de colisão com o suporte, detecta cruzamento do centro, posiciona a saída com folga e restaura a colisão. O cubo usa uma lógica própria com Area3D e bloqueio temporário de novo teletransporte. O sistema não realiza integração física simultânea de dois espaços nem conservação de energia universal. A compensação piso-piso desconta apenas a elevação artificial introduzida pela saída, não a diferença real de altura entre portais.

### 2.2. Parâmetros de referência (código da release)

| Parâmetro | Valor | Motivo/observação |
| --- | --- | --- |
| Abertura | 2,0 × 3,5 m | Dimensões usadas em verificações e renderização |
| Cápsula do jogador | raio 0,5 m; semissegmento 0,5 m (altura total 2 m) | Modelo de suporte para teste da abertura |
| Velocidade de marcha e salto | 5 m/s; 4,5 m/s | Parâmetros de controle |
| Aceleração/desaceleração no chão; controle aéreo | 30; 24; 8 m/s² | Controle limitado, preservando impulso aéreo |
| Afastamento visual do portal | 0,05 m | Separação do plano da superfície |
| Margem na superfície | 0,02 m | Substitui as antigas margens de 0,44-0,55 m |
| Centro mínimo em superfície vertical | y = 2,20 m no mundo | Restrição absoluta ainda existente |
| Margem de travessia da cápsula | 0,02 m | Segurança geométrica; não confundir com clipping |
| Tolerância adicional na borda inferior vertical | 0,06 m | Permite entrada caminhando |
| Folga mínima na saída do jogador | 0,55 + 0,50 × abs(normal.y) m | 0,55 m em paredes, 1,05 m em planos horizontais |
| Cubo livre | deslocamento de saída 0,65 m; cooldown 0,15 s | Evita interpenetração e reentrada imediata; não garante todos os casos |
| Cubo segurado | folga conservadora 0,72 m; alcance inicial 3,5 m | Baseado na esfera envolvente do cubo; ganho linear 18,0 |
| Tolerância de clipping | cenário/janela 0,02 m; cubo 0,06 m | Preserva faces próximas à superfície |
| Recursão | padrão 3 níveis; configuração 1-4 | Máximo finito, duas cadeias |
| Escalas lineares dos SubViewports | 0,75; 0,50; 0,35; 0,25 | Redução de custo de níveis internos |
| Near virtual | max(0,05 m, menor profundidade dos quatro cantos - 0,10 m) | Aproximação de recorte, combinada com shader |
| Identificação das câmeras | bits 18/19 (índice a partir de zero) | Separados dos bits 10-17 das telas recursivas |

Os valores são parâmetros de implementação, não tolerâncias universalmente ótimas. Vários estão repetidos em funções ou cenas; M15 trata a centralização. O significado de metro assume a escala adotada no cenário.

## 3. Histórico de desenvolvimento e integração

| Marco | Referência | Resultado |
| --- | --- | --- |
| Planejamento de frentes A/B/C/D | Plano de equipe v1.1, 06/11/2026 | Renderização; travessia/movimentação; shaders/clipping; ambiente, testes e integração. O plano inicial era proposta, não prova de execução. |
| Frente B e contribuições paralelas | `feature/teleportation`, `feature/portal-collision`, `visualisação-correta`, `portal-recursivo`, `cenas` | Desenvolvimento incremental e testes por frente. |
| Integração física, recursão e objetos | [`9bef5c1`](https://github.com/VRoccoT/Godot-Portal-Game/commit/9bef5c1292aff106f10b3c9fd4613327608a1fdd) | União das contribuições e correções de câmera/objetos. |
| Integração do ambiente | [`6a57566`](https://github.com/VRoccoT/Godot-Portal-Game/commit/6a5756649a1a1765edc52f06d2c5da503a94ba49) | Geometria texturizada, colisores independentes, materiais com clipping. |
| Acabamento e correções físicas | [`609340b`](https://github.com/VRoccoT/Godot-Portal-Game/commit/609340b3bdd6085a9a6149eaba1ad398feac8fdf) | Personagem, iluminação, céu, proteção no transporte e compensação de energia. |
| Geometria e desempenho | [`8f0109e`](https://github.com/VRoccoT/Godot-Portal-Game/commit/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70) | Janela restaurada, plataformas, paredes e cobertura, otimizações de renderização. |
| Apresentação | [`cb692e3`](https://github.com/VRoccoT/Godot-Portal-Game/commit/cb692e39443c34036b5e4616d9e6e832812c3276), `Final` | Demonstração apresentada com sucesso segundo o grupo; não implica os testes posteriores da release. |
| Consolidação posterior | `release/portal3d`, merge a partir de `8f0109e` e `cb692e3` | Preservação da física/renderização da integração, incorporação seletiva de menu, gamepad, textura e ideias de posicionamento da Final. |
| Correções e documentação | [`09023cf`](https://github.com/VRoccoT/Godot-Portal-Game/tree/09023cfe573698c903af210f85f97e0fba8de417) e [`07fa892`](https://github.com/VRoccoT/Godot-Portal-Game/tree/07fa892ebb37a7234e291dac0378fc0f0934be23) | Release publicada com correção do clipping do cubo, backlog e validação documentada. |

A branch `main` continua padrão e base histórica (`0a9acf4`). A alteração de branch padrão foi considerada, mas não executada, pois exige administração do repositório e o usuário decidiu não solicitar a alteração ao proprietário. As branches originais foram preservadas.

## 4. Problemas encontrados, soluções empregadas e evidências

### 4.1. Travessia e física

| ID | Problema observado | Diagnóstico e solução empregada | Resultado/estado |
| --- | --- | --- | --- |
| P01 | Necessidade de atravessar apenas pela abertura, em ambos os sentidos, sem liberar a parede inteira indevidamente | Validação da trajetória e projeção da cápsula nas duas aberturas; exceção temporária apenas para o suporte; restauração de colisão e correção de posição se a trajetória deixar de ser válida | Testes frontais bidirecionais e laterais na frente B; testes posteriores de colisão fora da abertura passaram. Mitigado por lógica geométrica; M08. |
| P02 | Transição de orientação e impulso em portais com diferentes orientações | Transformação de referenciais e da velocidade; manutenção de yaw/pitch do jogador, verticalidade e controle aéreo que não apaga o impulso já adquirido | Travessia parede-teto e recuperação do controle relatadas como aprovadas em 09/12; integração geral aprovada. Limitações L01/L03. |
| P03 | Ganho artificial de altura em ciclos piso-piso | Reposicionamento de segurança na saída introduzia elevação artificial. Descontar `g*delta_h` da energia cinética específica vertical (equivalentemente, `2*g*delta_h` de `v_y²`), limitando o resultado a zero e mantendo o sinal e as componentes tangenciais; apenas para dois portais voltados para cima | Teste anterior do jogador sem aumento progressivo de altura passou; bloco apresentou perda progressiva de altura (resultado parcial). A contribuição do damping padrão foi aventada, não isolada. Mitigado, não conservação perfeita. M07. |
| P04 | Jogador lançado/impulsionado pelo contato com o cubo | Desativar herança automática de velocidade de plataformas (`platform_floor_layers=0`, `platform_wall_layers=0`, `platform_on_leave` sem impulso); separar movimento do jogador e retenção do corpo rígido | Estabilização relatada durante a integração; empurrar o cubo caminhando não se tornou objetivo validado. L07/M16. |
| P05 | Entrada caminhando falhava após reduzir a margem da abertura para 2 cm; precisava saltar | Borda inferior da abertura próxima ao piso, incompatível com a folga da cápsula. Adotar tolerância inferior adicional de 6 cm só para portais verticais e aplicá-la também ao limitador tangencial | 4/4 testes direcionados aprovados, incluindo entrada parede/obstáculo, ida e volta e colisão fora da abertura. Corrigido nos casos testados. Pequeno degrau residual, L01. |
| P06 | Deriva lateral em travessias repetidas e trajetória aproximadamente circular em queda chão-teto | Centros desalinhados, componentes tangenciais e orientação relativa são causas geométricas possíveis. Não há demonstração de erro sistemático adicional do controlador. Alinhamento automático foi proposto, mas rejeitado; preservada a transformação espacial | Aceito como comportamento possivelmente esperado; instrumentação necessária para distinguir erro de implementação. L02/M06/M07. |

### 4.2. Manipulação de objetos

| ID | Problema observado | Diagnóstico e solução empregada | Resultado/estado |
| --- | --- | --- | --- |
| P07 | Cubo segurado oscilava e podia sofrer movimentos bruscos na passagem | Transformar o ponto de retenção e o referencial do objeto; controle de velocidade linear proporcional ao erro e controle angular por quaternion, com limites de passo/velocidade; tratar estados de transição em vez de puxar entre regiões distantes | Transporte funcional validado; leve oscilação de retorno já foi considerada aceitável em etapa anterior. Mitigado, não garantia de ausência de jitter. M02/M16. |
| P08 | Cubo podia sobrepor-se à cápsula quando segurado, especialmente em espaços apertados e na saída | Checar distância à cápsula, trajetória do alvo e volume livre; quando necessário bloquear o destino, manter o objeto onde está ou buscar posição livre e soltá-lo; exceção jogador-cubo durante retenção | Testes de transporte e manipulação passaram; soltura em espaços apertados pode ocorrer por projeto. Mitigado. L07/M08/M16. |
| P09 | Reentrada imediata ou conflito entre transporte livre e objeto segurado | Metadados de estado, geração do cooldown de 0,15 s, limpeza de exceções ao desativar/reposicionar e separação do controle de corpos livres/segurados | Código confirma mecanismos; transporte do cubo aprovado no conjunto de testes, mas não há cobertura exaustiva de reentrada em alta velocidade. Mitigado. M08. |

### 4.3. Renderização, recorte e desempenho

| ID | Problema observado | Diagnóstico e solução empregada | Resultado/estado |
| --- | --- | --- | --- |
| P10 | Artefatos de câmera/parede quando o jogador atravessa e o plano near cruza a tela | Ajuste visual da câmera próximo à abertura, antes da atualização das câmeras virtuais; posição nominal restaurada para física e raycasts; near virtual dinâmico e descarte de fragmentos | Melhoria observada, mas pequena descontinuidade de imagem permaneceu. Mitigado. L01/M01/M11. |
| P11 | Inconsistência de luminosidade/cor entre a visão direta e a visão pelos portais | Evitar repetição de tone mapping e ajustes; ambiente virtual separado, tone mapper linear e exposição 1; conversão sRGB-linear na composição | Ajuste aplicado e visualização aprovada nos testes posteriores. Não há calibração colorimétrica nem teste exaustivo por nível. Mitigado. M13. |
| P12 | Congelamentos de renderização e queda de desempenho com recursão | A configuração D3D12 apresentou congelamentos; remoção da seleção explícita do driver e retorno ao Vulkan no Windows. Reduzir escalas de resolução, limitar profundidade padrão e desativar SubViewports de cadeias não visíveis | Vulkan eliminou os congelamentos observados no ambiente testado; desempenho considerado suficiente para a demonstração. Causa de baixo nível do congelamento não isolada. L08/M12. |
| P13 | Parte do cenário desaparecia ao ficar lateralmente junto de dois portais no mesmo obstáculo; R não normalizava imediatamente o cenário | Shader antigo identificava câmeras por distância entre posições (<0,05 m), com possibilidade de coincidência com a câmera principal; desativação não zerava o estado global de recorte. Substituir identificação por máscaras de câmera exclusivas e limpar normais/parâmetros ao desativar | 6/6 testes direcionados passaram: bug lateral eliminado, clipping, recursão, janela, travessia e ausência de congelamento/erros observados. Corrigido no caso relatado. |
| P14 | Face próxima do cubo desaparecia quando vista pelo outro portal, especialmente junto ao chão | O plano visual está 0,05 m à frente do suporte e a tolerância original de clipping era 0,02 m; existe uma faixa junto à superfície suscetível a descarte. Parametrizar folga do shader e usar 0,06 m apenas no material do cubo; preservar 0,02 m no cenário/janela | 4/4 testes direcionados aprovados após a correção, incluindo chão, parede, transporte e recursão. Correção empírica eficaz, não representação parcial em dois espaços. L04/M02. |

### 4.4. Geometria, controles e integração

| ID | Problema ou necessidade observada | Solução empregada | Resultado/estado |
| --- | --- | --- | --- |
| P15 | Dificuldade de encaixe de portais nas bordas e faces do cenário | Ajuste automático do candidato dentro do suporte, busca limitada de posições próximas e verificação volumétrica de obstrução. Redução da margem de 44-55 cm para 2 cm; manter folgas físicas independentes | Posicionamento automático: 8/8 testes; margens reduzidas: 7/8, com entrada caminhando reprovada e depois corrigida em P05. Aceito nos casos testados. |
| P16 | Geometria inicial restringia demonstrações de plataformas, cobertura e passagem pela abertura da janela | Colisores de caixas independentes, ampliação das plataformas/paredes, cobertura parcial e janela CSG com abertura circular | Testes complementares de acesso, disparos e travessia passaram na integração. Janela intencionalmente não portalável; M05. |
| P17 | Textura do cubo da Final usava material que não preservava o clipping da integração | Incorporar a textura ao ShaderMaterial do cubo, mantendo o shader de recorte; posteriormente aplicar P14 | Testes da textura, transporte e recorte passaram. |
| P18 | Conflito entre confirmação do menu e salto: Enter acionava também o jogador | Separar ação de salto de `ui_accept`, fazer o menu controlar pausa/captura do mouse e bloquear salto até soltar o botão após sair do menu | 4/4 testes de regressão de Enter, Espaço e Esc passaram. Gamepad não validado fisicamente. |
| P19 | Divergência entre a versão demonstrada e a integração, com risco de perder correções físicas/gráficas | Merge em worktree/branch separada, integração como base, incorporação seletiva da Final, resolução dos conflitos sem adotar indiscriminadamente sua física | Merge concluído, release publicada; histórico e branches originais preservados. |
| P20 | Arquivos ZIP, temporários do editor e imagem sem referência presentes no repositório | Remover da árvore consolidada (não do histórico), ignorar `*.tmp`, preservar recursos efetivamente usados; revisão de `git diff --check`, README e créditos | Inspeção e clone limpo aprovados antes da última correção do cubo. Não houve limpeza destrutiva de histórico. |

## 5. Limitações atuais e problemas em aberto

| ID | Limitação e classificação | Efeito/condições | Decisão vigente e próxima ação |
| --- | --- | --- | --- |
| L01 | Descontinuidade visual e pequenos degraus (observados) | Reposicionamento discreto e folgas de saída; câmera ajustada; diferença de altura entre centros pode mudar a altura relativa | Aceitar na release; medir e melhorar transição visual sem sacrificar colisões. M01/M07/M11. |
| L02 | Deriva/rotação em ciclos sucessivos (observadas) | Queda ou caminhada infinitas dependem da posição/orientação dos portais e da trajetória. Não demonstrado erro numérico sistemático na release | Não alinhar, recentralizar ou zerar velocidades artificialmente. Medir com M06. |
| L03 | Física não rigorosamente conservativa (código e teste anterior) | Folga de saída, perda do restante do passo no cruzamento, manutenção da verticalidade, compensação localizada, amortecimento e cooldown; perda de altura do cubo em teste piso-piso anterior | Aceitar modelo aproximado; investigar energia e altas velocidades. M07/M08/M17. |
| L04 | Ausência de renderização complementar durante a passagem (código) | Um objeto parcialmente atravessado não possui representação visual recortada equivalente em ambos os espaços; P14 corrige apenas faces próximas | M02, com representação física autoritativa única. |
| L05 | Aquisição remota não implementada (código) | `_tentar_pegar_objeto` usa raycast direto e alcance; o sistema já permite transportar um cubo previamente segurado por portal | M03, raycast transformado com alcance restante e oclusão. |
| L06 | Superfícies restritas (código) | Exige StaticBody3D com CollisionShape3D/BoxShape3D; janela CSG não aceita portal; altura mínima global; sem suporte geral a inclinações/movimento | M05/M10/M18. Preservar janela e colisões atuais. |
| L07 | Manipulação simplificada (código e observações anteriores) | Folgas e controle calibrados para o cubo; retenção pode ser bloqueada ou terminar em soltura; contato passivo/puxar outros objetos não generalizado | Aceitar proteção do jogador; M08/M16. |
| L08 | Custo gráfico e profundidade finita (código/testes) | Até quatro níveis por cadeia, três por padrão. Qualidade decresce nos níveis internos; hardware, resolução e driver influenciam desempenho | Vulkan, culling e escalas fixas como baseline; M12/M14. |
| L09 | Recorte e cor aproximados (código) | Near dinâmico e discard não equivalem a matriz de projeção oblíqua; possíveis casos extremos de ângulo, transparência, sombras ou profundidade | Não alegar precisão óptica universal; M11/M13. |
| L10 | Ausência de transporte de luz, som e raios (escopo) | Imagem do destino aparece, mas não há propagação simulada de energia luminosa, acústica ou raios entre regiões | M04/M22 como pesquisa/expansão. |
| L11 | Gamepad não testado fisicamente (pendência) | Mapeamento integrado e menu funcional no teclado; deadzones, dispositivos, hotplug e diferenças de hardware sem validação | Testar quando houver controle. M20. |
| L12 | Procedência parcial da textura do cubo (pendência) | Origem em IA informada pelo grupo; ferramenta, termos de uso e eventual autorização de redistribuição não confirmados | Documentar sem inferir licença; M23. |
| L13 | Validação não exaustiva (processo) | Testes manuais em um ambiente de referência; clone limpo aprovado antes de P14, testes direcionados depois; sem bateria automatizada, matriz de hardware ou benchmark controlado | M06/M14/M23; não transferir resultados entre versões. |
| L14 | Arquitetura com dois portais fixos e forte acoplamento (código) | Par A/B, bits e parâmetros compartilhados, scripts extensos; expansão para vários pares ou outros objetos não é direta | M15/M19; refatoração incremental protegida por testes. |

### 5.1. Riscos identificados por inspeção estática - ainda não reproduzidos

| ID | Evidência no código | Risco a investigar | Teste discriminante / backlog |
| --- | --- | --- | --- |
| R01 | `_portais_sobrepostos` aplica SAT 2D sem verificar coplanaridade, e é chamado quando ambos os portais têm o mesmo suporte | Dois portais em faces distintas do mesmo objeto podem ser rejeitados indevidamente | Colocar em faces opostas e adjacentes de um obstáculo; diferenciar sobreposição em mesma face de interseção em faces diferentes. M09. |
| R02 | `_physics_process` de `portal.gd` verifica centro do corpo rígido dentro de limites fixos e usa Area3D; não verifica toda a extensão orientada | Cubo rotacionado/próximo da borda ou objeto maior pode interpenetrar ou cruzar indevidamente; cooldown pode impedir nova passagem legítima | Casos próximos às quinas, rotações, diferentes tamanhos, velocidades altas e travessias rápidas. M08/M16. |
| R03 | `_trajetoria_valida` testa as duas aberturas, mas a passagem é discreta; `_finalizar_travessia` interpola até o plano e não consome o restante do passo no destino | Descontinuidades e erros dependentes da velocidade/passo físico, principalmente em cadeias rápidas | Medir cruzamento real, resto do passo, posição e velocidade teóricas/efetivas. M06/M07. |
| R04 | `_desencostar_de_obstrucoes` busca posições em quatro direções e distâncias discretas até 1,5 m; não há busca contínua/global | Solução válida diagonal ou entre amostras pode ser ignorada; posição ajustada pode ficar distante do ponto pretendido | Testar cantos, obstáculos combinados e superfícies apertadas; fornecer feedback de rejeição. M10. |
| R05 | `_soltar_objeto` restaura gravidade a 1 e amortecimento angular a 0; `_atualizar_objeto_segurado` usa dimensões fixas | Outros objetos podem perder parâmetros físicos originais ou comportamento de retenção adequado | Objetos de massa, dimensão, damping e escala de gravidade diferentes. M16. |
| R06 | Após a migração para máscaras de câmera, ainda existem uniforms/atualizações de posições `corte_*_cam*` | Estado legado e custo/manutenção desnecessários; remoção sem análise pode afetar dependências | Buscar referências em todos os materiais e testar clipping após eventual limpeza. M15. |
| R07 | A identificação da câmera utiliza bits reservados 18/19, e a recursão ocupa 10-17 | Novos objetos/pares que reutilizem as camadas podem aparecer ou recortar incorretamente | Definir contrato de camadas, checagem de conflitos e testes de máscaras; M15/M19. |

Esses riscos são hipóteses de comportamento decorrentes da leitura do código; não se deve contabilizá-los como bugs reproduzidos nem fazer correções sem validação.

## 6. Validação e resultados registrados

### 6.1. Testes funcionais

| Bateria / versão | Resultado relatado | Interpretação e limites |
| --- | --- | --- |
| Frente B, 13/11/2026 | Lateral sem teleporte; frontal bidirecional aprovado | Testes iniciais, não validação completa da release. |
| Parede-teto, 09/12/2026 | Travessia, velocidade descendente, direção de visão e recuperação de controle aprovadas | Teste anterior à release. |
| Piso-piso, 11/12/2026 | Jogador sem ganho progressivo de altura; bloco parcial, com perda progressiva | Não equivale à conservação de energia geral; não repetido especificamente após todas as alterações. |
| Menu e textura | 7 aprovados, gamepad não testado; Enter também pulava | A observação gerou P18, apesar de os testes principais terem passado. |
| Separação da ação de salto | 4/4 | Enter não inicia salto, Espaço e Esc preservados. |
| Posicionamento automático | 8/8 | Paredes, bordas, obstáculos, sobreposição, planos horizontais, janela, jogador/cubo, estabilidade. |
| Margens de 2 cm | 7/8 | Entrada próxima às bordas falhou caminhando; problema visual lateral também observado. |
| Tolerância inferior de travessia | 4/4 | Entrada caminhando, ida e volta, colisão fora da abertura; pequeno degrau permaneceu. |
| Identificação das câmeras | 6/6 | Bug lateral eliminado; clipping, recursão, janela, travessia e estabilidade preservados. |
| Clone limpo antes da última correção do cubo | 6/6 | Importação, menu/movimento, posicionamento, renderização/recursão, jogador e cubo. |
| Correção final de clipping do cubo | 4/4 | Chão, parede, cubo em travessia e recorte/recursão do cenário. Bateria completa em novo clone não foi repetida. |

Não somar essas baterias como se fossem casos independentes de uma única versão. Não houve comprovação de cobertura total ou de ausência universal de erros; a conclusão é de suficiência funcional nos cenários relatados.

### 6.2. Desempenho e ciclos longos - dados históricos, não benchmark da release

- Na integração anterior, foram relatados aproximadamente 30 FPS com o par de portais, 25 FPS em condição recursiva e 50 FPS afastado dos portais. O grupo aceitou o desempenho observado para a demonstração. Não há aqui série bruta, especificação completa de hardware, resolução e tempos CPU/GPU; não é comparação reproduzível nem promessa de desempenho. Não calcular ganhos percentuais a partir desses números.
- Um teste anterior de queda chão-teto foi descrito no histórico como 203 travessias consecutivas, velocidade máxima de 248,26 m/s, raio aproximado de 0,505-0,517 m e rotação média de 1,203° por travessia. O teste foi interrompido pelo usuário com WASD. São números de uma síntese anterior, não de um log bruto revalidado nesta revisão. A trajetória circular de raio aproximadamente constante é compatível com rotação relativa entre referenciais, mas não prova a causa exata nem estabelece estabilidade da release atual. Para uso como dado quantitativo no relatório acadêmico, recuperar os logs e identificar o commit/condições do teste.
- Não foi realizado perfilamento sistemático de tempo de frame, custo por SubViewport, latência de entrada, erro energético ou taxa de falhas. Criar baseline reproduzível é prioridade M06/M12/M14.

## 7. Decisões de engenharia e alternativas

| ID | Decisão vigente | Alternativa considerada e motivo da escolha | Custo/consequência | Rever se... |
| --- | --- | --- | --- | --- |
| D01 | Manter `Final` como entrega; release independente | Substituir a versão apresentada ou fazer merge na main foi descartado | Dois estados de software que precisam ser descritos separadamente | O grupo alterar formalmente a versão de entrega |
| D02 | Usar integração como base e incorporar seletivamente a Final | Merge indiscriminado poderia perder física, geometria e otimizações validadas | Mais trabalho de resolução, mas preservação de resultados | For necessária nova integração com divergências |
| D03 | Preservar a transformação espacial e liberdade de posicionamento | Alinhamento automático chão-teto ou paredes opostas, recentralização e zerar deriva foram considerados e não adotados | Ciclos infinitos podem exigir posicionamento/orientação cuidadosos | Medições distinguirem erro real de transformação ou for criado modo opcional explícito |
| D04 | Manter jogador vertical e gravidade global | Rotação corporal/roll e gravidade transformada aumentariam a complexidade de controle e colisão | Orientação completa não preservada em todos os casos | M17 tiver objetivo próprio e testes adequados |
| D05 | Colisão por exceção temporária com validação geométrica | Recorte físico real de geometria ou colisão simultânea nos dois espaços seriam mais abrangentes, porém complexos | Necessidade de folgas e correções; riscos de borda | M08 demonstrar alternativa segura |
| D06 | Compensar somente elevação artificial piso-piso | Remover folga ou cancelar diferença real de altura comprometeria colisão/transformação | Não resolve todos os pares nem todo o balanço energético | M07 medir efeito e propor integração consistente |
| D07 | Um corpo físico autoritativo por objeto | Duplicar corpos completos para cada espaço criaria risco de massa/impulso duplicados | Representação parcial ainda não implementada | M02/M08 definirem proxies visuais e física consistente |
| D08 | Priorizar retenção segura sobre continuidade irrestrita do cubo | Forçar o alvo pode atravessar cápsula/obstáculo ou aplicar impulso excessivo | Bloqueio ou soltura em situações apertadas | M16 melhorar controlador com testes de contato |
| D09 | Near dinâmico + descarte de fragmentos, máscaras de câmera explícitas | Identificação por coordenadas foi abandonada por ambiguidade; projeção oblíqua não foi implementada | Sistema depende do shader e da organização de camadas | M11/M15 propuserem método validado |
| D10 | Margem de posicionamento de 2 cm, tolerância inferior de 6 cm, folgas de saída conservadoras | Margens grandes rejeitavam posições úteis; remover todas as folgas colocaria em risco colisão | Correções locais e parâmetros que devem ser mantidos separados | Testes demonstrarem segurança com margens derivadas da geometria |
| D11 | Tolerância de clipping distinta para cubo e cenário | Aumentar a folga de todos os materiais poderia exibir geometria atrás do portal | Ajuste local de 6 cm para o cubo e 2 cm para demais superfícies | M02/M11 implementarem recorte parcial mais exato |
| D12 | Vulkan e recursão limitada com resolução decrescente | D3D12 apresentou congelamentos observados; renderização plena em todos os níveis custa mais | Qualidade/desempenho dependentes do hardware; sem causa de driver isolada | Benchmarks e testes de compatibilidade justificarem revisão |
| D13 | Janela atravessável visualmente e com abertura física, mas não portalável | Suporte geral a CSG/transparência exigiria novo tratamento geométrico | Limitação funcional explícita | M05 estiver implementado e validado |
| D14 | Encerrar a implementação com validação proporcional | Expansão contínua aumentaria risco de regressões e comprometeria a conclusão | Pendências de gamepad, licença, benchmarks e casos extremos ficam registradas | Um novo ciclo de desenvolvimento for iniciado |
| D15 | Preservar histórico e publicar por branch própria | Alterar a default branch exige proprietário; não solicitar a alteração. Sem force-push/rewrite de histórico | `main` continua padrão; selecionar branch ao clonar | Houver decisão posterior e autorização do proprietário |

## 8. Organização, manutenção e reprodução

- **Fonte executável:** repositório e commit escolhido; não substituir fonte por scripts de correção intermediários. Scripts Python auxiliaram a integração, mas não são dependências do jogo.
- **Execução:** Godot 4.7, importar `new-game-project/project.godot`, executar F5. Usar `git clone --single-branch --branch release/portal3d https://github.com/VRoccoT/Godot-Portal-Game.git` para a release; para a entrega, substituir a branch por `Final` e confirmar o commit correspondente.
- **Versionamento:** alterações futuras em branch derivada da release; preservar as versões apresentadas e publicadas, registrar SHA testado e não misturar refatoração, correção física e mudança visual sem necessidade. Manter recursos e licenças com referências rastreáveis.
- **Registro de teste recomendado:** ID do problema/proposta; commit; ambiente, driver, resolução, profundidade e passo físico; configuração/posição dos portais; objeto/velocidade inicial; sequência reproduzível; resultado esperado/observado; logs e captura/vídeo; aprovado, reprovado ou não testado.
- **Critérios para nova publicação:** `git diff --check`, nenhum arquivo temporário/rastro de conflito, importação em cópia limpa, testes de regressão afetados, revisão de créditos e atualização deste registro e do backlog. Não presumir que um teste de outra versão continua válido.

## 9. Aspectos acadêmicos e lições aprendidas

A principal contribuição técnica é a aplicação de transformações de referenciais à visualização e ao movimento em um ambiente 3D interativo. Conceitos pertinentes: transformações homogêneas; composição/inversão de matrizes; projeção em perspectiva e câmeras virtuais; render-to-texture; recorte por planos; shaders e materiais; visibilidade e recursão; colisão e dinâmica em tempo discreto; compromissos entre qualidade e tempo de processamento.

O processo demonstrou que consistência matemática de uma transformação não implica automaticamente continuidade visual ou física: a câmera, a forma de colisão, o instante de cruzamento, a folga e o tratamento de objetos podem introduzir diferenças. Pequenos parâmetros de segurança também afetam a jogabilidade. Diagnosticar antes de corrigir evitou mascarar fenômenos esperados, como a rotação em ciclos com orientações diferentes. A migração de identificação de câmera por posição para máscara explícita ilustra uma correção de causa estrutural, em contraste com ajustes empíricos de tolerância. A redução de resolução e culling é uma solução prática, mas não substitui perfilamento.

Para o relatório acadêmico, distinguir fatos da `Final` e da release posterior; usar evidências da versão correta, identificar autores e contribuições com o grupo, registrar cronograma/horas reais e evitar reivindicar funcionalidades, rigor físico ou benchmarks que não foram demonstrados. O documento não estima horas, percentuais individuais de participação ou autoria de recursos sem dados. A textura do cubo é gerada por IA; demais créditos e licenças estão em `new-game-project/CREDITOS_RECURSOS.md`. Não há licença geral do código afirmada neste registro.

## 10. Relação com o roadmap

O registro retrospectivo explica o estado e as escolhas atuais; o backlog define **o que fazer a seguir**. As propostas M01-M23 estão detalhadas em [MELHORIAS_FUTURAS.md](MELHORIAS_FUTURAS.md). Para uma retomada, sugere-se M06/M14 para baseline, investigação R01/R02, continuidade visual e representação parcial (M01/M02), evolução física com testes (M07/M08), e depois otimizações medidas, arquitetura e expansões. Não há obrigação de implementar esse roadmap inteiro.

### Referências internas e rastreabilidade

- [Código consolidado no commit de referência](https://github.com/VRoccoT/Godot-Portal-Game/tree/07fa892ebb37a7234e291dac0378fc0f0934be23/new-game-project), especialmente `jogador.gd`, `portal.gd`, `portal.gdshader`, `CenarioComCorte.gdshader`, `JanelaComCorte.gdshader`, `project.godot`, `sala_grande.tscn`, `bloco.tscn` e menu.
- [README.md de referência](https://github.com/VRoccoT/Godot-Portal-Game/blob/07fa892ebb37a7234e291dac0378fc0f0934be23/README.md) e [backlog de referência](https://github.com/VRoccoT/Godot-Portal-Game/blob/07fa892ebb37a7234e291dac0378fc0f0934be23/MELHORIAS_FUTURAS.md).
- [Versão apresentada](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276), [base da integração](https://github.com/VRoccoT/Godot-Portal-Game/tree/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70).
- Relatos de testes e decisões registrados na conversa do projeto PSI3572; plano de execução de equipe e scripts intermediários consultados como contexto histórico. Não são todos arquivos públicos do repositório. A ausência de logs brutos limita a auditabilidade de medições antigas.

**Estado:** versão aprimorada funcional publicada; limitações e riscos registrados; novos desenvolvimentos não iniciados. Este documento não altera a branch `Final`, a `main` nem a implementação.
