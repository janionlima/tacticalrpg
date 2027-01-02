# Documento de Arquitetura --- RPG Tático

> **Status:** documento de referência arquitetural\
> **Engine:** Godot 4\
> **Linguagem:** GDScript\
> **Última consolidação:** 01/01/2027
>
> Este documento reúne as decisões tomadas durante o planejamento e a
> implementação inicial do projeto. Ele distingue o que já existe no
> protótipo, o que foi decidido conceitualmente e o que ainda precisa
> ser implementado ou calibrado.

------------------------------------------------------------------------

## 1. Visão geral do projeto

O projeto é um RPG tático em desenvolvimento com Godot 4 e GDScript. A
proposta combina referências de RPGs táticos clássicos, especialmente:

-   **Fire Emblem:** estrutura de turnos por equipe, movimentação em
    grade e possibilidade de ataques adicionais baseados em Velocidade.
-   **Final Fantasy Tactics:** identidade e progressão de classes,
    evolução profissional e aprendizado de habilidades.
-   **Tactics Ogre:** referência adicional para a construção de um RPG
    tático com decisões estratégicas e classes distintas.

A direção visual pretendida é pixel art isométrica, com referências
estéticas de Final Fantasy Tactics e Metal Slug Tactics.

O projeto está sendo construído gradualmente. A prioridade é desenvolver
um núcleo funcional e testável antes de ampliar o escopo com sistemas
mais complexos.

## 2. Princípios de desenvolvimento

1.  **Implementação incremental:** cada alteração deve ser pequena,
    testada e validada antes da próxima.
2.  **Separação de responsabilidades:** regras de unidade, classes,
    habilidades, armas e combate não devem ficar concentradas em uma
    única função ou classe.
3.  **Dados individuais:** personagens da mesma classe podem possuir
    atributos-base diferentes.
4.  **Progressão persistente:** mudanças de classe não apagam atributos
    adquiridos nem habilidades dominadas.
5.  **Balanceamento iterativo:** fórmulas e coeficientes iniciais são
    parâmetros provisórios, sujeitos a testes.
6.  **Compatibilidade com expansão:** a arquitetura deve permitir
    incorporar posteriormente equipamentos, habilidades, efeitos, Sorte
    e outras mecânicas sem reescrever o núcleo.
7.  **Preservação do protótipo funcional:** mudanças no sistema de
    atributos e combate não devem quebrar movimentação, turnos, seleção
    e estados de batalha já implementados.

------------------------------------------------------------------------

### 2.1. Acordo de trabalho do tutorial

A leitura dos arquivos orienta a discussão. O trabalho segue com explicação
das decisões, implementação em pequenas etapas e validação no Godot antes
de avançar. A edição direta de documentação, scripts e cenas exige
autorização explícita para o escopo correspondente.

------------------------------------------------------------------------

## 3. Estrutura atual do protótipo

### 3.1. Cena principal

A cena raiz é `Main`, do tipo `Node2D`, com o script `scripts/main.gd`.

O painel `UnitInfoPanel` fica no `CanvasLayer`. Ele exibe turno, nome,
equipe, classe, nível global, nível de classe, experiência, HP e MP, arma,
alcances de ataque e movimento, poder de classe e atributos. O painel de ações e os painéis de habilidade, item e orientação acompanham
a unidade selecionada; Revive é habilidade/efeito, não botão independente.

### 3.2. Grade e coordenadas

O tabuleiro atual utiliza uma grade de 10 colunas por 6 linhas, com
projeção isométrica.

Constantes atuais:

``` gdscript
const MAP_WIDTH = 10
const MAP_HEIGHT = 6
const TILE_WIDTH = 64
const TILE_HEIGHT = 32
const MAP_ORIGIN = Vector2(400, 75)
```

As conversões entre coordenadas da grade e coordenadas de tela são
realizadas por `grid_to_screen(cell)` e `screen_to_grid(mouse_pos)`.

A distância nominal de ataque utiliza Manhattan; o custo de deslocamento agora é calculado por caminhos ponderados (§4.4):

``` gdscript
func grid_distance(a: Vector2i, b: Vector2i) -> int:
    return abs(a.x - b.x) + abs(a.y - b.y)
```

### 3.3. Desenho

O desenho do tabuleiro e das unidades é realizado pelo próprio `Main`,
por meio de funções como:

-   `draw_tile()`
-   `draw_battlefield()`
-   `draw_unit()`
-   `draw_incapacitated_unit()`

O método `_draw()` apresenta o campo de batalha, alcance de
movimentação, célula selecionada, célula sob o cursor e unidades.

A atualização visual é solicitada por `queue_redraw()`. A elevação é representada
por 12 pixels por nível. O protótipo usa sprites direcionais de 32 × 48 px
(4 direções e quadro de unidade caída), além de indicador de direção
opcional de depuração. A orientação lógica independe da arte provisória.

### 3.4. Classe `Unit`

A classe de unidade está em `unit.gd`:

``` gdscript
class_name Unit
extends RefCounted
```

A classe utiliza `RefCounted`, pois as unidades são objetos de dados
gerenciados pelo projeto, e não nós independentes da árvore de cenas.

A unidade mantém identidade, equipe e posição no tabuleiro, sete
atributos-base individuais, bônus acumulados de progressão, HP e MP atuais,
máximos derivados e estados de turno e de vida. A equipe é armazenada como
inteiro porque o enum `Team` está no script principal.

O construtor recebe identificador, nome, equipe e posição, com atributos
iniciais e valores atuais de HP e MP opcionais. A unidade também guarda a classe atual, níveis por classe e XP. Promoções
seguem planejadas. A unidade já calcula o repertório de habilidades.

### 3.5. Inspeção por hover

O painel exibe os dados da unidade na célula sob o cursor. Ao sair de uma
célula com unidade, o painel volta a exibir a unidade selecionada, se houver.
A inspeção por hover é visual e mantém a seleção e o modo de ação.

------------------------------------------------------------------------

## 4. Equipes, turnos e ações

### 4.1. Equipes

O protótipo utiliza três equipes:

``` gdscript
enum Team {
    ALLIES,
    ENEMIES,
    NEUTRAL
}
```

### 4.2. Modelo de turnos

O sistema adotado é baseado em turnos por equipe, inspirado em Fire
Emblem:

1.  Turno dos aliados.
2.  Turno dos inimigos.
3.  Retorno automático ao turno dos aliados.

O jogador escolhe as ações e a ordem de atuação das unidades aliadas
dentro do turno da equipe.

**A Velocidade não determina qual equipe age primeiro.** Ela será
utilizada para evasão e ataques adicionais, não para substituir o modelo
de turnos por equipe.

### 4.3. Ações por unidade

Cada unidade possui:

-   `has_moved`: indica se já se movimentou no turno.
-   `has_acted`: indica se já executou sua ação principal.

Regras atuais:

-   Uma unidade pode movimentar-se e depois atacar ou executar outra
    ação.
-   Uma unidade pode executar uma ação sem se movimentar.
-   Depois de agir, não pode se movimentar naquele turno; Aguardar encerra as ações. A escolha cancelada de orientação não constitui uma ação executada.
-   Depois de agir, não pode executar outra ação principal naquele
    turno.
-   O contra-ataque é uma reação e preserva a ação normal do defensor.

### 4.4. Movimentação (módulo 18)

O alcance da classe (3 por padrão para unidades sem classe) representa
um **orçamento de custo**, não apenas uma distância Manhattan. A escolha
do jogador continua sendo de um destino; o movimento é calculado por
Dijkstra limitado ao orçamento, com custos e predecessores em
`MovementSearchResult`. A rota é reconstruída e exibida na interface/log;
a animação final de caminhar pela rota continua uma meta visual.

O mapa utiliza `BattleGrid` e `BattleCell`: cada célula tem um TerrainType
compartilhado, mas elevação própria. `TerrainDatabase` carrega as definições
de `res://data/terrains/`. O custo da célula de destino e a diferença de
elevação determinam o custo de cada passo ortogonal.

