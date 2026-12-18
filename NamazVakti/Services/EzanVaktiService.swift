//
//  EzanVaktiService.swift
//  NamazVakti
//
//  Networking boundary for the ezanvakti.emushaf.net API. The protocol keeps
//  callers decoupled from URLSession so they can be tested with a mock.
//

import Foundation

enum EzanVaktiError: LocalizedError {
    case invalidURL
    case badResponse(status: Int)
    case decoding(Error)
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return String(localized: "Geçersiz adres.", comment: "Error: invalid URL")
        case .badResponse(let status):
            return String(localized: "Sunucu hatası (\(status)).", comment: "Error: server returned an error. The number is the HTTP status code.")
        case .decoding:
            return String(localized: "Veri çözümlenemedi.", comment: "Error: server data could not be decoded")
        case .transport:
            return String(localized: "Bağlantı kurulamadı. İnternet bağlantınızı kontrol edin.", comment: "Error: network connection failed")
        }
    }
}

/// The set of endpoints the app consumes.
protocol EzanVaktiService {
    func countries() async throws -> [Country]
    func cities(countryID: String) async throws -> [City]
    func districts(cityID: String) async throws -> [District]
    func prayerTimes(districtID: String) async throws -> [PrayerTimeDTO]
}

/// `URLSession`-backed implementation.
struct URLSessionEzanVaktiService: EzanVaktiService {
    private let baseURL: URL
    private let session: URLSession
    private let decoder = JSONDecoder()

    init(
        baseURL: URL = URL(string: "https://ezanvakti.emushaf.net")!,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.session = session
    }

    func countries() async throws -> [Country] {
        try await get(path: "ulkeler")
    }

    func cities(countryID: String) async throws -> [City] {
        try await get(path: "sehirler/\(countryID)")
    }

    func districts(cityID: String) async throws -> [District] {
        try await get(path: "ilceler/\(cityID)")
    }

    func prayerTimes(districtID: String) async throws -> [PrayerTimeDTO] {
        try await get(path: "vakitler/\(districtID)")
    }

    // MARK: - Request

    private func get<T: Decodable>(path: String) async throws -> T {
        guard let url = URL(string: path, relativeTo: baseURL) else {
            throw EzanVaktiError.invalidURL
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(from: url)
        } catch {
            throw EzanVaktiError.transport(error)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw EzanVaktiError.badResponse(status: http.statusCode)
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw EzanVaktiError.decoding(error)
        }
    }
}
