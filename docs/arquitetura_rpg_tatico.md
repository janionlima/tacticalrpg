# Documento de Arquitetura --- RPG Tático

> **Status:** documento de referência arquitetural\
> **Engine:** Godot 4\
> **Linguagem:** GDScript\
> **Última consolidação:** 22/12/2026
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

A cena raiz é `Main`, do tipo `Node2D`, com o script `main.gd`.

O painel `UnitInfoPanel` fica no `CanvasLayer`. Ele exibe turno, nome,
equipe, classe, nível global, nível de classe, experiência, HP e MP, arma,
alcances de ataque e movimento, poder de classe e atributos. Os botões de
turno, ataque e ressurreição também ficam no painel.

### 3.2. Grade e coordenadas

O tabuleiro atual utiliza uma grade de 10 colunas por 6 linhas, com
projeção isométrica.

Constantes atuais:

``` gdscript
const MAP_WIDTH = 10
const MAP_HEIGHT = 6
const TILE_WIDTH = 64
const TILE_HEIGHT = 32
const MAP_ORIGIN = Vector2(480, 75)
```

As conversões entre coordenadas da grade e coordenadas de tela são
realizadas por `grid_to_screen(cell)` e `screen_to_grid(mouse_pos)`.

A distância entre células utiliza distância Manhattan:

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

A atualização visual é solicitada por `queue_redraw()`.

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
-   Depois de agir, não pode se movimentar naquele turno.
-   Depois de agir, não pode executar outra ação principal naquele
    turno.
-   O contra-ataque é uma reação e preserva a ação normal do defensor.

### 4.4. Movimentação

O alcance de movimentação vem da classe, com padrão de 3 células para
unidades sem classe. A distância é Manhattan.

A movimentação é bloqueada quando:

-   A unidade já se movimentou.
-   A unidade já executou sua ação.
-   A célula de destino está ocupada por uma unidade ativa.
-   A célula está fora do alcance permitido.

Unidades incapacitadas ou mortas não bloqueiam células no protótipo
atual.

### 4.5. Modos de ação

O projeto utiliza:

``` gdscript
enum ActionMode {
    NONE,
    ATTACK,
    REVIVE
}
```

O modo de ação controla como os cliques no tabuleiro são interpretados.

Os botões de ataque e ressurreição validam a seleção, a equipe, o estado
da unidade e o encerramento da batalha antes de ativar o respectivo
modo.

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

A contagem é reduzida no turno da própria equipe da unidade
incapacitada. Quando chega a zero, a unidade passa a ser considerada
morta.

### 5.3. Vitória e derrota