| Terreno | Custo de entrada |
| --- | ---: |
| Planície / estrada | 1 |
| Floresta / terreno rochoso / água rasa | 2 |
| Parede / água profunda | Intransitável |

Subir um nível acrescenta 1 ao custo; descer um nível não tem sobretaxa;
diferença superior a um nível em qualquer direção é inválida. Movimento
diagonal, sem deslocamento ou com salto de várias células não é um passo.
Passagem e destino são distintos: unidades ativas aliadas podem ser
atravessadas, mas não ocupadas; inimigos e neutros ativos bloqueiam a
passagem. Incapacitados e mortos não bloqueiam passagem ou parada. Um
destino legal não implica que qualquer rota até ele seja legal. Origem
tem custo zero e não conta como destino; orçamento zero não oferece
destinos. Restrições de status, ação já executada e movimento já consumido
impedem mover.

A busca de menor custo e o validador de passo são comuns a jogador e IA;
não é permitido atravessar paredes por estar dentro da distância nominal.
O destaque mostra destinos válidos e o caminho/custo é recuperável.
Validados: 7 terrenos, células independentes compartilhando definições,
custos/passageiros, desvio, ocupação de unidades caídas e mortas, orçamento
zero, reconstrução e batalha completa até vitória (§18.3–18.10).
O autor confirmou commit e push do módulo em 28/12/2026.

Movimentos especiais de classes (voo, montaria, travessia de obstáculos),
deslocamento forçado e efeitos adicionais de terreno continuam em design.

### 4.5. Modos de ação

`ActionMode`: NONE, MOVE, ATTACK, SKILL, ITEM, FACING. Revive é um
efeito de habilidade ou consumível, não um modo independente. O
controlador valida seleção, equipe, estado da unidade, custos e fim da
batalha antes de executar. A interface de orientação serve a Aguardar,
habilidades autocentradas e itens em si mesmo; consulte §8.8.

------------------------------------------------------------------------


## 5. Estados das unidades e fim da batalha

### 5.1. Estados

O protótipo distingue:

-   **Ativa:** viva e não incapacitada.
-   **Incapacitada:** HP igual a zero, mas ainda dentro do período em
    que pode ser recuperada.
-   **Morta:** unidade cuja contagem de incapacitação chegou ao limite
    sem recuperação.

A função auxiliar `is_unit_active(unit_index)` representa a condição de
unidade viva e não incapacitada.

### 5.2. Incapacitação

O protótipo possui uma constante de limite de incapacitação:

``` gdscript
const INCAPACITATION_LIMIT = 3
```

A contagem é reduzida no início do turno da própria equipe da unidade
incapacitada. Quando chega a zero, a unidade morre definitivamente e tem
seus status limpos. Uma célula com unidade incapacitada pode ser ocupada
por outra unidade ativa; a ressurreição é impedida enquanto houver
ocupante ativo, inclusive aliado. Item e ação são preservados nessa
rejeição. O teste §18.8 confirmou a ressurreição após o ocupante sair
normalmente; a pressão do bloqueio sobre grupos sem deslocamento forçado
ou sobre o limite de três turnos ainda será avaliada.

### 5.3. Vitória e derrota

A verificação de vitória considera a quantidade de inimigos ativos. A
a verificação de derrota considera a quantidade de aliados ativos.
No início do turno, após processar status, o controlador verifica
vitória/derrota antes de executar a IA. A regressão pós-correção confirmou
um único tick periódico; a vitória pelo último inimigo incapacitado por
Poison foi observada antes da correção da duplicidade, sem rerun isolado
pós-fix desse caso.

No modelo atual, uma unidade incapacitada deixa de ser considerada
ativa. Como os inimigos ainda não possuem mecânica de ressurreição,
incapacitar todos os inimigos encerra a batalha com vitória.

Ao encerrar a batalha:

-   A entrada do jogador no tabuleiro é bloqueada.
-   Os modos de ação são cancelados.
-   A seleção é limpa.
-   Os botões de ação e passagem de turno são desabilitados.

------------------------------------------------------------------------

## 6. Atributos dos personagens

### 6.1. Conjunto inicial de atributos

Foram definidos sete atributos:

  Sigla   Atributo      Responsabilidade principal
  ------- ------------- -----------------------------------------------
  STR     Força         Poder de ataque físico
  MAG     Magia         Poder de ataque mágico e contribuição para MP
  VIT     Vitalidade    Contribuição para HP máximo
  DEF     Defesa        Mitigação de dano físico
  RES     Resistência   Mitigação de dano mágico
  DEX     Destreza      Precisão dos ataques
  SPD     Velocidade    Evasão e possibilidade de ataques adicionais

O atributo Sorte (LCK) **não fará parte da primeira versão**.

### 6.2. Distribuição dos atributos-base

Cada personagem começa com um orçamento interno de **35 pontos**,
correspondente a sete atributos com valor 5:

``` text
7 atributos × 5 pontos = 35 pontos
```

Regras de criação das fichas iniciais:

-   Cada atributo-base deve ficar entre 1 e 10.
-   A soma dos sete atributos-base deve ser exatamente 35.
-   A distribuição é individual.
-   Personagens da mesma classe podem ter distribuições diferentes.
-   Essa regra é uma ferramenta interna de projeto e balanceamento; não
    será uma mecânica de criação de personagens apresentada ao jogador.

### 6.3. Fichas iniciais aprovadas

**Aldric**

  Atributo       Valor
  ----------- --------
  STR                7
  MAG                2
  VIT                6
  DEF                6
  RES                3
  DEX                6
  SPD                5
  **Total**     **35**

**Elara**

  Atributo       Valor
  ----------- --------
  STR                2
  MAG                8
  VIT                3
  DEF                5
  RES                7
  DEX                6
  SPD                4
  **Total**     **35**

**Ziro**

| STR | MAG | VIT | DEF | RES | DEX | SPD | Total |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 2 | 5 | 4 | 4 | 9 | 7 | 35 |

### 6.4. Atributos-base, progressão e equipamentos

O atributo efetivo soma o valor-base individual, os bônus permanentes de
progressão, os modificadores dos acessórios equipados e os modificadores
temporários de status (multiplicados pelo número de acumulações).
O total efetivo tem piso zero. Para derivar HP/MP máximos, excluem-se os
modificadores temporários (§7.6).

Os 35 pontos se aplicam somente aos atributos-base iniciais. Os bônus de
progressão não precisam respeitar esse orçamento, e os atributos
efetivos podem ultrapassar 10.

O combate deve consultar os atributos efetivos.

------------------------------------------------------------------------

## 7. HP, MP, precisão e evasão

Os parâmetros abaixo foram aprovados como valores iniciais de teste. Os
coeficientes poderão ser alterados após testes de balanceamento.

  Parâmetro                     Valor inicial
  --------------------------- ---------------
  HP-base                                  10
  MP-base                                   0
  Precisão-base                           80%
  Evasão-base                              5%
  Coeficiente dos atributos                 2

### 7.1. HP máximo

``` text
HP máximo = HP-base + (VIT sem modificadores de status × 2)
```

Com HP-base igual a 10:

``` text
HP máximo = 10 + (VIT sem modificadores de status × 2)
```

### 7.2. MP máximo

``` text
MP máximo = MP-base + (MAG sem modificadores de status × 2)
```

Como MP-base começa em zero:

``` text
MP máximo = MAG sem modificadores de status × 2
```

### 7.3. Precisão

``` text
Precisão = Precisão-base + (DEX efetiva × 2)
```

Com precisão-base igual a 80%:

``` text
Precisão = 80 + (DEX efetiva × 2)
```

### 7.4. Evasão

``` text
Evasão = Evasão-base + (SPD efetiva × 2)
```

Com evasão-base igual a 5%:

``` text
Evasão = 5 + (SPD efetiva × 2)
```

### 7.5. Chance efetiva de acerto

A chance de acerto é calculada subtraindo a evasão do defensor da
precisão do atacante:

``` text
Chance de acerto = Precisão do atacante - Evasão do defensor
```

O resultado será limitado:

