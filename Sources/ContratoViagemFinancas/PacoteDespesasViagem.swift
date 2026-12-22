//
//  PacoteDespesasViagem.swift
//
//
//  Created by Samuel on 19/11/26.
//
import Foundation

public struct PacoteDespesasViagem: Codable, Sendable, Equatable {
    public static let versaoAtual = 1
    
    public var versao: Int
    public var geradoEm: Date
    public var viagem: Viagem
    public var despesas: [Item]
    
    enum CodingKeys: String, CodingKey {
        case versao, geradoEm, viagem, despesas
    }
    
    public init(versao: Int = PacoteDespesasViagem.versaoAtual, geradoEm: Date = .now, viagem: Viagem, despesas: [Item]) {
        self.versao = versao
        self.geradoEm = geradoEm
        self.viagem = viagem
        self.despesas = despesas
    }
    
    public struct Viagem: Codable, Sendable, Equatable {
        public var chave: Int64
        public var nome: String
        public var rota: String
        
        public init(chave: Int64, nome: String, rota: String) {
            self.chave = chave
            self.nome = nome
            self.rota = rota
        }
    }
    
    public struct Item: Codable, Sendable, Equatable, Identifiable {
        public var id: UUID
        public var categoria: String
        public var descricao: String
        public var valor: String
        public var data: Date
        public var local: Local?
        
        public init(id: UUID, categoria: String, descricao: String, valor: String, data: Date, local: Local? = nil) {
            self.id = id
            self.categoria = categoria
            self.descricao = descricao
            self.valor = valor
            self.data = data
            self.local = local
        }
    }
    
    public struct Local: Codable, Sendable, Equatable {
        public var latitude: Double
        public var longitude: Double
        public var nome: String?
        
        public init(latitude: Double, longitude: Double, nome: String? = nil) {
            self.latitude = latitude
            self.longitude = longitude
            self.nome = nome
        }
    }
}
