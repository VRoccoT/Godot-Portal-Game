# Portal3D - Renderização recursiva

Projeto acadêmico da disciplina PSI3572 - Computação Visual, Escola Politécnica da USP, 2026.

**Branch:** `portal-recursivo` - **Referência técnica:** [5d45467](https://github.com/VRoccoT/Godot-Portal-Game/tree/5d45467db49ec95deb7445d81f46662047c09057).

**Desenvolvimento da frente:** Alexandre Kei Murata (`alekei-mrt`).

**Estado:** Frente de recursão construída sobre a visualisação-correta.

Integrantes: Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa.

## Objetivo

Permitir visualizar um portal através do outro em múltiplos níveis, evitando realimentação direta da textura e limitando o custo gráfico.

## Implementação

`portal.gd` cria SubViewports, câmeras e telas por nível. `_mapear_para_saida` aplica sucessivamente a transformação espacial. `_bit_camada` reserva as camadas das telas (bits 10-17, índices a partir de zero). A câmera de um nível vê a tela seguinte e o cenário, em vez de amostrar a própria textura. O código permite de 1 a 4 níveis. As escalas lineares são 1,0 / 0,75 / 0,5 / 0,4. Há culling dos níveis internos por visibilidade e dimensionamento relativo ao viewport principal.

`CenarioComCorte.gdshader` amplia a identificação por posição para as câmeras dos vários níveis. `portal.gdshader` acrescenta parâmetro de exposição para evitar alterações acumuladas. `project.godot` registra os parâmetros globais necessários. `jogador.gd` introduz `_intersectar_ignorando_blocos`, permitindo que o disparo ignore corpos rígidos.

## Validação sugerida

Posicionar o par de modo que um portal apareça através do outro, variar o ângulo e a distância, comparar profundidades e conferir clipping e interação com o cubo. Avaliar desempenho no hardware disponível, sem tomar as escalas como garantia de FPS.

## Limitações e destino das contribuições

A recursão é finita e a qualidade diminui nos níveis internos. O recorte por posição de câmera não é robusto em todas as configurações. O controlador físico do jogador ainda pertence à arquitetura anterior. As rotinas de colisão e retenção foram adaptadas depois.

O núcleo da recursão foi preservado nas duas versões consolidadas. A release usa 0,75 / 0,50 / 0,35 / 0,25, otimiza a ativação das cadeias e identifica as câmeras por camadas reservadas. A alteração reduz o custo potencial sem alterar o princípio central da recursão. O raycast que ignora blocos permanece.

## Histórico

- [5d45467](https://github.com/VRoccoT/Godot-Portal-Game/commit/5d45467): contribuição de recursão sobre [65e73cd](https://github.com/VRoccoT/Godot-Portal-Game/commit/65e73cd).
- [9bef5c1](https://github.com/VRoccoT/Godot-Portal-Game/commit/9bef5c1): merge com a frente de colisões.

## Como executar e verificar

1. Obtenha o código do commit de referência, por exemplo em um clone independente:

   ```powershell
   git clone https://github.com/VRoccoT/Godot-Portal-Game.git
   cd Godot-Portal-Game
   git switch --detach 5d45467db49ec95deb7445d81f46662047c09057
   ```

2. Importe `new-game-project/project.godot` no Godot 4.7 (edição padrão). O projeto utiliza Forward+ e Jolt Physics.
3. Aguarde a importação e execute com F5. A cena principal registrada é `sala.tscn`.

Esta versão registra explicitamente o driver D3D12 no Windows. A estabilidade depende do ambiente. A recomendação de Vulkan refere-se às versões de integração e release.

Controles: WASD para movimentação, mouse para olhar, Espaço para salto, botões esquerdo e direito do mouse para os portais e R para limpar os portais. Use E para pegar ou soltar o cubo, quando presente na cena. Esc libera a captura do mouse nas versões intermediárias. Consulte `_unhandled_input` para o comportamento exato.

## Relação com o projeto consolidado

- Versão acadêmica: [`Final`](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276) (apresentada em 11/12/2026).
- Integração técnica: [`integration/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70).
- Versão aprimorada: [`release/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/release/portal3d), com [README](https://github.com/VRoccoT/Godot-Portal-Game/blob/release/portal3d/README.md), [registro técnico](https://github.com/VRoccoT/Godot-Portal-Game/blob/release/portal3d/REGISTRO_TECNICO.md) e [roadmap](https://github.com/VRoccoT/Godot-Portal-Game/blob/release/portal3d/MELHORIAS_FUTURAS.md).