``` text
Chance de acerto = clamp(Precisão - Evasão + modificadores, 5, 95)
```

Portanto:

-   Chance mínima de acerto: 5%.
-   Chance máxima de acerto: 95%.

Precisão e evasão são utilizadas tanto para ataques físicos quanto
mágicos. Bônus de posição e elevação aplicam-se ao dano físico, não ao
mágico; somam-se antes da limitação (ver §8.7–8.8).

### 7.6. Recursos atuais e máximos

HP e MP atuais são recursos mutáveis. HP e MP máximos são derivados dos
atributos com progressão e equipamento, sem status temporários. Buffs e
debuffs de VIT/MAG não alteram HP/MP atuais ou máximos; validado com
16/20 HP e 7/10 MP mesmo ao variar VIT e MAG (§16.8).

Ao mudar equipamentos, HP e MP são sincronizados independentemente.
Um recurso cheio acompanha o novo máximo. Um recurso parcialmente
consumido conserva o valor atual, limitado ao novo máximo. HP zero
permanece zero. Na troca de arma, a sincronização ocorre uma vez, após
as remoções de acessórios.

Reduzir o máximo até o valor atual e depois aumentá-lo pode recuperar
parte do recurso. Esse comportamento foi aceito como observação de
balanceamento.

**Atenção à duplicidade:** se VIT e MAG aumentarem por progressão de
classe e HP/MP forem derivados desses atributos, não se deve adicionar
novamente um bônus equivalente de HP/MP sem uma decisão explícita de
balanceamento.

------------------------------------------------------------------------

## 8. Combate

### 8.1. Separação de responsabilidades

A função `attack()` não deverá concentrar toda a matemática do combate.
Ela deve orquestrar a sequência, delegando cálculos e verificações a
funções especializadas.

O controlador da batalha valida alcance e estados, ordena os golpes e
faz as rolagens. Cada golpe usa `resolve_attack_damage()`. A unidade
calcula a chance de acerto, a vantagem de Velocidade e o dano.

### 8.2. Dano físico e mágico

`calculate_attack_damage()` aplica a mesma fórmula aos ataques
convencionais físicos e mágicos.

```text
Contribuição ofensiva = piso(soma dos atributos efetivos × seus coeficientes)
Dano = max(0, Contribuição ofensiva + Poder da arma + Poder da classe − Mitigação)
```

Os coeficientes são configurados por arma em `damage_scaling`, podem somar
mais ou menos de 100% e são aplicados antes de um único arredondamento.
`damage_type` determina a mitigação, com DEF para físico e RES para
mágico. Escalonamento, tipo e alcance são independentes. O poder de
classe vem de `attack_power`, com zero para unidades sem classe. O dano aplicado é limitado ao HP restante.

Ataques convencionais compartilham as regras de acerto, contra-ataque
e follow-up, e dispensam MP. Habilidades mágicas poderão ter custos de MP
e regras próprias.

| Configuração | Poder | Escalonamento | Tipo | Alcance |
| --- | ---: | --- | --- | --- |
| Desarmado | 0 | 100% STR | Físico | 1 |
| Espada curta | 4 | 100% STR | Físico | 1 |
| Arco longo de Ziro | 5 | 50% STR + 50% DEX | Físico | 2–3 |
| Cajado de aprendiz de Elara | 4 | 100% MAG | Mágico | 1–2 |

O cajado pertence à categoria `STAFF`, ocupa duas mãos e preserva os dois
espaços de acessórios. O dano mágico foi validado no console. O teste de geometria do cajado em batalha foi realizado (§19.2C); não
há log específico para todos os cenários de contra-ataque e MP.

### 8.3. Sequência de resolução do combate

A sequência do protótipo é:

1.  Validar o ataque: alcance, equipe, estado das unidades e
    disponibilidade da ação.
2.  Testar precisão contra evasão.
3.  Calcular e aplicar o dano caso o ataque acerte.
4.  Verificar incapacitação ou morte.
5.  Verificar se o defensor pode tentar contra-atacar.
6.  Resolver o contra-ataque, se aprovado.
7.  Verificar a possibilidade de ataque adicional por diferença de
    Velocidade.
8.  Atualizar estados, vitória/derrota e interface.

Um ataque que erre ainda consome a ação principal de quem iniciou o
ataque. A tentativa de ataque foi executada, mesmo que não tenha causado
dano.

### 8.4. Contra-ataque

Foi decidido que nem toda unidade atacada receberá um contra-ataque
automaticamente.

O defensor precisará cumprir as seguintes condições:

1.  Permanecer ativo após a tentativa de golpe inicial, inclusive se ela errar.
2.  Respeitar geometria e alcance da arma do defensor (§8.6–8.7),
    as restrições de ação e a posição: frontal/lateral são elegíveis,
    retaguarda impede a reação (§8.8).
3.  Ser aprovado em uma checagem aleatória de contra-ataque.

**Chance provisória de contra-ataque: 50%.**

A chance é fixa no protótipo e independe de Sorte.

O contra-ataque:

-   É uma reação, não uma ação normal do turno.
-   Não consome `has_acted` do defensor.
-   Deve respeitar precisão, evasão e cálculo de dano.
-   Não ocorre se o defensor for incapacitado pelo ataque inicial.

A sequência verifica o estado das unidades entre os golpes.

### 8.5. Ataques adicionais e Velocidade

A Velocidade terá duas funções no combate:

1.  Aumentar a evasão.
2.  Permitir ataques adicionais.

Regra inicial inspirada em Fire Emblem: The Sacred Stones:

``` text
Uma unidade pode realizar um ataque adicional
quando sua SPD for pelo menos 4 pontos maior
que a SPD do adversário.
```

O follow-up ocorre após a etapa do contra-ataque e somente enquanto ambas
as unidades estiverem ativas. A regra vale para aliados e inimigos.

- Quem iniciou o ataque pode dar um golpe adicional se tiver vantagem de
  SPD de pelo menos 4, independentemente da ocorrência de uma reação.
- Quem defendeu pode dar um golpe adicional se tiver a mesma vantagem e
  já tiver realizado um contra-ataque. Um erro no contra-ataque conta como
  tentativa.
- Há no máximo um golpe adicional na troca. Cada golpe tem sua própria
  checagem de acerto.

A etapa 19.7 confirmou que um defensor mais veloz sobrevivente não
contra-ataca nem desfere follow-up contra golpe pela retaguarda. A
validação geral do follow-up do atacante e da consolidação de XP permanece
pendente conforme §10.2; o caso de erro inicial pela retaguarda não teve
log explícito.

### 8.6. Alcance de ataque e validação compartilhada

A distância Manhattan deve estar entre os limites inclusivos da arma;
`CombatGeometry` valida alcance efetivo, elevação, linha de visão e
trajetória. `GridGeometry` centraliza a aritmética da grade. O mesmo
validador é utilizado para ações, destaque, reações e candidatos
hipotéticos da IA. Uma posição fora da geometria permitida não consome
ação, MP ou item e não dispara contra-ataque; errar após uma execução
legal é distinto de tentar uma ação inválida.

### 8.7. Linha de visão, trajetória e elevação (módulo 19)

Movimentação, visibilidade e trajetória são propriedades independentes.
`VisibilitySystem` considera a geometria e a altura das células, não
apenas o tipo de terreno: água profunda pode impedir passagem sem
bloquear visão; uma parede de altura zero não bloqueia visão no teste,
uma parede elevada ou colina pode bloquear. A borda de uma célula
bloqueadora pode interceptar o caminho direto; destino fora do mapa
é inválido. Alturas de olho e projétil são parâmetros do protótipo.

| Trajetória | Comportamento |
| --- | --- |
| DIRECT | Exige trajetória direta desobstruída. |
| ARC | Modelo simplificado de arco, sem simulação balística completa. |
| NONE | Não exige trajetória de projétil. |

A exigência de linha de visão é configurável e independente da trajetória:
quando exigida e bloqueada, todas as três falham. Alvo no alto pode estar
visível sem admitir DIRECT, enquanto ARC pode alcançá-lo. O arco longo e
o cajado foram exercitados com essa distinção, incluindo realce e rejeição
coerentes e preservação de ação.

