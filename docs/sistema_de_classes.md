# RPG Tático — Sistema de classes e progressão

**Revisão:** 2.3 — 08/12/2026  
**Tipo:** documento de design (GDD)  
**Referência:** revisão Markdown 2.2, `RPG_Tatico_Sistema_de_Classes_v2_1.pdf` e decisões recuperadas das conversas de implementação de 07–08/12/2026.

**Nota de rastreabilidade:** os estados de implementação abaixo refletem as validações relatadas nas conversas do projeto; o código-fonte do protótipo não foi inspecionado nesta revisão.

## 1. Escopo e estados de decisão

Este documento consolida as definições do sistema de classes e progressão de personagens. Não representa uma especificação de implementação concluída.

- **Consolidado:** decisão aprovada pelo autor.
- **Provisório:** conceito adotado, com parâmetros ou detalhes ainda não fechados.
- **Em avaliação:** sugestão sem confirmação explícita.
- **Descartado:** não integra o catálogo atual.

- **Validado no protótipo:** comportamento implementado e relatado como validado pelo autor nas conversas de desenvolvimento; não equivale a uma nova execução de testes nesta revisão.

A aprovação de uma classe não implica a aprovação de todas as suas habilidades, origens ou requisitos. Os nomes das classes são escritos em inglês; as descrições, em português. Witch / Wizard é contabilizada como uma única classe; suas variantes nominais ainda não foram definidas.

## 2. Estrutura do sistema

| Estágio | Categoria | Finalidade |
| --- | --- | --- |
| I | Básico | Estabelecer a disciplina inicial do personagem. |
| II | Avançado | Especializar o combatente em uma função tática. |
| III | Supremo | Representar domínio extraordinário de uma disciplina ou combinação de disciplinas de combate. |

### 2.1. Princípios consolidados

- Unidades podem existir sem classe. O catálogo evolutivo aplica-se a unidades que possuem classe; unidades sem classe não ganham XP nem evoluem pelo sistema de experiência.
- A árvore é parcialmente convergente: diferentes classes de origem podem alcançar uma mesma classe de destino.
- A evolução é definitiva. Cada personagem percorre um caminho exclusivo, sem retornar às classes anteriores para seguir outros ramos.
- A trajetória preserva os atributos acumulados e as habilidades efetivamente aprendidas.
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

Exemplo: um Paladin originado de Fighter pode preservar recursos físicos; um Paladin originado de Priest pode preservar habilidades de cura. A diferença depende dos atributos adquiridos e das habilidades aprendidas ao longo do caminho, não de uma fusão das duas classes.

### 4.3. Particularidades e questões de implementação

- Guardian: a proteção de aliados e o uso de escudo fazem parte do conceito; a implementação do escudo no modelo de equipamento ainda precisa ser definida.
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

### 5.4. Integração das classes às unidades — validação de 07/12/2026

A integração inicial das classes foi validada no protótipo. A unidade pode possuir uma classe ou permanecer sem classe; portanto, classe não é requisito para a existência de uma unidade de combate.

| Aspecto | Comportamento registrado na implementação |
| --- | --- |
| Classe inicial | `set_initial_class()` atribui a classe inicial no nível 1; não deve ser usado para trocar uma classe já atribuída. |
| Histórico | Os níveis são registrados por classe, e `global_level` é calculado pela soma desses níveis. |
| Equipamento | A classe define as categorias permitidas de armas e acessórios. Unidades sem classe não sofrem essas restrições de categoria. |
| Movimento | A classe define a capacidade de movimento; o padrão relatado para unidades sem classe é 3. |
| Poder de ataque | A integração descrita utiliza `attack_power` definido pela classe. |
| Sem classe | É uma condição válida; a unidade não acumula XP nem progride por level-up. |

Cenário de validação relatado: Aldric (Fighter), Elara (Mage), Ziro (Archer) e Goblin (sem classe). Esses personagens são exemplos do protótipo, não regras de exclusividade de classe ou raça.

A aplicação dos crescimentos permanentes de atributos, bônus, habilidades e promoções permanece como trabalho de módulos posteriores. Os valores de movimento e ataque e as listas concretas de categorias não constituem balanceamento definitivo de todas as classes. O método de atribuição inicial não substitui o futuro mecanismo de promoção.

## 6. Progressão do personagem

### 6.1. Regras consolidadas

A experiência (XP) pertence ao personagem, não à classe. A exigência de experiência para o próximo nível é progressiva e depende exclusivamente do nível global. Evoluir de classe não reinicia a experiência acumulada.

