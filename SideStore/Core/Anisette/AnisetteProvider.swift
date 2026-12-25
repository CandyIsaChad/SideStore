//
//  AnisetteProvider.swift
//  SideStore
//
//  Created by Magesh K on 8/9/26.
//  Copyright © 2026 SideStore. All rights reserved.
//

import Foundation
import SideSign

enum AnisetteProvider {
    static func fetch(handler: AnisetteServerHandler? = nil) async throws -> ALTAnisetteData {
        if UserDefaults.standard.useOnDeviceAnisette {
            debugLog("[AnisetteProvider] Fetching anisette via On-Device Anisette (ODA)...")
            do {
                return try await OnDeviceAnisetteManager.shared.fetchAnisetteData()
            } catch {
                debugLog("[AnisetteProvider] ODA failed (\(error.localizedDescription)); falling back to remote server...")
                return try await fetchRemote(handler: handler)
            }
        } else {
            debugLog("[AnisetteProvider] Fetching anisette via remote server...")
            return try await fetchRemote(handler: handler)
        }
    }

    private static func fetchRemote(handler: AnisetteServerHandler? = nil) async throws -> ALTAnisetteData {
        let serverUrlStrings = await AnisetteServersManager.shared.getActiveServerURLs()
        let servers = serverUrlStrings.compactMap { URL(string: $0) }
        guard !servers.isEmpty else {
            throw AnisetteError.noServersConfigured
        }

        let lastServer = UserDefaults.standard.menuAnisetteURL
        let startIndex = servers.firstIndex(where: { $0.absoluteString == lastServer }) ?? 0

        let provider = SideSign.AnisetteDataManager.shared
        let identifier = await AnisetteConfigManager.shared.resolveDeviceIdentifier()
        let headers = await AnisetteConfigManager.shared.makeRequestHeaders()

        func attempt(identifier: UUID, existingAdiBlob: Data?) async throws -> (ALTAnisetteData, Data?) {
            try await provider.fetchAnisetteDataWithFailover(
                servers: UserDefaults.standard.disableAnisetteRotation ? [servers[startIndex]] : servers,
                startIndex: startIndex,
                identifier: identifier,
                existingAdiBlob: existingAdiBlob,
                headers: headers,
                onError: { error in
                    if let anisetteError = error as? SideSign.AnisetteError,
                       case .outdatedV1Server(let serverURL, _) = anisetteError {
                        if UserDefaults.standard.defaultServerURL == serverURL.absoluteString {
                            return true
                        }
                        if let handler = handler {
                            let shouldContinue = try await handler.warnOutdatedAnisetteServer()
                            if shouldContinue {
                                UserDefaults.standard.defaultServerURL = serverURL.absoluteString
                            }
                            return shouldContinue
                        }
                    }
                    return false
                },
                onSuccess: { successfulServer in
                    UserDefaults.standard.menuAnisetteURL = successfulServer.absoluteString
                    debugLog("[AnisetteProvider] Successfully fetched Anisette data from \(successfulServer.absoluteString)")
                }
            )
        }

        do {
            let existingBlob = AnisetteConfigManager.shared.anisetteAdiBlob.flatMap { Data(base64Encoded: $0) }
            let (anisetteData, newAdiBlob) = try await attempt(identifier: identifier, existingAdiBlob: existingBlob)
            if let freshBlob = newAdiBlob {
                AnisetteConfigManager.shared.anisetteAdiBlob = freshBlob.base64EncodedString()
            }
            debugLog("[AnisetteProvider] Using deviceID=\(anisetteData.deviceID), rinfo=\(anisetteData.routingInfo)")
            return anisetteData
        } catch {
            guard AnisetteConfigManager.shared.anisetteAdiBlob != nil else { throw error }
            debugLog("[AnisetteProvider] Anisette fetch failed (\(error.localizedDescription)); clearing stored adi.pb & identifier and retrying once...")
            AnisetteConfigManager.shared.anisetteAdiBlob = nil
            AnisetteConfigManager.shared.anisetteIdentifier = nil
            let freshIdentifier = await AnisetteConfigManager.shared.resolveDeviceIdentifier()
            let (anisetteData, newAdiBlob) = try await attempt(identifier: freshIdentifier, existingAdiBlob: nil)
            if let freshBlob = newAdiBlob {
                AnisetteConfigManager.shared.anisetteAdiBlob = freshBlob.base64EncodedString()
            }
            debugLog("[AnisetteProvider] Using deviceID=\(anisetteData.deviceID), rinfo=\(anisetteData.routingInfo)")
            return anisetteData
        }
    }
}