- Arma com `AttackMode.MELEE`: limiar configurável de diferença de altura,
  padrão 1; desarmado também usa padrão 1.
- Arma física `RANGED`: +1 ao alcance máximo ao atacar de altura superior.
  Limite mínimo não muda; magia não ganha esse alcance.
- Ataque físico: +5 pontos percentuais de precisão ao atacar de cima,
  −5 ao atacar de baixo, zero no mesmo nível. Não há bônus geral de dano.
  Magia não recebe modificadores de altura.
- Skill baseada na arma herda suas restrições de geometria; skill de alcance
  fixo usa seus requisitos de visão/trajetória. Área valida o centro antes
  de determinar os destinatários. Cada destinatário elegível da área não
  precisa passar por novo teste de visão/altura (Flame Burst atingiu
  destinatário não visível a partir do executor; fogo amigo continua
  possível, inclusive o executor). Isso não legitima um centro inválido.
- Consumíveis dirigidos a outra unidade exigem adjacência ortogonal
  e diferença de altura de até um nível (§9A.3).

Validados §19.2A/B/C e §19.3A/B/C, inclusive altura para combate físico e
consumível e alvo de área. A integração da geometria não prova, por si só,
todo cenário de reposicionamento da IA à distância atrás de bloqueadores.

### 8.8. Orientação das unidades

`FacingSystem` usa quatro direções lógicas: NORTH (0, −1), EAST (1, 0),
SOUTH (0, 1), WEST (−1, 0); na projeção isométrica, respectivamente
↗, ↘, ↙, ↖. A interface mostra a direção nos sprites e permite seleção
com `FacingPanel`. A regra é simétrica entre jogador e inimigos.

| Ação | Orientação |
| --- | --- |
| Mover | Direção dominante entre origem e destino, não só último passo. Empate usa último passo compatível. |
| Ataque convencional, skill ou item dirigido a outro alvo | Volta para alvo/célula; não pode reorientar livremente depois. |
| Aguardar | Escolha livre da direção e fim das ações. |
| Skill autocentrada ou item em si | Escolha livre; só confirma execução/custo ao escolher. |
| Contra-ataque | Orientação temporária para ofensor, restaurada após reação, inclusive erro. |

A classificação de posição usa a direção do defensor e a posição do
atacante: frontal 0, lateral +10, retaguarda +20 pontos percentuais de
precisão física; diagonais exatas são laterais. Ataque na mesma célula
não tem posição válida. Os modificadores de posição e altura somam-se
antes do clamp 5–95; magia não recebe bônus direcional. Não se altera o
dano normal por posição. Backstab com bônus de dano é possibilidade
de especialização de Thief (documento de classes), não regra universal.
Retaguarda bloqueia contra-ataque e, portanto, follow-up do defensor
mesmo mais veloz; caso de erro inicial não testado explicitamente.

A escolha/cancelamento de direção em Aguardar e War Cry foi testada;
a correção de Potion autocentrada confirmou cura, consumo, XP e direção;
cancelamento de item/autocentrada e conservação de movimento não foram
demonstrados no último log desse fluxo. O autor rejeitou reorientação
defensiva livre após ataque da IA (Modelo A, 01/01/2027). O mesmo custo
posicional deve valer para ambos os lados.

### 8.9. Inteligência artificial tática (Utility AI)

O objetivo aprovado é que inimigos do Eye of the Abomination se tornem
mais sofisticados ao longo da campanha, com comportamentos reconhecíveis,
perfis distintos, avaliação/reavaliação de decisões e autopreservação
sem estagnação. A IA anterior de aproximação por alcance permanece alternativa
de comparação (`use_tactical_ai` no Main); Utility AI está em validação
no protótipo.

- `TacticalAI` gera WAIT, MOVE e BASIC_ATTACK para posições legais,
  com caminhos, custo, alvo e orientação final; descarta candidatos
  inválidos. O melhor candidato é escolhido por utilidade e revalidado
  antes de execução. Previsão não consome recursos, não altera unidades
  nem sorteia o resultado real.
- `AIBehaviorProfile` configura pesos de dano esperado, incapacitação
  do alvo, risco de contra-ataque, custo de movimento, aproximação,
  exposição a dano e risco de incapacitação. Perfis Aggressive,
  Balanced, Cautious, Defensive e Opportunist são dados experimentais;
  não determinam uma ação obrigatória nem são classes.
- `CombatForecastSystem` considera precisão, dano, reação e golpes
  adicionais sem executar a troca. `AIApproachSystem` estima custo
  estratégico até posições ofensivas legais (inclusive desvio de
  obstáculos); progresso reduz distância em custo, retrocesso aumenta.
  Aproximação/retirada é ponderada pela proporção de HP restante.
- `AIThreatSystem` prevê ameaças de posições hipotéticas, dano esperado e
  probabilidade de incapacitação no próximo turno, considerando geometria,
  ocupação, estado e orientação. Exposição é penalizada conforme perfil
  e fator de autopreservação (mais importante com HP baixo).
  Distinguir o custo de ameaça do custo de movimentação imediato.
- Aguardando após movimento ou sem agir, a IA pode escolher a orientação
  defensiva por pressão direcional, preservando utilidade da melhor ação;
  sem pressão mantém orientação, e ataque mantém direção do alvo.
  A mesma regra permite escolha para futuras ações autocentradas, não
  liberdade depois de ataque dirigido.
- §19.8F4A compara movimentos com alternativa WAIT: classifica APPROACH,
  REPOSITION ou RETREAT e registra redução de dano esperado e risco de
  incapacitação. Isso **não altera a utilidade** nem seleciona nova ação;
  teste isolado e simulação confirmaram a classificação. §19.8F4B propõe
  aliviar penalidade de retirada em HP baixo se melhora defensiva e
  perfil permitirem; parâmetros iniciais por perfil são propostas ainda
  não validadas, não há fuga obrigatória ou bônus duplicado.

Em 31/12 a batalha inicialmente estagnou por excesso de cautela; após
ajustes de aproximação e exposição o autor aprovou o comportamento de
Goblin C ferido que recuou e depois atacou quando acuado. É evidência de
comportamento coerente, não prova de balanceamento ou regra fixa de alvo.
Em 01/01, §19.8F4A teve 12 decisões (7 ataques, 4 aproximações, 1 espera).
Perfis e pesos precisam de testes em outras batalhas.

Desempenho: diagnóstico separado da avaliação demonstrou que o atraso
não vinha apenas do log. O cache reaproveita buscas de movimento por
tabuleiro/posição hipotética dentro da decisão sem eliminar a avaliação
da orientação. Comparação isolada: 189 candidatos, 0 divergências e
mesma decisão nos três perfis; 1.216 → 132 buscas, 1.948,549 → 540,569 ms
na exposição. Nos três primeiros turnos comparáveis, 533 candidatos
preservados, tempo total 4.064,230 → 1.253,248 ms (−69,16%). São
medições do cenário/teste, não garantia de desempenho de qualquer mapa.
O módulo 19 continua aberto: sobrevivência F4B, planejamento de horizonte
maior/reavaliação, ações com habilidades e consumíveis, testes de
escalabilidade e balanceamento. O commit/push anterior à F4A foi
confirmado em 01/01 (orientação defensiva e item autocentrado).

------------------------------------------------------------------------


## 9. Itens, armas e equipamentos

O catálogo, as operações de equipamento e os bônus de acessórios foram
validados no console. O alcance das armas está integrado à batalha.
As permissões por categoria já são aplicadas ao equipar. A revalidação
na promoção fica para a implementação da troca de classe.

### 9.1. Espaços e permissões por classe

