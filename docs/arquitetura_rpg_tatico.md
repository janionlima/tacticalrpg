# Documento de Arquitetura --- RPG Tático

> **Status:** documento de referência arquitetural\
> **Engine:** Godot 4\
> **Linguagem:** GDScript\
> **Última consolidação:** 30/11/2026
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
    adquiridos nem habilidades aprendidas permanentemente.
5.  **Balanceamento iterativo:** fórmulas e coeficientes iniciais são
    parâmetros provisórios, sujeitos a testes.
6.  **Compatibilidade com expansão:** a arquitetura deve permitir
    incorporar posteriormente equipamentos, habilidades, efeitos, Sorte
    e outras mecânicas sem reescrever o núcleo.
7.  **Preservação do protótipo funcional:** mudanças no sistema de
    atributos e combate não devem quebrar movimentação, turnos, seleção
    e estados de batalha já implementados.

------------------------------------------------------------------------

## 3. Estrutura atual do protótipo

### 3.1. Cena principal

A cena raiz é `Main`, do tipo `Node2D`, com o script `main.gd`.

Estrutura atual da interface:

``` text
Main
└── CanvasLayer
    └── UnitInfoPanel (PanelContainer)
        └── InfoVBox (VBoxContainer)
            ├── TurnLabel
            ├── NameLabel
            ├── TeamLabel
            ├── HPLabel
            ├── NewTurnButton
            ├── AttackButton
            └── ReviveButton
```

Os botões estão dentro de `InfoVBox`. O painel de informações fica no
canto superior direito.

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

A estrutura atual inclui:

-   Identificação: `id`, `unit_name` e `team`.
-   Posição no tabuleiro: `cell`.
-   Recursos: `hp` e `max_hp`.
-   Estado de turno: `has_moved` e `has_acted`.
-   Estado de vida: `is_alive`, `is_incapacitated` e
    `incapacitation_turns`.

A equipe é armazenada como inteiro porque o enum `Team` está atualmente
declarado no script principal.

O construtor recebe identificador, nome, equipe, posição, HP inicial e
HP máximo.

**Decisão futura:** a classe `Unit` continuará representando o
personagem e seu estado, mas será ampliada para conter atributos,
progressão, histórico de classes e habilidades aprendidas/equipadas.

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
-   O contra-ataque futuro será uma reação e não consumirá a ação normal
    do defensor.

### 4.4. Movimentação

O alcance de movimentação atual é de até 3 células, utilizando distância
Manhattan.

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

### 6.4. Atributos-base e progressão

Os atributos devem ser separados em duas parcelas:

1.  **Atributos-base:** características individuais e permanentes do
    personagem.
2.  **Bônus de progressão:** ganhos acumulados ao evoluir nas classes.

O atributo efetivo será:

``` text
Atributo efetivo = Atributo-base + Bônus acumulado de progressão
```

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

Quando atributos, classe ou equipamentos alterarem os valores máximos,
os recursos atuais deverão ser tratados com cuidado: não devem
ultrapassar o novo máximo. A política de recuperação ou ajuste ao
reduzir o máximo deverá ser definida na implementação.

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

Funções previstas:

-   `resolve_strike()`: resolve uma tentativa individual de golpe.
-   `calculate_hit_chance()`: calcula a chance de acerto.
-   `calculate_physical_damage()`: calcula dano físico.
-   `calculate_magical_damage()`: calcula dano mágico.
-   `can_counter_attack()`: verifica se o contra-ataque é possível.
-   `check_follow_up_attack()`: verifica se há ataque adicional.

Os nomes poderão ser ajustados durante a implementação, preservando a
separação de responsabilidades.

### 8.2. Dano físico e mágico

O modelo conceitual aprovado é:

-   Ataque físico: Força, poder da arma e Defesa do alvo.
-   Ataque mágico: Magia, poder mágico e Resistência do alvo.

Uma fórmula inicial possível para dano físico é:

``` text
Dano físico = max(dano mínimo, STR + poder da arma - DEF do alvo)
```

Para dano mágico:

``` text
Dano mágico = max(dano mínimo, MAG + poder mágico - RES do alvo)
```

Os valores exatos, o dano mínimo e os parâmetros de arma ainda deverão
ser calibrados. Não foram definidos coeficientes definitivos para dano.

