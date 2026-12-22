//
//  PacoteDespesasViagemTests.swift
//  ContratoViagemFinancas
//
//  Created by Samuel on 21/11/26.
//
import Foundation
import Testing
@testable import ContratoViagemFinancas

@Suite struct PacoteDespesasViagemTests {
    typealias Pacote = PacoteDespesasViagem

    let idA = UUID(uuidString: "00000000-0000-0000-0000-00000000000A")!
    let idB = UUID(uuidString: "00000000-0000-0000-0000-00000000000B")!

    private func exemplo() -> Pacote {
        Pacote(geradoEm: Date(timeIntervalSince1970: 1_800_000_000.5),
               viagem: .init(chave: 1_794_700_000_000, nome: "Floripa", rota: "São Paulo -> Florianópolis"),
               despesas: [
                .init(id: idA, categoria: "combustivel", descricao: "Posto Shell", valor: "230.5",
                      data: Date(timeIntervalSince1970: 1_794_756_600),
                      local: .init(latitude: -27.5954, longitude: -48.548, nome: "Posto")),
                .init(id: idB, categoria: "pedagio", descricao: "Pedágio", valor: "12.4",
                      data: Date(timeIntervalSince1970: 1_794_820_350)),
               ])
    }

    /// Codifica sem validar, para testar a recusa na leitura.
    private func dados(_ pacote: Pacote) throws -> Data {
        try Pacote.codificar(pacote)
    }

    // MARK: - Ida e volta

    @Test func idaEVoltaDevolveOsMesmosDados() throws {
        let pacote = exemplo()
        #expect(try Pacote.decodificar(dados(pacote)) == pacote)
    }

    @Test func mesmosDadosDaoOMesmoTexto() throws {
        #expect(try dados(exemplo()) == dados(exemplo()))
    }

    @Test func dataSemFracaoEhAceita() throws {
        let texto = String(decoding: try dados(exemplo()), as: UTF8.self)
            .replacingOccurrences(of: ".500Z", with: "Z")       // só o geradoEm tem fração
        let pacote = try Pacote.decodificar(Data(texto.utf8))
        #expect(pacote.geradoEm == Date(timeIntervalSince1970: 1_800_000_000))
    }

    @Test func categoriaDesconhecidaNaoEhErro() throws {
        var pacote = exemplo()
        pacote.despesas[0].categoria = "estacionamento"
        #expect(try Pacote.decodificar(dados(pacote)).despesas[0].categoria == "estacionamento")
    }

    // MARK: - Arquivo de exemplo (v1 congelada)