- **Nível global:** soma dos níveis adquiridos em todas as classes percorridas pelo personagem.
- **Nível de classe:** quantidade de níveis adquiridos em uma classe; determina as habilidades disponibilizadas e aprendidas.
- Uma subida de nível aumenta o nível global e o nível da classe atual em uma unidade.
- O personagem pode subir de nível durante a batalha.
- A progressão deve privilegiar a aquisição de XP por turnos de combate.
- Ataques bem-sucedidos concedem recompensa superior; ataques malsucedidos também concedem experiência.
- O modelo de crescimento de XP aprovado é uma curva polinomial quadrática global.
- A experiência excedente é preservada depois de cada subida de nível; uma única aquisição pode conceder múltiplos níveis.
- Aquisições de XP iguais a zero ou negativas são ignoradas.
- Unidades sem classe não acumulam XP nem sobem de nível.
- A atribuição da primeira classe inicializa seu nível em 1. Essa regra não define o nível inicial de uma promoção posterior.

### 6.2. Premissas de crescimento e habilidades

Mantêm-se as premissas anteriores do projeto. O cálculo de nível e a integração inicial das classes foram validados; a aplicação completa de atributos, habilidades e promoções permanece pendente:

- Cada classe possui tabela própria de crescimento de atributos; os ganhos são permanentes e cumulativos.
- Habilidades disponibilizadas em um nível são aprendidas no seguinte; habilidades aprendidas anteriormente podem ser equipadas após a promoção.
- A classe atual determina mobilidade e alcance, além de sua identidade tática.
- Equipamento-base: uma arma e dois acessórios; armadura integrada à classe.

O momento da promoção altera a trajetória de atributos e habilidades, mas não reduz a exigência de XP global. Ainda é necessário definir como inicializar o nível da nova classe na promoção, sem conceder níveis globais gratuitos ou contar níveis duas vezes. Não se assume que a promoção por si só implique uma subida de nível.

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

Em código: `2 * (L - 1) ** 2 + 10 * (L - 1) + 100`.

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

### 6.5. Aquisição de XP e subida de nível — comportamento validado

Em 08/12/2026, conforme registro da conversa de implementação, foi validado o comportamento de `gain_experience()`:

- Recebe uma quantidade de XP; valores não positivos são ignorados.
- Não acumula XP em unidades sem classe.
- Soma a quantidade recebida ao saldo de XP do nível atual.
- Quando o saldo é suficiente, consome o requisito do nível global atual e executa `_level_up()`, que aumenta o nível da classe atual em 1. O nível global passa a refletir esse incremento pela soma do histórico.
- Recalcula o requisito com o novo nível global e repete a operação enquanto houver saldo suficiente.
- Preserva a experiência restante e retorna a quantidade de níveis conquistados.

Pseudocódigo ilustrativo do contrato (não transcrição do código-fonte):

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

Exemplos de verificação matemática, considerando a curva atual:

| Estado inicial | XP recebido | Níveis ganhos | Estado final |
| --- | ---: | ---: | --- |
| Fighter 1, saldo 90 | 25 | 1 | Fighter 2, saldo 15 |
| Fighter 1, saldo 0 | 350 | 3 | Fighter 4, saldo 10 |
| Fighter 10 + Berserker 1, saldo 390 | 30 | 1 | Fighter 10 + Berserker 2, saldo 20 |
| Unidade sem classe | 100 | 0 | Sem classe; sem aquisição de XP |
| Unidade com classe | 0 ou valor negativo | 0 | Sem alteração |

Os exemplos demonstram o contrato de XP e não pressupõem a implementação de ganhos de atributos ou desbloqueio de habilidades a cada nível. A concessão efetiva de XP pelas ações de combate é uma etapa separada do método já validado.

## 7. Experiência em combate

### 7.1. Direção de design consolidada

Valorizar a participação ativa durante os turnos de combate e o exercício da função tática, sem restringir o desenvolvimento ao golpe final. Ataques bem-sucedidos devem render mais XP do que ataques malsucedidos, mas ambos permitem progredir. A subida de nível pode ocorrer durante a batalha. A distribuição exata de XP pelas ações ainda não foi consolidada.

### 7.2. Proposta mais recente — XP por ação completa

Após a validação de `gain_experience()`, foi proposta uma distribuição por ação concluída, em vez de conceder experiência a cada golpe individual ou simplesmente por permanecer em um turno. Esta tabela é a proposta de trabalho mais recente recuperada; seus valores e critérios **ainda não foram aprovados explicitamente**.

| Ação ou resultado | XP proposto |
| --- | ---: |
| Ataque malsucedido | 15 |
| Ataque bem-sucedido | 20 |
| Incapacitação de adversário | +10 |
| Cura, buff ou debuff | 20 |
| Ressurreição | 30 |
| Uso de consumível | 20 |
| Movimento | 0 |
| Contra-ataque | 0 |
| Golpe adicional decorrente de SPD | 0 adicional |
| Encerrar turno | 0 |

A intenção é contabilizar uma ação completa uma vez, sem multiplicar XP pelo número de golpes adicionais. Um ataque bem-sucedido que incapacita o adversário corresponderia a 30 XP na proposta. A integração com o fluxo de combate e o momento de concessão ainda precisam ser definidos/validados.

