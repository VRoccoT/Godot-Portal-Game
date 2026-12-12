# Portal3D - Primeira consolidação das frentes

Projeto acadêmico da disciplina PSI3572 - Computação Visual, Escola Politécnica da USP, 2026.

**Branch:** `Juncao` - **Referência técnica:** [ed149c9](https://github.com/VRoccoT/Godot-Portal-Game/tree/ed149c94d851ba1293b912fa72fe6872a82c087a).

**Desenvolvimento da frente:** Vinicius Rocco Testa (`VRoccoT`), com código e recursos das frentes.

**Estado:** Integração intermediária histórica, antecedente direto da Final.

Integrantes: Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa.

## Objetivo

Reunir a visualização dos portais, a recursão, a movimentação, os objetos e a arena em um protótipo integrado.

## Implementação

- `portal.gd` utiliza SubViewports e camadas por nível, com recursão e clipping global.
- `jogador.gd` combina controle acelerado, janela de inércia de 0,20 s, limite de velocidade de 25 m/s, retenção de objetos e contenção lateral na moldura. `_neutralizar_impulso_de_rigidbodies` procura evitar que o contato com corpos rígidos arremesse o jogador.
- `portal.gd` ainda administra a passagem do jogador por `Area3D`, com margens de proximidade. O controlador posterior de cruzamento do centro ainda não foi adotado integralmente.
- `sala_grande.tscn` e `Textures/` incorporam a arena e as texturas de Enzo. A versão inclui recursos de personagens e lógica de animação/modelo em desenvolvimento.

## Limitações e destino das contribuições

Nesta etapa, ainda faltava corrigir a parede que aparecia à frente do portal e inserir o cubo na sala grande, conforme registrado no commit [ed149c9](https://github.com/VRoccoT/Godot-Portal-Game/commit/ed149c9). A validação completa desta etapa não está documentada.

A `Final` sucede diretamente esta branch e substitui a lógica intermediária do jogador pela arquitetura de trajetória/cápsula, além de incorporar materiais, personagem e interface de etapas posteriores. A release utiliza a integração técnica como base, não este commit intermediário.

A `Juncao` parte de `visualisação-correta` e incorpora contribuições das demais frentes sem merges formais de todas as branches.

## Histórico

- [65e73cd](https://github.com/VRoccoT/Godot-Portal-Game/commit/65e73cd): base gráfica.
- [ed149c9](https://github.com/VRoccoT/Godot-Portal-Game/commit/ed149c9): integração intermediária.
- [cb692e3](https://github.com/VRoccoT/Godot-Portal-Game/commit/cb692e3): versão acadêmica posterior.

## Como executar e verificar

1. Obtenha o código do commit de referência, por exemplo em um clone independente:

   ```powershell
   git clone https://github.com/VRoccoT/Godot-Portal-Game.git
   cd Godot-Portal-Game
   git switch --detach ed149c94d851ba1293b912fa72fe6872a82c087a
   ```

2. Importe `new-game-project/project.godot` no Godot 4.7 (edição padrão). O projeto utiliza Forward+ e Jolt Physics.
3. Aguarde a importação e execute com F5. A cena principal registrada é `sala_grande.tscn`.

Esta versão registra explicitamente o driver D3D12 no Windows. A estabilidade depende do ambiente. A recomendação de Vulkan refere-se às versões de integração e release.

Controles: WASD para movimentação, mouse para olhar, Espaço para salto, botões esquerdo e direito do mouse para os portais e R para limpar os portais. Use E para pegar ou soltar o cubo, quando presente na cena. Esc libera a captura do mouse nas versões intermediárias. Consulte `_unhandled_input` para o comportamento exato.

## Relação com o projeto consolidado

- Versão acadêmica: [`Final`](https://github.com/VRoccoT/Godot-Portal-Game/tree/cb692e39443c34036b5e4616d9e6e832812c3276) (apresentada em 11/12/2026).
- Integração técnica: [`integration/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/8f0109e1b9d8a5a31ea54cfe6d17e9abb9431b70).
- Versão aprimorada: [`release/portal3d`](https://github.com/VRoccoT/Godot-Portal-Game/tree/release/portal3d), com [README](https://github.com/VRoccoT/Godot-Portal-Game/blob/release/portal3d/README.md), [registro técnico](https://github.com/VRoccoT/Godot-Portal-Game/blob/release/portal3d/REGISTRO_TECNICO.md) e [roadmap](https://github.com/VRoccoT/Godot-Portal-Game/blob/release/portal3d/MELHORIAS_FUTURAS.md).