    @Test func arquivoDeExemploDaV1ContinuaLegivel() throws {
        let url = try #require(Bundle.module.url(forResource: "pacote-v1", withExtension: "json",
                                                 subdirectory: "Fixtures"))
        let pacote = try Pacote.decodificar(Data(contentsOf: url))

        #expect(pacote.versao == 1)
        #expect(pacote.geradoEm == Date(timeIntervalSince1970: 1_795_197_600))
        #expect(pacote.viagem.nome == "Floripa")
        #expect(pacote.despesas.map(\.valor) == ["230.5", "12.4"])
        #expect(pacote.despesas[0].data == Date(timeIntervalSince1970: 1_794_756_600))
        #expect(pacote.despesas[0].local?.nome == "Posto Shell Centro")
        #expect(pacote.despesas[1].local == nil)
    }

    // MARK: - Recusas

    @Test func versaoMaisNovaEhRecusada() throws {
        var pacote = exemplo()
        pacote.versao = Pacote.versaoAtual + 1
        let arquivo = try dados(pacote)

        #expect(throws: Pacote.Erro.versaoMaisNova(Pacote.versaoAtual + 1)) {
            try Pacote.decodificar(arquivo)
        }
    }

    @Test func jsonQueNaoEhPacoteEhRecusado() {
        #expect(throws: Pacote.Erro.arquivoInvalido) {
            try Pacote.decodificar(Data(#"{"a": 1}"#.utf8))
        }
    }

    @Test(arguments: ["0", "-5", "10.005", "R$ 10", "12,50", ""])
    func valorInvalidoEhRecusado(valor: String) throws {
        var pacote = exemplo()
        pacote.despesas[0].valor = valor
        let arquivo = try dados(pacote)

        #expect(throws: Pacote.Erro.campoInvalido("despesa “Posto Shell”")) {
            try Pacote.decodificar(arquivo)
        }
    }

    @Test func idRepetidoEhRecusado() throws {
        var pacote = exemplo()
        pacote.despesas[1].id = idA
        let arquivo = try dados(pacote)

        #expect(throws: Pacote.Erro.idRepetido) { try Pacote.decodificar(arquivo) }
    }

    @Test func descricaoVaziaEhRecusada() throws {
        var pacote = exemplo()
        pacote.despesas[1].descricao = "   "
        let arquivo = try dados(pacote)

        #expect(throws: Pacote.Erro.campoInvalido("despesa nº 2")) { try Pacote.decodificar(arquivo) }
    }

    @Test func coordenadaForaDaFaixaEhRecusada() throws {
        var pacote = exemplo()
        pacote.despesas[0].local?.latitude = 95
        let arquivo = try dados(pacote)

        #expect(throws: Pacote.Erro.self) { try Pacote.decodificar(arquivo) }
    }

    @Test(arguments: ["", "   "])
    func viagemSemNomeEhRecusada(nome: String) throws {
        var pacote = exemplo()
        pacote.viagem.nome = nome
        let arquivo = try dados(pacote)

        #expect(throws: Pacote.Erro.viagemSemNome) { try Pacote.decodificar(arquivo) }
    }
    
    @Test func mensagemDaViagemSemNomeNaoFalaDeValor() {
        let texto = Pacote.Erro.viagemSemNome.localizedDescription
        
        #expect(texto.contains("nome da viagem"))
        #expect(!texto.contains("valor"))
    }
    
    @Test(arguments: [0, -1])
    func versaoMenorQueUmEhRecusada(versao: Int) throws {
        var pacote = exemplo()
        pacote.versao = versao
        let arquivo = try dados(pacote)

        #expect(throws: Pacote.Erro.arquivoInvalido) {
            try Pacote.decodificar(arquivo)
        }
    }

    // MARK: - Valor

    @Test(arguments: [("230.50", "230.5"), ("10", "10"), ("10.005", "10.01"), ("0.1", "0.1")])
    func valorTextoArredondaParaCentavos(entrada: String, esperado: String) {
        let decimal = Decimal(string: entrada, locale: Locale(identifier: "en_US_POSIX"))!
        #expect(Pacote.valorTexto(decimal) == esperado)
    }

    @Test func valorTextoVoltaPeloValorDecimal() {
        let valor = Decimal(string: "1234.56", locale: Locale(identifier: "en_US_POSIX"))!
        #expect(Pacote.valorDecimal(Pacote.valorTexto(valor)) == valor)
    }
    
    @Test func nomeNaMensagemSaiSemEspacosNasPontas() throws {
        var pacote = exemplo()
        pacote.despesas[0].descricao = "  Posto Shell \n"
        pacote.despesas[0].valor = "0"
        let arquivo = try dados(pacote)

        #expect(throws: Pacote.Erro.campoInvalido("despesa “Posto Shell”")) {
            try Pacote.decodificar(arquivo)
        }
    }
    
    @Test func mensagemDoCampoInvalidoUsaAspas() {
        let texto = Pacote.Erro.campoInvalido("despesa “Posto Shell”").localizedDescription
        
        #expect(texto.hasPrefix("A despesa “Posto Shell” tem um campo inválido"))
    }
    
    @Test(arguments: ["", "   "])
    func categoriaVaziaEhRecusada(categoria: String) throws {
        var pacote = exemplo()
        pacote.despesas[0].categoria = categoria
        let arquivo = try dados(pacote)

        #expect(throws: Pacote.Erro.campoInvalido("despesa “Posto Shell”")) {
            try Pacote.decodificar(arquivo)
        }
    }
    
    @Test func mensagemDoCampoInvalidoCitaACategoria() {
        let texto = Pacote.Erro.campoInvalido("despesa nº 1").localizedDescription
        
        #expect(texto.contains("categoria vazia"))
    }
}
