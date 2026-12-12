# Portal3D — Travessia e preservação de impulso

Projeto acadêmico da disciplina PSI3572 — Computação Visual, Escola Politécnica da USP, 2026.

**Branch:** `feature/teleportation` · **Referência técnica:** [58d231b](https://github.com/VRoccoT/Godot-Portal-Game/tree/58d231b832fb070808fc9f149058901bdf6dbef1).

**Frente / autoria registrada no Git:** Cauê Junji Tamagusku (`CaJunTama`).

**Estado:** Etapa intermediária da frente de física, sucedida por portal-collision.

Integrantes: Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa.

## Objetivo

Corrigir a travessia entre portais com diferentes orientações e preservar o impulso de saída, sem alterar o fundamento gráfico da base.

## Implementação

Em `portal.gd`, a detecção considera a posição local, a proximidade da abertura e a aproximação normal. A posição e a velocidade são transformadas pelo par de portais. A direção da câmera é reconstruída em yaw/pitch, mantendo o personagem vertical; a folga mínima de saída é `0.55 + 0.50 * abs(normal.y)`.

Em `jogador.gd`, `preservar_inercia_portal` mantém a componente horizontal de saída durante 0,25 s, sem desabilitar gravidade e colisões. `obter_velocidade_entrada_portal` recupera a velocidade de impacto com o chão por até quatro frames físicos nas condições previstas pelo código.

## Validação sugerida

Comparar a entrada frontal e lateral; testar parede–parede e chão–parede; observar velocidade e orientação antes/depois da passagem. A janela de inércia e a recuperação de velocidade são mecanismos intermediários, não uma demonstração de conservação exata.

## Limitações e destino das contribuições

- A passagem ainda usa a proximidade da área do portal, sem cruzamento geométrico completo da cápsula.
- A proteção temporária da inércia depende de uma janela fixa e perde efeito ao expirar.
- A recuperação do impacto depende de estado recente de contato com o chão.

A transformação espacial, as folgas e a reconstrução de orientação foram preservadas e adaptadas nas versões posteriores. A janela de 0,25 s e a recuperação pós-impacto foram substituídas por controle aéreo e exceções de colisão com travessia geométrica em [`feature/portal-collision`](https://github.com/VRoccoT/Godot-Portal-Game/tree/9796e0fa1a92eb709f13e5539e0162b884c9d310). A ausência dessas funções nos resultados finais não implica ausência da contribuição.

## Histórico

- [09c1013](https://github.com/VRoccoT/Godot-Portal-Game/commit/09c1013): correção da travessia lateral e preservação de inércia.
- [80bea29](https://github.com/VRoccoT/Godot-Portal-Game/commit/80bea29): ajuste de localização dos scripts.
- [58d231b](https://github.com/VRoccoT/Godot-Portal-Game/commit/58d231b): consolidação da travessia e impulso.

## Como executar e verificar

1. Obtenha o código do commit de referência, por exemplo em um clone independente:

   ```powershell
   git clone https://github.com/VRoccoT/Godot-Portal-Game.git
   cd Godot-Portal-Game
   git switch --detach 58d231b832fb070808fc9f149058901bdf6dbef1
   ```

2. Importe `new-game-project/project.godot` no Godot 4.7 (edição padrão). O projeto utiliza Forward+ e Jolt Physics.
3. Aguarde a importação e execute com F5. A cena principal registrada é `sala.tscn`.

Esta versão registra explicitamente o driver D3D12 no Windows. A estabilidade depende do ambiente; a recomendação posterior de Vulkan refere-se à integração/release, não a uma alteração já realizada nesta branch.

Controles: WASD para movimentação, mouse para olhar, Espaço para salto, botões esquerdo/direito do mouse para os portais e R para limpar os portais. Esc libera a captura do mouse nas versões intermediárias; consulte `_unhandled_input` para o comportamento exato. As instruções são derivadas do código/configuração, não de uma nova execução desta versão.

## Relação com o projeto consolidado

- Versão acadêmica: [`Final`](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276) (apresentada em 11/12/2026, segundo o registro do grupo).
- Integração técnica: [`integration/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70).
- Versão aprimorada: [`release/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb), com [README](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/README.md), [registro técnico](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/REGISTRO_TECNICO.md) e [roadmap](https://github.com/VRoccoT/Godot-Portal-Game/blob/8bc372cd4adcf154e56d5f47de9d77c4fdc849eb/MELHORIAS_FUTURAS.md).

Este README descreve o commit de referência e a evolução posterior, não atribui à branch funcionalidades que só surgiram em outras versões. A análise é estática e histórica; não foram realizados novos testes no Godot. Autoria de commits não equivale a autoria exclusiva de cada linha nem mede participação individual.