A verificação de vitória considera a quantidade de inimigos ativos. A
verificação de derrota considera a quantidade de aliados ativos.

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
progressão e os modificadores dos acessórios equipados.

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
HP máximo = HP-base + (VIT efetiva × 2)
```

Com HP-base igual a 10:

``` text
HP máximo = 10 + (VIT efetiva × 2)
```

### 7.2. MP máximo

``` text
MP máximo = MP-base + (MAG efetiva × 2)
```

Como MP-base começa em zero:

``` text
MP máximo = MAG efetiva × 2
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
Chance de acerto = clamp(Precisão - Evasão, 5, 95)
```

Portanto:

-   Chance mínima de acerto: 5%.
-   Chance máxima de acerto: 95%.

Precisão e evasão serão utilizadas tanto para ataques físicos quanto
mágicos na primeira versão. Regras especiais poderão ser introduzidas
futuramente.

### 7.6. Recursos atuais e máximos

HP e MP atuais são recursos mutáveis. HP e MP máximos são derivados dos
atributos efetivos.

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
espaços de acessórios. O dano mágico foi validado no console. O teste em
batalha com Elara, incluindo contra-ataque e conferência de MP, segue pendente.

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
2.  Estar ao alcance da arma do defensor, conforme a seção 8.6.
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

A validação do follow-up do atacante e da consolidação de XP permanece
pendente conforme a seção 10.2.

### 8.6. Alcance de ataque e IA

A distância Manhattan deve estar entre `min_range` e `max_range`,
inclusive. A seleção do alvo, a execução do ataque e a IA usam a mesma
regra. O defensor usa o alcance da própria arma para reagir. A IA busca
uma célula livre e alcançável que melhore a distância à faixa de ataque,
inclusive afastando-se quando está perto demais.

O modo de ataque destaca em vermelho todas as células da faixa a partir
da posição atual, inclusive as ocupadas. Com arco longo, as adjacentes
ficam fora do destaque. Cancelar o modo restaura o destaque de movimento.
Uma unidade que já agiu fica impedida de ativar o modo.

O combate à distância, o destaque visual e o movimento da IA foram
validados em batalha. O Goblin recebeu um arco temporário para o teste.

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
separadamente no cálculo de dano.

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

### 9A.2. Suprimentos de batalha

Antes da batalha, o jogador transfere do inventário geral uma quantidade
limitada de consumíveis para os **Suprimentos** (`Supplies`). Durante o
combate, todas as unidades aliadas elegíveis acessam essa mesma reserva.
Ao encerrar a batalha, os consumíveis restantes retornam ao inventário
geral. O limite de capacidade será calibrado. O valor 8 usado na simulação
era ilustrativo.

### 9A.3. Uso de consumíveis

A unidade pode se movimentar antes de usar um consumível. Usá-lo com sucesso
consome sua ação principal e uma unidade do estoque compartilhado.
O consumível define alcance, alvos válidos, efeito e eventuais restrições
por classe. O uso de item segue um fluxo próprio, sem contra-ataque nem
follow-up por SPD.

Por exemplo, Aldric pode usar um cristal de ressurreição para recuperar
Elara incapacitada se o cristal estiver nos Suprimentos e o alcance e os
demais requisitos forem atendidos. Habilidades de cura da clériga continuam
usando MP. A aplicação dos consumíveis ainda precisa ser implementada.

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
o motivo de uma eventual recusa.

Para alvos unitários, `SELF` seleciona o executor, `ALLY` inclui o
executor se o alcance permitir, `ENEMY` exclui neutros e `ANY_UNIT`
aceita unidades de qualquer equipe. O alvo precisa estar ativo, salvo
quando a habilidade permite explicitamente atingir incapacitados.
A seleção por célula é tratada na [seção 10.7](#107-habilidades-em-área).
Os testes confirmaram as validações de uso, equipamento, alcance e alvo
unitário.

### 10.6. Efeitos compostos

A arquitetura aprovada representa cada habilidade por uma lista
ordenada de Resources `SkillEffect`. Cada efeito tem seu próprio
destinatário, o alvo selecionado ou o executor. Pode rodar sempre ou
depender do sucesso ou da falha do efeito imediatamente anterior.
Mesmo um efeito incondicional verifica a elegibilidade do destinatário.

As três habilidades já têm um `DamageEffect` configurado. Efeitos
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
central encaminha os efeitos pelo tipo e devolve `FAILED` para
efeitos ausentes ou não reconhecidos.

Em batalha, o mesmo fluxo processa dano, cura e ressurreição.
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

As [regras conceituais e o catálogo experimental](sistema_de_classes.md#66-efeitos-de-status-e-identidade-das-classes)
definem a intenção de cada efeito. A arquitetura utiliza dados compartilhados
e estado de execução independente, sem alterar permanentemente a ficha da
unidade. As etapas 16.1–16.5 foram definidas e as implementações 16.2–16.5
foram validadas no tutorial em 21–22/12/2026.

| Componente | Contrato atual |
| --- | --- |
| `StatusEffect` (`Resource`) | ID, nome, descrição, natureza (positiva, negativa, neutra), modo de duração, duração padrão, política de reaplicação, limite de acumulações, `removable` e `persists_on_incapacitation`. Os Resources em `res://data/status_effects/` são definições compartilhadas. |
| `StatusEffectInstance` (`RefCounted`) | Referência ao Resource, `remaining_turns`, `stack_count` inicial 1, ID da origem e referência fraca (`WeakRef`) à unidade de origem. `is_timed()` e `is_expired()` distinguem duração determinada de indeterminada: contador zero em INDEFINITE não significa expiração. |
| `StatusDatabase` (Autoload) | Carrega recursivamente os Resources, indexa por ID, rejeita nulos, IDs vazios e duplicados; consulta ausente retorna nulo. Ordem de inicialização: ItemDatabase → StatusDatabase → SkillDatabase → ClassDatabase. |
| `Unit` | Mantém `_active_statuses: Dictionary[String, StatusEffectInstance]`, uma instância por ID em cada unidade. Expõe `has_status()`, `get_status_instance()`, `get_active_statuses()`, `add_status_instance()`, `remove_status_instance()`, `get_status_count()` e `clear_statuses()`. A inserção recusa instâncias nulas, sem definição, sem ID, duplicadas ou expiradas. Remoção e limpeza são operações de armazenamento, não políticas de gameplay. |

