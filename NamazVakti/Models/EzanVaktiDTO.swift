//
//  EzanVaktiDTO.swift
//  NamazVakti
//
//  Codable models mirroring the ezanvakti.emushaf.net responses. All IDs are
//  strings in the API. These types are decode-only transport objects; the app
//  works with the domain models (`PrayerDay`) after import.
//

import Foundation

/// `GET /ulkeler`
struct Country: Codable, Identifiable, Hashable {
    let name: String
    let nameEn: String
    let id: String

    enum CodingKeys: String, CodingKey {
        case name = "UlkeAdi"
        case nameEn = "UlkeAdiEn"
        case id = "UlkeID"
    }
}

/// `GET /sehirler/{UlkeID}`
struct City: Codable, Identifiable, Hashable {
    let name: String
    let nameEn: String
    let id: String

    enum CodingKeys: String, CodingKey {
        case name = "SehirAdi"
        case nameEn = "SehirAdiEn"
        case id = "SehirID"
    }
}

/// `GET /ilceler/{SehirID}`
struct District: Codable, Identifiable, Hashable {
    let name: String
    let nameEn: String
    let id: String

    enum CodingKeys: String, CodingKey {
        case name = "IlceAdi"
        case nameEn = "IlceAdiEn"
        case id = "IlceID"
    }
}

/// A single day of `GET /vakitler/{IlceID}`. Only the fields the app uses are
/// decoded.
struct PrayerTimeDTO: Codable {
    let imsak: String
    let gunes: String
    let ogle: String
    let ikindi: String
    let aksam: String
    let yatsi: String
    let miladiTarihKisaIso8601: String
    let miladiTarihUzun: String
    let hicriTarihUzun: String

    enum CodingKeys: String, CodingKey {
        case imsak = "Imsak"
        case gunes = "Gunes"
        case ogle = "Ogle"
        case ikindi = "Ikindi"
        case aksam = "Aksam"
        case yatsi = "Yatsi"
        case miladiTarihKisaIso8601 = "MiladiTarihKisaIso8601"
        case miladiTarihUzun = "MiladiTarihUzun"
        case hicriTarihUzun = "HicriTarihUzun"
    }
}