### 8.3. Sequência de resolução do combate

A sequência planejada é:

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

1.  Sobreviver ao ataque inicial e continuar ativo.
2.  Ter uma arma ou habilidade cujo alcance permita atingir o atacante.
3.  Ser aprovado em uma checagem aleatória de contra-ataque.

**Chance provisória de contra-ataque: 50%.**

Nesta primeira versão, a chance será fixa e não dependerá de um atributo
Sorte, pois esse atributo ainda não existe.

O contra-ataque:

-   É uma reação, não uma ação normal do turno.
-   Não consome `has_acted` do defensor.
-   Deve respeitar precisão, evasão e cálculo de dano.
-   Não ocorre se o defensor for incapacitado pelo ataque inicial.

A implementação deverá impedir que unidades mortas ou incapacitadas
executem ações posteriores na mesma sequência.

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

A regra deverá ser simétrica: aliados e inimigos podem receber ataques
adicionais.

A sequência e a interação entre contra-ataques e ataques adicionais
deverão ser implementadas com verificações de estado entre os golpes.
Uma unidade incapacitada não poderá continuar atacando.

A Velocidade não altera a ordem dos turnos das equipes.

------------------------------------------------------------------------

## 9. Armas e equipamentos

Armas farão parte do sistema de combate desde a arquitetura inicial, mas
a implementação virá depois dos atributos e da primeira versão do
cálculo de dano.

Cada arma deverá possuir, no mínimo:

-   Poder de ataque.
-   Alcance mínimo.
-   Alcance máximo.
-   Tipo de dano: físico ou mágico.

O peso das armas não será considerado na primeira versão.

As armas poderão influenciar tanto o ataque inicial quanto a
possibilidade de contra-ataque. O defensor somente poderá contra-atacar
se o alcance de sua arma permitir atingir o atacante.

------------------------------------------------------------------------

## 10. Classes e progressão

### 10.1. Evolução de classes

O sistema terá uma árvore de classes com ramificações definitivas.

Exemplo conceitual:

-   Um Mago poderá evoluir para Sábio ou Necromante.
-   A escolha será permanente.
-   O personagem não poderá posteriormente escolher a ramificação
    alternativa nem iniciar uma trilha de classe incompatível.

### 10.2. Nível global e níveis de classe

Cada personagem terá:

-   Um nível global.
-   Um nível individual para cada classe que tenha desenvolvido,
    conforme o histórico de progressão.

O nível global será a soma dos níveis obtidos nas classes.

Exemplo:

``` text
Guerreiro nível 4 + Paladino nível 1 = nível global 5
```

O nível global:

-   Não será reiniciado ao trocar de classe.
-   Governará a progressão geral de experiência.
-   Servirá como referência para equilíbrio de encontros e dificuldade.

Cada classe terá sua própria tabela de progressão.

### 10.3. Progressão por classe

Cada nível de classe poderá conceder:

-   Bônus em atributos.
-   Desbloqueio de habilidades.
-   Aprendizado permanente de habilidades.
-   Outros benefícios específicos da classe, futuramente.

Nem todos os níveis precisam conceder os mesmos tipos de benefício. A
progressão poderá alternar entre atributos e habilidades, seguindo a
referência de tabelas de progressão de RPGs tradicionais.

Ao evoluir para uma nova classe, o personagem começa automaticamente no
nível 1 dessa classe e recebe os benefícios iniciais correspondentes.

### 10.4. Habilidades: três estados

As habilidades terão três estados distintos:

1.  **Desbloqueada pela classe:** disponível para uso enquanto o
    personagem estiver naquela classe, mas ainda não foi aprendida
    permanentemente.
2.  **Aprendida permanentemente:** permanece com o personagem mesmo
    depois de mudar de classe.
3.  **Equipável/equipada:** habilidades aprendidas que foram
    selecionadas para uso em batalha, respeitando limites que serão
    definidos posteriormente.

Exemplo:

-   Arqueiro nível 1: Tiro Certeiro está desbloqueado, mas ainda não foi
    aprendido permanentemente.
-   Arqueiro nível 2: aprende Tiro Certeiro e desbloqueia Tiro Rápido.
-   Arqueiro nível 3: aprende Tiro Rápido.

Se o personagem mudar de classe antes do nível 3, conservará Tiro
Certeiro caso já o tenha aprendido, mas não conservará Tiro Rápido como
habilidade permanente se ainda não o aprendeu.