**Validações concluídas:** três definições carregadas (Poison, Silence,
Empower); duas instâncias compartilham a mesma definição, mas alterar o
contador de uma não altera a outra; origem identificada; expiração de
Poison e não expiração de Silence indeterminado; consulta do banco por ID,
identidade do Resource e retorno nulo em consulta inexistente. A integração
com Unit recusou Poison duplicado, manteve os contadores de Aldric e Elara
em 1 e 3, respectivamente, removeu Poison apenas de Aldric e preservou o
status de Elara após limpar a coleção de Aldric. O log de remoção repetiu
o rótulo de Poison no lugar da consulta de Silence, divergência textual.

**Próxima etapa (16.6, proposta, ainda não validada):** `StatusSystem`
centraliza as regras de aplicação e reaplicação, inicialmente como
`RefCounted` com funções estáticas, sem Autoload. A aplicação proposta
valida alvo ativo e definição, cria uma instância quando ausente e, quando
existente, delega à política configurada: IGNORE, REFRESH, STACK ou EXTEND.
Prevê resultados APPLIED, REFRESHED, STACKED, EXTENDED, NO_CHANGE e INVALID.
O protótipo proposto preserva provisoriamente a origem da primeira aplicação.
A regressão deve cobrir o limite de acumulações, renovação de duração no
limite e o comportamento de duração indeterminada. O armazenamento de Unit
não deve decidir essas políticas.

**Integrações planejadas (16.7–16.12):**

- Processamento por turnos da equipe afetada; proposta: efeitos periódicos
  no início, redução da duração no final e proteção contra perda imediata
  de duração no mesmo turno de aplicação. A temporização exata requer teste.
- Modificadores temporários de atributos somados aos bônus de progressão
  e equipamento, sem alterar valores permanentes; comportamento de HP/MP
  máximos e modificadores percentuais ainda em discussão.
- Distinguir aplicação, processamento no início/fim do turno, expiração
  natural e remoção antecipada; esta última não dispara o efeito de expiração.
  Considerar remoção por dano, purificação, incapacitação e morte.
- Restrições de ações, persistência configurável por status na incapacitação,
  suspensão de efeitos em unidades incapacitadas e limpeza na morte, a
  implementar e validar; não confundir incapacitação com morte definitiva.
- `SkillSystem` deverá encaminhar aplicação/remoção ao `StatusSystem`
  por efeitos compostos (ex.: dano seguido de tentativa de aplicar Poison).
  Chance de aplicar status separada da precisão do ataque é uma proposta;
  resistências, imunidades, interface, mensagens e XP de suporte por status
  ainda não foram integrados.

Nesta consolidação, possuir um status na coleção de Unit não significa
produzir dano periódico, alterar atributos ou impedir ações. A lógica de
combate depende das etapas seguintes.

------------------------------------------------------------------------

## 11. Arquitetura de scripts

