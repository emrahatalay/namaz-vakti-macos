//
//  PrayerTimesRepository.swift
//  NamazVakti
//
//  Owns the prayer-time cache. Fetches a ~1 month batch from the API, upserts
//  it into SwiftData, prunes past days, and refills automatically when fewer
//  than `refillThreshold` future days remain.
//

import Foundation
import SwiftData

@Observable
@MainActor
final class PrayerTimesRepository {
    /// When the number of cached future days drops below this, refill.
    static let refillThreshold = 3

    private let modelContext: ModelContext
    private let service: EzanVaktiService

    /// Set while a network refill is in progress (drives UI spinners).
    private(set) var isRefreshing = false
    /// Last refill error, if any, for surfacing in the UI.
    private(set) var lastError: String?

    init(modelContext: ModelContext, service: EzanVaktiService) {
        self.modelContext = modelContext
        self.service = service
    }

    // MARK: - Queries

    /// Cached days for a district from today onward, ascending by date.
    func upcomingDays(districtID: String) -> [PrayerDay] {
        let start = Calendar.current.startOfDay(for: .now)
        let descriptor = FetchDescriptor<PrayerDay>(
            predicate: #Predicate { $0.districtID == districtID && $0.date >= start },
            sortBy: [SortDescriptor(\.date, order: .forward)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Today's record for a district, if cached.
    func today(districtID: String) -> PrayerDay? {
        let start = Calendar.current.startOfDay(for: .now)
        guard let end = Calendar.current.date(byAdding: .day, value: 1, to: start) else { return nil }
        var descriptor = FetchDescriptor<PrayerDay>(
            predicate: #Predicate { $0.districtID == districtID && $0.date >= start && $0.date < end }
        )
        descriptor.fetchLimit = 1
        return (try? modelContext.fetch(descriptor))?.first
    }

    /// Count of cached future days (today included) for a district.
    func remainingDayCount(districtID: String) -> Int {
        let start = Calendar.current.startOfDay(for: .now)
        let descriptor = FetchDescriptor<PrayerDay>(
            predicate: #Predicate { $0.districtID == districtID && $0.date >= start }
        )
        return (try? modelContext.fetchCount(descriptor)) ?? 0
    }

    // MARK: - Refresh

    /// Refills only if the cache is running low. Safe to call on launch/foreground.
    func refreshIfNeeded(districtID: String) async {
        guard remainingDayCount(districtID: districtID) < Self.refillThreshold else { return }
        await refresh(districtID: districtID)
    }

    /// Fetches a fresh batch and upserts it. Used on first selection and refills.
    func refresh(districtID: String) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        lastError = nil
        defer { isRefreshing = false }

        do {
            let batch = try await service.prayerTimes(districtID: districtID)
            upsert(batch, districtID: districtID)
            prunePastDays()
            try modelContext.save()
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    // MARK: - Persistence helpers

    private func upsert(_ batch: [PrayerTimeDTO], districtID: String) {
        for dto in batch {
            guard let date = PrayerDateFormatters.day(from: dto.miladiTarihKisaIso8601) else { continue }
            let id = PrayerDay.makeID(districtID: districtID, date: date)

            if let existing = fetchDay(id: id) {
                existing.date = date
                existing.hicriUzun = dto.hicriTarihUzun
                existing.miladiUzun = dto.miladiTarihUzun
                existing.imsak = dto.imsak
                existing.gunes = dto.gunes
                existing.ogle = dto.ogle
                existing.ikindi = dto.ikindi
                existing.aksam = dto.aksam
                existing.yatsi = dto.yatsi
            } else {
                modelContext.insert(
                    PrayerDay(
                        dayID: id,
                        date: date,
                        districtID: districtID,
                        hicriUzun: dto.hicriTarihUzun,
                        miladiUzun: dto.miladiTarihUzun,
                        imsak: dto.imsak,
                        gunes: dto.gunes,
                        ogle: dto.ogle,
                        ikindi: dto.ikindi,
                        aksam: dto.aksam,
                        yatsi: dto.yatsi
                    )
                )
            }
        }
    }

    private func fetchDay(id: String) -> PrayerDay? {
        var descriptor = FetchDescriptor<PrayerDay>(predicate: #Predicate { $0.dayID == id })
        descriptor.fetchLimit = 1
        return (try? modelContext.fetch(descriptor))?.first
    }

    /// Removes days before today to keep the store small.
    private func prunePastDays() {
        let start = Calendar.current.startOfDay(for: .now)
        let descriptor = FetchDescriptor<PrayerDay>(predicate: #Predicate { $0.date < start })
        guard let stale = try? modelContext.fetch(descriptor) else { return }
        for day in stale {
            modelContext.delete(day)
        }
    }
}
