
# ContratoViagemFinancas

O formato do arquivo que o travel-manager envia ao finance-app com as despesas de uma viagem.
Os dois apps dependem deste pacote: é o único ponto de contato entre eles.

## O arquivo

- Tipo: `com.sam.travel-manager.despesas` (exportado pelo travel-manager, importado pelo finance-app), herda de `public.json`
- Extensão: `.tmdespesas`
- Conteúdo: JSON em UTF-8, com as chaves em ordem alfabética

| Campo | Tipo | Regra |
|---|---|---|
| `versao` | inteiro | lido antes de tudo; uma versão maior que a do app é recusada |
| `geradoEm` | data | ISO 8601 em UTC, com milissegundos (também aceita sem) |
| `viagem.chave` | inteiro | `criadaEm` da viagem em milissegundos |
| `viagem.nome` / `viagem.rota` | texto | o nome não pode ser vazio |
| `despesas[].id` | UUID | id da despesa no travel-manager; único no arquivo; é ele que evita importar duas vezes |
| `despesas[].categoria` | texto | rawValue da categoria no travel-manager; um código desconhecido é aceito |
| `despesas[].descricao` | texto | não pode ser vazia |
| `despesas[].valor` | texto | `"230.5"`: ponto decimal, até 2 casas, maior que zero |
| `despesas[].data` | data | como `geradoEm` |
| `despesas[].local` | objeto, opcional | `latitude` (−90…90), `longitude` (−180…180), `nome` opcional |

Um campo inválido recusa o arquivo inteiro: nada é gravado pela metade.

## API

- `PacoteDespesasViagem.codificar(_:)` / `decodificar(_:)`: o `decodificar` também valida
- `valorTexto(_:)`: converte um `Decimal` para o texto do arquivo, arredondando para centavos
- `valorDecimal(_:)`: converte o texto do arquivo para `Decimal`; devolve `nil` para um texto fora do formato
- `identificadorDoTipo` e `extensaoDoArquivo`: as constantes que os Info.plist dos dois apps repetem

## Evolução do formato

- Na versão 1, só se acrescentam **campos opcionais**: arquivos antigos continuam válidos.
- Qualquer mudança que quebre arquivos antigos vira `versaoAtual = 2`. Um app mais antigo recusa o arquivo novo com uma mensagem pedindo atualização.
- `Tests/ContratoViagemFinancasTests/Fixtures/pacote-v1.json` **nunca muda**: o teste que o lê garante que arquivos da v1 continuam legíveis.
- Ao mudar o identificador ou a extensão, atualize os Info.plist dos dois apps.

## Testes

    swift test