| Componente | Responsabilidade |
| --- | --- |
| `unit.gd` | Estado da unidade, equipamentos, classe, níveis, XP, bônus acumulados, IDs das habilidades dominadas e instâncias dos status ativos. |
| `unitClass.gd` | Resource de classe com identificação, estágio, movimento, poder, permissões de equipamento e tabela de progressão. |
| `classDatabase.gd` | Autoload que carrega os Resources de classe de `res://data/classes/` e os indexa por ID. |
| `classLevelData.gd` | Benefícios de um nível, incluindo IDs de habilidades desbloqueadas e dominadas. |
| `experienceSystem.gd` | Curva de XP e cálculo de recompensas por resultado de combate. |
| `skill.gd` | Resource com categoria, custo, alcance, alvos, requisitos e efeitos. A definição pode ser compartilhada por várias classes. |
| `skillDatabase.gd` | Autoload que carrega definições de `res://data/skills` e as indexa por ID. Inicializa após `StatusDatabase` e antes de `ClassDatabase`. |
| `skillSystem.gd` | Validação de uso e alvos, cálculo e resolução de dano, e encadeamento dos efeitos. |
| `skillEffect.gd` e `damageEffect.gd` | Resources que configuram destinatário, condição de execução e parâmetros de dano. |
| `skillEffectResult.gd` | Resultado de um efeito, com estado, dano aplicado, recuperação de HP e indicação de incapacitação. |
| `skillExecutionContext.gd` | Dados de uma execução e registro ordenado dos resultados dos efeitos. |
| `statusEffect.gd` | Resource de definição compartilhada de status. |
| `statusEffectInstance.gd` | Estado independente do efeito na unidade, duração, acumulações e origem. |
| `statusDatabase.gd` | Autoload de carregamento e consulta das definições. |
| `statusSystem.gd` (planejado) | Aplicação, políticas de reaplicação e futuro processamento e remoção dos status; ver §10.8. |

### Estrutura de itens

| Script | Responsabilidade |
| --- | --- |
| `item.gd` | Definição comum de itens. |
| `weapon.gd` | Categoria, poder, alcance, tipo de dano, escalonamento, mãos e penalidade de espaços. |
| `accessory.gd` | Categoria e modificadores de atributos, incluindo escudos. |
| `Consumable.gd` | Definição planejada de alcance, alvos, efeito e condições de uso. |
| `itemDatabase.gd` | Catálogo de definições de itens. |
| `inventory.gd` | Controle do estoque e das quantidades disponíveis. |

`Item` é um `Resource` com ID, nome e descrição. `Weapon` e
`Accessory` herdam de `Item`. O autoload `ItemDatabase` carrega
recursivamente as definições `.tres` de `res://data/items/` e registra
cada uma sob um ID único. O catálogo guarda definições. Cada instância
de `Inventory` guarda as quantidades disponíveis, e a unidade mantém
referências às definições que estão equipadas.

Os Suprimentos podem reutilizar `inventory.gd` em uma instância configurada
para aceitar somente consumíveis até o limite de capacidade. A implementação
poderá validar a lógica de estoque, equipamentos e uso antes das telas.

------------------------------------------------------------------------

## 12. Decisões adiadas

Os seguintes elementos foram conscientemente deixados para etapas
futuras:

-   Atributo Sorte (LCK).
-   Acertos críticos.
-   Peso das armas.
-   Resistências e fraquezas elementais.
-   Modificadores de terreno para precisão e evasão.
-   Efeitos de buffs e debuffs em combate, resistência e processamento por turnos (infraestrutura já validada; §10.8).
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

- Equipamentos, atributos efetivos, alcance e dano físico e mágico.
- Classes iniciais, restrições de equipamento, movimento e poder de classe.
- Painel com dados de classe, atributos, níveis e XP.
- Experiência em combate e ressurreição, subida automática de nível e crescimento determinístico.
- Validação de múltiplos níveis acumulados e de HP zero durante o level up.
- Catálogo de habilidades, desbloqueio, domínio e validação de uso e alvos.
- Uso de habilidades unitárias e em área em batalha, com validação de alvo, aplicação dos efeitos, consumo de recursos e XP.
- Regressões de encadeamento de dano e cura, escopos de efeito e XP de suporte no tutorial. Módulo 15 consolidado; commit e atualização do remoto confirmados pelo autor em 21/12/2026.
- Módulo 16: definições, instâncias independentes, banco de status e armazenamento por unidade (etapas 16.2–16.5 validadas).
- Menu inicial e ciclo vitória → jogar novamente ou voltar ao menu → iniciar outra batalha; derrota e rolagem de listas extensas não foram cobertas por essa validação.

