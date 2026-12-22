# ContratoViagemFinancas

O formato do arquivo que o travel-manager envia ao finance-app com as despesas de uma viagem.
Os dois apps dependem deste pacote: é o único ponto de contato entre eles.

## Requisitos e uso

- Swift tools 6.4. Plataformas: iOS 26 e macOS 13 ou posteriores.
- Sem dependências.
- Os dois apps usam o pacote como dependência local, pela pasta vizinha: `../ContratoViagemFinancas`. As três pastas (`travel-manager`, `finance-app` e `ContratoViagemFinancas`) precisam estar lado a lado.
- Biblioteca: `ContratoViagemFinancas`. Importe com `import ContratoViagemFinancas`.

## O arquivo

- Tipo: `com.sam.travel-manager.despesas` (exportado pelo travel-manager, importado pelo finance-app), herda de `public.json`
- Extensão: `.tmdespesas`
- Conteúdo: JSON em UTF-8, formatado e com as chaves em ordem alfabética

| Campo | Tipo | Regra |
|---|---|---|
| `versao` | inteiro | lido antes dos outros campos; menor que 1 é recusado; maior que a versão do app é recusado com pedido de atualização |
| `geradoEm` | data | ISO 8601 em UTC, com milissegundos (também aceita sem) |
| `viagem.chave` | inteiro | `criadaEm` da viagem em milissegundos |
| `viagem.nome` | texto | não pode ser vazio nem só espaços |
| `viagem.rota` | texto | livre |
| `despesas[].id` | UUID | id da despesa no travel-manager; único no arquivo; é ele que evita importar duas vezes |
| `despesas[].categoria` | texto | `rawValue` da categoria no travel-manager; não pode ser vazia; um código desconhecido é aceito |
| `despesas[].descricao` | texto | não pode ser vazia nem só espaços |
| `despesas[].valor` | texto | `"230.5"`: só dígitos, ponto decimal, até 2 casas, maior que zero (sem sinal, vírgula ou expoente) |
| `despesas[].data` | data | como `geradoEm` |
| `despesas[].local` | objeto, opcional | `latitude` (−90…90), `longitude` (−180…180), `nome` opcional |

Exemplo (é o arquivo de teste da versão 1, [`pacote-v1.json`](Tests/ContratoViagemFinancasTests/Fixtures/pacote-v1.json)):

```json
{
  "despesas" : [
    {
      "categoria" : "combustivel",
      "data" : "2026-11-15T15:30:00.000Z",
      "descricao" : "Posto Shell",
      "id" : "8E1B6C4A-2F3D-4B7E-9A10-1C2D3E4F5A6B",
      "local" : {
        "latitude" : -27.5954,
        "longitude" : -48.548,
        "nome" : "Posto Shell Centro"
      },
      "valor" : "230.5"
    },
    {
      "categoria" : "pedagio",
      "data" : "2026-11-16T09:12:30.000Z",
      "descricao" : "Pedágio",
      "id" : "0F9E8D7C-6B5A-4D3C-8B2A-1F0E9D8C7B6A",
      "valor" : "12.4"
    }
  ],
  "geradoEm" : "2026-11-20T18:00:00.000Z",
  "versao" : 1,
  "viagem" : {
    "chave" : 1794700000000,
    "nome" : "Floripa",
    "rota" : "São Paulo -> Florianópolis"
  }
}
```

Um campo inválido recusa o arquivo inteiro: nada é gravado pela metade.

## API

### Tipos
- `PacoteDespesasViagem`: o arquivo inteiro (`versao`, `geradoEm`, `viagem`, `despesas`). `versaoAtual` é `1`.
- `PacoteDespesasViagem.Viagem`: `chave`, `nome`, `rota`.
- `PacoteDespesasViagem.Item`: uma despesa (`id`, `categoria`, `descricao`, `valor`, `data`, `local`).
- `PacoteDespesasViagem.Local`: `latitude`, `longitude`, `nome`.

Todos são `Codable`, `Sendable` e `Equatable`. `Item` também é `Identifiable`.

### Funções
- `codificar(_:)`: gera o JSON. **Não valida.** Quem envia deve chamar `validar()` antes, como faz o travel-manager.
- `decodificar(_:)`: lê o JSON e valida. Qualquer erro de leitura (JSON malformado, campo ausente, data inválida) vira `Erro.arquivoInvalido`.
- `validar()`: confere as regras da tabela que vão além da leitura (nome, ids, descrição, categoria, valor e coordenadas).
- `valorTexto(_:)`: converte um `Decimal` para o texto do arquivo, arredondando para centavos. Um valor que arredonda para zero vira `"0"`, que `validar()` recusa.
- `valorDecimal(_:)`: converte o texto do arquivo para `Decimal`. Devolve `nil` para um texto fora do formato ou que não é maior que zero.
- `identificadorDoTipo` e `extensaoDoArquivo`: as constantes que os Info.plist dos dois apps repetem.

### Erros
`PacoteDespesasViagem.Erro` é `LocalizedError`, e as mensagens já estão prontas para a tela:

| Caso | Quando |
|---|---|
| `arquivoInvalido` | não é um JSON do pacote, está danificado ou tem versão menor que 1 |
| `versaoMaisNova(Int)` | versão maior que `versaoAtual` |
| `idRepetido` | duas despesas com o mesmo `id` |
| `viagemSemNome` | `viagem.nome` vazio |
| `campoInvalido(String)` | uma despesa com descrição ou categoria vazia, valor inválido ou coordenada fora da faixa. O texto identifica a despesa pela descrição ou, se ela estiver vazia, pela posição (`despesa nº 2`) |

## Evolução do formato

- Na versão 1, só se acrescentam **campos opcionais**: arquivos antigos continuam válidos.
- Qualquer mudança que quebre arquivos antigos vira `versaoAtual = 2`. Um app mais antigo recusa o arquivo novo com uma mensagem pedindo atualização.
- `Tests/ContratoViagemFinancasTests/Fixtures/pacote-v1.json` **nunca muda**: o teste que o lê garante que arquivos da v1 continuam legíveis.
- Ao mudar o identificador ou a extensão, atualize os Info.plist dos dois apps.

## Testes

    swift test

Os testes usam Swift Testing e cobrem: ida e volta pelo JSON, saída estável para os mesmos dados, data sem fração, categoria desconhecida, leitura do arquivo da v1, versão mais nova ou menor que 1, JSON que não é pacote, valores, ids, descrição, categoria e nome inválidos, coordenadas fora da faixa, arredondamento do `valorTexto` e o texto das mensagens de erro.