------------------------------------------------------------------------

## 11. Arquitetura de scripts planejada

A arquitetura conceitual aprovada separa os dados e responsabilidades:

### `Unit.gd`

Representa o personagem e seu estado.

Responsabilidades previstas:

-   Identidade e equipe.
-   Posição e estado de batalha.
-   HP e MP atuais.
-   Atributos-base individuais.
-   Bônus acumulados de progressão.
-   Atributos efetivos.
-   Nível global e experiência.
-   Histórico e níveis de classe.
-   Habilidades aprendidas e equipadas.

### `UnitClass.gd`

Representa a definição de uma classe.

Responsabilidades previstas:

-   Nome e identificação da classe.
-   Movimento.
-   Alcance mínimo e máximo de ataque.
-   Tabela de progressão.
-   Benefícios por nível.
-   Habilidades desbloqueadas e aprendidas por nível.
-   Classes para as quais pode evoluir.

### `Ability.gd`

Representa a definição de uma habilidade.

Responsabilidades previstas:

-   Identificação e nome.
-   Tipo e efeitos.
-   Alcance.
-   Custo de recurso, quando aplicável.
-   Regras de uso e condições.

### `ClassDatabase.gd`

Catálogo de definições de classes.

### `AbilityDatabase.gd`

Catálogo de definições de habilidades.

### Estrutura futura de armas

O projeto também precisará de uma definição de arma, separada da unidade
e da classe, com poder, alcance e tipo de dano. O nome e a organização
exatos do script ainda serão definidos quando iniciarmos essa etapa.

------------------------------------------------------------------------

## 12. Decisões adiadas

Os seguintes elementos foram conscientemente deixados para etapas
futuras:

-   Atributo Sorte (LCK).
-   Acertos críticos.
-   Peso das armas.
-   Resistências e fraquezas elementais.
-   Modificadores de terreno para precisão e evasão.
-   Buffs e debuffs.
-   Habilidades que alteram probabilidades ou ignoram evasão.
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

A implementação será conduzida em etapas pequenas, testadas
individualmente.

### Etapa 1 --- Atributos e recursos

-   Ampliar `Unit.gd` com os sete atributos-base.
-   Adicionar a estrutura de bônus de progressão.
-   Implementar o cálculo dos atributos efetivos.
-   Implementar HP e MP máximos derivados.
-   Adaptar a interface de informações da unidade.
-   Testar os valores de Aldric e Elara.

### Etapa 2 --- Precisão, evasão e dano

-   Implementar funções independentes para precisão e evasão.
-   Implementar chance de acerto com limites de 5% e 95%.
-   Separar cálculo de dano físico e mágico.
-   Substituir o dano fixo atual.
-   Testar ataques e erros.

### Etapa 3 --- Contra-ataque e ataques adicionais

-   Implementar a checagem de contra-ataque de 50%.
-   Verificar alcance e sobrevivência do defensor.
-   Implementar ataques adicionais por diferença de SPD igual ou
    superior a 4.
-   Testar a sequência de golpes e estados.

### Etapa 4 --- Armas

-   Criar a estrutura de dados das armas.
-   Definir poder, alcance e tipo de dano.
-   Integrar armas ao ataque e ao contra-ataque.

### Etapa 5 --- Preparação para progressão

-   Integrar bônus acumulados de atributos.
-   Preparar nível global e níveis de classe.
-   Estruturar o histórico de classes.
-   Preparar a integração futura das habilidades.

A implementação deverá preservar o sistema atual de movimentação,
turnos, seleção, incapacitação e encerramento da batalha.

------------------------------------------------------------------------

## 14. Parâmetros de referência atuais

Resumo dos parâmetros aprovados para a primeira versão:

  Parâmetro                                       Valor
  ---------------------------------------- ------------
  Largura do mapa                            10 células
  Altura do mapa                              6 células
  Largura do tile                                 64 px
  Altura do tile                                  32 px
  Alcance atual de movimentação               3 células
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

A próxima atividade acordada é iniciar a **Etapa 1 --- Atributos e
recursos**, revisando a versão atual de `unit.gd` antes de realizar
alterações. A implementação deverá ocorrer passo a passo, com teste no
Godot após cada mudança relevante.
