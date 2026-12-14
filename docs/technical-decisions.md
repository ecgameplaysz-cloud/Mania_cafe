# Decisões técnicas

- **Godot 4.7.2 / GDScript / Compatibility:** alvo definido para aparelhos
  Android intermediários, sem dependências pagas ou extensões nativas.
- **Arte vetorial procedural:** o salão e os móveis são desenhados com polígonos
  e cores próprias em GDScript. Isso mantém o pacote leve e a direção visual
  coerente enquanto a arte final é produzida.
- **Grade isométrica centralizada:** células de 80 × 40 px, com conversão
  reversível entre coordenadas do salão e coordenadas locais.
- **Gerenciamento central de móveis:** um único sistema valida limites,
  ocupação, movimentação e remoção; a visualização é derivada do estado.
- **Save local versionado:** JSON em `user://restaurant.json`, sem rede ou conta.
  Dados inválidos não substituem o estado atual.
- **Interface em CanvasLayer:** botões grandes e layout por âncoras, adaptável a
  telas de celular em paisagem.
- **Testes de execução:** `tests/run_tests.gd` valida grade, colocação,
  sobreposição, persistência e carregamento da cena principal.
- **Ciclo de atendimento:** clientes sentam em mesas disponíveis, fazem pedidos,
  aguardam preparação, recebem os itens e pagam após comer. O cardápio é
  versionado em `data/menu_catalog.json` e o estado fica separado da mobília.
- **Equipe automatizada:** Lia atende pedidos e entrega pratos; Davi prepara os
  pedidos ativos. O toque continua disponível como comando manual imediato.
- **Progressão da equipe:** Lia e Davi possuem níveis persistentes de 1 a 5.
  Melhorias custam moedas e aumentam a frequência de atendimento ou a
  velocidade da cozinha. Servir o objetivo atual concede moedas e experiência.
- **Expansão do salão:** cinco dimensões progressivas vão de 12×8 a 20×12.
  Cada expansão custa moedas e valida móveis novos dentro do limite ampliado.
- **Perfis de clientes:** `data/customer_profiles.json` define paciência,
  duração da refeição, gorjeta e identidade visual dos comportamentos.
- **Progressão de receitas:** `data/menu_catalog.json` combina preço, tempo de
  preparo, nível mínimo e custo de desbloqueio. IDs liberados persistem no save.
- **Reputação:** visitas concluídas produzem avaliações de 1 a 5 estrelas.
  Paciência restante e gorjetas influenciam a nota; dados são persistidos.
- **Ciclo diário:** uma meta diária de atendimentos concede moedas, XP e
  sequência; cada dia aumenta progressivamente o objetivo e a recompensa.
- **Conquistas:** `data/achievements.json` define marcos de visitas,
  reputação, expansão, receitas e sequência. Recompensas são únicas e persistidas.
- **Onboarding:** uma sequência curta avança pelas ações principais e pode ser
  ignorada. O progresso fica persistido no save local.
- **Ajustes e backup:** preferências ficam no mesmo JSON versionado. O backup
  local usa `restaurant_backup.json`, sem conta ou serviço externo.