Cada unidade tem um espaço para arma e dois espaços-base para acessórios.
A armadura integra a classe atual e dispensa um espaço próprio. O combate
desarmado é permitido. A classe atual define as categorias de armas e de
acessórios permitidas. As [permissões específicas por classe](sistema_de_classes.md#62-crescimento-e-equipamento)
orientam a configuração das categorias.

### 9.2. Propriedades de armas

Cada arma define categoria, poder, alcance mínimo e máximo, tipo de dano
e coeficientes de escalonamento. Esses campos são configuráveis no
Resource. O alcance é usado no ataque e na reação, e o poder entra
separadamente no cálculo de dano. Cada arma também define modo MELEE/RANGED,
limite de elevação de corpo a corpo, trajetória e exigência de visão (§8.7).

```gdscript
var hands_required: int = 1
var accessory_slots_penalty: int = 0
```

`hands_required` indica quantas mãos a arma ocupa.
`accessory_slots_penalty` indica quantos dos dois espaços-base a arma
indisponibiliza. Os espaços disponíveis são calculados pela penalidade
configurada. A disponibilidade de mãos é verificada separadamente.

| Configuração ilustrativa | Mãos ocupadas | Penalidade | Espaços disponíveis |
| --- | ---: | ---: | ---: |
| Desarmado | 0 | 0 | 2 |
| Espada curta | 1 | 0 | 2 |
| Montante | 2 | 1 | 1 |
| Lança longa | 2 | 1 | 1 |
| Arco longo | 2 | 1 | 1 |
| Manoplas | 2 | 0 | 2 |

### 9.3. Escudos

Cada escudo pertence à categoria de acessórios `SHIELD` e ocupa um espaço
disponível. Equipá-lo exige uma classe que permita escudos e pelo menos uma
mão livre. O limite é de um escudo por personagem. Uma unidade desarmada de
classe elegível pode usar escudo. Manoplas preservam os dois espaços para
acessórios compatíveis, mas ocupam as duas mãos.

### 9.4. Revalidação da configuração

A troca de arma remove primeiro o escudo se a nova arma ocupar as duas
mãos. Se ainda houver acessórios acima da nova capacidade, remove os
últimos da lista até caberem. A arma anterior e os acessórios removidos
voltam ao inventário. Selecionar a arma já equipada retorna sucesso sem
consumir estoque. Arma inexistente, item de outra categoria de objeto ou
estoque insuficiente deixam a configuração intacta.

`get_accessories_to_remove()` calcula as remoções sem alterar a unidade
ou o inventário. A futura interface poderá pedir confirmação apenas
quando a troca devolver algum acessório ao estoque. A lógica de
equipamentos executa a regra independentemente da interface.

Acessórios comuns podem ser repetidos se houver estoque e espaços
disponíveis. Cada exemplar pode ser devolvido individualmente. Uma mudança
de classe deverá revalidar as categorias equipadas e devolver ao estoque
os itens incompatíveis. Peso, durabilidade e regras de troca de equipamento
em batalha permanecem fora da implementação básica.

### 9.5. Modificadores de acessórios

Cada acessório define `attribute_bonuses`, com zero para atributos
ausentes. A unidade soma dinamicamente os bônus dos acessórios equipados,
incluindo exemplares repetidos e valores negativos. Os modificadores
deixam de contribuir ao desequipar. HP e MP são sincronizados conforme
a seção 7.6.

## 9A. Inventário coletivo e Suprimentos

### 9A.1. Inventário do grupo

O grupo mantém um inventário compartilhado (`Inventory`) para armas,
acessórios, consumíveis e eventuais itens de missão. Itens obtidos entram
no estoque coletivo. Equipar retira uma unidade do estoque disponível.
Desequipar devolve essa unidade. A estrutura `Inventory` já controla
quantidades por ID de item, rejeita entradas inválidas e remove a entrada
quando o saldo chega a zero. A cena de batalha usa `party_inventory` no equipamento inicial. O
estoque persistente de campanha e as recompensas seguem planejados.

### 9A.2. Suprimentos de batalha (módulo 17)

Antes da batalha, o jogador transfere do inventário geral até o limite
de capacidade de consumíveis para os Suprimentos. `Inventory` mantém
quantidades por ID, capacidade total em unidades (não tipos), restrição
de categoria e transferência validada. `party_inventory` é geral e
`battle_supplies = Inventory.new(8, true)` é compartilhado pelos aliados;
oito unidades é parâmetro de protótipo, não limite de balanceamento.
Transferência excedente e arma são rejeitadas sem mudar os estoques;
consumo reduz a quantidade, devolução dos remanescentes ao geral é
prevista para o encerramento. Teste §17.3: transferir 5+3, consumir 1,
devolver 7 → inventário final 9 poções, reserva vazia, espada preservada.
A preparação e a devolução na interface/campanha ainda precisam integrar-se.

### 9A.3. Uso de consumíveis

`Consumable` herda Item e declara alvos, alcance, possibilidade/exigência
de incapacitado e lista ordenada de SkillEffect. ItemSystem valida
usuário, ação, restrições de ITEM, estoque, categoria e destinatário,
geometria e efeito útil antes de executar. Alvo próprio permitido pelo
Resource; outro alvo requer adjacência ortogonal e diferença de altura
até 1. Alvo incapacitado só é permitido quando configurado; ressurreição
requer incapacitado e célula sem ocupante ativo.
Item e habilidade compartilham `EffectSystem`/contexto de efeito,
mas custos e validações pertencem aos sistemas respectivos. Item válido
consome uma unidade dos Suprimentos e uma ação principal, não MP;
não há contra-ataque nem follow-up. Uso sabidamente inútil (ex.: cura
em HP cheio ou antídoto sem Poison), inválido ou sem estoque não consome
item nem ação. O valor de XP útil é definido no [design de progressão](sistema_de_classes.md#71-recompensas-vigentes-do-protótipo).
A ação autocentrada segue escolha de orientação (§8.8).

| Consumível experimental | Efeito |
| --- | --- |
| Potion | Recupera até 10 HP, limitado ao máximo. |
| Ether | Recupera até 5 MP, limitado ao máximo. |
| Antidote | Remove Poison removível. |
| Revival Crystal | Ressuscita aliado incapacitado em 25% de HP máximo (piso válido), se célula livre de ocupantes ativos. |

Validados: carregamento de Potion e tipos, transferência, execução de
quatro consumíveis em batalha, NO_EFFECT e restrições de uso, uso
compartilhado e ressurreição com estoque e ação consumidos. §17.10 e
§18.8 confirmaram rejeição por ocupação preservando item e ação, seguida
de ressurreição após liberação; §19.3 confirmou limite de elevação.
O uso normal via UI em batalha também foi confirmado §19.5. Não há
evidência de rerun específico de Revive skill com ocupação nem de teste
de bloqueador inimigo eliminado sem deslocá-lo. O módulo 17 foi
encerrado com commit/push confirmado em 26/12/2026.

------------------------------------------------------------------------


## 10. Classes, progressão e habilidades

O protótipo carrega Fighter (Aldric), Archer (Ziro) e Mage (Elara) como
Resources. O Goblin exemplifica uma unidade sem classe. Nesse caso, o
equipamento dispensa a filtragem por categoria de classe. As demais
verificações de compatibilidade continuam aplicáveis.

### 10.1. Histórico e promoção

`set_initial_class()` atribui apenas a primeira classe. A unidade guarda
os níveis por classe e deriva `global_level` do histórico conforme as
[regras de progressão](sistema_de_classes.md#61-regras-consolidadas).

O fluxo de [promoção](sistema_de_classes.md#8-promoções-e-desbloqueios)
ainda precisa ser implementado. Deve registrar a nova entrada no histórico,
aplicar seus benefícios iniciais uma única vez, recalcular o repertório e
revalidar o equipamento (§9.4). O teste deve conferir o nível global
derivado sem incrementá-lo separadamente. A atualização do saldo de XP
depende da decisão indicada na seção 8 do documento de classes.

### 10.2. Experiência no protótipo

`experienceSystem.gd` calcula o requisito pela
[curva global](sistema_de_classes.md#64-curva-de-experiência--quadrática)
e as recompensas pela [tabela de combate](sistema_de_classes.md#7-experiência-em-combate).
Ao fim da troca, o controlador consolida o melhor resultado de cada
participante que atacou. A ressurreição bem-sucedida credita o executor.

Contrato de `gain_experience()` em pseudocódigo:

```text
gain_experience(amount):
    se amount <= 0 ou unidade sem classe:
        retornar 0
    xp_atual += amount
    niveis_ganhos = 0
    enquanto xp_atual >= XP(global_level):
        xp_atual -= XP(global_level)
        _level_up()  # incrementa o nível da classe atual
        niveis_ganhos += 1
    retornar niveis_ganhos
```

Casos de verificação com a curva vigente:

| Estado inicial | XP recebido | Níveis ganhos | Estado final |
| --- | ---: | ---: | --- |
| Fighter 1, saldo 90 | 25 | 1 | Fighter 2, saldo 15 |
| Fighter 1, saldo 0 | 350 | 3 | Fighter 4, saldo 10 |
| Fighter 10 + Berserker 1, saldo 390 | 30 | 1 | Fighter 10 + Berserker 2, saldo 20 |
| Unidade sem classe | 100 | 0 | Sem alteração |
| Unidade com classe | 0 ou valor negativo | 0 | Sem alteração |

A consolidação anterior registrou que o ramo de follow-up do atacante
passava índices à mesclagem sem resolver o segundo golpe. Validar a
resolução e o crédito único, inclusive quando apenas o golpe adicional
causa dano ou incapacita o alvo.

### 10.3. Crescimento determinístico e recursos

Cada Resource de classe contém entradas `ClassLevelData` para os níveis
1 a 5 no protótipo. Ao aplicar uma entrada, a unidade acumula os bônus
conforme o [crescimento por classe](sistema_de_classes.md#62-crescimento-e-equipamento).

A atribuição inicial da classe mantém cheios os recursos de uma unidade
saudável que já estavam cheios. No level up, HP e MP atuais acompanham
a diferença absoluta entre o novo máximo e o anterior, dentro dos
limites válidos, preservando pontos de dano e MP gastos. HP zero
permanece zero. A mesma regra foi proposta para a futura promoção.
Trocas de equipamento continuam seguindo a seção 7.6.

### 10.4. Integração do catálogo de habilidades

O [catálogo de habilidades](sistema_de_classes.md#65-habilidades-e-domínio)
define os eventos de aquisição e os parâmetros individuais. A tabela
da classe registra os IDs nos níveis de desbloqueio e domínio. A consulta
acumula os desbloqueios até o nível atual da classe. Ao aplicar uma
entrada de domínio, a unidade grava o ID no conjunto permanente.

O repertório une os dois conjuntos por ID, sem duplicidades. O catálogo,
a aquisição e a união foram validados no console. O uso em batalha exige
a validação descrita a seguir. A estrutura prevê habilidades ativas,
passivas e de reação.

### 10.5. Validação de uso e alvos

`SkillSystem` valida acesso à habilidade ativa, estado do executor,
ação disponível, MP e requisitos próprios da habilidade. A definição
pode exigir arma equipada, categorias específicas de arma ou escudo.
O alcance usa distância Manhattan e limites inclusivos, fixos ou
herdados da arma. A validação retorna um resultado que identifica
o motivo de uma eventual recusa. Status pode impedir MAGIC, TECHNIQUE
ou WEAPON_SKILL. A geometria de visão, trajetória e elevação usa §8.7.

Para alvos unitários, `SELF` seleciona o executor, `ALLY` inclui o
executor se o alcance permitir, `ENEMY` exclui neutros e `ANY_UNIT`
aceita unidades de qualquer equipe. O alvo precisa estar ativo, salvo
quando a habilidade permite explicitamente atingir incapacitados.
A seleção por célula é tratada na [seção 10.7](#107-habilidades-em-área).
Os testes confirmaram as validações de uso, equipamento, alcance e alvo
unitário.

### 10.6. Efeitos compostos

A arquitetura aprovada representa cada habilidade por uma lista
ordenada de Resources `SkillEffect`, agora compartilhados com consumíveis
por `EffectSystem`. `activation_type` (TECHNIQUE/MAGIC) é independente do
tipo de dano e determina restrições por status. Cada efeito tem seu próprio
destinatário, o alvo selecionado ou o executor. Pode rodar sempre ou
depender do sucesso ou da falha do efeito imediatamente anterior.
Mesmo um efeito incondicional verifica a elegibilidade do destinatário.

Habilidades ofensivas têm `DamageEffect`; o catálogo também inclui
HealEffect, ReviveEffect, RestoreMPEffect, ApplyStatusEffect e RemoveStatusEffect. Efeitos
baseados na arma herdam seu escalonamento e tipo de dano. Efeitos
independentes definem poder base, tipo e escalonamento próprios.
Cada efeito pode exigir uma rolagem de acerto e configurar um
modificador em pontos percentuais.

O cálculo soma o poder base do efeito à contribuição ofensiva. Para
`WEAPON`, usa os atributos escalonados pela arma, seu poder e o poder da
classe. Para `INDEPENDENT`, usa apenas os atributos escalonados pelo
efeito. Aplica o multiplicador, arredonda para baixo e desconta DEF ou
RES, com dano mínimo zero. Quando há rolagem, o modificador de precisão
é somado à chance de acerto convencional, com limite final de 5% a 95%.
Um efeito configurado sem rolagem tem acerto garantido.

Cada uso cria um `SkillExecutionContext` com executor, habilidade e
alvo selecionado. O contexto resolve o destinatário de cada efeito e
acumula os resultados em ordem, permitindo consultar dano aplicado,
HP restaurado, sucesso e indicação de incapacitação. O estado da
execução fica no contexto, fora dos Resources compartilhados.

| Resultado anterior | Efeito condicionado a sucesso | Efeito condicionado a falha |
| --- | --- | --- |
| `SUCCESS` | Executa | Ignora |
| `MISSED`, `NO_EFFECT` ou `FAILED` | Ignora | Executa |
| `SKIPPED` ou ausência de resultado anterior | Ignora | Ignora |

O encadeamento registra um `SkillEffectResult` para cada entrada,
inclusive quando a condição resulta em `SKIPPED`. O resolvedor
central `EffectSystem` encaminha os efeitos pelo tipo e devolve `FAILED`
para efeitos ausentes ou não reconhecidos. Os contextos de habilidade e
item preservam resultados por efeito/destinatário, sem duplicar lógica.

Em batalha, o mesmo fluxo processa dano, cura, ressurreição, recuperação
de MP e aplicação/remoção de status.
A execução válida consome MP e ação uma única vez. A incapacitação é
processada no momento do dano; a interface registra os resultados e
a experiência da execução. As regressões de Double Strike e Life Drain
confirmaram que o efeito dependente não executa quando o primeiro erra.

### 10.7. Habilidades em área

`SkillArea` separa o alcance para selecionar o centro, a geometria do
efeito e a elegibilidade dos destinatários. A distância até o centro
é validada independentemente da distância até cada destinatário. A
interface distingue centros selecionáveis, células da área e unidades
elegíveis. Um centro inválido não executa a habilidade nem consome MP
ou ação; uma execução válida cobra o custo uma vez, não por unidade.

`SkillSystem` usa o mesmo fluxo de execução para alvos unitários e de
área. Cada etapa de efeito registra seus resultados por destinatário.
Os escopos `SINGLE_TARGET`, `PER_AFFECTED_UNIT` e `ONCE_PER_CAST` distinguem
efeitos no alvo selecionado, em cada unidade elegível e uma vez por
conjuração. Condições encadeadas podem consultar o resultado anterior
por destinatário ou no conjunto, conforme o tipo de condição.

`ExperienceSystem.calculate_skill_experience()` agrega os resultados
elegíveis da conjuração antes de devolver uma única recompensa. Ignora
efeitos pulados e filtra a elegibilidade pela relação entre executor e
destinatário e pelo tipo de efeito. Consulte as [regras e valores de
XP](sistema_de_classes.md#71-recompensas-vigentes-do-protótipo).

Validações registradas no tutorial (§§15.23–15.27 e regressões em batalha):
escopos e condições; dano em três alvos; centro inválido sem custo;
um único gasto de MP e ação; XP agregado; Fireball de alvo único;
Flame Burst atingindo aliados e adversários conforme seu Resource;
Double Strike e Life Drain após a remoção do caminho legado. Os
testes de XP de suporte confirmaram cura de aliado ou do executor e
ressurreição de aliado como elegíveis, e cura de inimigo como inelegível.
Esses testes de suporte não substituem a validação de todas as
combinações de cura e ressurreição em área na interface.

------------------------------------------------------------------------

### 10.8. Sistema de efeitos de status (módulo 16)

O [catálogo conceitual](sistema_de_classes.md#66-efeitos-de-status-e-identidade-das-classes)
define a intenção dos efeitos, parâmetros experimentais e restrições.
O módulo 16 foi validado e o autor informou commit/push em 25/12/2026.

| Componente | Contrato |
| --- | --- |
| StatusEffect (Resource) | Definição compartilhada: ID, nome, natureza, duração, reaplicação, limite de stacks, removível, persistência na incapacitação, modificadores de atributos, flags de restrição e gatilhos de remoção, ações no início de turno e na expiração. |
| StatusEffectInstance (RefCounted) | Estado independente por unidade/ID: Resource, remaining_turns, stack_count (inicial 1), origem por ID e WeakRef, counts_down_this_turn. Duração INDEFINITE não expira por contador zero. |
| StatusDatabase | Autoload carrega recursivamente `res://data/status_effects/`, rejeita nulo, ID vazio ou duplicado, consulta ausente retorna nulo. |
| Unit | Mantém `_active_statuses` por ID, consulta, lista, adiciona (rejeita duplicata/expirado), remove ou limpa. Armazenamento não decide política de reaplicação. |
| StatusSystem | Aplica, reaplica, remove, inicia e encerra o turno da unidade; retorna resultados para a interface. RefCounted com funções estáticas. |
| StatusEffectAction | Resource de consequência HP_DAMAGE, HP_HEAL ou INCAPACITATE; quantidade por stack. StatusActionResult e StatusExpirationResult registram resultados. |

Aplicação em alvo ativo: APPLIED quando novo; REFRESH renova duração,
IGNORE não altera, STACK acumula até limite e tenta renovar mesmo no
limite, EXTEND adiciona duração padrão. Os resultados distinguem
REFRESHED, STACKED, EXTENDED, NO_CHANGE e INVALID. Status indeterminado
não ganha contador por renovar/estender. A origem inicial permanece;
status novo ou reaplicação que altera estado não perde duração no
mesmo turno de aplicação.

O início do turno da equipe afetada marca os efeitos temporários
e aplica as ações periódicas nas unidades ativas. O fim desconta um
turno dos efeitos marcados; remove naturalmente os expirados antes
de executar suas consequências. Remoção antecipada não dispara ação
de expiração. Se uma unidade for incapacitada durante o processamento,
não recebe novas consequências como se ainda estivesse ativa.
Na incapacitação, a maioria dos efeitos é removida; efeitos com
`persists_on_incapacitation` permanecem armazenados, suspensos,
inclusive contador, até recuperação. A morte definitiva limpa todos.

Modificadores de atributos são aditivos por stack e removidos
dinamicamente, sem mudar valores permanentes. HP/MP máximos ignoram
modificadores de VIT/MAG de status (§7). Restrições são independentes:
MOVEMENT, BASIC_ATTACK, TECHNIQUE, MAGIC, WEAPON_SKILL e ITEM.
`Skill.activation_type` separa técnica de magia, independentemente
do tipo de dano. Disarm restringe ataque básico e skill que exige arma;
Fear limita a movimento sem fuga obrigatória; Sleep impede ações e
desperta após dano físico efetivamente positivo, não ataque de zero
dano, magia ou indireto. A regra de contra-ataque no golpe que acorda
não foi validada explicitamente.

A habilidade aplica ou remove status por `ApplyStatusEffect` ou
`RemoveStatusEffect`: chance de aplicação própria da definição do
efeito, distinta da precisão do dano; remoção específica, por natureza
ou ALL, obedecendo `removable`. `EffectSystem` centraliza execução
com efeitos de dano/cura/revive/MP e status. `SkillSystem` e
`ItemSystem` cuidam de validação, custo e resultado. Os valores de
XP estão no documento de classes; efeitos periódicos não concedem
XP adicional. Resistências/imunidades e distribuição de habilidades
por classe continuam futuras.

**Evidências do tutorial:**
- §§16.2–16.5: definições, banco e instâncias independentes; alteração e
  remoção em Aldric preservam contador e efeito de Elara.
- §16.6: REFRESH restaurou 3, IGNORE NO_CHANGE, STACK limitado a 3,
  EXTEND passou de 1 para 4; §16.7: contagem por equipe e expiração.
- §16.8: Empower STR 5→7→9→11, remoção 5; VIT/MAG temporários não
  modificaram 16/20 HP e 7/10 MP. Poison 20→17→14→11, HP 2→0
  incapacitado com contador 3; Regeneration limita ao máximo; Delayed
  Wound de teste causa 6 apenas ao expirar; Fatal Omen incapacita sem
  matar definitivamente. Status persistente fica suspenso na incapacitação.
- §16.10: Fireball sob Silence rejeitada sem MP/ação; voltou a funcionar
  após remoção. Root/Disarm/Stun respeitados em combate e IA, ações
  recuperadas após expiração; Sleep validado por tipo/dano positivo.
- Aplicação/remoção e XP: Purify removeu Poison de aliado, preservou
  Empower e creditou 20 XP; teste de recompensas benéficas/prejudiciais
  diferenciou 20/15/0. A execução de status no início do turno havia
  sido duplicada; correção removeu chamada redundante. Conferência por
  hover confirmou HP 3 após 20 − 8 − 3 − 3 − 3; vitória por Poison no
  último inimigo ocorreu antes do fix, não retestada isoladamente após.

------------------------------------------------------------------------


## 11. Arquitetura de scripts

Os scripts foram reorganizados em `res://scripts/`; o projeto conserva
Resources de dados em `res://data/` e a cena principal usa
`scripts/main.gd`. A separação é por responsabilidade, não por classe de
personagem.

| Diretório | Componentes e responsabilidade |
| --- | --- |
| `autoload/` | ItemDatabase, StatusDatabase, SkillDatabase, ClassDatabase, TerrainDatabase; catálogos de Resource por ID e carregamento. |
| `resources/` | Item, Weapon, Accessory, Consumable; UnitClass, ClassLevelData, Skill, SkillArea, SkillEffect e derivados; StatusEffect, StatusEffectAction, TerrainType, AIBehaviorProfile. Definições configuráveis e compartilháveis. |
| `runtime/` | Unit (ficha, turno, classe, equipamentos, estado), Inventory (estoque), StatusEffectInstance (estado temporal), BattleCell/BattleGrid (mapa), MovementSearchResult (custos/caminhos), SkillTarget, AIActionCandidate, CombatForecast e AIExposureForecast (previsão). |
| `execution/` | EffectExecutionContext, SkillExecutionContext, ItemExecutionContext; SkillEffectExecutionResult, SkillEffectResult, SkillExecutionResult, ItemExecutionResult; StatusActionResult, StatusExpirationResult. Resultados de execução independentes de Resources. |
| `systems/` | ExperienceSystem; SkillSystem (uso e alvos de skill), ItemSystem (uso e estoque de item), EffectSystem (resolução), StatusSystem (estado temporal). GridGeometry, MovementSystem, VisibilitySystem, CombatGeometry, FacingSystem (regras espaciais). CombatForecastSystem, AIApproachSystem, AIThreatSystem, TacticalAI (previsão e decisão). |
| `ui/` | BattleLogPanel, BattleNotificationPanel, BattleResultPanel, FacingPanel, ItemPanel, SkillPanel e MainMenu. |
| `main.gd` | Orquestra a batalha, dados de cenário, apresentação, input, log, ciclo de turnos/ações, execução e transições, delegando cálculo e validação aos sistemas. |

Ordem de Autoloads: ItemDatabase → StatusDatabase → SkillDatabase →
ClassDatabase → TerrainDatabase. Catálogos guardam definições; Inventory
guarda quantidades; Unit guarda referências das definições equipadas,
status individuais e estado mutável. Os resultados de execução e de
previsão não modificam dados compartilhados.

Dados atuais no carregamento de teste: 11 itens, 10 status, 11 habilidades,
3 classes, 7 terrenos; cinco Resources de perfis de IA. A existência de
um Resource não torna uma habilidade, efeito ou classe uma atribuição
definitiva de game design.

------------------------------------------------------------------------


## 12. Decisões adiadas

Os seguintes elementos foram conscientemente deixados para etapas
futuras:

-   Atributo Sorte (LCK).
-   Acertos críticos.
-   Peso das armas.
-   Resistências e fraquezas elementais.
-   Modificadores de terreno para precisão e evasão.
-   Resistências/imunidades a status, novos gatilhos e balanceamento dos efeitos (§10.8).
-   Classes com movimento especial, deslocamento forçado e dano especializado de retaguarda.
-   IA usando habilidades/itens, planejamento de horizonte maior e escalabilidade; calibração de perfis (§8.9).
-   Modificadores avançados de probabilidade e evasão.
-   Regras avançadas de equipamentos.
-   Balanceamento definitivo de dano, HP, MP e progressão.
-   Economia e fórmulas definitivas de experiência.
-   Limites de habilidades equipadas.

### Inclusão futura de Sorte

Quando o atributo Sorte for introduzido:

-   O conjunto passará de sete para oito atributos.
-   O orçamento interno de criação inicial passará de 35 para 40 pontos.
-   A influência da Sorte sobre contra-ataques, críticos ou outras
    mecânicas será definida posteriormente.

Até lá, a chance de contra-ataque permanece fixa em 50%.

------------------------------------------------------------------------

## 13. Plano de implementação

### 13.1. Etapas concluídas no protótipo

- Núcleo de combate: equipamentos, atributos, classe, nível/XP, dano físico
  e mágico, habilidades unitárias/em área, efeitos compostos, ressalvados
  os testes pendentes de follow-up e variações de execução.
- Módulo 15: habilidades em área e XP de suporte; commit/push em 21/12.
- Módulo 16: status, duração, reaplicação, efeitos periódicos/expiração,
  atributos, restrições, aplicação/remoção por habilidades e UI; commit/push 25/12.
- Módulo 17: consumíveis e Suprimentos, execução compartilhada por
  EffectSystem e ressurreição com célula livre; commit/push 26/12.
- Módulo 18: terreno, elevação, Dijkstra, caminhos, integração de
  movimentação de ambos os lados e regressão; commit/push confirmado 28/12.
- Módulo 19 (parcial): §§19.2–19.7 geometria, alcance, altura, orientação,
  sprites provisórios, precisão física e restrições de retaguarda;
  push confirmado 31/12. §19.8 até F3B: Utility AI, perfis, abordagem,
  exposição, cache e orientação defensiva com simetria de item próprio;
  último push confirmado 01/01. §19.8F4A (classificação comparativa
  de reposicionamento) validada no tutorial após esse push; F4B em desenvolvimento.
- Menu inicial e ciclo vitória → jogar novamente / voltar ao menu →
  nova batalha; derrota e rolagem de listas extensas não foram cobertas
  pela validação original.

### 13.2. Próximas etapas

1. Concluir módulo 19: §19.8F4B sobrevivência estratégica (parâmetros
   propostos, não validados), F5 planejamento/reavaliação; habilidades
   ofensivas/de suporte e consumíveis na IA, cenário de escalabilidade,
   consistência entre previsão e execução e regressões.
2. Módulo 20: conteúdo experimental, diversificação de batalhas,
   refatoração do núcleo conforme necessidade, testes de regressão e
   balanceamento inicial. Concluir os casos pendentes de XP/follow-up,
   reações, ressurreição de célula ocupada por skill e demais limites
   de ação/geometria, sem reabrir validações já comprovadas.
3. Gerenciamento do grupo: promoção voluntária, equipamento, seleção de
   habilidades, preparação de Suprimentos e estoque persistente de campanha.
4. Mapas/missões configuráveis, objetivos variados, recompensas, ciclo
   entre batalhas, salvamento/carregamento e campanha experimental curta.
5. Playtest integrado, ajuste de dificuldade/progressão, interface e
   apresentação provisórias. O roteiro é referência de planejamento,
   não compromisso de escopo fixo ou lançamento.

### 13.3. Marcos do protótipo V0.1

Alfa significa uma campanha curta jogável do início ao fim, com
preparação, batalha, recompensas, progressão e próxima missão, arte
provisória e interface funcional. A prioridade é provar que as decisões
táticas e a progressão são interessantes, antes de produção de conteúdo
e arte finais. A narrativa avança em paralelo. No panorama de 01/01/2027,
campo de batalha e núcleo de combate, status, consumíveis e geometria
estão funcionais; Utility AI ainda em desenvolvimento, gerenciamento,
missões e persistência em planejamento. 15/02/2027 foi a referência
original para a versão integrada V0.1; os marcos de janeiro/fevereiro
são ajustáveis conforme validações, não data de lançamento assumida.

------------------------------------------------------------------------


## 14. Parâmetros de referência atuais

Resumo dos parâmetros aprovados para a primeira versão:

  Parâmetro                                       Valor
  ---------------------------------------- ------------
  Largura do mapa                            10 células
  Altura do mapa                              6 células
  Largura do tile                                 64 px
  Altura do tile                                  32 px
  Orçamento de movimento sem classe             3 pontos
  HP-base                                            10
  MP-base                                             0
  Precisão-base                                     80%
  Evasão-base                                        5%
  Coeficiente de VIT para HP                          2
  Coeficiente de MAG para MP                          2
  Coeficiente de DEX para precisão                    2
  Coeficiente de SPD para evasão                      2
  Chance mínima de acerto                            5%
  Chance máxima de acerto                           95%
  Chance provisória de contra-ataque                50%
  Diferença de SPD para ataque adicional              4
  Orçamento inicial de atributos              35 pontos
  Faixa dos atributos-base iniciais               1--10
  Atributos iniciais                                  7
  Capacidade de Suprimentos (teste)                   8
  Limite de incapacitação                         3 turnos
  Diferença máxima de elevação por passo               1
  Custo adicional de subida                            1
  Bônus físico à distância por altura (+alcance)       1
  Precisão física por elevação                        ±5 p.p.
  Precisão física lateral / retaguarda                +10 / +20 p.p.

> Os parâmetros acima são referências da versão atual do projeto. Os
> valores de combate são provisórios e deverão ser ajustados com testes
> de jogabilidade.

------------------------------------------------------------------------

## 15. Estado do projeto no momento desta documentação

Eye of the Abomination permanece em `v0.1-alpha-dev`, não alfa publicada.
O protótipo possui tabuleiro isométrico com elevação, terrenos e caminhos,
turnos e ações, dano, reação, orientação, status, habilidades, itens,
Suprimentos, progressão inicial, vitória/derrota e interface com sprites
provisórios. A Utility AI já gera, prevê e avalia ações convencionais
com perfis e exposição, mas ainda não concluiu o módulo 19. O catálogo
de classes e habilidades definitivo, as promoções e a campanha continuam
em desenvolvimento.

Referência da consolidação: conversa **Tutorial de RPG Tático XI - Sistema
de combate**, 22/12/2026–01/01/2027 (até proposta §19.8F4B).
A atualização registra somente decisões e testes desse projeto, excluindo
as regras de Might & Mind. Foram conferidos os scripts do checkout local:
HEAD `4a8771b` (orientação defensiva e item autocentrado) havia sido
publicado, conforme relato do autor; alterações de IA posteriores já
estavam em andamento. A documentação não implica que a versão de trabalho
esteja toda commitada, nem que testes não registrados tenham sido feitos.