### 7.3. Pontos de balanceamento ainda em avaliação

- Definir critérios para ações com múltiplos alvos, falhas de suporte, incapacitações múltiplas, críticos e ações especiais.
- Definir recompensas por proteção, interceptação, interrupção de movimento, reparos, objetivos de missão e outras ações não contempladas na tabela mais recente.
- Evitar exploração por inatividade, cura sem dano, reparos desnecessários, buffs sem benefício e invocações, sem penalizar estratégias defensivas legítimas.
- Avaliar escalonamento dos ganhos de XP pela dificuldade da campanha ou diferença de nível, tendo em vista a curva quadrática.
- Calibrar o ritmo de progressão em função dos turnos efetivamente jogados e da duração das batalhas.

A proposta mais recente não concede XP adicional a contra-ataques; isso difere da proposta anterior de recompensar reações. A contabilização de outras reações continua em discussão. Não se deve aplicar simultaneamente a tabela antiga e a nova.

### 7.4. Histórico de propostas (não vigentes como regra)

A revisão 2.2 registrava o modelo candidato `XP = (P + A + R) × D`, com 3 XP por participação, 5 por tentativa de ataque, bônus de 5 por acerto, 2 por crítico e 5 por eliminação; suporte, proteção, reparo, aplicação de condição negativa e ação de missão recebiam 10, e falha de condição negativa, 5. Também foram sugeridos multiplicadores por diferença de nível (50% a 150%), recompensas reativas e limites por rodada. Esses valores não foram aprovados e não integram a tabela candidata atual. A estimativa de 8–10 turnos por nível pertencia à hipótese antiga de 100 XP fixos, não à curva atual.

## 8. Promoções e desbloqueios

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

Dimensional Blade poderá ter desbloqueio narrativo associado a um personagem, evento ou artefato; condição específica não definida. A promoção fora do combate e o momento exato de aplicação dos novos atributos também são propostas de implementação.

## 9. Raças e narrativa

A introdução das raças está prevista para uma etapa futura do projeto. Ainda não foram definidos povos, afinidades raciais, crescimento por raça, habilidades raciais, restrições ou requisitos raciais de promoção. Battlesmith e Forgemaster não possuem exclusividade racial aprovada. Dimensional Blade é exclusiva de uma única unidade, não de uma raça. A escolha de um ramo de Archer para Dread Knight deverá respeitar a motivação narrativa do autor.

## 10. Decisões pendentes e próximos passos

- [ ] Confirmar as origens de Spellblade e sua integração formal no estágio II.
- [ ] Definir as origens das classes supremas, incluindo o ramo Archer para Dread Knight.
- [ ] Definir a identidade mecânica que diferencia Warlord de Bard.
- [ ] Definir níveis máximos global e por classe, níveis mínimos de promoção e inicialização da nova classe.
- [x] Adotar a curva quadrática global com coeficientes iniciais 2, 10 e 100.
- [x] Validar integração inicial das classes, histórico por classe e suporte a unidades sem classe.
- [x] Validar preservação de XP excedente, múltiplas subidas de nível e descarte de valores não positivos.
- [ ] Validar a tabela de XP por ação completa e sua integração ao combate; calibrar ritmo da campanha e coeficientes da curva.
- [ ] Definir contabilização de suporte, reações, invocações e medidas contra exploração.
- [ ] Implementar e validar ganhos permanentes de atributos, habilidades, promoções, custos e regras de aprendizado; balancear categorias e valores de equipamento e movimento.
- [ ] Definir transições entre unidades montadas, aéreas e de infantaria.
- [ ] Implementar e balancear escudos, invocações, metamorfose, reações e deslocamento forçado.
- [ ] Definir integridade, destruição, reparação e construção de estruturas e máquinas de guerra.
- [ ] Definir itens de evolução e condições narrativas de desbloqueio.
- [ ] Desenvolver o sistema de raças.
- [ ] Avaliar novas classes supremas de arquearia, combate aéreo, metamorfose, suporte e invocação.

## 11. Histórico documental

- PDF inicial: consolidação da árvore e conceitos de classes.
- PDF v2.0: incorporação de Shinobi, exclusão de Aegis/Juggernaut e sistema de progressão global.
- PDF v2.1: revisão de acurácia, distinção de estados de aprovação e conferência de cálculos.
- Guia visual: síntese em nove slides das decisões e conceitos do sistema; não substitui o detalhamento deste documento.
- Markdown v2.2: consolidação textual para versionamento no diretório `docs/`, com árvore Mermaid, catálogo, parâmetros experimentais e pendências. Nenhuma nova regra de gameplay foi aprovada por esta revisão.

- Markdown v2.3 — 08/12/2026: atualização da integração de classes, unidades sem classe, curva quadrática, contrato de `gain_experience()` e proposta mais recente de XP por ação; preservação da árvore e das pendências não resolvidas.
