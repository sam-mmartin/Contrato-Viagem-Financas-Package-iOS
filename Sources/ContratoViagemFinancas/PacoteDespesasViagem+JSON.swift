//
//  PacoteDespesasViagem+JSON.swift
//  ContratoViagemFinancas
//
//  Created by Samuel on 19/11/26.
//
import Foundation

extension PacoteDespesasViagem {
    public enum Erro: Error, Equatable, Sendable {
        case arquivoInvalido
        case versaoMaisNova(Int)
        case idRepetido
        case viagemSemNome
        case campoInvalido(String)
    }
    
    static let formatoData = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    static let formatoDataSemFracao = Date.ISO8601FormatStyle()
    
    public static func codificar(_ pacote: PacoteDespesasViagem) throws -> Data {
        let codificador = JSONEncoder()
        
        codificador.outputFormatting = [.prettyPrinted, .sortedKeys]
        codificador.dateEncodingStrategy = .custom { data, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(data.formatted(formatoData))
        }
        
        return try codificador.encode(pacote)
    }
    
    public static func decodificar(_ dados: Data) throws -> PacoteDespesasViagem {
        let decodificador = JSONDecoder()
        
        decodificador.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let texto = try container.decode(String.self)
            
            if let data = (try? formatoData.parse(texto)) ?? (try? formatoDataSemFracao.parse(texto)) {
                return data
            }
            
            throw DecodingError.dataCorruptedError(in: container,
                                                   debugDescription: "Data inválida: \(texto)")
        }
        
        let pacote: PacoteDespesasViagem
        
        do {
            pacote = try decodificador.decode(PacoteDespesasViagem.self, from: dados)
        } catch let erro as Erro {
            throw erro
        } catch {
            throw Erro.arquivoInvalido
        }
        
        try pacote.validar()
        return pacote
    }
    
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let versao = try container.decode(Int.self, forKey: .versao)
        
        guard versao >= 1 else {
            throw Erro.arquivoInvalido
        }
        
        guard versao <= Self.versaoAtual else {
            throw Erro.versaoMaisNova(versao)
        }
        
        self.init(versao: versao,
                  geradoEm: try container.decode(Date.self, forKey: .geradoEm),
                  viagem: try container.decode(Viagem.self, forKey: .viagem),
                  despesas: try container.decode([Item].self, forKey: .despesas))
    }
}

extension PacoteDespesasViagem.Erro: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .arquivoInvalido:
            "O arquivo não é um envio de despesas do travel-manager, ou está danificado."
        case .versaoMaisNova(let versao):
            "O arquivo é da versão \(versao), mais nova que este app. Atualize o app antes de importar."
        case .idRepetido:
            "O arquivo tem duas despesas com o mesmo identificador."
        case .viagemSemNome:
            "O arquivo não traz o nome da viagem. Dê um nome a ela no travel-manager e envie de novo."
        case .campoInvalido(let item):
            "A \(item) tem um campo inválido: descrição ou categoria vazia, valor que não é maior que zero (ou com mais de duas casas) ou coordenada fora da faixa."
        }
    }
}
