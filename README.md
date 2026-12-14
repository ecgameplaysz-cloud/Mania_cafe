# Café Aurora

Fundação de um simulador original de cafeteria 2D para Android, desenvolvido em
Godot 4.7.2 com GDScript e renderização Compatibility. O projeto é offline e usa
arte vetorial procedural original, pronta para substituição por recursos finais.

## Executar

Abra `project.godot` no Godot 4.7.2 ou superior e execute a cena principal.
Para executar os testes automatizados com o editor instalado:

```sh
godot --headless --path . --script res://tests/run_tests.gd
```

O preset `Android` está em `export_presets.cfg`. A exportação depende dos
templates de exportação do Godot, Android SDK e JDK configurados no editor.
O workflow de GitHub Actions valida o projeto e tenta gerar um APK debug.

## Controles

- Toque/clique no piso para posicionar um móvel quando estiver no modo de
  decoração.
- Toque em um móvel no modo de decoração para selecioná-lo; toque em outro
  espaço para movê-lo ou use **Remover**.
- A loja mostra os modelos disponíveis e o saldo necessário para cada compra.
- **Voltar** retorna ao modo normal. O layout é salvo localmente no dispositivo.
- Toque em um cliente sentada em uma mesa para fazer o pedido. Ao terminar a
  preparação, toque nele novamente para entregar. Após comer, ele paga
  automaticamente.
- A equipe inclui Lia, a garçonete, e Davi, o cozinheiro. Eles atendem e
  preparam pedidos automaticamente; o toque manual continua disponível.
- O botão **Equipe** abre melhorias de Lia e Davi. As melhorias são pagas com
  moedas e persistem no salvamento local.
- O botão **Ampliar** aumenta o salão em etapas, até o limite de 20×12,
  usando moedas.
- Os clientes possuem perfis comportamentais: tranquilos, apressados, fiéis
  e exploradores, com diferentes paciência, tempo de consumo e gorjetas.
- O painel **Receitas** libera pratos progressivos por nível e moedas.
- A interface mostra reputação média e avaliação das visitas concluídas.
- O botão **Próximo dia** conclui a jornada atual e inicia uma nova meta diária.
- O painel **Conquistas** mostra progresso e recompensas desbloqueadas uma vez.
- No primeiro uso, um guia curto orienta decoração, atendimento, receitas,
  equipe e expansão; o progresso pode ser salvo ou ignorado.
- O painel **Ajustes** oferece movimento reduzido, texto maior,
  salvamento automático e backup/restauração local.

## Estrutura

- `scenes/`: cena principal, restaurante e interface.
- `scripts/`: lógica de jogo, grade, catálogo e gerenciamento de móveis.
- `assets/`: arte vetorial/procedural e recursos substituíveis.
- `data/`: catálogo de móveis.
- `tests/`: testes sem dependências de terceiros.
- `docs/`: decisões técnicas e instruções.

Consulte `docs/technical-decisions.md` para detalhes da implementação.
