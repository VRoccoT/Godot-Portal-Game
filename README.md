# Portal3D — Integração técnica das frentes

Projeto acadêmico da disciplina PSI3572 — Computação Visual, Escola Politécnica da USP, 2026.

**Branch:** `integration/portal3d` · **Referência técnica:** [8f0109e](https://github.com/VRoccoT/Godot-Portal-Game/tree/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70).

**Frente / autoria registrada no Git:** Cauê Junji Tamagusku (`CaJunTama`), integrando contribuições dos quatro integrantes.

**Estado:** Versão candidata técnica anterior à consolidação seletiva da Final.

Integrantes: Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa.

## Objetivo

Reunir as soluções de física, visualização, recursão e cenário em uma implementação compatível, funcional e testável, preservando os históricos das frentes originais.

## Implementação

- `jogador.gd`: controlador de cápsula, movimento com aceleração/controle aéreo, validação de trajetória, travessia pelo centro do plano e restauração de colisões. Manipulação do cubo com controle linear/angular, verificação de folga e gestão de estado de retenção.
- `portal.gd`: recursão de 1 a 4 níveis (padrão 3), escalas 0,75 / 0,50 / 0,35 / 0,25, culling de cadeias, transformação das velocidades e compensação localizada de elevação em travessias piso–piso. A `Area3D` trata corpos rígidos; o jogador tem controle próprio.
- `CenarioComCorte.gdshader` / `JanelaComCorte.gdshader`: recorte de fragmentos, materiais texturizados e transparência da janela.
- `sala_grande.tscn`: arena com colisores independentes, plataformas ampliadas, cobertura parcial, janela com abertura circular e céu; a janela permite disparo através da abertura, mas não recebe portais.
- `Personagem/` e `Ceu/`: acabamento visual e recursos com créditos. O cubo ainda não recebeu nesta branch a textura específica da Final.

## Decisões e problemas tratados

Substituição do teletransporte por proximidade pela travessia geométrica para o jogador; separação da lógica de corpos rígidos; conversão de materiais e CSG do cenário para superfícies independentes; correções de colisão do cubo, energia e câmera. A remoção da seleção explícita de D3D12 permitiu usar Vulkan no ambiente testado, diante de congelamentos relatados. A recursão foi otimizada por visibilidade e resolução.

## Limitações e destino das contribuições

O posicionamento ainda possui margens mais conservadoras que a release; não há menu integrado. O clipping ainda usa identificação por posição de câmera. O modelo de física e energia continua aproximado. A continuidade visual completa, a captura remota do cubo, o transporte de luz e os portais sobre a janela não estão implementados. Houve testes durante a integração, mas não se atribui à branch a bateria em clone limpo da release.

A integração foi escolhida como base de `release/portal3d` no merge [5f1abfc](https://github.com/VRoccoT/Godot-Portal-Game/commit/5f1abfc), incorporando seletivamente elementos da `Final`. As correções posteriores de identificação de câmeras, menu/salto, margens e clipping do cubo pertencem à release.

## Histórico

- [9bef5c1](https://github.com/VRoccoT/Godot-Portal-Game/commit/9bef5c1): merge de física e recursão/objetos.
- [6a57566](https://github.com/VRoccoT/Godot-Portal-Game/commit/6a57566): merge do cenário e reconstrução de colisores.
- [609340b](https://github.com/VRoccoT/Godot-Portal-Game/commit/609340b): acabamento visual e correções físicas.
- [8f0109e](https://github.com/VRoccoT/Godot-Portal-Game/commit/8f0109e): janela, geometria e otimizações.

## Como executar e verificar

1. Obtenha o código do commit de referência, por exemplo em um clone independente:

   ```powershell
   git clone https://github.com/VRoccoT/Godot-Portal-Game.git
   cd Godot-Portal-Game
   git switch --detach 8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70
   ```

2. Importe `new-game-project/project.godot` no Godot 4.7 (edição padrão). O projeto utiliza Forward+ e Jolt Physics.
3. Aguarde a importação e execute com F5. A cena principal registrada é `sala_grande.tscn`.

Controles: WASD para movimentação, mouse para olhar, Espaço para salto, botões esquerdo/direito do mouse para os portais e R para limpar os portais. E para pegar/soltar o cubo, quando presente na cena. Esc libera a captura do mouse nas versões intermediárias; consulte `_unhandled_input` para o comportamento exato. As instruções são derivadas do código/configuração, não de uma nova execução desta versão.

## Relação com o projeto consolidado

- Versão acadêmica: [`Final`](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276) (apresentada em 11/12/2026, segundo o registro do grupo).
- Integração técnica: [`integration/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70).
- Versão aprimorada: [`release/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb), com [README](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/README.md), [registro técnico](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/REGISTRO_TECNICO.md) e [roadmap](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/MELHORIAS_FUTURAS.md).

Este README descreve o commit de referência e a evolução posterior, não atribui à branch funcionalidades que só surgiram em outras versões. A análise é estática e histórica; não foram realizados novos testes no Godot. Autoria de commits não equivale a autoria exclusiva de cada linha nem mede participação individual.
