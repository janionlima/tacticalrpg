# RPG Tático — Sistema de classes e progressão

**Revisão:** 2.7 — 01/01/2027

Este documento é a referência de design. A [arquitetura](arquitetura_rpg_tatico.md#10-classes-progressão-e-habilidades)
descreve a implementação, a integração e os testes do protótipo.

## 1. Escopo e estados de decisão

Este documento consolida as definições do sistema de classes e progressão de personagens. Não representa uma especificação de implementação concluída.

- **Consolidado:** decisão aprovada pelo autor.
- **Provisório:** conceito adotado, com parâmetros ou detalhes ainda não fechados.
- **Em avaliação:** sugestão sem confirmação explícita.
- **Descartado:** não integra o catálogo atual.

A aprovação de uma classe não implica a aprovação de todas as suas habilidades, origens ou requisitos. Os nomes das classes são escritos em inglês; as descrições, em português. Witch / Wizard é contabilizada como uma única classe; suas variantes nominais ainda não foram definidas.

## 2. Estrutura do sistema

| Estágio | Categoria | Finalidade |
| --- | --- | --- |
| I | Básico | Estabelecer a disciplina inicial do personagem. |
| II | Avançado | Especializar o combatente em uma função tática. |
| III | Supremo | Representar domínio extraordinário de uma disciplina ou combinação de disciplinas de combate. |

### 2.1. Princípios consolidados

- Unidades podem existir sem classe. O catálogo evolutivo aplica-se a unidades que possuem classe.
- A árvore é parcialmente convergente: diferentes classes de origem podem alcançar uma mesma classe de destino.
- A evolução é definitiva. Cada personagem percorre um caminho exclusivo, sem retornar às classes anteriores para seguir outros ramos.
- A trajetória preserva os atributos acumulados e as habilidades dominadas.
- Personagens com a mesma classe final e o mesmo nível global podem apresentar atributos e repertórios de habilidades diferentes.
- O terceiro estágio comporta classes supremas gerais e classes exclusivas vinculadas a personagens, como Dimensional Blade.
- A utilização de itens de desbloqueio para classes supremas é uma direção de design proposta pelo autor; requisitos e funcionamento exatos permanecem em aberto.

### 2.2. Dimensão atual

| Categoria | Quantidade |
| --- | ---: |
| Classes básicas | 7 |
| Classes avançadas confirmadas, com origens definidas | 27 |
| Classe avançada proposta com origem em validação (Spellblade) | 1 |
| Conceitos de classes supremas gerais | 7 |
| Conceito de classe exclusiva | 1 |
| Total de conceitos no catálogo | 43 |

São 42 conceitos sem Spellblade. O número não significa que todas as mecânicas ou todos os caminhos de estágio III estejam fechados. Existem 34 caminhos confirmados do estágio I ao II e sete classes avançadas convergentes; com a proposta Fighter/Mage → Spellblade, seriam 36 caminhos e oito convergências.

## 3. Estágio I — Classes básicas

| Classe | Identidade | Evoluções confirmadas |
| --- | --- | --- |
| Fighter | Combatente físico generalista. | Monk, Warrior, Berserker, Guardian, Swordmaster, Paladin, Battlesmith |
| Mage | Usuário de magia arcana. | Sorcerer, Witch / Wizard, Necromancer, Druid, Spellbow, Bard |
| Priest | Magia sagrada e cura. | Cleric, Templar, Paladin, Healer, Druid |
| Cavalier | Combate montado e mobilidade. | Knight, Crusader, Warden, Ranger, Eagle Knight |
| Archer | Ataques físicos à distância. | Hunter, Sniper, Spellbow, Ranger |
| Thief | Críticos e ataques pelas costas (Backstab). | Assassin, Bard, Rogue |
| Lancer | Lanças, alcance e controle de espaço. | Pikeman, Halberdier, Guardian, Knight |

### 3.1. Árvore de evolução confirmada

```mermaid
flowchart LR
    Fighter --> Monk & Warrior & Berserker & Guardian & Swordmaster & Paladin & Battlesmith
    Mage --> Sorcerer & WW["Witch / Wizard"] & Necromancer & Druid & Spellbow & Bard
    Priest --> Cleric & Templar & Paladin & Healer & Druid
    Cavalier --> Knight & Crusader & Warden & Ranger & EK["Eagle Knight"]
    Archer --> Hunter & Sniper & Spellbow & Ranger
    Thief --> Assassin & Bard & Rogue
    Lancer --> Pikeman & Halberdier & Guardian & Knight
    Battlesmith --> Forgemaster
```

Cada seta representa uma alternativa de evolução, não a necessidade de combinar classes. Forgemaster é a única ligação entre os estágios II e III explicitamente confirmada até esta revisão. O diagrama depende de suporte a Mermaid no visualizador; as tabelas preservam a mesma informação em Markdown comum.

## 4. Estágio II — Classes avançadas

As identidades abaixo estão consolidadas no plano conceitual; valores, probabilidades, custos e listas de habilidades ainda serão definidos.

| Classe | Origens confirmadas | Identidade tática |
| --- | --- | --- |
| Monk | Fighter | Artes marciais e combate desarmado; utiliza faixas de lutador, braçadeiras e gauntlets. |
| Warrior | Fighter | Evolução física natural e equilibrada do Fighter. |
| Berserker | Fighter | Dano físico elevado em troca de precisão. |
| Guardian | Fighter ou Lancer | Alta defesa física e proteção de aliados; preferência por lança e escudo, com inspiração nas falanges romanas. |
| Swordmaster | Fighter | Especialização em espadas e precisão elevada em troca de defesa. |
| Battlesmith | Fighter | Martelos, alto dano, baixa precisão e reparação de construções e máquinas de guerra. |
| Sorcerer | Mage | Evolução natural do Mage, com magias elementais mais poderosas. |
| Witch / Wizard | Mage | Encantamentos e alterações de status. |
| Necromancer | Mage | Invocação de mortos-vivos frágeis, controlados pelo jogador, sem necessidade de cadáveres e com possibilidade de falha. |
| Druid | Mage ou Priest | Metamorfose em outras criaturas do jogo. |
| Spellbow | Mage ou Archer | Arqueiro que utiliza flechas elementais. |
| Bard | Mage ou Thief | Fortalecimento de aliados e uso de magias simples. |
| Cleric | Priest | Equilíbrio entre cura e proteção mágica. |
| Templar | Priest | Especialização em magias de proteção. |
| Paladin | Fighter ou Priest | Combate físico e magia ofensiva contra o mal. |
| Healer | Priest | Especialização em cura. |
| Knight | Cavalier ou Lancer | Cavalaria equilibrada entre ataque, defesa e mobilidade. |
| Crusader | Cavalier | Combate montado e magia ofensiva contra o mal. |
| Warden | Cavalier | Cavalaria pesada voltada à proteção, sacrificando mobilidade. |
| Ranger | Cavalier ou Archer | Arqueiro montado, combinando combate à distância e mobilidade. |
| Eagle Knight | Cavalier | Montaria aérea em águia; maior mobilidade em troca de fragilidade. |
| Hunter | Archer | Marca alvos e causa dano adicional contra os alvos marcados. |
| Sniper | Archer | Alcance de ataque físico consideravelmente ampliado. |
| Assassin | Thief | Críticos aprimorados e possibilidade de K.O. instantâneo contra alvos suscetíveis. |
| Rogue | Thief | Abre baús sem itens e melhora a detecção de armadilhas. |
| Pikeman | Lancer | Interrompe a movimentação inimiga ao cruzar seu alcance de ataque; atinge múltiplos alvos em linha. |
| Halberdier | Lancer | Puxa e empurra adversários; atinge múltiplos alvos. |

### 4.1. Spellblade — origem em validação

O conceito foi proposto pelo autor como classe de estágio II, contraparte corpo a corpo do Spellbow: canaliza magia elemental através de armas de combate próximo. A proposta original citava Fighter e Sorcerer como origens. Como Sorcerer já é estágio II, sugeriu-se a convergência entre Fighter e Mage. Essa correção ainda não foi confirmada explicitamente.

Não registrar uma promoção Sorcerer → Spellblade como definitiva, nem adicionar automaticamente Spellblade ao conjunto de caminhos confirmados.

### 4.2. Convergências confirmadas

| Destino | Origens alternativas |
| --- | --- |
| Guardian | Fighter ou Lancer |
| Knight | Cavalier ou Lancer |
| Ranger | Cavalier ou Archer |
| Paladin | Fighter ou Priest |
| Druid | Mage ou Priest |
| Spellbow | Mage ou Archer |
| Bard | Mage ou Thief |

Exemplo: um Paladin originado de Fighter pode preservar recursos físicos; um Paladin originado de Priest pode preservar habilidades de cura. A diferença depende dos atributos adquiridos e das habilidades dominadas ao longo do caminho, não de uma fusão das duas classes.

### 4.3. Particularidades e questões de implementação

- Guardian: a proteção de aliados e o uso de escudo fazem parte do conceito; a combinação com lança deve respeitar as [regras de escudos](arquitetura_rpg_tatico.md#93-escudos).
- Necromancer: inspiração em Diablo; a ausência do requisito de cadáver evita tornar a classe inútil na primeira parte de uma batalha. Limite de invocações e tipos de mortos-vivos são propostas em avaliação.
- Druid: aproveitar criaturas existentes no jogo é parte do conceito; reutilização de sprites e regras de substituição/modificação de atributos precisam de validação técnica.
- Hunter: quantidade de marcas simultâneas e beneficiários do dano adicional ainda não definidos.
- Sniper: alcance mínimo ainda não decidido.
- Assassin: probabilidades, condições de ativação e imunidades ao K.O. instantâneo ainda não definidas.
- Rogue: instalação ou desarme de armadilhas e fumaça foram sugeridos, mas não aprovados como habilidades.
- Pikeman: bônus específico contra cavalaria é proposta; interrupção de movimento e ataque em linha são a identidade aprovada.
- Halberdier: quebra de armadura adicional é proposta, não regra consolidada.
- Battlesmith: inspiração em Mordon, de Unicorn Overlord. Quebra de armadura, dano extra a estruturas, reforço e golpes em área são sugestões complementares. O reparo de estruturas e máquinas está consolidado conceitualmente.

## 5. Estágio III — Classes supremas e exclusiva

O catálogo abaixo reúne os conceitos aceitos. Com exceção de Battlesmith → Forgemaster, as origens indicadas são candidatas, não caminhos aprovados.

| Classe | Identidade adotada | Origens candidatas / condição |
| --- | --- | --- |
| Warlord | Liderança militar e fortalecimento de aliados próximos; deve diferenciar-se do Bard. | Warrior, Knight, Berserker |
| Archmage | Domínio arcano e acesso às magias mais poderosas do jogo. | Sorcerer, Witch / Wizard |
| Saint | Equivalente divino do Archmage; ápice da árvore do Priest. | Cleric, Healer, Templar |
| Inquisitor | Especialista no enfrentamento de usuários de magia. | Paladin, Templar, Crusader |
| Dread Knight | Combate associado a poderes sombrios. Deve possuir uma origem ligada ao Archer por razões narrativas. | Necromancer, Berserker, Knight; Hunter, Spellbow ou Ranger como candidatos do ramo Archer |
| Shinobi | Infiltração, ocultação e técnicas marciais. Aprovado em substituição ao Phantom. | Assassin, Rogue, Swordmaster, Monk |
| Forgemaster | Domínio extraordinário da metalurgia e engenharia. | **Battlesmith (aprovado)**; Rogue (somente sugerido) |
| Dimensional Blade | Exclusiva de uma única unidade; teleporte, manipulação espacial e ataques corpo a corpo contra alvos distantes. | Origem e condição narrativa ainda a definir |

### 5.1. Mecânicas candidatas (não aprovadas como habilidades finais)

| Classe | Possibilidades discutidas |
| --- | --- |
| Warlord | Aura ofensiva, ataques coordenados com aliados, bônus após eliminar inimigos, gritos de guerra e recuperação de moral. Diferenciação proposta: liderança militar e coordenação de ações, em contraste com canções e magia do Bard. |
| Archmage | Magias elementais de grande área, alcance ampliado, combinação de elementos e manipulação de efeitos mágicos. |
| Saint | Cura e proteção de grande área, purificação, ressurreição, santuários, prevenção de derrota e magia sagrada ofensiva. |
| Inquisitor | Silenciamento, dissipação de buffs, redução de recursos mágicos, áreas antimagia e bônus contra conjuradores ou invocações. |
| Dread Knight | Drenagem de vida, sacrifício de HP, medo e auras debilitantes; possibilidade de uso de arco e armas corpo a corpo. |
| Shinobi | Furtividade, clones ilusórios, fumaça, substituição corporal, ataques pelas costas e movimentação através das linhas inimigas. |
| Forgemaster | Construção de barricadas e máquinas, reconstrução de estruturas, aprimoramento de armas, autômatos e técnicas rúnicas. |
| Dimensional Blade | Cortes através do espaço, troca de posição, portais, contra-ataques por teleporte, prisão espacial e remoção temporária de unidades. |

### 5.2. Linha de engenharia confirmada

```text
Fighter → Battlesmith → Forgemaster
```

Battlesmith repara elementos existentes; a criação de novos elementos pelo Forgemaster é a diferenciação proposta para o terceiro estágio. Barricadas, portões, pontes, balistas, catapultas, torres e criaturas mecânicas foram discutidos como possíveis alvos de interação, sem que sua presença ou comportamento esteja fechado. O conceito será particularmente relevante quando o sistema de raças for desenvolvido, mas não existe restrição racial aprovada.

### 5.3. Classes excluídas e histórico de nomes

- Aegis e Juggernaut: descartados explicitamente.
- Phantom: substituído por Shinobi; não é uma classe adicional.
- Skirmisher: descartado.
- Dragoon com saltos: conceito não adotado na árvore do Lancer.
- Cataphract → Warden; Horse Archer → Ranger; Arcane Archer → Spellbow.
- Arcane Blademaster / Spellblade: conceito deslocado do estágio III para o estágio II, com origens em validação.

## 6. Progressão do personagem

### 6.1. Regras consolidadas

A experiência (XP) pertence ao personagem, não à classe. A exigência de experiência para o próximo nível é progressiva e depende exclusivamente do nível global. O saldo na promoção está em discussão (§8).

- **Nível global:** soma dos níveis adquiridos em todas as classes percorridas pelo personagem.
- **Nível de classe:** quantidade de níveis adquiridos em uma classe; determina os eventos de desbloqueio e domínio (§6.5).
- Uma subida de nível aumenta o nível global e o nível da classe atual em uma unidade.
- O personagem pode subir de nível durante a batalha.
- O modelo de crescimento de XP aprovado é uma curva polinomial quadrática global.
- A experiência excedente é preservada depois de cada subida de nível; uma única aquisição pode conceder múltiplos níveis.
- Aquisições de XP iguais a zero ou negativas são ignoradas.
- Unidades sem classe não acumulam XP nem sobem de nível.
- A primeira classe começa no nível 1. As promoções seguem a seção 8.

### 6.2. Crescimento e equipamento

Cada classe tem uma tabela determinística de ganhos permanentes e cumulativos.
Três pontos por nível são a referência de balanceamento. A distribuição
pode concentrar os ganhos em um atributo ou dividi-los entre vários.
A trajetória e o momento da promoção influenciam os atributos finais.

A classe define movimento, poder ofensivo e categorias permitidas de armas
e acessórios. Monk e Archer não podem usar escudos, mesmo desarmados.
O alcance do ataque convencional vem da arma ou do ataque desarmado.
Habilidades podem herdar o alcance da arma ou definir alcance próprio.
A [arquitetura de equipamentos](arquitetura_rpg_tatico.md#9-itens-armas-e-equipamentos)
detalha espaços, mãos disponíveis e revalidação.

### 6.3. Exemplo de equivalência global

| Personagem | Nível global atual | Próximo nível global |
| --- | ---: | ---: |
| Fighter 11 | 11 | 12 |
| Fighter 10 + Berserker 1 | 11 | 12 |
| Fighter 5 + Warrior 6 | 11 | 12 |

Todos exigem 400 XP para alcançar o nível global 12 pela curva atual. O XP que ainda falta depende do progresso individual já acumulado no nível atual. Os atributos e habilidades podem diferir. Estes exemplos ilustram a equivalência matemática, sem determinar os níveis mínimos de promoção.

### 6.4. Curva de experiência — quadrática

**Modelo e coeficientes adotados em 07/12/2026:** a exigência de XP é determinada por um polinômio de segundo grau, com coeficientes iniciais `a = 2`, `b = 10` e `c = 100`. Esses coeficientes foram aceitos para o protótipo, podendo ser revistos em balanceamento futuro.

```text
XP(L) = 2 × (L − 1)² + 10 × (L − 1) + 100
```



`L` é o nível global atual de uma unidade com classe (a partir de 1). O resultado inteiro é a quantidade exigida para alcançar `L + 1`, não a experiência histórica total nem o saldo atual. O requisito é o mesmo para qualquer combinação de classes de igual nível global. O total histórico necessário para chegar a determinado nível é a soma dos requisitos anteriores.

| Nível atual | Próximo nível | XP exigido | XP total desde nível 1 até o próximo nível |
| ---: | ---: | ---: | ---: |
| 1 | 2 | 100 | 100 |
| 2 | 3 | 112 | 212 |
| 5 | 6 | 172 | 660 |
| 10 | 11 | 352 | 2.020 |
| 11 | 12 | 400 | 2.420 |
| 15 | 16 | 632 | 4.580 |
| 20 | 21 | 1.012 | 8.840 |
| 25 | 26 | 1.492 | 15.300 |
| 30 | 31 | 2.072 | 24.460 |
| 40 | 41 | 3.532 | 52.880 |
| 50 | 51 | 5.392 | 98.100 |
| 60 | 61 | 7.652 | 164.120 |

A tabela foi recalculada a partir da fórmula vigente. Os níveis apresentados são exemplos, não limites de progressão aprovados. A fórmula experimental da revisão anterior (`100 + 15 × (L − 1)^1,35`) foi substituída e não deve ser usada para novos cálculos.

### 6.5. Habilidades e domínio

Cada classe configura de forma independente o nível de **desbloqueio**
e o de **domínio** de cada habilidade. Antes do desbloqueio, a classe
não concede acesso. O desbloqueio permite usar a habilidade enquanto a
unidade estiver nessa classe e atender aos requisitos de uso. O domínio
garante a retenção após a promoção.

| Habilidade | Classe | Desbloqueio | Domínio | MP | Alcance e requisito | Efeito |
| --- | --- | ---: | ---: | ---: | --- | --- |
| Power Strike | Fighter | 3 | 5 | 2 | Alcance da arma equipada, exige arma | Multiplica o poder ofensivo por 1,5 |
| Precise Shot | Archer | 2 | 4 | 2 | Alcance da arma, exige arco | +20 pontos percentuais à chance de acerto |
| Fireball | Mage | 1 | 3 | 4 | 1–3 células, independe da arma | Dano mágico de alvo único, poder base 6 e 100% de MAG |

**Habilidades de protótipo sem vínculo definitivo à árvore**

| Habilidade | MP | Comportamento observado ou configurado |
| --- | ---: | --- |
| Double Strike | 3 | Dois golpes com arma; o segundo depende do primeiro. Usada por Aldric no teste. |
| Life Drain | 5 | Dano mágico a um inimigo a 1–3 células; cura o executor em 50% do dano aplicado. Usada por Elara no teste. |
| Flame Burst | 6 | Centro a até 3 células; área em losango de raio 1. A configuração permite atingir aliados e inimigos; disponível no Mage nível 1 no protótipo, sem domínio registrado. |
| Revive | 6 | Ressuscitar aliado incapacitado a até 2 células, 50% do HP máximo; recuperação exige célula sem unidade ativa. |
| Poison Arrow | 2 | Técnica com arco, alcance da arma; dano seguido de tentativa de Poison se o dano tiver sucesso. |
| Purify | 3 | Magia de remoção de status negativos em aliado, 1–3 células. |
| Sleep | 4 | Magia de sono em inimigo, 1–3 células. |
| War Cry | 2 | Técnica autocentrada, aplica Empower e permite escolher orientação. |

Essas entradas registram o catálogo do protótipo. A presença em uma
classe de teste não aprova a distribuição definitiva na árvore.

Se um Fighter for promovido no nível 4, perde o acesso a Power Strike,
salvo se a nova classe também a conceder. A partir do nível 5, conserva
a habilidade em qualquer rota. Os limites de habilidades equipadas
continuam em aberto. A [integração do catálogo](arquitetura_rpg_tatico.md#104-integração-do-catálogo-de-habilidades)
descreve a composição do repertório e a validação de uso.

### 6.6. Efeitos de status e identidade das classes

Efeitos persistentes de suporte, controle, dano, recuperação e expiração
diferenciam funções táticas. O [sistema técnico e validações](arquitetura_rpg_tatico.md#108-sistema-de-efeitos-de-status-módulo-16)
registram duração, processamento, armazenamento e integração. O módulo 16
foi concluído no protótipo, sem estabelecer distribuição definitiva de
habilidades pelas classes.

**Regras de design consolidadas para o status:**

- Natureza positiva, negativa ou neutra; duração em turnos da equipe
  afetada ou indeterminada até remoção. Ações periódicas no início e
  expiração no final; não descontar duração imediatamente na aplicação.
- Reaplicação por efeito: IGNORE, REFRESH, STACK ou EXTEND. Poison comum
  renova duração sem aumentar intensidade; efeitos acumuláveis compartilham
  contador e renovam duração até limite de intensidade.
- Status removíveis podem ter condição específica de remoção. Expiração
  natural pode produzir efeito final, remoção precoce não. É importante
  distinguir incapacitação reversível de morte definitiva.
- A maioria dos efeitos é removida ao incapacitar; exceções configuráveis
  permanecem armazenadas e ficam suspensas até recuperação. Efeitos
  temporários de VIT/MAG não aumentam/reduzem HP/MP atuais nem máximos.
- Técnica, magia e tipo de dano são conceitos distintos. Disarm impede
  ataques e técnicas dependentes de arma; Fear permite deslocamento mas
  não combate, sem retirada obrigatória. Sleep é mais duradouro que
  Stun no protótipo e acaba cedo por dano físico positivo, não por
  ataque de zero dano, magia ou dano indireto.
- Fatal Omen incapacita ao fim da contagem; **não** causa morte definitiva.
  Uma eventual morte direta requer aviso claro ao jogador e aprovação
  separada. Manter nomes comuns quando adequados e dar nomes autorais
  a efeitos distintivos.

**Catálogo experimental de status (Resources atuais, parâmetros calibráveis)**

| Status | Natureza | Duração | Reaplicação | Comportamento |
| --- | --- | --- | --- | --- |
| Poison | Negativa | 3 turnos | REFRESH | 3 HP de dano a cada início de turno. |
| Regeneration | Positiva | 3 turnos | REFRESH | Recupera até 4 HP no início do turno. |
| Empower | Positiva | 3 turnos | STACK (até 3) | +2 STR por stack; retorna ao normal após remoção. |
| Silence | Negativa | Indeterminada | IGNORE | Impede magias, não técnicas, ataque ou movimento. |
| Root | Negativa | 2 turnos | REFRESH | Impede movimento. |
| Disarm | Negativa | 2 turnos | REFRESH | Impede ataque básico e habilidade dependente de arma. |
| Fear | Negativa | 2 turnos | REFRESH | Só movimento, sem ataque/técnica/magia/item. |
| Stun | Negativa | 1 turno | REFRESH | Impede as ações. |
| Sleep | Negativa | 3 turnos | REFRESH | Impede as ações; cessa mediante dano físico positivo. |
| Fatal Omen | Negativa | 3 turnos | IGNORE | Incapacita ao expirar naturalmente. |

Para efeitos sem STACK o limite atual é uma acumulação. Delayed Wound
foi um efeito de teste de expiração, não um Resource permanente do
catálogo. Resistências, imunidades, intensidade definitiva, possíveis
variantes, chances de aplicação, categorias de habilidades e distribuição
nas classes continuam abertos. Purify, Sleep, Poison Arrow e War Cry
são exemplos do catálogo experimental, não concessões definitivas
às classes.

### 6.7. Identidade tática, posicionamento e consumíveis

A [arquitetura de movimento e combate](arquitetura_rpg_tatico.md#44-movimentação-módulo-18)
introduz terreno, caminho e elevação. Classes continuam definindo
orçamento de movimento, acesso a armas e habilidades; o movimento
especial (montado, aéreo, travessia de terrenos e deslocamento forçado)
é matéria de design ainda não balanceada. Ataques físicos se beneficiam
da altura e de lateral/retaguarda em precisão, não em dano geral;
retaguarda impede reação. Magias não recebem esses bônus de precisão
ou alcance por elevação; efeitos de área podem afetar unidades atrás
de obstáculo a partir de centro válido. Direção e decisões de ataque
são simétricas entre inimigos e aliados
([regras detalhadas](arquitetura_rpg_tatico.md#88-orientação-das-unidades)).

**Thief e linhas evolutivas:** Backstab, dano adicional por retaguarda,
é direção de especialização de classe proposta pelo autor; o bônus
de dano, nomes, custos e desbloqueio ainda não foram definidos.
**Lancer e controle:** preservar a utilidade de deslocamento forçado
sem torná-lo requisito de toda composição. A célula de aliado caído
pode ser bloqueada por unidade ativa, impedindo ressurreição; o
limite de três turnos e a necessidade eventual de Lancer deverão
ser avaliados em playtest, não modificados preventivamente.
**Suporte:** consumíveis compartilhados acessíveis às unidades elegíveis
permitem recuperar HP/MP, remover veneno ou ressuscitar sem gastar
MP, mas usando ação e estoque escasso. O [catálogo de itens e reserva](arquitetura_rpg_tatico.md#9a-inventário-coletivo-e-suprimentos)
fica na arquitetura. Não substitui automaticamente Priest ou suas
evoluções; capacidade, eficácia e distribuição de habilidades
devem calibrar identidade e valor de suporte.

Nenhuma rota, promoção, nível de domínio ou nova classe foi definida
nessa conversa técnica. Perfis comportamentais da IA são distintos
de classes e não afetam a árvore evolutiva.


## 7. Experiência em combate

### 7.1. Recompensas vigentes do protótipo

A progressão valoriza a participação ativa e recompensa também as tentativas
malsucedidas. Cada valor da tabela é o **total** pelo resultado obtido.

| Participação | Sucesso | Falha ou dano zero | Incapacitação |
| --- | ---: | ---: | ---: |
| Ação normal de ataque | 20 XP | 15 XP | 30 XP |
| Contra-ataque | 10 XP | 7 XP | 20 XP |
| Habilidade ofensiva válida, unitária ou em área | 20 XP | 15 XP | 30 XP |
| Cura efetiva de aliado ou do executor | 20 XP | — | — |
| Ressurreição de aliado | 20 XP para quem ressuscita a unidade | — | — |
| Skill de aplicar/remover status elegível | 20 XP | 15 XP se tentativa válida sem efeito | — |
| Consumível útil (cura HP/MP, remoção elegível, ressurreição) | 20 XP | 0 XP | — |

Aplicação de status positivos a aliado/executor ou negativos a inimigo
é elegível; remoção de negativos de aliado/executor ou positivos de
inimigo também. Aplicação/remoção prejudicial, neutra ou inválida não
remunera; falha válida (ex.: aplicação não efetivada ou tentativa de
purificação elegível sem efeito) pode render 15 XP por habilidade.
Dano e cura periódicos ou consequência de expiração não geram XP
adicional. Consumíveis dão 20 apenas por resultado útil executado;
uso previsivelmente sem efeito é recusado sem gastar estoque ou ação.
Purify removendo Poison e preservando Empower rendeu 20 XP; cristal
revivendo aliado e Potion autocentrada também renderam 20.

Nos ataques, sucesso exige dano. Habilidades remuneram uma única vez
por conjuração, pelo melhor resultado elegível: múltiplos acertos ou
incapacitações não multiplicam a recompensa. Tentativa inválida,
conjuração sem destinatários elegíveis e cura de inimigo não dão XP.
Dano em aliado não gera XP, mesmo quando a habilidade permite fogo amigo.
O ataque adicional por velocidade integra o melhor resultado da mesma
ação ou reação, sem XP separado. Por exemplo, errar o ataque inicial e
incapacitar o alvo no golpe adicional rende 30 XP ao atacante.
A [validação da consolidação](arquitetura_rpg_tatico.md#102-experiência-no-protótipo)
continua pendente.

### 7.2. Balanceamento em aberto

- Definir recompensas para outros efeitos de suporte, proteção, interceptação, reparos, objetivos e reações. Status e consumíveis já têm os valores experimentais da §7.1; calibrar para preservar paridade entre ataque e suporte.
- Avaliar o balanceamento das recompensas vigentes e definir críticos, invocações e falhas de suporte não cobertas pelos testes.
- Evitar ganhos por inatividade ou ações sem benefício, preservando estratégias defensivas legítimas.
- Avaliar diferenças de nível, dificuldade e ritmo de progressão por batalha.

As propostas anteriores de participação por turno e de XP por ação da
revisão 2.3 são históricas e não se somam à tabela vigente.

## 8. Promoções e desbloqueios

A promoção é voluntária e ocorre fora do combate. Atingir os requisitos
habilita a escolha do jogador. A nova classe começa no **nível 1**,
concede seus benefícios iniciais e contribui uma única vez para a soma
do nível global. Os níveis anteriores permanecem no histórico.

**Guerreiro 15 + Paladino 1 = nível global 16.** O exemplo ilustra a
contagem de níveis, sem acrescentar uma rota Warrior → Paladin à árvore.

**Pendente:** definir o tratamento do saldo de XP acumulado na transição.
A preservação do excedente ao subir de nível (§6.1) não resolve essa questão.

A direção proposta para o estágio III combina nível suficiente na classe avançada e obtenção de item durante a campanha. Missões secundárias, baús secretos, chefes opcionais e recompensas narrativas são fontes candidatas. Níveis mínimos, consumo, disponibilidade, requisitos por classe e possibilidade de itens compartilhados ainda não foram aprovados.

| Classe | Item de desbloqueio sugerido (nome provisório) |
| --- | --- |
| Warlord | Banner of Conquest |
| Archmage | Arcane Grimoire |
| Saint | Sacred Relic |
| Inquisitor | Seal of Judgment |
| Dread Knight | Cursed Soulstone |
| Shinobi | Scroll of Shadows |
| Dimensional Blade | Dimensional Shard |
| Forgemaster | A definir |

Dimensional Blade poderá ter desbloqueio narrativo associado a um personagem, evento ou artefato; condição específica não definida.

## 9. Raças e narrativa

A introdução das raças está prevista para uma etapa futura do projeto. Ainda não foram definidos povos, afinidades raciais, crescimento por raça, habilidades raciais, restrições ou requisitos raciais de promoção. Battlesmith e Forgemaster não possuem exclusividade racial aprovada. Dimensional Blade é exclusiva de uma única unidade, não de uma raça. A escolha de um ramo de Archer para Dread Knight deverá respeitar a motivação narrativa do autor.

## 10. Decisões pendentes e próximos passos

- [ ] Confirmar as origens de Spellblade e sua integração formal no estágio II.
- [ ] Definir as origens das classes supremas, incluindo o ramo Archer para Dread Knight.
- [ ] Definir a identidade mecânica que diferencia Warlord de Bard.
- [ ] Definir níveis máximos global e por classe, mínimos de promoção e tratamento do saldo de XP na transição.
- [ ] Calibrar o ritmo da campanha, a curva e as recompensas em aberto (§7.2).
- [ ] Balancear movimento, poder, permissões e crescimento por classe.
- [ ] Completar o catálogo de habilidades e definir limites de habilidades equipadas.
- [ ] Definir catálogo definitivo de status, parâmetros e vínculos de classe; balancear recompensas atuais (§6.6–7.2), resistências e imunidades.
- [ ] Especificar especialização Backstab e vantagens de movimentação por classe; testar se ressurreição com bloqueio ativo exige deslocamento forçado e se a janela de três turnos é adequada (§6.7).
- [ ] Balancear valor tático da reserva compartilhada frente a habilidades de suporte.
- [ ] Definir transições entre unidades montadas, aéreas e de infantaria.
- [ ] Definir regras específicas de classe para invocações, metamorfose, reações e deslocamento forçado.
- [ ] Definir integridade, destruição, reparação e construção de estruturas e máquinas de guerra.
- [ ] Definir itens de evolução e condições narrativas de desbloqueio.
- [ ] Desenvolver o sistema de raças.
- [ ] Avaliar novas classes supremas de arquearia, combate aéreo, metamorfose, suporte e invocação.

O [plano de implementação](arquitetura_rpg_tatico.md#13-plano-de-implementação) acompanha as entregas técnicas e os testes.

## 11. Histórico documental

- PDF inicial: consolidação da árvore e conceitos de classes.
- PDF v2.0: incorporação de Shinobi, exclusão de Aegis/Juggernaut e sistema de progressão global.
- PDF v2.1: revisão de acurácia, distinção de estados de aprovação e conferência de cálculos.
- Guia visual: síntese em nove slides das decisões e conceitos do sistema; não substitui o detalhamento deste documento.
- Markdown v2.2: consolidação textual para versionamento no diretório `docs/`, com árvore Mermaid, catálogo, parâmetros experimentais e pendências. Nenhuma nova regra de gameplay foi aprovada por esta revisão.

- Markdown v2.3 — 08/12/2026: atualização da integração de classes, unidades sem classe, curva quadrática, contrato de `gain_experience()` e proposta mais recente de XP por ação; preservação da árvore e das pendências não resolvidas.
- Markdown v2.4 — 16/12/2026: consolidação da promoção, domínio de habilidades, catálogo inicial e recompensas vigentes.
- Markdown v2.5 — 19/12/2026: XP por conjuração e suporte validados; catálogo experimental de habilidades de protótipo sem novas atribuições definitivas.
- Markdown v2.6 — 22/12/2026: direções de design e catálogo experimental de status, distinção entre efeitos pretendidos e infraestrutura validada, atualização de Flame Burst no protótipo e registro das questões em aberto de XP e atribuições por classe.
- Markdown v2.7 — 01/01/2027: módulos 16–18 e decisões de combate/posicionamento até §19.8F4A, propostas de sobrevivência à parte; catálogo experimental e XP de status/consumíveis, implicações de classe, sem alterar a árvore ou atribuir novas habilidades definitivas.
