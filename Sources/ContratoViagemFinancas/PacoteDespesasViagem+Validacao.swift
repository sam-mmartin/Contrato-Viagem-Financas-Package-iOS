//
//  PacoteDespesasViagem+Validacao.swift
//  ContratoViagemFinancas
//
//  Created by Samuel on 19/11/26.
//
import Foundation

extension PacoteDespesasViagem {
    public static func valorTexto(_ valor: Decimal) -> String {
        var original = valor
        var arredondado = Decimal()
        
        NSDecimalRound(&arredondado, &original, 2, .plain)
        return "\(arredondado)"
    }
    
    public static func valorDecimal(_ texto: String) -> Decimal? {
        guard texto.wholeMatch(of: #/[0-9]+(\.[0-9]{1,2})?/#) != nil,
              let valor = Decimal(string: texto, locale: Locale(identifier: "en_US_POSIX")),
              valor > 0 else {
            return nil
        }
        
        return valor
    }
    
    public func validar() throws {
        guard Self.temTexto(viagem.nome) else {
            throw Erro.viagemSemNome
        }
        
        guard Set(despesas.map(\.id)).count == despesas.count else {
            throw  Erro.idRepetido
        }
        
        for (indice, item) in despesas.enumerated() {
            let localValido = item.local.map {
                (-90...90).contains($0.latitude) && (-180...180).contains($0.longitude)
            } ?? true
            
            guard Self.temTexto(item.descricao),
                  Self.temTexto(item.categoria),
                  Self.valorDecimal(item.valor) != nil,
                  localValido else {
                let descricao = item.descricao.trimmingCharacters(in: .whitespacesAndNewlines)
                let nome = descricao.isEmpty
                ? "despesa nº \(indice + 1)"
                : "despesa “\(descricao)”"
                throw Erro.campoInvalido(nome)
            }
        }
    }
    
    private static func temTexto(_ texto: String) -> Bool {
        !texto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