### 13.2. Próximas etapas

1. Confirmar no log o XP da tentativa de Double Strike que erra o primeiro golpe, se a linha apenas não entrou no recorte. Não há bug de XP confirmado nesse cenário.
2. Prosseguir com o módulo 16 a partir da etapa 16.6: StatusSystem e políticas de reaplicação; depois duração, processamento por turnos, modificadores, restrições, aplicação/remoção por habilidades e interface (§10.8).
3. Concluir os testes pendentes de ataques adicionais por SPD, reações e custos de MP.
4. Implementar o fluxo de promoção fora da batalha e a revalidação dos equipamentos.
5. Integrar inventário à campanha e implementar consumíveis, Suprimentos e interfaces correspondentes.

### 13.3. Marcos do protótipo V0.1

O objetivo é testar se as decisões táticas e a progressão são divertidas
em uma campanha curta, com interface funcional e recursos visuais
provisórios. O ciclo jogável liga preparação do grupo, batalha,
recompensas, progressão e seleção da próxima missão. A narrativa e o
game design avançam em paralelo. A produção do jogo vem após a
validação do protótipo.

| Marco | Previsão de referência |
| --- | --- |
| Campo de batalha funcional | Dezembro de 2026 |
| Desenvolvimento e gerenciamento de personagens | Janeiro de 2027 |
| Campanha experimental | Janeiro de 2027 |
| Protótipo integrado V0.1 | Fevereiro de 2027, com referência em 15/02/2027 |

Após as validações das habilidades unitárias e em área, o roteiro prevê
condições especiais, movimentação por caminhos com obstáculos e terreno,
refinamento do combate e da IA, promoções e gerenciamento do grupo.
Mapas configuráveis, objetivos, salvamento e carregamento conectam as
missões. A campanha experimental serve para testar, corrigir e balancear
as mecânicas antes da produção, com datas ajustáveis ao andamento.

------------------------------------------------------------------------

## 14. Parâmetros de referência atuais

Resumo dos parâmetros aprovados para a primeira versão:

  Parâmetro                                       Valor
  ---------------------------------------- ------------
  Largura do mapa                            10 células
  Altura do mapa                              6 células
  Largura do tile                                 64 px
  Altura do tile                                  32 px
  Alcance de movimento sem classe             3 células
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

> Os parâmetros acima são referências da versão atual do projeto. Os
> valores de combate são provisórios e deverão ser ajustados com testes
> de jogabilidade.

------------------------------------------------------------------------

## 15. Estado do projeto no momento desta documentação

O protótipo já possui:

-   Tabuleiro isométrico em grade.
-   Conversão entre coordenadas de tela e grade.
-   Desenho de tiles e unidades.
-   Seleção de unidades e células.
-   Movimentação com alcance limitado.
-   Turnos alternados por equipe.
-   Ação de ataque.
-   IA inimiga básica para movimentação e ataque.
-   Incapacitação e contagem de recuperação/morte.
-   Ação de ressurreição em desenvolvimento no protótipo.
-   Verificação de vitória e derrota.
-   Interface básica de informações da unidade.

O protótipo inclui classes iniciais, equipamento por categoria, níveis,
experiência e progressão determinística de atributos. Habilidades unitárias e em área já foram exercitadas em batalha. A build
continua identificada como `v0.1-alpha-dev`, não como alfa publicada. O
módulo 15 está consolidado e o módulo 16 possui infraestrutura de status
validada até o gerenciamento por Unit, mas ainda sem efeitos em combate.
A promoção segue planejada. A seção 13 distingue as validações concluídas
das próximas etapas.
