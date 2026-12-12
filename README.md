# Portal3D — Movimentação e abertura física

Projeto acadêmico da disciplina PSI3572 — Computação Visual, Escola Politécnica da USP, 2026.

**Branch:** `feature/portal-collision` · **Referência técnica:** [9796e0f](https://github.com/VRoccoT/Godot-Portal-Game/tree/9796e0fa1a92eb709f13e5539e0162b884c9d310).

**Frente / autoria registrada no Git:** Cauê Junji Tamagusku (`CaJunTama`).

**Estado:** Frente de física consolidada antes da integração.

Integrantes: Alexandre Kei Murata, Cauê Junji Tamagusku, Enzo Gevartosky e Vinicius Rocco Testa.

## Objetivo

Permitir atravessar a abertura do portal de maneira controlada, preservando as colisões fora dela e reduzindo a dependência do teletransporte por proximidade.

## Implementação

`jogador.gd` concentra a lógica da cápsula (raio 0,5 m; semissegmento 0,5 m), abertura 2,0 × 3,5 m, aceleração/desaceleração no chão (30/24) e controle aéreo (8). Antes de `move_and_slide`, `_preparar_travessia` verifica a trajetória prevista e a projeção da cápsula em ambas as aberturas. A exceção de colisão é temporária e restrita ao corpo de suporte. `_limitar_movimento_na_abertura` contém o deslocamento tangencial; `_finalizar_travessia` detecta o cruzamento do centro, restaura a colisão e solicita a transformação de saída a `portal.gd`.

O posicionamento exige `StaticBody3D` com `CollisionShape3D`/`BoxShape3D`, verifica os vértices na face e evita sobreposição. O par completo é requisito de travessia.

## Validação sugerida

Testar passagem nas duas direções, recuo antes do cruzamento, tentativa fora das bordas, trajetórias diagonais, salto, queda e desativação do par. Verificar se a colisão é restaurada e o impulso transformado. Não confundir a segurança da exceção com um recorte físico real da parede.

## Limitações e destino das contribuições

O posicionamento desta etapa é conservador e não possui o encaixe automático posterior. A física ainda usa reposicionamento discreto e folgas de saída; não há integração simultânea de dois espaços. A renderização é a herdada da base.

A lógica geométrica foi combinada com a recursão e os corpos rígidos no merge [9bef5c1](https://github.com/VRoccoT/Godot-Portal-Game/commit/9bef5c1), e constitui a base do controlador físico tanto na `Final` quanto na release. A `Final` adapta a travessia de portais voltados para cima com disparo antecipado; a release preserva o cruzamento pelo centro e adiciona ajustes de borda e tolerância inferior. Não foi comprovada superioridade universal de uma variante sobre a outra.

## Histórico

- [1690caf](https://github.com/VRoccoT/Godot-Portal-Game/commit/1690caf): aceleração, atrito e controle aéreo.
- [9796e0f](https://github.com/VRoccoT/Godot-Portal-Game/commit/9796e0f): travessia pelo plano e simulação de aberturas físicas.

## Como executar e verificar

1. Obtenha o código do commit de referência, por exemplo em um clone independente:

   ```powershell
   git clone https://github.com/VRoccoT/Godot-Portal-Game.git
   cd Godot-Portal-Game
   git switch --detach 9796e0fa1a92eb709f13e5539e0162b884c9d310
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
